#!/bin/bash
clear

echo "===================================="
echo "     VM CONTROL AUTOMATION TOOL     "
echo "===================================="
echo "1) Start VM"
echo "2) Stop VM"
echo "===================================="
read -p "Pilih menu (1/2): " MENU

if [[ "$MENU" != "1" && "$MENU" != "2" ]]; then
    echo "❌ Pilihan tidak valid!"
    exit 1
fi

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
    read -p "Masukkan range VM (format: 110-130): " RANGE
    START=$(echo $RANGE | cut -d'-' -f1)
    END=$(echo $RANGE | cut -d'-' -f2)

    if [[ -z "$START" || -z "$END" ]]; then
        echo "❌ Format range salah!"
        exit 1
    fi

    for ((i=START; i<=END; i++)); do
        VM_IDS+=("$i")
    done
else
    echo "❌ Pilihan tidak valid!"
    exit 1
fi

echo
echo "--------------------------------------"
echo "📋 VM yang akan diproses:"
echo "${VM_IDS[*]}"
echo "--------------------------------------"
read -p "Yakin ingin melanjutkan? (y/N): " confirm
[[ ! "$confirm" =~ ^[Yy]$ ]] && echo "❌ Dibatalkan." && exit 0

echo
for VMID in "${VM_IDS[@]}"; do
    if [[ "$MENU" == "1" ]]; then
        echo "🚀 Menyalakan VM $VMID ..."
        qm start "$VMID"

        if [[ $? -eq 0 ]]; then
            echo "✅ VM $VMID berhasil dinyalakan"
        else
            echo "⚠️ VM $VMID gagal dinyalakan"
        fi

    elif [[ "$MENU" == "2" ]]; then
        echo "🛑 Mematikan VM $VMID ..."
        qm stop "$VMID"

        if [[ $? -eq 0 ]]; then
            echo "🟢 VM $VMID berhasil dimatikan"
        else
            echo "🔴 VM $VMID gagal dimatikan"
        fi

    fi
done

echo "--------------------------------------"
echo "🎉 Proses selesai!"

