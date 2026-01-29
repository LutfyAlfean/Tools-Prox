#!/bin/bash
# Script clone VM otomatis (fix: skip pool jika tidak ada)

echo "=============================="
echo "🧬 AUTO CLONE TEMPLATE PROXMOX"
echo "=============================="
echo

read -p "Masukkan target node (default: prox): " TARGET_NODE
TARGET_NODE=${TARGET_NODE:-prox}

read -p "Masukkan VM ID awal: " START_ID
read -p "Masukkan VM ID akhir: " END_ID

read -p "Masukkan prefix nama VM (contoh: tkj1): " NAME_PREFIX
read -p "Masukkan Resource Pool (kosongkan jika tidak ada): " RESOURCE_POOL

read -p "Masukkan mode clone [Linked/Full] (default: Linked): " MODE
MODE=${MODE:-Linked}

TEMPLATE_ID=400

if [[ "$MODE" =~ ^[Ff]ull ]]; then
  FULL_FLAG="--full 1"
  CLONE_MODE="Full Clone"
else
  FULL_FLAG="--full 0"
  CLONE_MODE="Linked Clone"
fi

echo
echo "--------------------------------------"
echo "📋 Data yang akan digunakan:"
echo "Template ID  : $TEMPLATE_ID"
echo "Target node  : $TARGET_NODE"
echo "Rentang VM   : $START_ID s.d. $END_ID"
echo "Nama prefix  : $NAME_PREFIX"
echo "ResourcePool : ${RESOURCE_POOL:-<tidak digunakan>}"
echo "Mode clone   : $CLONE_MODE"
echo "--------------------------------------"
read -p "Yakin ingin lanjut cloning? (y/N): " confirm
if [[ ! "$confirm" =~ ^[Yy]$ ]]; then
  echo "❌ Dibatalkan."
  exit 0
fi

for ((VMID=$START_ID; VMID<=$END_ID; VMID++)); do
  VM_NAME="${NAME_PREFIX}-${VMID}"
  echo
  echo "🚀 Membuat clone untuk $VM_NAME (ID: $VMID)..."

  if [[ -n "$RESOURCE_POOL" ]]; then
    qm clone $TEMPLATE_ID $VMID --name "$VM_NAME" --target "$TARGET_NODE" --pool "$RESOURCE_POOL" $FULL_FLAG
  else
    qm clone $TEMPLATE_ID $VMID --name "$VM_NAME" --target "$TARGET_NODE" $FULL_FLAG
  fi

  if [ $? -eq 0 ]; then
    echo "✅ Berhasil clone $VM_NAME (VMID $VMID)"
  else
    echo "⚠️  Gagal clone VMID $VMID ($VM_NAME)"
  fi
done

echo
echo "--------------------------------------"
echo "🎯 Proses cloning selesai!"

