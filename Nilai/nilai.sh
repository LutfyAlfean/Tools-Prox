#!/usr/bin/env bash
# AUTO CHECK RHEL - SSH root/123 + daftar IP

set -o errexit
set -o pipefail
set -o nounset

USER_VM="root"
PASS_VM="123"
SSH_OPTS="-o StrictHostKeyChecking=no -o ConnectTimeout=3"

OUTFILE="hasil.txt"

# ===== WARNA =====
RED="\e[31m"; GREEN="\e[32m"; YELLOW="\e[33m"; BLUE="\e[34m"; CYAN="\e[36m"
BOLD="\e[1m"; RESET="\e[0m"

# ===== DAFTAR IP =====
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

# SSH wrapper
ssh_exec() {
    local IP="$1"
    local CMD="$2"

    sshpass -p "$PASS_VM" ssh $SSH_OPTS ${USER_VM}@"$IP" "$CMD" 2>/dev/null || true
}

# ===== CEK VM =====
check_vm() {
    local IP="$1"
    local LABEL="VM ($IP)"
    local SCORE=0

    echo -e "${BLUE}➡  Mengecek ${LABEL}${RESET}" | tee -a "$OUTFILE"

    # Ping
    if ! ping -c 1 -W 1 "$IP" >/dev/null 2>&1; then
        echo -e "   ${RED}❌ Tidak bisa diping${RESET}" | tee -a "$OUTFILE"
        return
    else
        echo -e "   ${GREEN}✔ Ping OK${RESET}" | tee -a "$OUTFILE"
        SCORE=$((SCORE+25))
    fi

    # Hostname
    HOST=$(ssh_exec "$IP" "hostname")
    HOST=$(echo "$HOST" | tr -d '\r\n')

    if [[ -z "$HOST" ]]; then
        echo -e "   ${RED}❌ SSH gagal mengambil hostname${RESET}" | tee -a "$OUTFILE"
    else
        echo -e "   ${GREEN}✔ Hostname: $HOST${RESET}" | tee -a "$OUTFILE"
        SCORE=$((SCORE+25))
    fi

    # Podman
    if sshpass -p "$PASS_VM" ssh $SSH_OPTS "$USER_VM@$IP" "command -v podman >/dev/null 2>&1"; then
        VER=$(ssh_exec "$IP" "podman -v")
        echo -e "   ${GREEN}✔ Podman terinstall: $VER${RESET}" | tee -a "$OUTFILE"
        SCORE=$((SCORE+25))
    else
        echo -e "   ${RED}❌ Podman belum terinstall${RESET}" | tee -a "$OUTFILE"
    fi

    # Container jalan?
    CONTAINER_COUNT=$(ssh_exec "$IP" "podman ps -q | wc -l" | tr -d '[:space:]')

    if [[ "$CONTAINER_COUNT" -gt 0 ]]; then
        echo -e "   ${GREEN}✔ $CONTAINER_COUNT container berjalan${RESET}" | tee -a "$OUTFILE"
        SCORE=$((SCORE+25))
    else
        echo -e "   ${YELLOW}❌ Tidak ada container berjalan${RESET}" | tee -a "$OUTFILE"
    fi

    echo -e "${BOLD}📊 Nilai: $SCORE / 100${RESET}" | tee -a "$OUTFILE"
    echo "--------------------------------------------------" >> "$OUTFILE"
}

echo -e "${CYAN}${BOLD}=== AUTO CHECK RHEL - MODE: DAFTAR IP ===${RESET}"
: > "$OUTFILE"

for IP in "${IP_LIST[@]}"; do
    check_vm "$IP"
done

echo -e "${GREEN}Selesai! Hasil tersimpan di $OUTFILE${RESET}"
