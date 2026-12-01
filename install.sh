#!/usr/bin/env bash
set -o pipefail
set +e

[[ $EUID -eq 0 ]] || { echo "Run as root"; exit 1; }

export DEBIAN_FRONTEND=noninteractive

# ASTRO CLOUD COLORS
RESET='\033[0m'
DIM='\033[2;37m'
BOLD='\033[1m'
GREEN='\033[38;5;46m'
RED='\033[38;5;196m'
YELLOW='\033[38;5;220m'
CYAN='\033[38;5;51m'

TOTAL=8
STEP=0
FAILED=()
SKIPPED=()
LOG=$(mktemp)
trap 'rm -f "$LOG"' EXIT

# RGB gradient renderer
gradient() {
    local s="$1" n=${#1} i t r g b
    for ((i=0;i<n;i++)); do
        t=$((i*100/(n>1?n-1:1)))
        if ((t<50)); then
            r=0
            g=$((150+t*105/50))
            b=255
        else
            r=$(((t-50)*180/50))
            g=$((255-(t-50)*100/50))
            b=255
        fi
        printf '\033[38;2;%d;%d;%dm%s' "$r" "$g" "$b" "${s:i:1}"
    done
    printf '%s\n' "$RESET"
}

banner() {
    clear
    echo
    gradient '     █████╗ ███████╗████████╗██████╗  ██████╗'
    gradient '    ██╔══██╗██╔════╝╚══██╔══╝██╔══██╗██╔═══██╗'
    gradient '    ███████║███████╗   ██║   ██████╔╝██║   ██║'
    gradient '    ██╔══██║╚════██║   ██║   ██╔══██╗██║   ██║'
    gradient '    ██║  ██║███████║   ██║   ██║  ██║╚██████╔╝'
    gradient '    ╚═╝  ╚═╝╚══════╝   ╚═╝   ╚═╝  ╚═╝ ╚═════╝'
    echo
    gradient '          ASTRO CLOUD'
    echo -e "       ${CYAN}PREMIUM VPS BOOTSTRAP${RESET}"
    echo -e "${DIM}  ─────────────────────────────────────────${RESET}"
}

# Gradient progress bar
draw_bar() {
    local done=$1 pos=$2 width=32 filled=$((done*32/TOTAL))
    local i r g b

    printf '\r\033[2K  '

    for ((i=0;i<width;i++)); do
        if ((i<filled)); then
            t=100
        elif ((i>=filled+pos && i<filled+pos+4)); then
            t=$(((i-filled-pos)*25))
        else
            t=0
        fi

        r=$((t*120/100))
        g=$((100+t*155/100))
        b=255

        if ((i<filled || (i>=filled+pos && i<filled+pos+4))); then
            printf '\033[38;2;%d;%d;%dm█' "$r" "$g" "$b"
        else
            printf '\033[38;5;238m░'
        fi
    done

    printf "${RESET} %d/%d" "$done" "$TOTAL"
}

# Run one step silently
run_step() {
    local name="$1" fn="$2" mode="${3:-normal}"
    local rc=0 pos=0

    STEP=$((STEP+1))

    echo
    echo -e "${CYAN}▸ [$STEP/$TOTAL] ${BOLD}$name${RESET}"

    "$fn" >"$LOG" 2>&1 &
    local pid=$!

    while kill -0 "$pid" 2>/dev/null; do
        draw_bar "$((STEP-1))" "$pos"
        pos=$(( (pos+1)%26 ))
        sleep 0.09
    done

    wait "$pid" || rc=$?

    if ((rc==0)); then
        draw_bar "$STEP" 0
        echo -e "\n  ${GREEN}✔ DONE${RESET}"
    elif ((rc==2)); then
        draw_bar "$STEP" 0
        echo -e "\n  ${YELLOW}↷ SKIPPED${RESET}"
        SKIPPED+=("$name")
    elif [[ "$mode" == "tolerant" ]]; then
        draw_bar "$STEP" 0
        echo -e "\n  ${YELLOW}↷ SKIPPED (optional)${RESET}"
        SKIPPED+=("$name")
    else
        echo -e "\n  ${RED}✘ FAILED${RESET}"
        FAILED+=("$name")
    fi
}

# STEP 1: Configure system users
step_sysusers() {
    command -v systemd-sysusers >/dev/null || return 2
    [[ -f /usr/lib/sysusers.d/polkit.conf ]] || return 2
    systemd-sysusers /usr/lib/sysusers.d/polkit.conf
}

# STEP 2: Verify polkit
step_polkit() {
    getent group polkitd >/dev/null
}

# STEP 3: Repair packages + Neofetch
step_repair() {
    dpkg --configure -a || return 1
    apt-get -f install -y || return 1
    apt-get install -y neofetch || apt-get install -y fastfetch
}

# STEP 4: Docker + VFS
step_docker() {
    local virt mem

    virt=$(systemd-detect-virt --container 2>/dev/null || true)
    mem=$(awk '/MemTotal/ {print $2}' /proc/meminfo)

    [[ -n "$virt" || -e /.dockerenv || -e /run/.containerenv ]] && return 2
    ((mem < 2097152)) && return 2

    apt-get update -qq || return 1
    apt-get install -y --no-install-recommends docker.io || return 1

    mkdir -p /etc/docker
    printf '{"storage-driver":"vfs"}\n' > /etc/docker/daemon.json

    if [[ -d /run/systemd/system ]]; then
        systemctl enable docker || return 1
        systemctl start docker || return 1
    fi
}

# STEP 5-8: Basic tools
step_fastfetch() { apt-get install -y fastfetch; }
step_curl()      { apt-get install -y curl; }
step_sudo()      { apt-get install -y sudo; }
step_nano()      { apt-get install -y nano; }

# MAIN
banner

run_step "Configure system users" step_sysusers tolerant
run_step "Verify polkit group" step_polkit tolerant
run_step "Repair packages + Neofetch" step_repair
run_step "Install Docker + VFS" step_docker
run_step "Install Fastfetch" step_fastfetch
run_step "Install cURL" step_curl
run_step "Install sudo" step_sudo
run_step "Install Nano" step_nano

echo
draw_bar "$TOTAL" 0
echo
echo -e "${DIM}  ─────────────────────────────────────────${RESET}"

if ((${#FAILED[@]}==0)); then
    echo -e "${GREEN}${BOLD}  ✔ ASTRO CLOUD SETUP COMPLETED${RESET}"
else
    echo -e "${RED}${BOLD}  ✘ ${#FAILED[@]} STEP(S) FAILED${RESET}"
    for item in "${FAILED[@]}"; do
        echo -e "${RED}  • $item${RESET}"
    done
fi

if ((${#SKIPPED[@]}>0)); then
    echo -e "${YELLOW}  Skipped: ${#SKIPPED[@]} optional/restricted steps${RESET}"
fi

echo -e "${CYAN}  Thank you for choosing Astro Cloud!${RESET}"
echo
exit "$(( ${#FAILED[@]} > 0 ))"
