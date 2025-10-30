import argparse
import boto3
import re
import git
import logging
from tabulate import tabulate
from tqdm import tqdm
from datetime import datetime

def setup_logging(logfile=None):
    log_format = '%(asctime)s - %(levelname)s - %(message)s'
    logging.basicConfig(
        format=log_format,
        level=logging.INFO,
        handlers=[logging.StreamHandler()]
    )
    if logfile:
        file_handler = logging.FileHandler(logfile)
        file_handler.setFormatter(logging.Formatter(log_format))
        logging.getLogger().addHandler(file_handler)

def get_commit_ancestry(repo, commit_hash):
    """ Retrieve the list of ancestor commits for a given commit hash. """
    try:
        return set(commit.hexsha for commit in repo.iter_commits(commit_hash))
    except git.exc.GitCommandError:
        logging.error(f"Error: Could not retrieve ancestry for commit {commit_hash}.")
        return set()

def get_commit_range(repo, commit1, commit2):
    """ Retrieve all commit hashes between two commits (inclusive). """
    #!----------------------------------------------------------------------
    def hash_half(partial_hash):
        nonlocal repo
        try:
            # Use the git rev-parse command to resolve the partial hash
            full_hash = repo.git.rev_parse(partial_hash)
            return full_hash
        except git.GitCommandError:
            return None
    #!----------------------------------------------------------------------
    try:
        commit1 = hash_half(commit1)
        commit2 = hash_half(commit2)
        assert None not in [commit1, commit2]
    except:
        logging.error(f"Error: One or both commits are ambiguous. {[commit1, commit2]}")
        exit(1)
    
    try:
        commits = [commit.hexsha for commit in repo.iter_commits(f'{commit1}..{commit2}')]
        if commit1 not in commits: commits.append(commit1)  # Include starting commit
        if commit2 not in commits: commits.append(commit2)  # Include ending commit
        return set(commits)
    except git.exc.GitCommandError:
        logging.error(f"Error: Invalid commit range {commit1}..{commit2}.")
        exit(1)

def get_commit_hash_from_tag(repo, tag): 
    try: 
        return repo.git.rev_parse(tag) 
    except git.exc.GitCommandError: 
        logging.error(f"Error: Tag {tag} not found.") 
        exit(1)

def get_commit_hash_for_date_range(repo, start_date, end_date=None):
    try:
        if not end_date: 
            end_date = datetime.today().strftime('%Y-%m-%d')
            commits = [commit.hexsha for commit in repo.iter_commits(since=start_date, until=end_date)] 
            return set(commits) 
    except git.exc.GitCommandError:
        logging.error(f"Error: Invalid date range between {start_date} and {end_date}.") 
        exit(1)

def get_files_from_s3(bucket, prefix, regex):
    s3_client = boto3.client('s3', region_name='us-east-1')
    result = []
    paginator = s3_client.get_paginator('list_objects_v2')
    page_iterator = paginator.paginate(Bucket=bucket, Prefix=prefix)
    for page in page_iterator:
        for obj in page.get('Contents', []):
            if re.search(regex, obj['Key']):
                result.append(obj)
    return result

def main():
    # Parse arguments and apply defaults
    # -------------------------------------------------------------------------------------------------
    d_bucket : str = "add-bucket-name-here"  # Just the bucket name for URN
    d_prefix : str = "path/to/data/in-bucket/"  # Base path for files to start search from
    #!This does way too much
    d_regex  : str = r"^starts/with/path/to-data-in-bucket/\d{8}/\d{10}/(this|that)/morestuff(this|that)_more_\d{10}_\d{6}$"  # Filename specifics
    #! Add default below if you need this.
    d_log_out = "./hash-log.txt"

    parser = argparse.ArgumentParser(description="Check S3 file metadata against git history")
    parser.add_argument("-b", "--bucket",  type=str, default=d_bucket,  required=False, help="S3 bucket name")
    parser.add_argument("-p", "--prefix",  type=str, default=d_prefix,  required=False, help="Path to file (fixed part)")
    parser.add_argument("-r", "--regex",   type=str, default=d_regex,   required=False, help="Path to file (unfixed-regex)")
    parser.add_argument('-c', '--commit',  type=str, nargs='*',         required=False, help='Specify 1-2 commit hashes to check')
    parser.add_argument('-t', '--tag',     type=str, nargs='*',         required=False, help='Specify 1-2 Git tags to check')
    parser.add_argument('-d', '--date',    type=str, nargs='*',         required=False, help='Specify 1-2 dates (YYYY-MM-DD) for commit range')
    parser.add_argument('-l', '--log',     type=str, default=d_log_out, required=False, help='Optional log file path to log the output')
    parser.add_argument('-v', '--verbose', action='store_true',         required=False, help='Display full commit hashes')

    args = parser.parse_args()
    # -------------------------------------------------------------------------------------------------
    setup_logging(args.log)
    repo = git.Repo(search_parent_directories=True)

    # Determine valid commit hashes
    commit_hashes = set()
    if args.commit:
        if len(args.commit) == 2:
            commit_hashes = get_commit_range(repo, args.commit[0], args.commit[1])
        else:
            commit_hashes.add(args.commit[0])
            commit_hashes.update(get_commit_ancestry(repo, args.commit[0]))
    elif args.tag:
        if len(args.tag) == 2:
            commit_hashes = get_commit_range(
                repo,
                get_commit_hash_from_tag(repo, args.tag[0]),
                get_commit_hash_from_tag(repo, args.tag[1])
            )
        else:
            commit_hashes.add(
                get_commit_hash_from_tag(repo, args.tag[0]))
    elif args.date:
        if len(args.date) == 2:
            commit_hashes = get_commit_hash_for_date_range(repo, args.date[0], args.date[1])
        else:
            commit_hashes = get_commit_hash_for_date_range(repo, args.date[0])
    
    files = get_files_from_s3(args.bucket, args.prefix, args.regex)
    s3_client = boto3.client('s3')

    report = []
    with tqdm(total=len(files), desc="Processing files", ncols=100) as pbar:
        for file in files:
            metadata = s3_client.head_object(Bucket=args.bucket, Key=file['Key'])
            commit_hash = metadata.get('Metadata', {}).get('commit-hash')
            
            if not commit_hash:
                report.append([
                    file['Key'],
                    "Missing",
                    "✘"
                ])
            else:
                matches = commit_hash in commit_hashes
                report.append([
                    file['Key'],
                    commit_hash if args.verbose else commit_hash[:7],
                    '✔' if matches else '✘'
                ])
            pbar.update(1)

    logging.info(tabulate(report, headers=["File", "Commit Hash", "Matches"], tablefmt="grid"))

if __name__ == '__main__':
    main()

