#!/usr/bin/env bash
# AUTO CHECK RHEL - FINAL VERSION (Full warna, SSH password, MODE 1/2/3)
# User login: root
# Password  : 123

set -o errexit
set -o pipefail
set -o nounset

### =============== CONFIG ===============
USER_VM="root"
SSH_PASS="123"
SSH_OPTS="-o StrictHostKeyChecking=no -o ConnectTimeout=3"
OUT_DEFAULT="hasil"
##########################################

# ===== ANSI COLORS =====
RED="\e[31m"
GREEN="\e[32m"
YELLOW="\e[33m"
BLUE="\e[34m"
CYAN="\e[36m"
BOLD="\e[1m"
RESET="\e[0m"
# =======================

# =========== DAFTAR IP MODE 3 ===========
IP_LIST=(
20.20.20.50
20.20.20.51
20.20.20.52
20.20.20.53
20.20.20.54
20.20.20.55
20.20.20.56
20.20.20.57
20.20.20.58
20.20.20.59
20.20.20.60
20.20.20.61
20.20.20.62
20.20.20.63
20.20.20.64
20.20.20.65
20.20.20.66
20.20.20.67
20.20.20.68
20.20.20.69
20.20.20.70
20.20.20.71
20.20.20.72
20.20.20.73
20.20.20.74
20.20.20.75
20.20.20.76
20.20.20.77
20.20.20.78
20.20.20.79
20.20.20.180
)
# ========================================

print_header() {
    echo -e "${BOLD}${CYAN}==============================================="
    echo -e " 🔰 UJIAN PRAKTIK ASJ - AUTO CHECKER 🔰"
    echo -e "===============================================${RESET}"
}

prompt_user() {
    echo
    echo "Pilih mode pengecekan:"
    echo "1) Cek berdasarkan VM ID (ambil IP dari QEMU Guest Agent)"
    echo "2) Cek 1 VM berdasarkan IP langsung"
    echo "3) Cek banyak VM berdasarkan daftar IP (MODE 3)"
    read -rp "Masukkan pilihan (1/2/3): " MODE
    read -rp "Nama file output (contoh: hasil) [default: ${OUT_DEFAULT}]: " OUT
    if [[ -z "$OUT" ]]; then OUT="$OUT_DEFAULT"; fi
    OUTFILE="${OUT}.txt"

    echo
    echo -e "📁 Output akan disimpan di: ${BOLD}${OUTFILE}${RESET}"
    echo
}

# ===== SSH EXECUTOR (auto password) =====
ssh_exec() {
    local IP="$1"
    local CMD="$2"
    sshpass -p "$SSH_PASS" ssh $SSH_OPTS ${USER_VM}@"$IP" "$CMD" 2>/dev/null || true
}

# ===== Ambil IP dari QEMU Agent =====
get_ip_from_qga() {
    local VMID="$1"
    local JSON=""
    local IP=""

    if command -v qm >/dev/null 2>&1; then
        JSON=$(qm agent "$VMID" network-get-interfaces 2>/dev/null || true)
        if [[ -z "$JSON" ]]; then JSON=$(qm guest cmd "$VMID" network-get-interfaces 2>/dev/null || true); fi
    fi

    if [[ -z "$JSON" ]]; then echo ""; return 1; fi
    if ! command -v jq >/dev/null 2>&1; then echo ""; return 2; fi

    IP=$(echo "$JSON" | jq -r '.[]?.["ip-addresses"][]?
        | select(."ip-address-type"=="ipv4")
        | ."ip-address"' \
        | grep -v '^127\.' \
        | head -n1 || true)

    echo "$IP"
}

# ===== MAIN CHECK PER-IP =====
check_vm_by_ip() {
    local IP="$1"
    local LABEL="$2"
    local SCORE=0

    echo -e "${BLUE}➡  Mulai pengecekan: ${BOLD}${LABEL}${RESET}" | tee -a "$OUTFILE"
    echo -e "   IP: ${BOLD}${IP}${RESET}" | tee -a "$OUTFILE"

    # 1) Ping
    if ! ping -c 1 -W 1 "$IP" &>/dev/null; then
        echo -e "   ${RED}❌ Tidak bisa diakses (ping gagal)${RESET}" | tee -a "$OUTFILE"
        echo "--------------------------------------------------" >> "$OUTFILE"
        return
    fi
    echo -e "   ${GREEN}✔ Reachable (ping OK)${RESET}" | tee -a "$OUTFILE"
    SCORE=$((SCORE + 25))

    # 2) Hostname
    echo -e "🔎 Mengecek hostname..." | tee -a "$OUTFILE"
    HOST=$(ssh_exec "$IP" "hostname" | tr -d '\r\n')

    if [[ -z "$HOST" ]]; then
        echo -e "   ${RED}❌ Tidak bisa mengambil hostname${RESET}" | tee -a "$OUTFILE"
    elif [[ "$HOST" != "localhost.localdomain" && "$HOST" != "localhost" ]]; then
        echo -e "   ${GREEN}✔ Hostname OK: $HOST${RESET}" | tee -a "$OUTFILE"
        SCORE=$((SCORE + 25))
    else
        echo -e "   ${YELLOW}❌ Hostname masih default (${HOST})${RESET}" | tee -a "$OUTFILE"
    fi

    # 3) Podman installed?
    echo -e "🔎 Mengecek Podman..." | tee -a "$OUTFILE"
    if sshpass -p "$SSH_PASS" ssh $SSH_OPTS ${USER_VM}@"$IP" "podman -v  >/dev/null 2>&1"; then
        VER=$(ssh_exec "$IP" "podman -v" | tr -d '\r\n')
        echo -e "   ${GREEN}✔ Podman terinstall: ${VER}${RESET}" | tee -a "$OUTFILE"
        SCORE=$((SCORE + 25))
    else
        echo -e "   ${RED}❌ Podman belum terinstall${RESET}" | tee -a "$OUTFILE"
    fi

    # 4) Container running?
    echo -e "   👉 Mengecek container berjalan..." | tee -a "$OUTFILE"
    CONTAINER_COUNT=$(ssh_exec "$IP" "podman ps -q | wc -l" | tr -d '[:space:]')

    [[ -z "$CONTAINER_COUNT" ]] && CONTAINER_COUNT=0

    if [[ "$CONTAINER_COUNT" -gt 0 ]]; then
        echo -e "      ${GREEN}✔ Ada ${CONTAINER_COUNT} container berjalan${RESET}" | tee -a "$OUTFILE"
        SCORE=$((SCORE + 25))
    else
        echo -e "      ${YELLOW}❌ Tidak ada container berjalan${RESET}" | tee -a "$OUTFILE"
    fi

    # Final Score
    echo "" | tee -a "$OUTFILE"
    echo -e "${BOLD}📊 NILAI AKHIR ${LABEL}: ${SCORE} / 100${RESET}" | tee -a "$OUTFILE"
    echo "--------------------------------------------------" >> "$OUTFILE"
}

main() {
    print_header
    prompt_user
    : > "$OUTFILE"

    if [[ "$MODE" == "1" ]]; then
        read -rp "Masukkan VM awal  : " VM_START
        read -rp "Masukkan VM akhir : " VM_END

        for (( VM=VM_START; VM<=VM_END; VM++ )); do
            echo -e "${BLUE}➡ Mengecek VM ${VM} ...${RESET}" | tee -a "$OUTFILE"

            IP=$(get_ip_from_qga "$VM")
            RET=$?

            if [[ $RET -eq 2 ]]; then
                echo -e "   ${YELLOW}⚠ jq tidak ada. Install: apt install jq${RESET}" | tee -a "$OUTFILE"
                continue
            fi

            if [[ -z "$IP" ]]; then
                echo -e "   ${RED}❌ Tidak menemukan IP dari QEMU Agent${RESET}" | tee -a "$OUTFILE"
                continue
            fi

            echo -e "   🌐 IP: ${IP}" | tee -a "$OUTFILE"
            check_vm_by_ip "$IP" "VM $VM"
        done

    elif [[ "$MODE" == "2" ]]; then
        read -rp "Masukkan IP VM: " SINGLE_IP
        check_vm_by_ip "$SINGLE_IP" "VM ${SINGLE_IP}"

    elif [[ "$MODE" == "3" ]]; then
        echo -e "${BLUE}➡ Mengecek semua IP daftar...${RESET}" | tee -a "$OUTFILE"
        for IP in "${IP_LIST[@]}"; do
            echo "--------------------------------------------------" | tee -a "$OUTFILE"
            check_vm_by_ip "$IP" "VM ${IP}"
        done

    else
        echo -e "${RED}Pilihan tidak valid${RESET}"
    fi

    echo ""
    echo -e "${GREEN}✅ Proses selesai! Output: ${BOLD}${OUTFILE}${RESET}"
}

main
