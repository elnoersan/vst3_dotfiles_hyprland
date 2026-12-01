#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
WINEPREFIX="${WINEPREFIX:-$HOME/.wine}"
YABRIDGE_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/yabridge"
HYPR_CUSTOM_DIR="$HOME/.config/hypr/custom"
ENV_D_DIR="$HOME/.config/environment.d"
YABRIDGECTL_CONF="$HOME/.config/yabridgectl/config.toml"

echo "==> [1/5] Configuring Wine prefix ($WINEPREFIX)"
if ! command -v winetricks >/dev/null 2>&1; then
  echo "Error: winetricks is required" >&2
  exit 1
fi

WINEPREFIX="$WINEPREFIX" winetricks -q ucrtbase2019 vcrun2019 corefonts d3dcompiler_47 dxvk
# Disable Wine Virtual Desktop so VST3 GUIs embed directly instead of spawning a separate Wine Desktop window
WINEPREFIX="$WINEPREFIX" wine reg delete "HKCU\\Software\\Wine\\Explorer" /v Desktop /f >/dev/null 2>&1 || true
WINEPREFIX="$WINEPREFIX" wineserver -w

echo "==> [2/5] Building & installing yabridge (new-wine10-embedding + local-first search path)"
"$REPO_DIR/scripts/build_yabridge_wine10.sh"

echo "==> [3/5] Configuring systemd environment.d PATH"
mkdir -p "$ENV_D_DIR"
cp "$REPO_DIR/environment.d/99-yabridge.conf" "$ENV_D_DIR/99-yabridge.conf"
if command -v systemctl >/dev/null 2>&1; then
  CUR_SYS_PATH="$(systemctl --user show-environment 2>/dev/null | sed -n 's/^PATH=//p' || true)"
  if [[ -n "$CUR_SYS_PATH" && ":$CUR_SYS_PATH:" != *":$YABRIDGE_DIR:"* ]]; then
    systemctl --user set-environment "PATH=$YABRIDGE_DIR:$CUR_SYS_PATH" || true
    dbus-update-activation-environment --systemd "PATH=$YABRIDGE_DIR:$CUR_SYS_PATH" 2>/dev/null || true
  fi
fi

echo "==> [4/5] Configuring Hyprland Lua rules & env"
if [[ -f "$HOME/.config/hypr/hyprland.lua" ]]; then
  mkdir -p "$HYPR_CUSTOM_DIR"
  if [[ -f "$HYPR_CUSTOM_DIR/rules.lua" ]] && ! grep -q "yabridge-host" "$HYPR_CUSTOM_DIR/rules.lua"; then
    cp "$HYPR_CUSTOM_DIR/rules.lua" "$HYPR_CUSTOM_DIR/rules.lua.bak"
    printf '\n' >> "$HYPR_CUSTOM_DIR/rules.lua"
    cat "$REPO_DIR/hypr/custom/rules.lua" >> "$HYPR_CUSTOM_DIR/rules.lua"
  elif [[ ! -f "$HYPR_CUSTOM_DIR/rules.lua" ]]; then
    cp "$REPO_DIR/hypr/custom/rules.lua" "$HYPR_CUSTOM_DIR/rules.lua"
  fi

  if [[ -f "$HYPR_CUSTOM_DIR/env.lua" ]] && ! grep -q "yabridge_dir" "$HYPR_CUSTOM_DIR/env.lua"; then
    cp "$HYPR_CUSTOM_DIR/env.lua" "$HYPR_CUSTOM_DIR/env.lua.bak"
    printf '\n' >> "$HYPR_CUSTOM_DIR/env.lua"
    head -n 8 "$REPO_DIR/hypr/custom/env.lua" >> "$HYPR_CUSTOM_DIR/env.lua"
  elif [[ ! -f "$HYPR_CUSTOM_DIR/env.lua" ]]; then
    cp "$REPO_DIR/hypr/custom/env.lua" "$HYPR_CUSTOM_DIR/env.lua"
  fi
else
  echo "Note: ~/.config/hypr/hyprland.lua not found; see README.md for classic hyprland.conf rules."
fi

if command -v hyprctl >/dev/null 2>&1; then
  hyprctl reload >/dev/null 2>&1 || true
fi

echo "==> [5/5] Configuring yabridgectl & syncing plugins"
mkdir -p "$(dirname "$YABRIDGECTL_CONF")"
if [[ ! -f "$YABRIDGECTL_CONF" ]]; then
  sed "s|/home/elnoersan|$HOME|g" "$REPO_DIR/yabridgectl/config.toml" > "$YABRIDGECTL_CONF"
else
  if grep -q "^yabridge_home" "$YABRIDGECTL_CONF"; then
    sed -i "s|^yabridge_home = .*|yabridge_home = '$YABRIDGE_DIR'|" "$YABRIDGECTL_CONF"
  else
    sed -i "1i yabridge_home = '$YABRIDGE_DIR'" "$YABRIDGECTL_CONF"
  fi
fi

export PATH="$YABRIDGE_DIR:$PATH"
yabridgectl sync --force
yabridgectl status

echo ""
echo "Done! Restart Carla or REAPER completely so it loads $YABRIDGE_DIR/yabridge-host.exe.so."
