#!/bin/bash

set -u
[ "$EUID" -eq 0 ] || { echo "Run as root"; exit 1; }

clear
P='\033[38;5;135m'
G='\033[32m'
R='\033[31m'
N='\033[0m'

echo -e "${P}"
echo "    █████╗ ███████╗████████╗██████╗  ██████╗"
echo "   ██╔══██╗██╔════╝╚══██╔══╝██╔══██╗██╔═══██╗"
echo "   ███████║███████╗   ██║   ██████╔╝██║   ██║"
echo "   ██╔══██║╚════██║   ██║   ██╔══██╗██║   ██║"
echo "   ██║  ██║███████║   ██║   ██║  ██║╚██████╔╝"
echo "   ╚═╝  ╚═╝╚══════╝   ╚═╝   ╚═╝  ╚═╝ ╚═════╝"
echo -e "${N}"
echo "           ASTRO CLOUD INSTALLER"
echo "-------------------------------------------"

FAILED=0
TOTAL=6
CURRENT=0

run() {
    CURRENT=$((CURRENT+1))
    echo -ne "${P}[$CURRENT/$TOTAL] $1... ${N}"
    shift
    if "$@" >/dev/null 2>&1; then
        echo -e "${G}DONE${N}"
    else
        echo -e "${R}FAILED${N}"
        FAILED=$((FAILED+1))
    fi
}

export DEBIAN_FRONTEND=noninteractive

run "Update package lists" apt-get update -qq
run "Install Docker" apt-get install -y docker.io
run "Install cURL" apt-get install -y curl
run "Install sudo" apt-get install -y sudo
run "Install Nano" apt-get install -y nano
run "Install Fastfetch" apt-get install -y fastfetch

mkdir -p /etc/docker
printf '{\n  "storage-driver": "vfs"\n}\n' > /etc/docker/daemon.json

echo "-------------------------------------------"

if [ "$FAILED" -eq 0 ]; then
    echo -e "${G}ASTRO CLOUD SETUP COMPLETED!${N}"
else
    echo -e "${R}$FAILED TASK(S) FAILED${N}"
fi

echo "Thank you for using Astro Cloud!"
