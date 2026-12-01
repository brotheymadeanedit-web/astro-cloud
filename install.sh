#!/bin/bash

set -u
[ "$EUID" -eq 0 ] || { echo "Run as root"; exit 1; }

clear
B='\033[38;5;33m'
C='\033[38;5;51m'
G='\033[38;5;46m'
R='\033[38;5;196m'
Y='\033[38;5;220m'
N='\033[0m'

LOG=$(mktemp)
trap 'rm -f "$LOG"' EXIT

echo -e "${B}"
cat <<'EOF'
       █████╗ ███████╗████████╗██████╗  ██████╗
      ██╔══██╗██╔════╝╚══██╔══╝██╔══██╗██╔═══██╗
      ███████║███████╗   ██║   ██████╔╝██║   ██║
      ██╔══██║╚════██║   ██║   ██╔══██╗██║   ██║
      ██║  ██║███████║   ██║   ██║  ██║╚██████╔╝
      ╚═╝  ╚═╝╚══════╝   ╚═╝   ╚═╝  ╚═╝ ╚═════╝
EOF
echo -e "${N}"
echo -e "       ${C}PREMIUM VPS BOOTSTRAP${N}"
echo -e "       ${B}SYSTEM PROVISIONING${N}"
echo "------------------------------------------------"

TOTAL=5
CURRENT=0
FAILED=0
SKIPPED=0

bar() {
    local n=$((CURRENT*30/TOTAL))
    printf "  "
    for ((i=0;i<30;i++)); do
        if ((i<n)); then
            if ((i%2)); then printf "${C}▰"; else printf "${B}▰"; fi
        else
            printf "\033[38;5;238m▱"
        fi
    done
    printf "${N} %s/%s\n" "$CURRENT" "$TOTAL"
}

step() {
    CURRENT=$((CURRENT+1))
    echo
    bar
    echo -ne "${C}▸ [$CURRENT/$TOTAL] $1${N} "

    shift
    "$@" >"$LOG" 2>&1 &
    pid=$!

    frames=('⠋' '⠙' '⠹' '⠸' '⠼' '⠴' '⠦' '⠧')
    i=0

    while kill -0 "$pid" 2>/dev/null; do
        printf "\r${C}▸ [$CURRENT/$TOTAL] ${frames[i]} Working...${N}"
        i=$(((i+1)%8))
        sleep 0.12
    done

    if wait "$pid"; then
        printf "\r${G}✔ [$CURRENT/$TOTAL] DONE                    ${N}\n"
    else
        printf "\r${R}✘ [$CURRENT/$TOTAL] FAILED                  ${N}\n"
        tail -n 4 "$LOG"
        FAILED=$((FAILED+1))
    fi
}

skip() {
    CURRENT=$((CURRENT+1))
    SKIPPED=$((SKIPPED+1))
    echo
    bar
    echo -e "${Y}↷ [$CURRENT/$TOTAL] $1 - SKIPPED${N}"
}

export DEBIAN_FRONTEND=noninteractive

step "Update package lists" apt-get update -qq
step "Repair package manager" bash -c 'dpkg --configure -a && apt-get -f install -y'

step "Install system tools" apt-get install -y --no-install-recommends fastfetch curl sudo nano

# Detect restricted containers
CONTAINER=$(systemd-detect-virt --container 2>/dev/null || true)

if [[ -n "$CONTAINER" ]] || [[ -e /.dockerenv ]] || [[ -e /run/.containerenv ]]; then
    skip "Docker (restricted container detected)"
else
    MEM=$(awk '/MemTotal/ {print $2}' /proc/meminfo)
    if (( MEM < 2097152 )); then
        skip "Docker (less than 2 GB RAM)"
    else
        docker_setup() {
            apt-get install -y --no-install-recommends docker.io || return 1
            mkdir -p /etc/docker
            echo '{"storage-driver":"vfs"}' > /etc/docker/daemon.json
            if [[ -d /run/systemd/system ]]; then
                systemctl enable --now docker || return 1
            fi
        }
        step "Install Docker + VFS" docker_setup
    fi
fi

step "Verify installed tools" bash -c 'command -v curl && command -v nano && command -v sudo && command -v fastfetch'

echo
bar
echo "------------------------------------------------"

if ((FAILED==0)); then
    echo -e "${G}✔ ASTRO CLOUD SETUP COMPLETE${N}"
else
    echo -e "${R}✘ $FAILED TASK(S) FAILED${N}"
fi

echo -e "${Y}Skipped: $SKIPPED${N}"
echo -e "${C}Thank you for choosing Astro Cloud.${N}"
echo "------------------------------------------------"
