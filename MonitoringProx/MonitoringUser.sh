#!/bin/bash
# ==========================================================
# 🌐 Monitoring Proxmox System by Mr.amablex
# ==========================================================

clear
echo -e "\e[1;32m============================================\e[0m"
echo -e "\e[1;36m       🔰 Monitoring Proxmox System 🔰\e[0m"
echo -e "\e[1;33m             Author: Mr.amablex\e[0m"
echo -e "\e[1;32m============================================\e[0m"
echo

read -p "Masukkan user awal (contoh: 1): " start
read -p "Masukkan user akhir (contoh: 30): " end
echo
echo -e "\e[1;35m🔍 Sedang memeriksa aktivitas login user...\e[0m"
echo -e "\e[1;34m--------------------------------------------------\e[0m"

LOG_FILE="/var/log/pveproxy/access.log"

if [ ! -f "$LOG_FILE" ]; then
  echo -e "\e[1;31m❌ File log tidak ditemukan: $LOG_FILE\e[0m"
  exit 1
fi

for (( i=$start; i<=$end; i++ ))
do
    username="user$i@pve"
    echo -e "\e[1;36m👤 User: $username\e[0m"

    # Cari login terakhir user dari log proxy
    result=$(grep -i "$username" "$LOG_FILE" | grep "POST /api2/json/access/ticket" | tail -n 1)

    if [ -n "$result" ]; then
        # Ambil IP dan waktu login
        ip=$(echo "$result" | grep -oP '(\d{1,3}\.){3}\d{1,3}' | head -n 1)
        date_time=$(echo "$result" | grep -oP '\[\K[^\]]+' | head -n 1)
        host=$(echo "$ip" | awk '{print $1}')

        echo -e "   📅 Waktu Login : \e[1;32m$date_time\e[0m"
        echo -e "   🌐 IP Address  : \e[1;33m${ip:-Tidak diketahui}\e[0m"
        echo -e "   🖥️  Hostname    : \e[1;36m${host:-Tidak diketahui}\e[0m"
    else
        echo -e "   ⚠️  Tidak ada aktivitas login dalam 24 jam terakhir."
    fi

    echo -e "\e[1;34m--------------------------------------------------\e[0m"
done

echo
echo -e "\e[1;32m✅ Monitoring selesai. Terima kasih!\e[0m"
echo -e "\e[1;35m     — Mr.amablex Security Tools —\e[0m"
echo

