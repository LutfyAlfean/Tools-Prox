#!/bin/bash

echo "==============================================="
echo "      🔰 UJIAN PRAKTIK ASJ - AUTO CHECKER 🔰"
echo "==============================================="
echo

read -p "Masukkan VM awal : " VM_START
read -p "Masukkan VM akhir: " VM_END
read -p "Nama file output (contoh: hasil-ujian): " OUTPUT_NAME
OUTPUT_FILE="${OUTPUT_NAME}.txt"

echo
echo "📁 Output akan disimpan di: $OUTPUT_FILE"
echo "==============================================="
echo

# Reset output file
echo "HASIL UJIAN PRAKTIK ASJ" > "$OUTPUT_FILE"
echo "=========================" >> "$OUTPUT_FILE"
echo "" >> "$OUTPUT_FILE"

for ((VMID=VM_START; VMID<=VM_END; VMID++)); do
    echo -e "\n➡️  Mengecek VM $VMID ..."
    echo "---------------------------------------" >> "$OUTPUT_FILE"
    echo "VM ID: $VMID" >> "$OUTPUT_FILE"

    # Ambil IP pakai QEMU Guest Agent
    RAW_IP=$(qm guest cmd "$VMID" network-get-interfaces 2>/dev/null)

    if [[ $? -ne 0 ]]; then
        echo "❌ VM $VMID: QEMU Agent tidak aktif / VM mati"
        echo "IP Address : TIDAK TERDETEKSI (Agent off)" >> "$OUTPUT_FILE"
        echo "" >> "$OUTPUT_FILE"
        continue
    fi

    # Ambil IP tanpa jq
    IP=$(echo "$RAW_IP" | grep -oP '"ip-address":\s*"\K[0-9.]+')

    if [[ -z "$IP" ]]; then
        echo "❌ VM $VMID: Tidak ditemukan IP"
        echo "IP Address : TIDAK ADA" >> "$OUTPUT_FILE"
        echo "" >> "$OUTPUT_FILE"
        continue
    fi

    echo "✅ IP ditemukan: $IP"
    echo "IP Address : $IP" >> "$OUTPUT_FILE"

    # Tambah pemisah
    echo "" >> "$OUTPUT_FILE"
done

echo
echo "==============================================="
echo "🎉 Selesai! Hasil disimpan ke: $OUTPUT_FILE"
echo "==============================================="

