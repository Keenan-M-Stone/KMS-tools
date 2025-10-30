import numpy as np
import asciichartpy
import sys
import re
import argparse
from scipy.signal import decimate

def calculate_statistics(numbers, line_numbers):
    numbers = np.array(numbers)
    count = len(numbers)
    sum_value = np.sum(numbers)
    min_value = np.min(numbers)
    max_value = np.max(numbers)
    mean_value = np.mean(numbers)
    std_dev = np.std(numbers)

    print("Statistics for the list of numbers:")
    print(f"Count: {count}")
    print(f"Sum: {sum_value}")
    print(f"Minimum: {min_value} (Position: Line {line_numbers[np.argmin(numbers)]})")
    print(f"Maximum: {max_value} (Position: Line {line_numbers[np.argmax(numbers)]})")
    print(f"Mean: {mean_value:.6f}")
    print(f"Standard Deviation: {std_dev:.6f}")

    # Calculate the chart width based on the specified max_columns
    max_columns = args.max_columns

    # Perform downsampling to fit the data within max_columns
    #!TODO: Refactor downsampling to lambda or free function.
    deriv = np.diff(numbers)
    if len(numbers) > max_columns:
        decimation_factor = len(numbers) // max_columns
        numbers = decimate(numbers, decimation_factor, zero_phase=True)

    if len(deriv) > max_columns:
        decimation_factor = len(deriv) // max_columns
        deriv = decimate(deriv, decimation_factor, zero_phase=True)

    # Calculate the number of points to show on the chart
    num_points = len(numbers)

    # Plot the data using asciichart
    chart = asciichartpy.plot(numbers, {"height": 10})
    print("Trend of numerical values:")
    print(chart)
    # Plot the differences between successive values.
    chart = asciichartpy.plot(deriv, {"height": 10})
    print("\n ======================================= \n")
    print("Differences between successive values:")
    print(chart)
    

def extract_numbers_and_line_numbers_from_file(input_file, start_marker, delimiter):
    numbers = []
    line_numbers = []
    start_marker_found = False

    with open(input_file, "r") as file:
        for line_number, line in enumerate(file, start=1):
            if start_marker in line:
                if not start_marker_found:
                    start_marker_found = True
                else:
                    break
            elif start_marker_found:
                matches = re.findall(fr"{re.escape(delimiter)} (\d+(?:\.\d*)?)", line)
                if matches:
                    numbers.extend([float(num) for num in matches])
                    line_numbers.extend([line_number] * len(matches))

    return numbers, line_numbers

if __name__ == "__main__":
    parser = argparse.ArgumentParser(description="Process a file to extract and analyze numbers.")
    parser.add_argument("input_file", help="Input file name")
    parser.add_argument("--start_marker", default="===========", help="Start marker to identify the section with numbers")
    parser.add_argument("--delimiter", default=">", help="Delimiter used to identify the numbers in each line")
    parser.add_argument("--max_columns", type=int, default=80, help="Maximum number of character columns for the chart")
    parser.add_argument("--use_offset", action="store_true", help="Offset by subtracting zeroth value.")
    args = parser.parse_args()

    numbers, line_numbers = extract_numbers_and_line_numbers_from_file(args.input_file, args.start_marker, args.delimiter)
    if numbers and args.use_offset:
       numbers = [x - numbers[0] for x in numbers]

    if numbers:
        calculate_statistics(numbers, line_numbers)
    else:
        print("No numbers found in the file.")

