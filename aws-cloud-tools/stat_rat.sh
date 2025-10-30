#!/bin/bash

# Usage: ./stat_rat.sh <base_name> <start_date> <end_date> <cycle_hours>
# Example: ./stat_rat.sh qredo_retrospective 20241201 20241231 "0000 0600 1200 1800"

# Arguments
base_name=${1:-"december_retrospective"}  # Default to "qredo_retrospective" if not provided
start_date=${2:-"20241201"}               # Default to an example start date
end_date=${3:-"20241231"}                 # Default to an example end date
cycle_hours=${4:-"0000 0300 0600 0900 1200 1500 1800 2100"}   # Default cycle hours

# XML and DB file names
xml_file="${base_name}.xml"
db_file="${base_name}.db"

# Output file
output_file="${base_name}_rocotostat_output.txt"
> "$output_file" # Clear the file if it exists

# Calculate total tasks
current_date="$start_date"
tasks=0
while [[ "$current_date" -le "$end_date" ]]; do
    for _ in $cycle_hours; do
        tasks=$((tasks + 1))
    done
    current_date=$(date -d "$current_date + 1 day" +"%Y%m%d")
done

echo "Using cycle hours: $cycle_hours"
echo "Total tasks to process: $tasks"

# Function to display progress bar
display_progress() {
    local current=$1
    local total=$2
    local start_time=$3
    local now=$(date +%s)
    local elapsed=$((now - start_time))
    local percentage=$((100 * current / total))

    # Estimate remaining time
    local remaining=$((elapsed * (total - current) / current))
    local elapsed_formatted=$(printf "%02d:%02d:%02d" $((elapsed / 3600)) $(((elapsed % 3600) / 60)) $((elapsed % 60)))
    local remaining_formatted=$(printf "%02d:%02d:%02d" $((remaining / 3600)) $(((remaining % 3600) / 60)) $((remaining % 60)))

    # Render progress bar
    local bar=""
    for ((i = 0; i < percentage / 2; i++)); do bar+="="; done
    for ((i = percentage / 2; i < 50; i++)); do bar+=" "; done

    echo -ne "\rProgress: |${bar}| ${percentage}% (${current}/${total}) - Elapsed: $elapsed_formatted, ETA: $remaining_formatted"
}

# Main loop
current_date="$start_date"
task_counter=0
start_time=$(date +%s)

while [[ "$current_date" -le "$end_date" ]]; do
    for cycle_hour in $cycle_hours; do
        # Update progress
        task_counter=$((task_counter + 1))
        display_progress "$task_counter" "$tasks" "$start_time"

        # Run rocotostat command and append the output to the file
        echo "Processing $current_date$cycle_hour..." >> "$output_file"
        rocotostat -w "$xml_file" -d "$db_file" -c "${current_date}${cycle_hour}" -a >> "$output_file"
        
        # Check if the command failed
        if [[ $? -ne 0 ]]; then
            echo "Error processing $current_date$cycle_hour" >> "$output_file"
        fi
    done
    # Move to the next date
    current_date=$(date -d "$current_date + 1 day" +"%Y%m%d")
done

# Finalize progress bar
display_progress "$tasks" "$tasks" "$start_time"
echo -e "\nProcessing complete. Output saved to $output_file."
