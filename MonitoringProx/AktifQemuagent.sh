#!/bin/bash

echo "==============================================="
echo "     🔧 AUTO ENABLE QEMU GUEST AGENT (QGA)     "
echo "==============================================="
echo

read -p "Masukkan VM awal : " VM_START
read -p "Masukkan VM akhir: " VM_END

echo
echo "==============================================="
echo "📋 Memproses VM dari $VM_START sampai $VM_END"
echo "==============================================="
echo

for ((VMID=VM_START; VMID<=VM_END; VMID++)); do
    echo "➡️  VM $VMID: Mengecek status..."

    # cek apakah VM ada
    qm status "$VMID" &>/dev/null
    if [[ $? -ne 0 ]]; then
        echo "❌ VM $VMID tidak ditemukan!"
        echo "------------------------------------"
        continue
    fi

    STATUS=$(qm status "$VMID" | awk '{print $2}')

    # Aktifkan QEMU Agent
    qm set "$VMID" --agent enabled=1 >/dev/null 2>&1

    if [[ $? -ne 0 ]]; then
        echo "⚠️  Gagal mengaktifkan QEMU Agent pada VM $VMID"
        echo "------------------------------------"
        continue
    fi

    echo "✅ Berhasil mengaktifkan QEMU Agent pada VM $VMID"

    if [[ "$STATUS" == "running" ]]; then
        echo "🔄 VM $VMID sedang RUNNING → restart agar QGA aktif..."
        qm reboot "$VMID" >/dev/null 2>&1
        echo "♻️  VM $VMID berhasil direstart."
    else
        echo "💤 VM $VMID OFF → tidak direstart (tidak perlu)."
    fi

    echo "------------------------------------"
done

echo
echo "==============================================="
echo "🎉 Selesai mengaktifkan QEMU Guest Agent!"
echo "==============================================="

