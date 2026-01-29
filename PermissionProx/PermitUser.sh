#!/bin/bash

echo "======================================"
echo "  🛡️  Script Tambah Permission VM PVE"
echo "======================================"
echo
echo "Pilih mode input VM:"
echo "1) Input manual (contoh: 110 115 120)"
echo "2) Input rentang (contoh: 100 sampai 130)"
read -p "Pilih (1/2): " mode

VM_IDS=()

if [ "$mode" == "1" ]; then
    echo "Masukkan daftar VM ID (pisahkan dengan spasi):"
    read -a VM_IDS

elif [ "$mode" == "2" ]; then
    read -p "Masukkan VM awal: " VM_START
    read -p "Masukkan VM akhir: " VM_END

    if ! [[ "$VM_START" =~ ^[0-9]+$ && "$VM_END" =~ ^[0-9]+$ ]]; then
        echo "❌ Input harus angka semua!"
        exit 1
    fi

    if [ "$VM_START" -gt "$VM_END" ]; then
        echo "❌ VM awal tidak boleh lebih besar dari VM akhir!"
        exit 1
    fi

    for ((i=VM_START; i<=VM_END; i++)); do
        VM_IDS+=("$i")
    done
else
    echo "❌ Pilihan tidak valid!"
    exit 1
fi

echo
echo "Masukkan username (tanpa @pve):"
read USER
USER_FULL="${USER}@pve"

echo "Masukkan role (contoh: Administrator atau PVEVMUser):"
read ROLE

echo
echo "--------------------------------------"
echo "📋 Data yang akan diproses:"
echo "User   : $USER_FULL"
echo "Role   : $ROLE"
echo "VM IDs : ${VM_IDS[*]}"
echo "--------------------------------------"
read -p "Yakin ingin lanjut? (y/N): " confirm
[[ ! "$confirm" =~ ^[Yy]$ ]] && echo "❌ Dibatalkan." && exit 0

echo
echo "🚀 Memproses permission..."
echo

for VMID in "${VM_IDS[@]}"; do
  PATH_VM="/vms/${VMID}"
  echo "🔐 Menambahkan permission $ROLE untuk $USER_FULL di $PATH_VM"

  /usr/sbin/pveum aclmod "$PATH_VM" -user "$USER_FULL" -role "$ROLE"
  
  if [ $? -eq 0 ]; then
    echo "   ✅ Berhasil menambahkan akses ke VM $VMID"
  else
    echo "   ⚠️  Gagal menambahkan akses ke VM $VMID"
  fi
done

echo
echo "--------------------------------------"
echo "🎉 Selesai menambahkan permission!"
echo "--------------------------------------"

