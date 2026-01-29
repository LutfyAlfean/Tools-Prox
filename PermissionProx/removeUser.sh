#!/bin/bash
clear

echo "Masukkan username (tanpa @pve):"
read USER
USER_FULL="${USER}@pve"

echo
echo "Pilih metode input VM:"
echo "1) Input manual (contoh: 110 115 123)"
echo "2) Input range (contoh: 110-130)"
read -p "Pilih (1/2): " mode

VM_IDS=()

if [[ "$mode" == "1" ]]; then
    echo "Masukkan daftar VM ID (pisahkan dengan spasi):"
    read -a VM_IDS

elif [[ "$mode" == "2" ]]; then
    echo "Masukkan range VM (format: 110-130):"
    read RANGE

    START=$(echo $RANGE | cut -d'-' -f1)
    END=$(echo $RANGE | cut -d'-' -f2)

    if [[ -z "$START" || -z "$END" ]]; then
        echo "❌ Format range salah!"
        exit 1
    fi

    for ((i=START; i<=END; i++)); do
        VM_IDS+=($i)
    done
else
    echo "❌ Pilihan tidak valid"
    exit 1
fi

echo
echo "--------------------------------------"
echo "📋 Data yang akan diproses:"
echo "User   : $USER_FULL"
echo "VM IDs : ${VM_IDS[*]}"
echo "--------------------------------------"
read -p "Yakin ingin menghapus ACL user dari VM tersebut? (y/N): " confirm
[[ ! "$confirm" =~ ^[Yy]$ ]] && echo "❌ Dibatalkan." && exit 0

echo
for VMID in "${VM_IDS[@]}"; do
    PATH_VM="/vms/${VMID}"
    echo "🗑️  Menghapus ACL $USER_FULL dari $PATH_VM"

    /usr/sbin/pveum acldel "$PATH_VM" -user "$USER_FULL"

    if [ $? -eq 0 ]; then
        echo "✅ Berhasil hapus ACL dari VM $VMID"
    else
        echo "⚠️  Gagal hapus ACL dari VM $VMID"
    fi
done

echo "--------------------------------------"
echo "🎉 Selesai menghapus ACL user!"

