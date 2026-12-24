#!/usr/bin/env bash
# Install or remove the SekaiPop extras. Only touches the files listed in README.md.
set -euo pipefail
HERE=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
BIN=${HOME:?}/.local/bin
QS=${XDG_CONFIG_HOME:-$HOME/.config}/quickshell/sekai-tabs
CUSTOM=${XDG_CONFIG_HOME:-$HOME/.config}/hypr/custom
PLUGIN=${XDG_CONFIG_HOME:-$HOME/.config}/sekaipop/plugins/sekai-devices
SOUNDS=$HOME/.local/share/sekai-sounds
MENU=$HOME/.local/share/applications
RULE=/etc/udev/rules.d/70-sekai-touchpad.rules
LINE='pcall(require, "custom.sekai-extras") -- added by sekaipop-extras'
QML=(DeviceState.qml DeviceList.qml Devices.qml shell.qml)
SHARED=(DeviceState.qml DeviceList.qml)                  # the bar entry needs its own copy of these
ENTRY=(plugin.json Service.qml Bar.qml Popup.qml)
SCRIPTS=(sekai-devices sekai-sound sekai-swipe sekai-tabs-run)

die() { echo "Error: $*" >&2; exit 1; }

usage() {
  cat <<'T'
Usage: ./install.sh [command]

  install          install or update (default)
  uninstall        remove what install added; your sounds stay
  check            show which needed programs are missing
  swipe on|off     three-finger swipes, only for Hyprland inside another compositor (needs sudo)
T
}

check() {
  local missing=0 tool
  for tool in hyprctl qs python3 pw-play dbus-monitor notify-send flock lsblk udisksctl udevadm; do
    if command -v "$tool" >/dev/null; then echo "ok       $tool"; else echo "missing  $tool"; missing=1; fi
  done
  return "$missing"
}

# Copy to a new file and rename: a running script keeps the version it started with.
put() { install -Dm"$1" "$2" "$3.new" && mv -f "$3.new" "$3"; }

do_install() {
  [ "$(id -u)" != 0 ] || die "run this as yourself, not with sudo"
  [ -d "$CUSTOM" ] || die "$CUSTOM not found: install SekaiPop first"
  check || die "install the missing programs, then run this again"
  local keys=$CUSTOM/keybinds.lua name
  if [ -f "$keys" ] && grep -q 'sekai-tabs:' "$keys"; then
    die "$keys already binds the window list; remove those lines first, or every key would act twice"
  fi
  local new=1; if [ -e "$PLUGIN/plugin.json" ]; then new=0; fi
  for name in "${SCRIPTS[@]}"; do put 755 "$HERE/bin/$name" "$BIN/$name"; done
  for name in "${QML[@]}"; do put 644 "$HERE/quickshell/sekai-tabs/$name" "$QS/$name"; done
  for name in "${SHARED[@]}"; do put 644 "$HERE/quickshell/sekai-tabs/$name" "$PLUGIN/$name"; done
  for name in "${ENTRY[@]}"; do put 644 "$HERE/plugin/sekai-devices/$name" "$PLUGIN/$name"; done
  python3 -I "$HERE/tools/make-sounds.py" "$SOUNDS"
  # the full path, because ~/.local/bin is not on every PATH
  mkdir -p "$MENU"
  while IFS= read -r line; do
    if [ "$line" = "Exec=sekai-devices panel" ]; then line="Exec=\"$BIN/sekai-devices\" panel"; fi
    printf '%s\n' "$line"
  done < "$HERE/applications/sekai-devices.desktop" > "$MENU/sekai-devices.desktop"
  put 644 "$HERE/hypr/sekai-extras.lua" "$CUSTOM/sekai-extras.lua"
  if ! grep -qsF "$LINE" "$keys"; then
    # start on a new line even if the file does not end with one
    if [ -s "$keys" ] && [ -n "$(tail -c 1 "$keys")" ]; then echo >> "$keys"; fi
    echo "$LINE" >> "$keys"
  fi
  if qs -c sekaipop ipc call plugins reload >/dev/null 2>&1; then
    # only the first time: an update must not bring back an entry you switched off
    if [ "$new" = 1 ]; then sleep 1; qs -c sekaipop ipc call plugins bar sekai-devices on >/dev/null 2>&1 || true; fi
  fi
  echo "Bar entry: show, hide or move it in Settings > Bar > Modules (Devices)."
  echo "Installed. Log out and back in to start everything."
}

do_uninstall() {
  [ "$(id -u)" != 0 ] || die "run this as yourself, not with sudo"
  local keys=$CUSTOM/keybinds.lua name rest
  if grep -qsF "$LINE" "$keys"; then
    rest=$(grep -vF "$LINE" "$keys" || true)        # nothing left is fine
    printf '%s\n' "$rest" > "$keys"                 # keeps the file itself, which may be a link
  fi
  rm -f "${CUSTOM:?}/sekai-extras.lua"
  for name in "${QML[@]}"; do rm -f "${QS:?}/${name:?}"; done
  for name in "${SHARED[@]}" "${ENTRY[@]}"; do rm -f "${PLUGIN:?}/${name:?}"; done
  rm -f "${MENU:?}/sekai-devices.desktop"
  for name in "${SCRIPTS[@]}"; do rm -f "${BIN:?}/${name:?}"; done
  rmdir "${QS:?}" "${PLUGIN:?}" 2>/dev/null || true
  echo "Removed. Log out and back in to finish. Sounds are still in $SOUNDS."
  if [ -e "$RULE" ]; then echo "Swipes are still allowed: sudo ./install.sh swipe off"; fi
}

do_swipe() {
  case ${1:-} in on | off) ;; *) die "use: swipe on, or swipe off" ;; esac
  [ "$(id -u)" = 0 ] || die "this needs sudo: sudo ./install.sh swipe $1"
  if [ "$1" = on ]; then
    # lets the person sitting at the computer read the touchpad, and nothing else (not the keyboard)
    echo 'SUBSYSTEM=="input", KERNEL=="event*", ENV{ID_INPUT_TOUCHPAD}=="1", TAG+="uaccess"' > "$RULE"
  else
    rm -f /etc/udev/rules.d/70-sekai-touchpad.rules
  fi
  udevadm control --reload
  udevadm trigger --subsystem-match=input --action=change
  echo "Swipes $1. Log out and back in to finish."
}

case ${1:-install} in
  install) do_install ;;
  uninstall) do_uninstall ;;
  check) check ;;
  swipe) do_swipe "${2:-}" ;;
  -h | --help | help) usage ;;
  *) usage >&2; exit 2 ;;
esac
