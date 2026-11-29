#!/usr/bin/env bash
set -euo pipefail

SRC_KERNEL_DIR="${1:-}"
TARGET_DIR="$(cd "$(dirname "$0")/../.." && pwd)"

if [ -z "$SRC_KERNEL_DIR" ] || [ ! -d "$SRC_KERNEL_DIR" ]; then
  echo "Penggunaan: $0 /path/ke/source_kernel_4.9.117_mt6765"
  exit 1
fi

echo "[*] Menyalin source code kernel 4.9.117 ke $TARGET_DIR ..."
rsync -a --exclude='.git' "$SRC_KERNEL_DIR/" "$TARGET_DIR/"

if [ -f "$TARGET_DIR/configs/cph2083_defconfig" ]; then
  cp -a "$TARGET_DIR/configs/cph2083_defconfig" "$TARGET_DIR/arch/arm64/configs/cph2083_defconfig"
fi

echo "[+] Source code kernel & cph2083_defconfig siap dikompilasi."
