#!/usr/bin/env bash
set -euo pipefail

# PressAmablexBigSize Restore v3 (FIX)
# - UI/menu ke STDERR
# - Storage kandidat images diambil dari storage.cfg (content=images)

die(){ echo "ERROR: $*" >&2; exit 1; }
has(){ command -v "$1" >/dev/null 2>&1; }

need_root(){ [[ "$(id -u)" -eq 0 ]] || die "Jalankan sebagai root di Proxmox."; }
need_tools(){ has qmrestore || die "qmrestore tidak ada"; has qm || die "qm tidak ada"; }

banner(){
  clear 2>/dev/null || true
  echo "=== PressAmablexBigSize :: RESTORE (qmrestore) v3 ===" >&2
  echo >&2
}

storages_with_content(){
  local needle="$1"
  local cfg="/etc/pve/storage.cfg"
  [[ -f "$cfg" ]] || { echo ""; return; }

  awk -v needle="$needle" '
    function flush(){
      if(id != "" && content != "" && content ~ needle) print id;
    }
    /^[a-z0-9]+: /{
      flush();
      id=$2; content="";
      next
    }
    /^[ \t]+content[ \t]+/{
      sub(/^[ \t]+content[ \t]+/,"");
      content=$0;
      next
    }
    END{ flush(); }
  ' "$cfg" | sort -u
}

select_one(){
  local prompt="$1"; shift
  local options=("$@")
  local choice=""

  exec 3>&1
  {
    echo "$prompt"
    PS3="Pilih nomor: "
    select choice in "${options[@]}"; do
      [[ -n "${choice:-}" ]] && break
      echo "Input tidak valid, coba lagi."
    done
  } 1>&2
  echo "$choice" >&3
  exec 3>&-
}

pick_backup_file(){
  local opt
  opt="$(select_one "Sumber backup:" \
    "Pilih dari /var/lib/vz/dump" \
    "Input manual path" \
    "Input storage ref (storage:backup/file)")"

  case "$opt" in
    "Pilih dari /var/lib/vz/dump")
      mapfile -t files < <(ls -1t /var/lib/vz/dump/vzdump-qemu-*.vma* 2>/dev/null || true)
      [[ ${#files[@]} -gt 0 ]] || die "Tidak ada file vzdump-qemu-*.vma* di /var/lib/vz/dump"
      select_one "Pilih file backup:" "${files[@]}"
      ;;
    "Input manual path")
      read -r -p "Masukkan full path file backup: " p
      [[ -f "$p" ]] || die "File tidak ditemukan: $p"
      echo "$p"
      ;;
    "Input storage ref (storage:backup/file)")
      read -r -p "Masukkan storage ref (contoh: local:backup/vzdump-qemu-...vma.zst): " ref
      [[ -n "$ref" ]] || die "Ref kosong."
      echo "$ref"
      ;;
  esac
}

pick_storage_images(){
  mapfile -t cand < <(storages_with_content "images")
  if [[ ${#cand[@]} -eq 0 ]]; then
    echo "Tidak ketemu storage dengan content=images di /etc/pve/storage.cfg" >&2
    echo "Ketik manual nama storage images (contoh: SSD-500GB / local-lvm / local-zfs): " >&2
    read -r s
    [[ -n "$s" ]] || die "Storage kosong."
    echo "$s"
    return
  fi
  select_one "Pilih storage untuk DISK VM (content=images):" "${cand[@]}"
}

cleanup_vm(){
  local vmid="$1"
  qm stop "$vmid" --skiplock 1 2>/dev/null || true
  qm unlock "$vmid" 2>/dev/null || true
  qm destroy "$vmid" --purge 1 2>/dev/null || true
  rm -f "/etc/pve/qemu-server/${vmid}.conf" "/etc/pve/firewall/${vmid}.fw" 2>/dev/null || true
}

main(){
  banner
  need_root
  need_tools

  SRC="$(pick_backup_file)"
  read -r -p "Masukkan VMID target restore: " VMID
  [[ "$VMID" =~ ^[0-9]+$ ]] || die "VMID harus angka."

  if qm status "$VMID" >/dev/null 2>&1; then
    echo "VMID $VMID sudah ada. Pakai VMID lain lebih aman." >&2
    read -r -p "Lanjut niban VMID ini? ketik YES: " ans
    [[ "$ans" == "YES" ]] || die "Batal."
  fi

  STORAGE="$(pick_storage_images)"

  echo >&2
  echo "▶ Running: qmrestore \"$SRC\" \"$VMID\" --storage \"$STORAGE\" --unique 1" >&2
  echo >&2

  set +e
  qmrestore "$SRC" "$VMID" --storage "$STORAGE" --unique 1
  rc=$?
  set -e

  if [[ $rc -ne 0 ]]; then
    echo "RESTORE FAILED (exit=$rc)" >&2
    pick="$(select_one "Cleanup VM partial $VMID?" "YES" "NO")"
    [[ "$pick" == "YES" ]] && cleanup_vm "$VMID"
    exit $rc
  fi

  echo >&2
  echo "DONE ✅ Restore sukses. Start: qm start $VMID" >&2
}

main "$@"

