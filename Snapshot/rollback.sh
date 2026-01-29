#!/bin/bash

# ============================================================
# 🔄 Proxmox VM Rollback Automation
# Author: Mr.amablex
# ============================================================

clear
echo -e "\e[1;32m=============================================\e[0m"
echo -e "\e[1;36m        🔰 AUTO ROLLBACK VM PROXMOX 🔰\e[0m"
echo -e "\e[1;33m             Author: Mr.amablex\e[0m"
echo -e "\e[1;32m=============================================\e[0m"
echo

read -p "Masukkan VM awal : " VM_START
read -p "Masukkan VM akhir: " VM_END
echo
read -p "Masukkan nama snapshot yang ingin di-rollback: " SNAP

echo
echo -e "\e[1;35m📌 Mulai rollback VM dari $VM_START sampai $VM_END...\e[0m"
echo

for VMID in $(seq $VM_START $VM_END); do
    echo -e "\e[1;34m➡️ Mengecek VM $VMID...\e[0m"

    # Cek apakah VM ada
    if ! qm status $VMID &>/dev/null; then
        echo -e "   ❌ VM $VMID tidak ditemukan!"
        echo
        continue
    fi

    # Cek apakah snapshot ada
    SNAP_EXIST=$(qm listsnapshot $VMID 2>/dev/null | grep -w "$SNAP")

    if [[ -z "$SNAP_EXIST" ]]; then
        echo -e "   ❌ Snapshot '\e[1;31m$SNAP\e[0m' tidak ada di VM $VMID"
        echo
        continue
    fi

    # Lakukan rollback
    echo -e "   🔄 Rollback VM $VMID ke snapshot '\e[1;32m$SNAP\e[0m'..."
    qm rollback $VMID $SNAP &>/dev/null

    if [[ $? -eq 0 ]]; then
        echo -e "   ✔️ Rollback VM $VMID berhasil!"
    else
        echo -e "   ❌ Rollback VM $VMID gagal!"
    fi

    echo
done

echo -e "\e[1;32m=============================================\e[0m"
echo -e "\e[1;32m✔️ Rollback selesai untuk semua VM\e[0m"
echo -e "\e[1;32m=============================================\e[0m"

