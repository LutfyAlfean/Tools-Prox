#!/bin/bash
# ===============================================================
# 🔰 Mass Snapshot Creator for Proxmox
# Author: Mr.amablex
# ===============================================================

clear
echo -e "\e[1;32m==============================================\e[0m"
echo -e "\e[1;36m        🔰 MASS SNAPSHOT CREATOR 🔰\e[0m"
echo -e "\e[1;33m           Author: Mr.amablex\e[0m"
echo -e "\e[1;32m==============================================\e[0m"
echo

read -p "Masukkan VM ID mulai : " VM_START
read -p "Masukkan VM ID akhir : " VM_END
read -p "Nama snapshot        : " SNAP_NAME
read -p "Deskripsi snapshot   : " SNAP_DESC

echo
echo -e "\e[1;35m⚙️  Membuat snapshot dari VM $VM_START sampai $VM_END...\e[0m"
echo -e "\e[1;34m---------------------------------------------------------\e[0m"

for VMID in $(seq $VM_START $VM_END); do
    
    # Cek apakah VM ada
    qm status $VMID &> /dev/null
    if [[ $? -ne 0 ]]; then
        echo -e "🆔 VM $VMID → \e[1;31mTidak ditemukan!\e[0m"
        continue
    fi

    echo -e "📸 Membuat snapshot untuk VM $VMID..."

    qm snapshot $VMID "$SNAP_NAME" --description "$SNAP_DESC" &> /dev/null

    if [[ $? -eq 0 ]]; then
        echo -e "   ✔️ \e[1;32mBerhasil snapshot VM $VMID\e[0m"
    else
        echo -e "   ❌ \e[1;31mGagal snapshot VM $VMID\e[0m"
    fi

    echo -e "\e[1;34m---------------------------------------------------------\e[0m"
done

echo
echo -e "\e[1;32m✅ Snapshot massal selesai!\e[0m"
echo -e "\e[1;35m— Script by Mr.amablex\e[0m"
echo

