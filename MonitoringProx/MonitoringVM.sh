#!/bin/bash
# ==========================================================
# 💻 Proxmox VM Range Access Monitoring
# Author: Mr.amablex
# ==========================================================

clear
echo -e "\e[1;32m============================================\e[0m"
echo -e "\e[1;36m      🖥️  Proxmox VM Access Monitoring 🖥️\e[0m"
echo -e "\e[1;33m             Author: Mr.amablex\e[0m"
echo -e "\e[1;32m============================================\e[0m"
echo

read -p "Masukkan VM ID awal  : " START
read -p "Masukkan VM ID akhir : " END
echo
echo -e "\e[1;35m🔍 Sedang memeriksa aktivitas VM dari $START sampai $END...\e[0m"
echo -e "\e[1;34m--------------------------------------------------\e[0m"

LOG_FILE="/var/log/pveproxy/access.log"

if [ ! -f "$LOG_FILE" ]; then
  echo -e "\e[1;31m❌ File log tidak ditemukan: $LOG_FILE\e[0m"
  exit 1
fi

for (( VMID=$START; VMID<=$END; VMID++ )); do
    VM_NAME=$(qm config $VMID 2>/dev/null | grep -m1 "^name:" | awk '{print $2}')
    STATUS=$(qm status $VMID 2>/dev/null | awk '{print $2}')

    if [ -z "$VM_NAME" ]; then
        echo -e "\e[1;31m🆔 VM ID $VMID tidak ditemukan.\e[0m"
        echo -e "\e[1;34m--------------------------------------------------\e[0m"
        continue
    fi

    echo -e "\e[1;36m🆔 VM ID: $VMID | 💻 Nama: $VM_NAME\e[0m"
    echo -e "   ⚙️  Status: \e[1;33m${STATUS:-unknown}\e[0m"

    # Ambil log akses user ke VM ini
    ACCESS_LOG=$(grep -E "vncwebsocket|termproxy|novnc" "$LOG_FILE" | grep "vmid=$VMID" | tail -n 1)

    if [ -n "$ACCESS_LOG" ]; then
        IP=$(echo "$ACCESS_LOG" | grep -oP '(\d{1,3}\.){3}\d{1,3}' | head -n 1)
        DATE_TIME=$(echo "$ACCESS_LOG" | grep -oP '\[\K[^\]]+' | head -n 1)
        USER=$(echo "$ACCESS_LOG" | grep -oP 'user=\K[^\s]+' | head -n 1)

        echo -e "   📅 Waktu Akses : \e[1;32m${DATE_TIME:-Tidak diketahui}\e[0m"
        echo -e "   👤 User Akses  : \e[1;36m${USER:-Tidak diketahui}\e[0m"
        echo -e "   🌐 IP Address  : \e[1;33m${IP:-Tidak diketahui}\e[0m"
    else
        echo -e "   ⚠️  Belum ada aktivitas akses console pada VM ini."
    fi
    echo -e "\e[1;34m--------------------------------------------------\e[0m"
done

echo
echo -e "\e[1;32m✅ Monitoring VM selesai. Terima kasih!\e[0m"
echo -e "\e[1;35m     — Mr.amablex Security Tools —\e[0m"
echo

