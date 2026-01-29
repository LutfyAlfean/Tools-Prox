#!/bin/bash
# Script otomatis hapus rentang VM di Proxmox VE
# Jalankan langsung di host Proxmox
# ⚠️ Gunakan dengan sangat hati-hati!

echo "=============================="
echo "  🧹 HAPUS RENTANG VM PROXMOX  "
echo "=============================="
echo

read -p "Masukkan VM ID awal  : " START_ID
read -p "Masukkan VM ID akhir : " END_ID
echo
echo "Akan menghapus semua VM dari ID $START_ID sampai $END_ID"
read -p "Yakin ingin melanjutkan? (y/N): " confirm
if [[ ! "$confirm" =~ ^[Yy]$ ]]; then
  echo "❌ Dibatalkan."
  exit 0
fi

for ((VMID=$START_ID; VMID<=$END_ID; VMID++)); do
  echo "--------------------------------------"
  echo "🧾 Memproses VM ID: $VMID"

  # Cek apakah VM ada
  if qm status $VMID &>/dev/null; then
    echo "🛑 Mematikan VM $VMID (jika masih hidup)..."
    qm stop $VMID &>/dev/null
    sleep 2

    echo "🧹 Menghapus VM $VMID..."
    qm destroy $VMID --purge --skiplock &>/dev/null

    if [ $? -eq 0 ]; then
      echo "✅ VM $VMID berhasil dihapus."
    else
      echo "⚠️  Gagal menghapus VM $VMID."
    fi
  else
    echo "❌ VM ID $VMID tidak ditemukan, dilewati."
  fi
done

echo "--------------------------------------"
echo "🎯 Selesai menghapus VM dari $START_ID sampai $END_ID."

