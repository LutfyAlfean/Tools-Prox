#!/bin/bash

echo "==============================================="
echo " 🔰 UJIAN PRAKTIK ASJ - AUTO CHECKER 🔰"
echo "==============================================="

echo "Pilih mode pengecekan:"
echo "1) Cek berdasarkan VM ID (ambil IP dari QEMU Guest Agent)"
echo "2) Cek 1 VM berdasarkan IP langsung"
read -p "Masukkan pilihan (1/2): " MODE

read -p "Nama file output (contoh: hasil): " OUT
OUTFILE="${OUT}.txt"

echo "📁 Output akan disimpan di: $OUTFILE"
echo "==============================================="

# --- GANTI USER VM DI BAWAH INI (root / user lain) ---
USER_VM="root"

SSH_OPTS="-o StrictHostKeyChecking=no -o ConnectTimeout=3"

# Fungsi ambil IP dari QEMU Guest Agent (mode ID VM)
get_ip_from_qga() {
    local VMID="$1"
    local JSON=""
    local IP=""

    JSON=$(qm agent "$VMID" network-get-interfaces 2>/dev/null)
    if [[ -z "$JSON" ]]; then
        # fallback kalau di versi lain pakai perintah lain
        JSON=$(qm guest cmd "$VMID" network-get-interfaces 2>/dev/null)
    fi

    if [[ -z "$JSON" ]]; then
        echo ""
        return 1
    fi

    if ! command -v jq >/dev/null 2>&1; then
        echo ""
        return 2
    fi

    # Ambil IPv4 pertama yang bukan 127.x.x.x
    IP=$(echo "$JSON" | jq -r '.[]?.["ip-addresses"][]?
        | select(."ip-address-type"=="ipv4")
        | ."ip-address"' \
        | grep -v '^127\.' \
        | head -n1)

    echo "$IP"
    return 0
}

# Fungsi utama cek 1 VM via IP
check_vm_by_ip() {
    local IP="$1"
    local LABEL="$2"

    local SCORE=0

    # Cek konektivitas dasar
    ping -c 1 -W 1 "$IP" &>/dev/null
    if [[ $? -ne 0 ]]; then
        echo "   ❌ $LABEL: Tidak bisa diakses (ping ke $IP gagal)" | tee -a "$OUTFILE"
        echo "--------------------------------------------------" >> "$OUTFILE"
        return
    fi

    # =================== 1. CEK HOSTNAME ===================
    echo "🔎 Mengecek hostname..." | tee -a "$OUTFILE"
    HOST=$(ssh $SSH_OPTS ${USER_VM}@"$IP" "hostname" 2>/dev/null)

    if [[ -z "$HOST" ]]; then
        echo "   ❌ Gagal mengambil hostname (SSH gagal?)" | tee -a "$OUTFILE"
    elif [[ "$HOST" != "localhost.localdomain" && "$HOST" != "localhost" ]]; then
        echo "   ✔️ Hostname OK: $HOST" | tee -a "$OUTFILE"
        SCORE=$((SCORE+25))
    else
        echo "   ❌ Hostname masih default ($HOST)" | tee -a "$OUTFILE"
    fi

    # =================== 2. CEK REPO (yum install nmap) ===================
    echo "🔎 Mengecek repo + install nmap..." | tee -a "$OUTFILE"
    ssh $SSH_OPTS ${USER_VM}@"$IP" "yum install -y nmap >/dev/null 2>&1"
    if [[ $? -eq 0 ]]; then
        echo "   ✔️ Repo OK (nmap berhasil diinstall)" | tee -a "$OUTFILE"
        SCORE=$((SCORE+25))
    else
        echo "   ❌ Repo bermasalah (nmap gagal install)" | tee -a "$OUTFILE"
    fi

    # =================== 3. CEK PODMAN ===================
    echo "🔎 Mengecek Podman..." | tee -a "$OUTFILE"
    ssh $SSH_OPTS ${USER_VM}@"$IP" "podman -v >/dev/null 2>&1"
    if [[ $? -eq 0 ]]; then
        echo "   ✔️ Podman terinstall" | tee -a "$OUTFILE"
        SCORE=$((SCORE+25))
    else
        echo "   ❌ Podman belum terinstall" | tee -a "$OUTFILE"
    fi

    # =================== 4. CEK CONTAINER NGINX ===================
    # Container apapun
     echo "   👉 Mengecek container berjalan..."
     CONTAINER_COUNT=$(ssh root@$IP "podman ps -q | wc -l")

     if [[ $CONTAINER_COUNT -gt 0 ]]; then
          echo "      ✔️ Terdapat container berjalan ($CONTAINER_COUNT container)"
          SCORE=$((SCORE+25))
     else
          echo "      ❌ Tidak ada container yang berjalan"
     fi

    # =================== NILAI AKHIR ===================
    echo "📊 NILAI AKHIR $LABEL : $SCORE / 100" | tee -a "$OUTFILE"
    echo "--------------------------------------------------" >> "$OUTFILE"
}

# Kosongkan file output
: > "$OUTFILE"

# ===================== MODE 1: RANGE VM ID =====================
if [[ "$MODE" == "1" ]]; then
    read -p "Masukkan VM awal  : " VM_START
    read -p "Masukkan VM akhir : " VM_END

    for (( VM=$VM_START; VM<=$VM_END; VM++ )); do
        echo "➡️  Mengecek VM $VM ..." | tee -a "$OUTFILE"

        IP=$(get_ip_from_qga "$VM")
        RET=$?

        if [[ $RET -eq 2 ]]; then
            echo "   ⚠️  jq tidak ditemukan di host Proxmox. Install dulu: apt install jq" | tee -a "$OUTFILE"
            echo "   ❌ VM $VM: Tidak bisa ambil IP dari QEMU Guest Agent" | tee -a "$OUTFILE"
            echo "--------------------------------------------------" >> "$OUTFILE"
            continue
        fi

        if [[ -z "$IP" ]]; then
            echo "   ❌ VM $VM: QEMU Guest Agent tidak aktif / tidak ada IP" | tee -a "$OUTFILE"
            echo "--------------------------------------------------" >> "$OUTFILE"
            continue
        fi

        echo "   🌐 IP dari QEMU Agent: $IP" | tee -a "$OUTFILE"
        check_vm_by_ip "$IP" "VM $VM"

    done

# ===================== MODE 2: SATU VM VIA IP =====================
elif [[ "$MODE" == "2" ]]; then
    read -p "Masukkan IP VM yang akan dicek : " SINGLE_IP
    echo "➡️  Mengecek VM dengan IP $SINGLE_IP ..." | tee -a "$OUTFILE"
    check_vm_by_ip "$SINGLE_IP" "VM ($SINGLE_IP)"

# ===================== PILIHAN LAIN (DEFAULT KE MODE 1) =====================
else
    echo "Pilihan tidak dikenal, default ke mode 1 (VM ID)"
    read -p "Masukkan VM awal  : " VM_START
    read -p "Masukkan VM akhir : " VM_END

    for (( VM=$VM_START; VM<=$VM_END; VM++ )); do
        echo "➡️  Mengecek VM $VM ..." | tee -a "$OUTFILE"

        IP=$(get_ip_from_qga "$VM")
        RET=$?

        if [[ $RET -eq 2 ]]; then
            echo "   ⚠️  jq tidak ditemukan di host Proxmox. Install dulu: apt install jq" | tee -a "$OUTFILE"
            echo "   ❌ VM $VM: Tidak bisa ambil IP dari QEMU Guest Agent" | tee -a "$OUTFILE"
            echo "--------------------------------------------------" >> "$OUTFILE"
            continue
        fi

        if [[ -z "$IP" ]]; then
            echo "   ❌ VM $VM: QEMU Guest Agent tidak aktif / tidak ada IP" | tee -a "$OUTFILE"
            echo "--------------------------------------------------" >> "$OUTFILE"
            continue
        fi

        echo "   🌐 IP dari QEMU Agent: $IP" | tee -a "$OUTFILE"
        check_vm_by_ip "$IP" "VM $VM"

    done
fi

echo ""
echo "✅ Proses selesai! Hasil lengkap ada di: $OUTFILE"

