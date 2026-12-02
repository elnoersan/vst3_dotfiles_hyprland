# vst3_dotfiles_hyprland

Reproducible setup for running **Neural DSP (including X series) VST3** plugins on **Arch Linux + Wayland + Hyprland** via **Wine-Staging (10/11)**, **yabridge**, **DXVK**, and **Carla / REAPER**.

## What This Fixes

Running Neural DSP VST3 plugins (especially X series like *Archetype Nolly X*, *Archetype Petrucci X*, *Archetype John Mayer X*, *Archetype Tim Henson X*, *Archetype Rabea X*, *Archetype Misha Mansoor X*, *Soldano SLO-100 X*, and *Archetype Mateus Asato*) on Arch + Hyprland + Wine 10/11 commonly hits four compounding frontend issues:

1. **Infinite resize loop under Hyprland tiling**
   - Hyprland tiles VST3 GUI windows to a split pane size, fighting `IPlugView::checkSizeConstraint()` / `onSize()` in an infinite loop.
   - Fix: [`hypr/custom/rules.lua`](hypr/custom/rules.lua) forces `yabridge-host.*`, `.* (GUI)`, and DAW FX/VST windows to `float = true` with `no_anim = true` using Hyprland `0.57+` Lua `hl.window_rule(...)` syntax.
2. **Detached `"Wine Desktop"` window (`explorer.exe`)**
   - Having Wine Virtual Desktop (`HKCU\Software\Wine\Explorer\Desktop`) enabled prevents proper host embedding.
   - Fix: remove the `Desktop` key in `~/.wine`.
3. **Frozen / blank / unresponsive X-series UIs**
   - Neural DSP X-series plugins import `dxgi.dll`, `d2d1.dll`, and `DWrite.dll`. Wine's built-in `dxgi`/`wined3d` stalls or fails on NVIDIA/Mesa-EGL.
   - Fix: install **DXVK** (`winetricks -q dxvk`) plus `ucrtbase2019`, `vcrun2019`, `corefonts`, and `d3dcompiler_47`.
4. **Mouse click coordinate offset in Wine 9.22+ / 10 / 11 (`yabridge 5.1.1`)**
   - Clicking a control registers lower/offset (e.g., clicking Transpose triggers Presence, clicking Gate triggers Treble, amp selector ignores clicks).
   - Fix: build `robbert-vdh/yabridge` from the `new-wine10-embedding` branch and patch [`src/common/process.cpp`](patches/yabridge-prioritize-local-share.patch) so `~/.local/share/yabridge` is searched **before** system `PATH` (`/usr/bin`). Even if your DAW is launched from a desktop menu without `~/.local/share/yabridge` in `PATH`, it will still load the patched `libyabridge-vst3.so` and `yabridge-host.exe.so` instead of `/usr/bin/yabridge-host.exe.so`.

## Repository Layout

```text
vst3_dotfiles_hyprland/
├── environment.d/
│   └── 99-yabridge.conf                    # Prepends ~/.local/share/yabridge to systemd user PATH
├── hypr/
│   └── custom/
│       ├── env.lua                         # Hyprland Lua PATH + NVIDIA env vars
│       └── rules.lua                       # Hyprland Lua floating rules for yabridge/Carla/REAPER
├── patches/
│   └── yabridge-prioritize-local-share.patch
├── scripts/
│   └── build_yabridge_wine10.sh            # Clones, patches, builds, installs to ~/.local/share/yabridge
├── yabridgectl/
│   └── config.toml                         # Reference yabridgectl config pointing to ~/.local/share/yabridge
└── setup.sh                                # End-to-end automated setup
```

## Prerequisites (Arch Linux)

Install system packages before running `setup.sh`:

```bash
sudo pacman -S --needed \
  wine-staging winetricks yabridge yabridgectl \
  carla reaper vulkan-icd-loader \
  git meson ninja cmake libxcb
```

> **NVIDIA users:** ensure `nvidia-utils` and `lib32-nvidia-utils` are installed and `vulkaninfo --summary` shows your GPU before installing DXVK.

## Quick Setup (New Device)

```bash
git clone <your-repo-url> ~/vst3_dotfiles_hyprland
cd ~/vst3_dotfiles_hyprland
./setup.sh
```

Then install your Windows Neural DSP VST3 installers into `~/.wine` and sync:

```bash
wine "Archetype Nolly X Setup.exe"
yabridgectl sync
```

## Classic `hyprland.conf` Equivalent

If your other machine uses `hyprland.conf` instead of `hyprland.lua` (e.g., without `illogical-impulse` Lua config), add these rules instead of `hypr/custom/rules.lua`:

```ini
# Hyprland >= 0.53 windowrule syntax
windowrule = float on, match:class ^(yabridge-host.*)$
windowrule = no_anim on, match:class ^(yabridge-host.*)$
windowrule = border_size 0, match:class ^(yabridge-host.*)$
windowrule = no_shadow on, match:class ^(yabridge-host.*)$
windowrule = no_blur on, match:class ^(yabridge-host.*)$

windowrule = float on, match:title ^(.* \(GUI\))$
windowrule = no_anim on, match:title ^(.* \(GUI\))$

windowrule = float on, match:title ^(FX: .*|VST[23]?: .*|CLAP: .*)$
windowrule = no_anim on, match:title ^(FX: .*|VST[23]?: .*|CLAP: .*)$
```

## Alternative: System-Wide AUR Package

Instead of building into `~/.local/share/yabridge`, you can replace `extra/yabridge` system-wide with the AUR package:

```bash
yay -S yabridge-wine10-git yabridgectl-wine10-git
```

If you use the AUR package, omit `yabridge_home` from `~/.config/yabridgectl/config.toml` and run `yabridgectl sync`.

## Troubleshooting

- **Clicks are still offset after running `setup.sh`:** Close Carla or REAPER completely so no old `/usr/bin/yabridge-host.exe.so` process remains running, then reopen it. Verify with:
  ```bash
  ps aux | grep yabridge-host
  ```
  It should show `/home/<user>/.local/share/yabridge/yabridge-host.exe.so`.
- **Note on `yabridgectl set --path`:** Arch's `yabridgectl 5.1.1-10` currently panics on `yabridgectl set --path` (`clap_builder` `path_auto` bug). Edit `yabridge_home` directly in `~/.config/yabridgectl/config.toml` (`setup.sh` handles this automatically).
- **Check DXVK & host version in logs:**
  ```bash
  YABRIDGE_DEBUG_LEVEL=1 carla-single vst3 ~/.vst3/yabridge/Neural\ DSP/Archetype\ Nolly\ X.vst3
  ```
  Look for `Initializing yabridge host version ba7022d` (or newer) and `info: DXVK: v3.2`.

## KnowIssues

- On any Neural DSP Preset Menu still buggy need drag and drop xml file to load
