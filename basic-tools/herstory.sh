#!/bin/bash

# Customized history file path
HISTORY_FILE="$HOME/.herstory"

# Function to save command history to a hidden file
save_history() {
    history > "$HISTORY_FILE"
}

# Function to show most frequent commands
most_frequent_commands() {
    awk '{print $2}' "$HISTORY_FILE" | sort | uniq -c | sort -nr
}

# Override history command to display customized history
history() {
    if [[ "$1" == "-c" ]]; then
        : > "$HISTORY_FILE"
    else
        cat -n "$HISTORY_FILE"
    fi
}

# Override reverse search behavior
bind -x '"\C-r": reverse_search'

reverse_search() {
    read -p "Reverse Search> " search_query
    grep "$search_query" "$HISTORY_FILE" | tac | grep -n "$search_query"
}

# Save current history before exiting
trap save_history EXIT

# Enter custom shell environment
echo "Welcome to Herstory! Type 'exit' to return to normal shell."
bash
