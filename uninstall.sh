#!/bin/bash
# Removes Sleepless completely and restores normal sleep.
set -uo pipefail
pkill -x Sleepless 2>/dev/null
sudo /usr/bin/pmset -a disablesleep 0
sudo rm -f /etc/sudoers.d/sleepless
rm -rf /Applications/Sleepless.app
echo "Sleepless removed. Normal sleep restored."
