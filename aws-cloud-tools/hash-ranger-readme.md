**S3 Git Commit Checker (hash-ranger.py) - User Guide**

### **Overview**
The **S3 Git Commit Checker** is a command-line tool designed to scan files stored in an 
AWS S3 bucket and compare their commit hash metadata against a local Git repository. 
The tool allows users to filter files using a regex-based path specification and 
validate commit hashes against specific Git criteria.

### **Features**
- Search for files in S3 using a **regex pattern** to match nested directories and filenames.
- Extract **Git commit hashes** stored in file metadata under the key `commit-hash`.
- Compare commit hashes against:
  1. A **specific commit hash** (partial or full).
  2. A **Git tag** and its corresponding commit.
  3. A **single date**, where the script checks if the commit exists between that date and today.
  4. A **date range** to determine if the commit falls within a given history window.
  5. Two **commit hashes, tags, or a combination of both**, ensuring the commit falls between them.
- Report files that **lack commit metadata**.
- Generate a well-formatted **comparison table** with results.
- Handles detached HEAD states by checking commit ancestry.
- Logs results to a file (optional) and displays them in a structured table.
- Displays a progress bar while processing files.

> Note: Future development may allow for alternative meta keys to be specified.

---

### **Usage**
The script is executed via the command line with the following syntax:
```bash
python hash-ranger.py <bucket> <regex> [-c <commit1> <commit2>] [-t <tag1> <tag2>] [-d <date>] [-v]
```
---
| Argument          | Description                                                       |
|-------------------|-------------------------------------------------------------------|
| `-b`, `--bucket`  | (Required) Name of the S3 bucket.                                 |
| `-p`, `--prefix`  | (Required) Prefix to filter files in the bucket.                  |
| `-r`, `--regex`   | (Required) Regex pattern to match specific file names.            |
| `-c`, `--commit`  | (Optional) One or two commit hashes to define a range.            |
| `-l`, `--log`     | (Optional) Path to a log file.                                    |
| `-v`, `--verbose` | (Optional) Show full commit hashes instead of shortened versions. |
---

### **Expected Behavior**
#### **Scenario 1: Checking for a Specific Commit Hash**
```bash
python hash-ranger.py -b "my-bucket" -p "fixed/part/of/path" -r "^2024(12|01)/.*" -c 1a2b3c4
```
- Searches for files in S3 with paths starting with **2024/12/** or **2024/01/**.
- Retrieves the commit hash from each file’s metadata under `commit-hash` of the *x-amz-meta*.
- Checks if any file’s commit contains **1a2b3c4**.

#### **Scenario 2: Checking Against a Git Tag**
```bash
python hash-ranger.py -b "my-bucket" -p "fixed/part/of/path" -r "^2024(12|01)/.*" -t v1.2.0
```
- Retrieves the commit hash for **tag v1.2.0**.
- Checks if each file's commit hash exists in the history of the tag’s commit.

#### **Scenario 3: Checking Commits Within a Date Range**
```bash
python hash-ranger.py -b "my-bucket" -p "fixed/part/of/path" -r "^2024(12|01)/.*" -d 2024-11-01
```
- Fetches all commits between **Nov 1, 2024**, and today.
- Checks if the commit hashes from S3 files fall within this range.

#### **Scenario 4: Checking Between Two Commits or Tags**
```bash
python hash-ranger.py -b "my-bucket" -p "fixed/part/of/path" -r "^2024(12|01)/.*" -c 1a2b3c4 5d6e7f8
```
- Ensures that the file commit hash falls between **commit 1a2b3c4** and **commit 5d6e7f8**.

```bash
python hash-ranger.py -b "my-bucket" -p "fixed/part/of/path" -r "^2024(12|01)/.*" -t v1.0.0 v2.0.0
```
- Ensures that the file commit hash falls between the commits corresponding to **v1.0.0** and **v2.0.0**.

#### **Scenario 5: Identifying Missing Metadata**
If a file does not have the `commit-hash` metadata key, it is listed under:
```
Files without metadata:
 - 20241210/subdir/file1.txt
 - 20250105/nested/file2.log
```

---

### **Output Format**
The script logs results to the console and optionally to a log file. 
The output is structured as a **tabulated report**:
```
+----------------------------+-------------+------------------+
| File                       | Commit Hash | Matches Criteria |
+----------------------------+-------------+------------------+
| 20241215/sub/file1.txt     | abc1234     | ✔                |
| 20250120/dir/file2.log     | xyz7890     | ✘                |
+----------------------------+-------------+------------------+
```
- ✔ = The file’s commit hash meets the specified criteria.
- ✘ = The file’s commit hash does not match.

---

### Troubleshooting
- **No files found?** Check that the prefix and regex match the intended files.
- **Metadata missing?** Ensure files are uploaded with `commit-hash` metadata.
- **Permission errors?** Make sure AWS credentials have `s3:ListObjectsV2` and `s3:GetObject` permissions.

### **Error Handling & Edge Cases**
- If the provided regex pattern does not match any files, the script prints: `No matching files found.`
- If an invalid commit, tag, or date is provided, the script raises an appropriate error message.
- If no comparison criteria (`-c`, `-t`, or `-d`) are provided, the script will list the files but mark criteria as `N/A`.
- If two commits/tags are provided, the script ensures the commit falls **between** them.

---

### **Dependencies**
Ensure you also have the following installed:
- Python 3.7+
- GitPython (`conda install gitpython`)
- Boto3 (`conda install boto3`)
- Tabulate (`conda install tabulate`)
- tqdm (`conda install tqdm`)

```bash
pip install boto3 gitpython tabulate tqdm
```

---

### **Conclusion**
The **S3 Git Commit Checker** simplifies tracking and verifying commit history of files stored in S3 
by leveraging metadata and Git. It is a flexible tool for ensuring data consistency and tracking 
deployment versions across cloud storage and source control.

For further customization, modify the regex patterns or extend metadata extraction logic in `hash-ranger.py`.


