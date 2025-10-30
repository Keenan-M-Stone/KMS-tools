#!/bin/bash
: '
    Program: utils/auto_env.sh
    Author:  Keenan
    Desc:
        Things to use this for:
         - Copy the package list from one conda environment into another one.
            $ bash ./utils/auto_env.sh -c venv_1 venv_2
         - Show diffences between package lists of two envrionments
            $ bash ./utils/auto_env.sh -f venv_1 venv_2
         - Download specific version of python and make a new venv, copying
           the package list from the other (name will depend on version).
           $ bash ./utils/auto_env.sh -e venv_name -v 3.12.2
           >> Creates: venv_name_3.12.2 (if it can)
         - Download the lates version of python and make a new venv, copying
           the package list from the other (name will depend on version).
           $ bash ./utils/auto_env.sh -e venv_name -l
           >> Options to update and upgrade conda before proceeding. (recommended)
           >> Creates: venv_name_#.##.# (whatever the most recent available version is)
        
        Code will try to detect if parallel is installed and use it if it can to
        speed up the process of installation. If parallel is not installed, or
        if the packages used for detection are not installed, then the ordinary
        serialized for loop will run. While the serialized loop is arguably more
        faithful, running parallel and handling any missing packages is still much
        faster.

        User will be queried to delete existing venv if the venv name matches
        any existing when creating a new venv.
'

# Functions
# ============================================================
# Function to print the script usage
print_usage() {
    echo "Usage: $0 -e <current_env_name> -v <version_number> [-l]"
    echo "  -e | --env-name        : Name of the current conda environment"
    echo "  -v | --version-number  : Version number to append to the new environment name"
    echo "  -l | --latest-python   : Flag to use the latest Python version compatible with Anaconda"
    echo "  -c | --create-and-install : Call create_and_install_packages function"
    echo "  -f | --flash : Just show the difference between two envrionment lists."
}

# Function to prompt the user and return the response
prompt_user_yn() {
    local prompt_message="$1"
    read -p "$prompt_message (y/n): " user_input
    echo "$user_input"
}

# Function to install a package given its name (token)
install_package() {
    local token="$1"
    echo "$token"
    # Skip if token is empty or just whitespace
    if [ -z "$token" ] || echo "$token" | grep -qE "^\s*$"; then
        return 0
    fi
    # Check if the package is already installed
    if ! conda list | awk '{print $1}' | grep -q "^$token\$"; then
        # Try installing with conda
        if ! conda install -y "$token"; then
            # If conda installation fails, try pip
            if ! pip install "$token"; then
                echo "Failed to install package: $token"
            fi
        fi
    fi
}
export -f install_package

# Function to copy installed packages from one environment to another (ignoring package version number)
create_and_install_packages() {
    # Function parameters: current_env_name and new_env_name
    current_env_name="$1"
    new_env_name="$2"

    # Activate the current conda environment
    echo "Activating current conda environment: $current_env_name"
    conda activate "$current_env_name"

    # Export the list of installed packages
    echo "Exporting current environment packages to ${current_env_name}_packages.txt"
    conda list | awk '{print $1}' > "${current_env_name}_packages.txt"
    package_list=$(sed -e :a -e '$!N; s/\n/ /; ta' "${current_env_name}_packages.txt")

    # Deactivate the current environment
    echo "Deactivating current conda environment: $current_env_name"
    conda deactivate

    # Activate the new conda environment
    echo "Activating new conda environment: $new_env_name"
    conda activate "$new_env_name"
    
    # Check if the package list is empty
    if [ -z "$package_list" ]; then
        echo "No packages found in the current environment. Exiting."
        return 0
    fi
    
    # Install packages from the exported txt file
    echo "Installing packages from ${current_env_name}_packages.txt into $new_env_name"
    
    REQUIRED_PKG="parallel"
    
    # Check if dpkg-query is installed
    if command -v dpkg-query > /dev/null 2>&1; then
        # Use dpkg-query to check if the required package is installed
        PKG_OK=$(dpkg-query -W --showformat='${Status}\n' "$REQUIRED_PKG" | grep "install ok installed")
        echo "Checking for $REQUIRED_PKG: $PKG_OK"
    elif command -v rpm > /dev/null 2>&1; then
        # Use rpm to check if the required package is installed
        PKG_OK=$(rpm -q "$REQUIRED_PKG")
        echo "Checking for $REQUIRED_PKG: $PKG_OK"
        if [[ "$PKG_OK" == "package $REQUIRED_PKG is not installed" ]]; then
            PKG_OK=""
        fi
    else
        echo "Neither dpkg nor rpm package managers are available."
        exit 1
    fi
    
    # If the required package is not installed, install packages sequentially
    if [ -z "$PKG_OK" ]; then
        for token in $package_list; do
            install_package "$token"
        done
    else
        # Use GNU parallel to install packages concurrently
        cat "${current_env_name}_packages.txt" | parallel -j 10 install_package
    fi

    # Clean up temporary file and exported txt file
    echo "Cleaning up: Removing ${current_env_name}_packages.txt"
    rm "${current_env_name}_packages.txt"

    echo "Deactivating new conda environment: $new_env_name"
    conda deactivate
}

flash(){
    # Usage: ./compare_conda_envs.sh <env1> <env2>

    # Get the names of the two Conda environments to compare from the command-line arguments
    env1="$1"
    env2="$2"

    # Activate each environment and export the list of installed packages to temporary files
    conda activate "$env1"
    conda list | awk '{print $1}' > "${env1}_packages.txt"
    conda deactivate

    conda activate "$env2"
    conda list | awk '{print $1}' > "${env2}_packages.txt"
    conda deactivate

    # Use diff to compare the package lists of the two environments
    diff "${env1}_packages.txt" "${env2}_packages.txt"

    # Clean up temporary files
    rm "${env1}_packages.txt" "${env2}_packages.txt"
}

update_upgrade_conda(){
    # First, update Conda if needed
    echo "Updating Conda and checking its version..."
    conda update --all -y
    
    # Get the latest available Conda version
    conda_version_number=$(conda search conda | grep "^conda\s" | tail -n1 | awk '{print $2}')
    
    # Get the currently installed Conda version
    current_conda_version=$(conda --version | awk '{print $2}')
    
    # If the latest Conda version is different from the installed version, update Conda
    if [ "$conda_version_number" != "$current_conda_version" ]; then
        echo "Upgrading Conda to version $conda_version_number..."
        conda install conda="$conda_version_number" -y
        
        # Update all packages to ensure everything is up-to-date
        conda update --all -y
    fi
}

# Function to handle user's choice for updating conda and clearing old installation
ui_conda_update() {
    # Prompt the user for the choice
    echo "Please select an option:"
    echo "1. Update and upgrade conda"
    echo "2. Clear old conda installation and then update and upgrade"
    echo "3. Update only"
    echo "4. None of the above"
    
    read -p "Enter your choice (1/2/3/4): " choice

    case "$choice" in
        1)
            echo "Updating conda..."
            update_upgrade_conda
            ;;
        2)
            echo "Clearing old conda installation and then updating..."
            conda clean --all -y
            conda config --remove-key channels --remove-key default_channels --remove-key channel_priority
            update_upgrade_conda
            ;;
        3)
            echo "Updating conda..."
            conda update --all -y
            ;;
        4)
            echo "Suit yourself..."
            ;;
        *)
            echo "Invalid choice. Please enter 1, 2, or 3."
            handle_user_choice
            ;;
    esac
}


# ============================================================

# Initialize Conda and source the appropriate profile script
# This ensures Conda is initialized in your shell environment
source "$(conda info --base)/etc/profile.d/conda.sh"
conda activate base

# Parse command-line arguments
# ------------------------------------------------------------------------------------------------
use_latest_python=false
while getopts "e:v:lcf:" opt; do
    case $opt in
        e)
            if [[ -z $current_env_name ]]; then
                current_env_name=$OPTARG
            else
                # More than one `-e` option is used, or it is combined with `-c`.
                print_usage
                exit 1
            fi
            ;;
        v)
            if [[ -z $current_env_name ]]; then
                print_usage
                exit 1
            fi
            version_number=$OPTARG
            ;;
        l)
            if [[ -z $current_env_name ]]; then
                print_usage
                exit 1
            fi
            use_latest_python=true
            ;;
        c)
            # When `-c` option is used, the next two arguments must be the current and new environment names
            shift # Move past `-c`
            if [[ $# -lt 2 ]]; then
                # Not enough arguments provided
                print_usage
                exit 1
            else
                current_env_name=$1
                new_env_name=$2
                # Call the function and exit the script
                create_and_install_packages "$current_env_name" "$new_env_name"
                exit 0
            fi
            ;;
        f)
            # When `-f` option is used, the next two arguments must be the current and new environment names
            shift # Move past `-f`
            if [[ $# -lt 2 ]]; then
                # Not enough arguments provided
                print_usage
                exit 1
            else
                current_env_name=$1
                new_env_name=$2
                # Call the function and exit the script
                flash "$current_env_name" "$new_env_name"
                exit 0
            fi
            ;;
        *)
            print_usage
            exit 1
            ;;
    esac
done
# ------------------------------------------------------------------------------------------------

# Check if environment name and version number are provided
if [[ -z $current_env_name ]]; then
    print_usage
    exit 1
fi

if [[ -z $version_number ]] && [[ -z $use_latest_python ]]; then
    print_usage
    exit 1
fi


# Determine Python version to use
if $use_latest_python; then
    # Prompt the user for confirmation to delete the existing environment
    ui_conda_update
   
    # Use the latest Python version available in Conda
    # Get the latest available Python version
    echo "Fetching the latest available Python version..."
    version_number=$(conda search python | grep "^python\s" | tail -n1 | awk '{print $2}')
    
    echo "Latest Python version available: $version_number"
fi

# Calculate new environment name
new_env_name="${current_env_name}_${version_number}"

# Check if the new environment already exists
existing_env=$(conda info --envs | grep -w "$new_env_name")
if [[ -n $existing_env ]]; then
    echo "A conda environment with the name '$new_env_name' already exists."
    
    # Prompt the user for confirmation to delete the existing environment
    read -p "Do you want to delete the existing environment '$new_env_name'? (y/n): " user_input
    if [[ $user_input == "y" ]]; then
        echo "Deleting existing environment: $new_env_name"
        conda env remove --name "$new_env_name" -y
    else
        echo "Exiting script without creating new environment."
        exit 0
    fi
fi

# Create a new conda environment with the selected Python version
echo "Creating new conda environment: $new_env_name with Python version $version_number"
conda create --name "$new_env_name" python="$version_number" -y

# Set conda-forge as the highest priority channel
conda activate "$new_env_name"
conda config --env --add channels conda-forge
conda config --env --set channel_priority strict
conda deactivate

create_and_install_packages "$current_env_name" "$new_env_name"

echo "Script completed. New conda environment $new_env_name created with the selected versions of packages."
