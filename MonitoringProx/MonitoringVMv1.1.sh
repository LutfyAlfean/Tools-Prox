#!/bin/bash
# ============================================================
# 🔰 Proxmox VM Access & Status Monitor 🔰
# Author : Mr.amablex
# Tujuan : Audit & Monitoring aktivitas login & status VM
# Etika  : Hanya untuk pemantauan internal sistem Proxmox
# ============================================================

# Warna
GREEN="\e[32m"
YELLOW="\e[33m"
RED="\e[31m"
BLUE="\e[34m"
CYAN="\e[36m"
BOLD="\e[1m"
RESET="\e[0m"

clear
echo -e "${CYAN}${BOLD}"
echo "==============================================="
echo "         🔰 Monitoring VM Proxmox 🔰           "
echo "         Author : Mr.amablex                   "
echo "==============================================="
echo -e "${RESET}"

read -p "Masukkan VM ID awal : " start_id
read -p "Masukkan VM ID akhir : " end_id
echo
echo -e "${YELLOW}📡 Mengumpulkan data aktivitas dan status VM...${RESET}"
echo "--------------------------------------------------"

LOG_FILE="/var/log/pveproxy/access.log"

if [[ ! -f "$LOG_FILE" ]]; then
  echo -e "${RED}❌ Log file tidak ditemukan: $LOG_FILE${RESET}"
  exit 1
fi

for ((id=$start_id; id<=$end_id; id++)); do
    # Ambil nama VM
    VM_NAME=$(qm config $id 2>/dev/null | grep "^name:" | awk '{print $2}')
    [[ -z "$VM_NAME" ]] && continue

    echo -e "${BLUE}${BOLD}🆔 VM ID: $id | 💻 Nama: ${VM_NAME}${RESET}"

    # Cek status real-time VM
    STATUS=$(qm status $id 2>/dev/null | awk '{print $2}')
    if [[ "$STATUS" == "running" ]]; then
        echo -e "   ⚙️  Status        : ${GREEN}running${RESET}"
    else
        echo -e "   ⚙️  Status        : ${RED}stopped${RESET}"
    fi

    # Ambil log akses terbaru
    last_log=$(grep -E "vncwebsocket.*vmid=$id" $LOG_FILE | tail -n 1)

    if [[ -n "$last_log" ]]; then
        IP=$(echo "$last_log" | awk '{print $1}' | sed 's/::ffff://')
        TIME=$(echo "$last_log" | cut -d'[' -f2 | cut -d']' -f1)
        USER=$(echo "$last_log" | grep -oP '(?<=PVEAuthCookie=)[^; ]+' | head -n1)
        [[ -z "$USER" ]] && USER="Tidak diketahui"

        echo -e "   📅 Waktu Akses   : ${CYAN}$TIME${RESET}"
        echo -e "   👤 User Akses    : ${YELLOW}$USER${RESET}"
        echo -e "   🌐 IP Address    : ${YELLOW}$IP${RESET}"

        # Lookup IP (opsional & aman)
        if command -v curl >/dev/null 2>&1; then
            org=$(curl -s https://ipinfo.io/$IP/org)
            city=$(curl -s https://ipinfo.io/$IP/city)
            country=$(curl -s https://ipinfo.io/$IP/country)
            echo -e "   🏢 ISP/Org       : ${org:-Tidak diketahui}"
            echo -e "   📍 Lokasi        : ${city:-Unknown}, ${country:-Unknown}"
        fi
    else
        echo -e "   ⚠️  Tidak ada log akses terbaru."
    fi

    echo "--------------------------------------------------"
done

echo -e "${GREEN}✅ Monitoring selesai. Semua data telah ditampilkan.${RESET}"
echo -e "${CYAN}     — Security Tools by Mr.amablex —${RESET}"

