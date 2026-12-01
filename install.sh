#!/bin/bash

set -u

[ "$EUID" -eq 0 ] || { echo "Run as root"; exit 1; }

export DEBIAN_FRONTEND=noninteractive

B='\033[1m'
N='\033[0m'
G='\033[38;5;46m'
R='\033[38;5;196m'
C='\033[38;5;51m'
Y='\033[38;5;220m'

clear

# RGB gradient
gradient() {
    local s="$1" n=${#1} t r g b ch
    for ((i=0;i<n;i++)); do
        t=$((i*100/(n>1?n-1:1)))
        if ((t<50)); then
            r=$((t*35/50))
            g=$((220-t*121/50))
            b=$((255-t*20/50))
        else
            t=$((t-50))
            r=$((35+t*133/50))
            g=$((99-t*14/50))
            b=$((235+t*12/50))
        fi
        ch="${s:i:1}"
        printf '\033[38;2;%d;%d;%dm%s' "$r" "$g" "$b" "$ch"
    done
    printf '\033[0m\n'
}

gradient "    █████╗ ███████╗████████╗██████╗  ██████╗"
gradient "   ██╔══██╗██╔════╝╚══██╔══╝██╔══██╗██╔═══██╗"
gradient "   ███████║███████╗   ██║   ██████╔╝██║   ██║"
gradient "   ██╔══██║╚════██║   ██║   ██╔══██╗██║   ██║"
gradient "   ██║  ██║███████║   ██║   ██║  ██║╚██████╔╝"
gradient "   ╚═╝  ╚═╝╚══════╝   ╚═╝   ╚═╝  ╚═╝ ╚═════╝"

echo
gradient "           ASTRO CLOUD INSTALLER"
echo -e "${C}       PREMIUM VPS SYSTEM PROVISIONING${N}"
echo "------------------------------------------------"

FAILED=0
TOTAL=3
CURRENT=0

step() {
    CURRENT=$((CURRENT+1))
    echo
    echo -e "${C}[$CURRENT/$TOTAL] $1${N}"
    echo -e "${Y}▸ Processing...${N}"
    shift

    if "$@"; then
        echo -e "${G}✔ COMPLETED${N}"
    else
        echo -e "${R}✘ FAILED${N}"
        FAILED=$((FAILED+1))
    fi
}

# Detect operating system
if [ -f /etc/os-release ]; then
    . /etc/os-release
else
    echo "Cannot detect operating system."
    exit 1
fi

echo -e "${C}Detected: $PRETTY_NAME${N}"

step "Updating package lists" \
    apt-get -o Acquire::Progress=true update

step "Downloading and installing tools" \
    apt-get -o APT::Color=1 \
    -o Dpkg::Progress-Fancy=1 \
    install -y --no-install-recommends \
    fastfetch curl sudo nano

step "Verifying installation" bash -c '
    for app in curl sudo nano fastfetch; do
        command -v "$app" >/dev/null || exit 1
    done
'

echo
echo "------------------------------------------------"

if ((FAILED==0)); then
    echo -e "${G}✔ ASTRO CLOUD INSTALLATION SUCCESSFUL${N}"
else
    echo -e "${R}✘ $FAILED STEP(S) FAILED${N}"
fi

echo -e "${C}Thank you for choosing Astro Cloud!${N}"
echo "------------------------------------------------"

exit "$((FAILED>0))"
