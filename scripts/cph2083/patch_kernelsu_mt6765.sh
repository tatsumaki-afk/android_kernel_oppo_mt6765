#!/usr/bin/env bash
set -euo pipefail

KERN_ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
KSU_SRC_DIR="${1:-$KERN_ROOT/drivers/kernelsu}"
DEFCONFIG="$KERN_ROOT/arch/arm64/configs/cph2083_defconfig"

echo "[*] Memeriksa kelengkapan full source kernel MT6765 (4.9.117) di: $KERN_ROOT"

MISSING=0
for req in Makefile drivers/Makefile drivers/Kconfig fs/exec.c fs/open.c fs/read_write.c fs/stat.c drivers/input/input.c; do
  if [ ! -f "$KERN_ROOT/$req" ]; then
    echo "[!] Belum ada di tree kernel: $req"
    MISSING=$((MISSING + 1))
  else
    echo "[+] File kernel tersedia: $req"
  fi
done

if [ "$MISSING" -gt 0 ]; then
  echo ""
  echo "[i] Full source kernel 4.9.117 MT6765 belum terpasang sepenuhnya di $KERN_ROOT ($MISSING file inti belum ada)."
  echo "[i] Setelah full source kernel ditempelkan, jalankan:"
  echo "    ./scripts/cph2083/patch_kernelsu_mt6765.sh /path/ke/KernelSU_source"
  exit 0
fi

echo ""
echo "[*] Full source kernel terdeteksi. Menyiapkan modul KernelSU..."
if [ "$KSU_SRC_DIR" != "$KERN_ROOT/drivers/kernelsu" ]; then
  if [ -d "$KSU_SRC_DIR" ]; then
    rm -rf "$KERN_ROOT/drivers/kernelsu"
    mkdir -p "$KERN_ROOT/drivers"
    ln -sfn "$KSU_SRC_DIR" "$KERN_ROOT/drivers/kernelsu"
    echo "[+] Symlink drivers/kernelsu -> $KSU_SRC_DIR"
  else
    echo "[!] Direktori sumber KernelSU tidak ditemukan: $KSU_SRC_DIR"
    exit 1
  fi
elif [ ! -d "$KERN_ROOT/drivers/kernelsu" ]; then
  echo "[!] Direktori drivers/kernelsu belum ada. Sertakan path source KernelSU sebagai argumen 1."
  exit 1
fi

if ! grep -q "kernelsu" "$KERN_ROOT/drivers/Makefile"; then
  echo 'obj-$(CONFIG_KSU) += kernelsu/' >> "$KERN_ROOT/drivers/Makefile"
  echo "[+] Menambahkan obj-\$(CONFIG_KSU) += kernelsu/ ke drivers/Makefile"
fi

if ! grep -q "drivers/kernelsu/Kconfig" "$KERN_ROOT/drivers/Kconfig"; then
  sed -i '/endmenu/i source "drivers/kernelsu/Kconfig"' "$KERN_ROOT/drivers/Kconfig" 2>/dev/null || \
    echo 'source "drivers/kernelsu/Kconfig"' >> "$KERN_ROOT/drivers/Kconfig"
  echo "[+] Menambahkan source \"drivers/kernelsu/Kconfig\" ke drivers/Kconfig"
fi

python3 - << PYEOF
with open("$DEFCONFIG", "r") as f:
    lines = f.read().splitlines()

opts = [
    "CONFIG_KSU=y",
    "CONFIG_KPROBES=y",
    "CONFIG_HAVE_KPROBES=y",
    "CONFIG_KPROBE_EVENTS=y",
    "CONFIG_OVERLAY_FS=y",
    "CONFIG_KALLSYMS=y",
    "CONFIG_KALLSYMS_ALL=y",
]

idx_map = {l.split("=", 1)[0]: i for i, l in enumerate(lines) if "=" in l}
for opt in opts:
    k = opt.split("=", 1)[0]
    if k in idx_map:
        lines[idx_map[k]] = opt
    else:
        lines.append(opt)

with open("$DEFCONFIG", "w") as f:
    f.write("\n".join(lines) + "\n")
print("[+] Defconfig cph2083_defconfig diperbarui untuk KernelSU.")
PYEOF

echo "[*] Status hook pada file target kernel 4.9.117:"
for f in fs/exec.c fs/open.c fs/read_write.c fs/stat.c drivers/input/input.c; do
  if grep -qiE "kernelsu|ksu_" "$KERN_ROOT/$f" 2>/dev/null; then
    echo "    [+] Sudah ada referensi hook di $f"
  else
    echo "    [i] Belum ada hook eksplisit di $f (cek manual hook KernelSU 4.9 jika kprobes tidak dipakai/panic)"
  fi
done
