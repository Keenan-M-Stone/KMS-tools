import asciichartpy
import argparse
import numpy as np
from scipy.signal import decimate

def calculate_statistics(numbers):
    numbers = numbers[~np.isnan(numbers)]  # Filter out nan values

    if len(numbers) == 0:
        return None, None, None, None, None, None

    count = len(numbers)
    sum_value = np.sum(numbers)
    min_value = np.min(numbers)
    max_value = np.max(numbers)
    mean_value = np.mean(numbers)
    std_dev = np.std(numbers)

    return count, sum_value, min_value, max_value, mean_value, std_dev

def print_chart_and_stats(data_dict, max_columns):
    for column_name, numbers in data_dict.items():
        count, sum_value, min_value, max_value, mean_value, std_dev = calculate_statistics(numbers)

        # Print statistics for the column
        print(f"Statistics for '{column_name}':")
        print(f"Count: {count}")
        print(f"Sum: {sum_value}")
        print(f"Minimum: {min_value}")
        print(f"Maximum: {max_value}")
        print(f"Mean: {mean_value}")
        print(f"Standard Deviation: {std_dev}")
        print()

        # Filter out nan values from the array
        numbers = numbers[~np.isnan(numbers)]

        # Calculate the chart width based on the specified max_columns
        if len(numbers) > max_columns:
            decimation_factor = len(numbers) // max_columns
            numbers = decimate(numbers, decimation_factor, zero_phase=True)

        # Plot the data
        print(f"{column_name} chart:")
        chart = asciichartpy.plot(numbers, {"height": 10})
        print(chart)

        # Print a newline after each chart for separation
        print()

if __name__ == "__main__":
    # Parse arguments from command line
    parser = argparse.ArgumentParser(description="Process a file to extract and analyze data.")
    parser.add_argument("input_file", help="Input file name")
    parser.add_argument("--max_columns", type=int, default=80, help="Maximum number of character columns for the chart (compresses)")

    args = parser.parse_args()

    # Read data from the file
    data = np.genfromtxt(args.input_file, skip_header=2)

    # Get individual columns
    timestamps = data[:, 0]
    kbmemfree =  data[:, 2]
    kbmemused =  data[:, 3]
    percent_memused = data[:, 4]
    kbbuffers =  data[:, 5]
    kbcached =   data[:, 6]
    kbcommit =   data[:, 7]
    percent_commit = data[:, 8]
    kbactive =   data[:, 9]
    kbinact =    data[:, 10]
    kbdirty =    data[:, 11]

    # Create a dictionary with column names as keys and arrays as values
    data_dict = {
        #"kbmemfree": kbmemfree,
        #"kbmemused": kbmemused,
        "percent_memused": percent_memused,
        #"kbbuffers": kbbuffers,
        #"kbcached": kbcached,
        #"kbcommit": kbcommit,
        "percent_commit": percent_commit,
        #"kbactive": kbactive,
        #"kbinact": kbinact,
        #"kbdirty": kbdirty
    }

    # Call the function to print charts and statistics for each column
    print_chart_and_stats(data_dict, args.max_columns)

