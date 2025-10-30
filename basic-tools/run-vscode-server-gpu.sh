#!/bin/bash

#SBATCH --time 08:00:00
#SBATCH --job-name vscode-m7g-xlarge
#SBATCH --cpus-per-task 4
#SBATCH --mem 15G
#SBATCH --partition m7g-xlarge
#SBATCH --output ~/vscode-gpu.log

DROPBEAR=~/dropbear/install

### store relevant environment variables to a file in the home folder
env | awk -F= '$1~/^(SLURM|CUDA|NVIDIA_)/{print "export "$0}' > ~/.slurm-envvar.bash

# here we make sure to remove this file when this SLURM job terminates
cleanup() {
    echo "Caught signal - removing SLURM env file"
    rm -f ~/.slurm-envvar.bash
}
trap 'cleanup' SIGTERM

### start the SSH server
# dropbear arguments:
#  -r    Server key
#  -F    Don't fork into background
#  -E    Log to stderr rather than syslog
#  -w    Disallow root logins
#  -s    Disable password logins
#  -p    Port where to listen for connections (TCP port number)
#  -P    Create pid file PidFile
$DROPBEAR/usr/local/sbin/dropbear \
    -r $DROPBEAR/server-key -F -E -w -s -p 64321 \
    -P $DROPBEAR/var/run/dropbear.pid
