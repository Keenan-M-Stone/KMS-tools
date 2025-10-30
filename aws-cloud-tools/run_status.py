"""
File:   run_status.py
Author: Keenan M Stone
Description: 
    Status tracking for rocoto jobs.
    Reads from xml and database files and reports job status summary without cumbersome
    calls to rocotostat. Optionally prints lists of failed and/or current tasks with 
    states stored to the database as of the most recent call to rocotorun - reducing
    the overhead for identifying which tasks to rewind/boot/complete in order for cron
    operations to continue unimpeded.
"""
import sqlite3
import pandas as pd
import argparse
import time

def main(xml_file, db_file, list_tasks=True, list_failed=True):
    xml_df = pd.read_xml(xml_file)
    xml_df = xml_df[~xml_df['jobname'].isnull()]

    conn = sqlite3.connect(db_file)
    db_df = pd.read_sql("SELECT * FROM jobs", conn)

    xml_df = xml_df[~xml_df['jobname'].isin(db_df['taskname'])]
    db_df = db_df.drop(['id','jobid','cores','native_state','exit_status','nunknowns'], axis=1)
    db_df['cycle'] = pd.to_datetime(db_df['cycle'], unit='s')

    for jobname in xml_df.jobname.to_list():
        db_df.loc[len(db_df),'taskname'] = jobname
            
    pd.options.display.float_format = '{:f}'.format
    if list_tasks:
        for index, row in db_df.iterrows():
            if list_failed:
                if row['state'] not in ['FAILED', 'DEAD','nan']:
                    if row['state'] != pd.isnull(row.cycle):
                        continue
            spacing = [len(str(row[column_name])) - len(column_name) for column_name in db_df.columns]
            header = [f"{column_name}{' '*spacing[i]}" for i, column_name in enumerate(db_df.columns)]
            body = [f"{row[column_name]}{' '*(-1*spacing[i])}" for i, column_name in enumerate(db_df.columns)]
            print('-' * 120)
            print(' | '.join(header))
            print(' | '.join(body))
            print('-' * 120)
            time.sleep(.5)
    
    print((f"Succeeded: {sum(db_df['state'] == 'SUCCEEDED')}, \
            Failed: {sum(db_df['state'] == 'FAILED') + sum(db_df['state'] == 'DEAD')}, \
            Running: {sum(db_df['state'] == 'RUNNING')}, \
            Queued: {sum(db_df['state'] == ' QUEUED')}, \
            Waiting: {sum(db_df['state'].isnull())}"
    ))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description="Process data with custom arguments")

    parser.add_argument("-x", "--xml_file", default = '/edit/this/for/your/needs.xml',type=str, help="Path to xml file")
    parser.add_argument("-d", "--db_file",  default = '/edit/this/for/your/needs.db', type=str, help="Path to database file")
    parser.add_argument("-l", "--list_tasks", default=False, type=bool, help="Path to database file")
    parser.add_argument("-f", "--list_failed", default=False, type=bool, help="Path to database file")

    args = parser.parse_args()
    main(args.xml_file, args.db_file, list_tasks=args.list_tasks, list_failed=args.list_failed)