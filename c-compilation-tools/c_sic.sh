#!/bin/bash

: '
    Program: scripts/c_worthy/c_sic.sh
    Author:  Keenan
    Desc:
        I tried to write this to work more generally for any command, 
        file list, and target directory, but fortune had another plan.
        By default, this will look in the parent directory for a list
        of files and compile them to .so in the current directory using
        mypyc. I keep the verbosity low (success/fail), should be enough
        to go on.

        Leaving the change directory mechanism in place, in case I have
        ideas later for how to make this more useful. For now, I do not
        advise using anything other than the `-s` flag when running.
    Eg:
        bash ./c_sic.sh -s
'

# Default values
DEFAULT_TARGET_DIR="."
DEFAULT_COMMAND=""
DEFAULT_VERBOSE=false
DEFAULT_FILES=()

# Specific default values when -s flag is provided
SPECIFIC_TARGET_DIR="./"
SPECIFIC_COMMAND="mypyc"
SPECIFIC_VERBOSE=false
SPECIFIC_FILES=(
    "../cachex.py"
    "../rosetta.py"
    "../dict_util.py"
)

# Parse command-line arguments
while getopts ":d:c:f:sv" opt; do
    case $opt in
        d) TARGET_DIR="$OPTARG" ;;
        c) COMMAND="$OPTARG" ;;
        f) FILES+=("$OPTARG") ;;
        s) USE_SPECIFIC=true ;;
        v) VERBOSE=true ;;
        \?) echo "Invalid option: -$OPTARG" >&2; exit 1 ;;
    esac
done

# Use default values if necessary
if [ "$USE_SPECIFIC" = true ]; then
    TARGET_DIR="${TARGET_DIR:-$SPECIFIC_TARGET_DIR}"
    COMMAND="${COMMAND:-$SPECIFIC_COMMAND}"
    VERBOSE="${VERBOSE:-$SPECIFIC_VERBOSE}"
    FILES=("${FILES[@]:-${SPECIFIC_FILES[@]}}")
else
    TARGET_DIR="${TARGET_DIR:-$DEFAULT_TARGET_DIR}"
    COMMAND="${COMMAND:-$DEFAULT_COMMAND}"
    VERBOSE="${VERBOSE:-$DEFAULT_VERBOSE}"
    FILES=("${FILES[@]:-${DEFAULT_FILES[@]}}")
fi

# Change directory to the target directory
cd "$TARGET_DIR" || { echo "Error: Unable to change directory to $TARGET_DIR"; exit 1; }

# Run the command on each file
for file in "${FILES[@]}"; do
    if $VERBOSE; then
        echo $COMMAND $file
        output=$(eval "$COMMAND $file" 2>&1)
    else
        output=$(eval "$COMMAND $file" 2>/dev/null)
    fi

    if [ $? -eq 0 ]; then
        echo "Success: $file"
    else
        echo "Failure: $file"
        if $VERBOSE; then
            echo "$output"
        fi
    fi
done

# Return to the original directory
cd - >/dev/null || exit

exit 0
