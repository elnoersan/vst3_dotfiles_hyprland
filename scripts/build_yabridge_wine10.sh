#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(cd -- "$SCRIPT_DIR/.." && pwd)"
PATCH_FILE="$REPO_DIR/patches/yabridge-prioritize-local-share.patch"
BUILD_ROOT="/tmp/yabridge-wine10"
INSTALL_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/yabridge"
BIN_DIR="$HOME/.local/bin"

for cmd in git meson ninja cmake wineg++; do
  if ! command -v "$cmd" >/dev/null 2>&1; then
    echo "Error: missing required tool '$cmd'" >&2
    exit 1
  fi
done

rm -rf "$BUILD_ROOT"
git clone --depth=1 --branch new-wine10-embedding https://github.com/robbert-vdh/yabridge.git "$BUILD_ROOT"

cd "$BUILD_ROOT"
sed -e "s/'==/'>=/" -e "s/, '<1.2'//" -i meson.build
git apply "$PATCH_FILE"

meson setup build \
  --cross-file=cross-wine.conf \
  --buildtype=release \
  -Dbitbridge=false \
  -Dunity=on \
  -Db_lto=false \
  -Db_pie=false

ninja -C build

mkdir -p "$INSTALL_DIR" "$BIN_DIR"
for f in \
  libyabridge-chainloader-clap.so \
  libyabridge-chainloader-vst2.so \
  libyabridge-chainloader-vst3.so \
  libyabridge-clap.so \
  libyabridge-vst2.so \
  libyabridge-vst3.so \
  yabridge-host.exe \
  yabridge-host.exe.so; do
  install -m 755 "$BUILD_ROOT/build/$f" "$INSTALL_DIR/$f"
done

for f in \
  libyabridge-clap.so \
  libyabridge-vst2.so \
  libyabridge-vst3.so \
  yabridge-host.exe \
  yabridge-host.exe.so; do
  ln -sf "$INSTALL_DIR/$f" "$BIN_DIR/$f"
done

rm -rf "$BUILD_ROOT"
echo "Installed yabridge (new-wine10-embedding) to $INSTALL_DIR"
