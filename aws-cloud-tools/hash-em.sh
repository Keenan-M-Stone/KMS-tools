#!/bin/bash

# Parse options for debug, print, and verbose
DEBUG_ENABLED=false
PRINT_TO_TERMINAL=false
VERBOSE=false

while [[ "$1" =~ ^- ]]; do
    case "$1" in
        -d) DEBUG_ENABLED=true ;;
        -p) PRINT_TO_TERMINAL=true ;;
        -v) VERBOSE=true ;;
    esac
    shift
done

# Variables
S3_URI="$1"
USER_PARAM_VALUE="$2"
START_DATE="$3"
END_DATE="$4"
ENDS_WITH="${5:-_mean}"
USER_PARAM_KEY="${6:-commit-hash}"
COLUMN_WIDTH=60
DEBUG_FILE="debug.txt"
OUTPUT_FILE="output.ansi"

# Parse S3_URI into BUCKET_NAME and PREFIX
BUCKET_NAME=$(echo "$S3_URI" | sed -n 's|s3://\([^/]*\)/.*|\1|p')
PREFIX=$(echo "$S3_URI" | sed -n 's|s3://[^/]*/\(.*\)|\1|p')

if [[ -z "$BUCKET_NAME" ]]; then
    echo "Error: Invalid S3 URI. Please provide a valid URI in the form s3://bucket-name[/prefix]."
    exit 1
fi

# Prepare debug file if enabled
if $DEBUG_ENABLED; then
    > "$DEBUG_FILE"
fi

# Prepare output file
> "$OUTPUT_FILE"

# Colors
RED="\033[31m"
YELLOW="\033[33m"
GREEN="\033[32m"
RESET="\033[0m"

# Log debug
log_debug() {
    if $DEBUG_ENABLED; then
        echo "$1" >> "$DEBUG_FILE"
    fi
}

# Progress bar
update_progress() {
    local current=$1
    local total=$2
    local start_time=$3
    local elapsed=$(( $(date +%s) - start_time ))
    local percent=$(( current * 100 / total ))
    local eta=$(( (elapsed * total / current) - elapsed ))
    local progress=$(printf '=%.0s' $(seq 1 $((percent / 2))))
    local remaining=$(printf ' %.0s' $(seq 1 $((50 - percent / 2))))
    printf "\r[%-50s] %3d%% (%d/%d) | Elapsed: %ds | ETA: %ds" "$progress$remaining" "$percent" "$current" "$total" "$elapsed" "$eta"
}

# Process metadata
process_metadata() {
    # Print table headers
    if $VERBOSE; then
        printf "%-40s | %-110s | %-10s\n" "Last Modified" "Path" "$USER_PARAM_KEY" >> "$OUTPUT_FILE"
        printf "%-40s-+-%-110s-+-%-10s\n" "$(printf '%.0s-' {1..40})" "$(printf '%.0s-' {1..110})" "$(printf '%.0s-' {1..10})" >> "$OUTPUT_FILE"
    else
        printf "%-40s | %-80s | %-10s\n" "Last Modified" "Relative Path" "$USER_PARAM_KEY" >> "$OUTPUT_FILE"
        printf "%-40s-+-%-80s-+-%-10s\n" "$(printf '%.0s-' {1..40})" "$(printf '%.0s-' {1..80})" "$(printf '%.0s-' {1..10})" >> "$OUTPUT_FILE"
    fi
    
    # Total number of files to be searched (filtered)
    TOTAL_FILES=$(aws s3api list-objects-v2 \
        --bucket "$BUCKET_NAME" \
        --prefix "$PREFIX" \
        --query "(Contents[?LastModified >= '${START_DATE}T00:00:00Z' && LastModified <= '${END_DATE}T23:59:59Z' && ends_with(Key, '$ENDS_WITH')])" \
        --output text | wc -l)
    [[ -z "$TOTAL_FILES" ]] && TOTAL_FILES=0

    processed=0
    start_time=$(date +%s)

    aws s3api list-objects-v2 \
        --bucket "$BUCKET_NAME" \
        --prefix "$PREFIX" \
        --query "Contents[?LastModified >= '${START_DATE}T00:00:00Z' && LastModified <= '${END_DATE}T23:59:59Z' && ends_with(Key, '$ENDS_WITH')].Key" \
        --output text | tr '\t' '\n' | while IFS= read -r KEY || [[ -n "$KEY" ]]; do
        ((processed++))
        update_progress "$processed" "$TOTAL_FILES" "$start_time"

        log_debug "Processing Key: $KEY"

        RELATIVE_PATH="${KEY#$PREFIX}"
        METADATA=$(aws s3api head-object --bucket "$BUCKET_NAME" --key "$KEY" 2>/dev/null)
        if [[ -n "$METADATA" ]]; then
            log_debug "Metadata for $KEY: $METADATA"

            LAST_MODIFIED=$(echo "$METADATA" | grep -oP '"LastModified":\s*"\K[^"]+')
            COMMIT_HASH=$(echo "$METADATA" | grep -oP "\"$USER_PARAM_KEY\":\s*\"\K[^\"]+")
            SHORT_COMMIT_HASH=${COMMIT_HASH:0:10}

            # Set the line color
            USE_COLOR=$GREEN
            HASH_OUT="$SHORT_COMMIT_HASH"
            if [[ -z "$COMMIT_HASH" ]]; then
                USE_COLOR=$YELLOW
                HASH_OUT="MISSING"
            elif [[ "$COMMIT_HASH" != "$USER_PARAM_VALUE" ]]; then
                USE_COLOR=$RED
            fi

            # Adjust output formatting for desired verbosity
            if $VERBOSE; then
                printf "${USE_COLOR}%-40s | %-110s | %-10s${RESET}\n" "$LAST_MODIFIED" "s3://$BUCKET_NAME/$KEY" "$COMMIT_HASH" >> "$OUTPUT_FILE"
            else
                printf "${USE_COLOR}%-40s | %-80s | %-10s${RESET}\n" "$LAST_MODIFIED" "$RELATIVE_PATH" "$HASH_OUT" >> "$OUTPUT_FILE"
            fi

        else
            log_debug "Failed to fetch metadata for $KEY."
        fi
    done

    echo # Move to the next line after progress bar
}

# Execute processing
process_metadata

# Print the table if -p flag is provided
if $PRINT_TO_TERMINAL; then
    cat "$OUTPUT_FILE"
fi

echo "Output saved to $OUTPUT_FILE"
[[ $DEBUG_ENABLED == true ]] && echo "Debug information saved to $DEBUG_FILE"
