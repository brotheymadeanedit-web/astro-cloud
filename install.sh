
#!/bin/bash
clear

PURPLE='\033[38;5;135m'
GREEN='\033[0;32m'
RED='\033[0;31m'
NC='\033[0m'

[ "$EUID" -eq 0 ] || { echo "Run as root"; exit 1; }

echo -e "${PURPLE}"
echo "   █████╗ ███████╗████████╗██████╗  ██████╗"
echo "  ██╔══██╗██╔════╝╚══██╔══╝██╔══██╗██╔═══██╗"
echo "  ███████║███████╗   ██║   ██████╔╝██║   ██║"
echo "  ██╔══██║╚════██║   ██║   ██╔══██╗██║   ██║"
echo "  ██║  ██║███████║   ██║   ██║  ██║╚██████╔╝"
echo "  ╚═╝  ╚═╝╚══════╝   ╚═╝   ╚═╝  ╚═╝ ╚═════╝"
echo -e "${NC}"
echo "          ASTRO CLOUD INSTALLER"
echo "------------------------------------"

tasks=(
"systemd-sysusers /usr/lib/sysusers.d/polkit.conf"
"getent group polkitd"
"apt --fix-broken install -y"
"apt install docker.io -y"
"apt install fastfetch -y"
"apt install curl -y"
"apt install sudo -y"
"apt install nano -y"
)

names=(
"Configure system users"
"Verify polkit group"
"Repair Ubuntu packages"
"Install Docker"
"Install Fastfetch"
"Install cURL"
"Install sudo"
"Install Nano"
)

for i in "${!tasks[@]}"; do
    echo -ne "${PURPLE}[$((i+1))/8] ${names[i]}... ${NC}"

    if bash -c "${tasks[i]}" >/dev/null 2>&1; then
        echo -e "${GREEN}DONE${NC}"
    else
        echo -e "${RED}FAILED${NC}"
    fi
done

echo "------------------------------------"
echo -e "${GREEN}ASTRO CLOUD SETUP COMPLETE${NC}"
