#!/usr/bin/env bash
# Install or remove the SekaiPop extras. Only touches the files listed in README.md.
set -euo pipefail
HERE=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
BIN=${HOME:?}/.local/bin
QS=${XDG_CONFIG_HOME:-$HOME/.config}/quickshell/sekai-tabs
CUSTOM=${XDG_CONFIG_HOME:-$HOME/.config}/hypr/custom
PLUGINS=${XDG_CONFIG_HOME:-$HOME/.config}/sekaipop/plugins
SOUNDS=$HOME/.local/share/sekai-sounds
MENU=$HOME/.local/share/applications
RULE=/etc/udev/rules.d/70-sekai-touchpad.rules
LINE='pcall(require, "custom.sekai-extras") -- added by sekaipop-extras'
QML=(DeviceState.qml DeviceList.qml Devices.qml GameState.qml GameCover.qml Games.qml GameGuard.qml CareState.qml CareBook.qml CareTrend.qml CareDetail.qml NetState.qml NetCheck.qml Care.qml ProjectState.qml Projects.qml ProjectRun.qml ProjectWeek.qml Projector.qml Stage.qml StageDraw.qml Rescue.qml ChibiSprite.qml Chibi.qml shell.qml)
ART=(miyu.webp CREDITS.md)                               # the character and who made her
ENTRIES=(sekai-devices sekai-games sekai-care sekai-projects)   # in the bar and in the application menu
declare -A SHARED=([sekai-devices]="DeviceState.qml DeviceList.qml" [sekai-games]="GameState.qml GameCover.qml" [sekai-care]="CareState.qml" [sekai-projects]="ProjectState.qml")   # a bar entry needs its own copy of these
ENTRY=(plugin.json Service.qml Bar.qml Popup.qml)
SCRIPTS=(sekai-devices sekai-games sekai-care sekai-net sekai-projects sekai-projector sekai-sound sekai-swipe sekai-tabs-run)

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
  for tool in hyprctl qs python3 pw-play dbus-monitor notify-send flock lsblk udisksctl udevadm systemd-inhibit systemd-run systemctl journalctl ss git ip ping wl-copy pactl pw-metadata; do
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
  local id file; local -A new=()
  for id in "${ENTRIES[@]}"; do if [ ! -e "$PLUGINS/$id/plugin.json" ]; then new[$id]=1; fi; done
  for name in "${SCRIPTS[@]}"; do put 755 "$HERE/bin/$name" "$BIN/$name"; done
  for name in "${ART[@]}"; do put 644 "$HERE/quickshell/sekai-tabs/chibi/$name" "$QS/chibi/$name"; done
  for name in "${QML[@]}"; do put 644 "$HERE/quickshell/sekai-tabs/$name" "$QS/$name"; done
  for id in "${ENTRIES[@]}"; do
    for name in ${SHARED[$id]}; do put 644 "$HERE/quickshell/sekai-tabs/$name" "$PLUGINS/$id/$name"; done
    for name in "${ENTRY[@]}"; do put 644 "$HERE/plugin/$id/$name" "$PLUGINS/$id/$name"; done
  done
  python3 -I "$HERE/tools/make-sounds.py" "$SOUNDS"
  # the full path, because ~/.local/bin is not on every PATH
  mkdir -p "$MENU"
  for id in "${ENTRIES[@]}"; do
    file=$id.desktop
    while IFS= read -r line; do
      if [ "$line" = "Exec=$id panel" ]; then line="Exec=\"$BIN/$id\" panel"; fi
      printf '%s\n' "$line"
    done < "$HERE/applications/$file" > "$MENU/$file"
  done
  put 644 "$HERE/hypr/sekai-extras.lua" "$CUSTOM/sekai-extras.lua"
  if ! grep -qsF "$LINE" "$keys"; then
    # start on a new line even if the file does not end with one
    if [ -s "$keys" ] && [ -n "$(tail -c 1 "$keys")" ]; then echo >> "$keys"; fi
    echo "$LINE" >> "$keys"
  fi
  if qs -c sekaipop ipc call plugins reload >/dev/null 2>&1; then
    # only the first time: an update must not bring back an entry you switched off
    if [ "${#new[@]}" -gt 0 ]; then sleep 1; fi
    for id in "${!new[@]}"; do qs -c sekaipop ipc call plugins bar "$id" on >/dev/null 2>&1 || true; done
  fi
  echo "Bar entries: show, hide or move them in Settings > Bar > Modules (Devices, Games, Care, Projects)."
  echo "Installed. Log out and back in to start everything."
}

do_uninstall() {
  [ "$(id -u)" != 0 ] || die "run this as yourself, not with sudo"
  local keys=$CUSTOM/keybinds.lua name rest id
  if grep -qsF "$LINE" "$keys"; then
    rest=$(grep -vF "$LINE" "$keys" || true)        # nothing left is fine
    printf '%s\n' "$rest" > "$keys"                 # keeps the file itself, which may be a link
  fi
  rm -f "${CUSTOM:?}/sekai-extras.lua"
  if [ -x "$BIN/sekai-games" ]; then "$BIN/sekai-games" restore >/dev/null 2>&1 || true; fi     # the video wallpaper, if a game had it switched off
  if [ -x "$BIN/sekai-projector" ]; then "$BIN/sekai-projector" restore >/dev/null 2>&1 || true; fi     # notifications and sound, if a projector is plugged in
  # projects still running, because nothing would be left to stop them with
  systemctl --user stop "sekai-run-*.service" >/dev/null 2>&1 || true
  for name in "${QML[@]}"; do rm -f "${QS:?}/${name:?}"; done
  for name in "${ART[@]}"; do rm -f "${QS:?}/chibi/${name:?}"; done
  for id in "${ENTRIES[@]}"; do
    for name in ${SHARED[$id]} "${ENTRY[@]}"; do rm -f "${PLUGINS:?}/${id:?}/${name:?}"; done
    rmdir "${PLUGINS:?}/${id:?}" 2>/dev/null || true
    rm -f "${MENU:?}/${id:?}.desktop"
  done
  rm -f "$HOME/.local/share/sekai-extras/color/"{bright,film}-*.icc       # made for the projector card
  rmdir "$HOME/.local/share/sekai-extras/color" "$HOME/.local/share/sekai-extras" 2>/dev/null || true
  for name in "${SCRIPTS[@]}"; do rm -f "${BIN:?}/${name:?}"; done
  rmdir "${QS:?}/chibi" "${QS:?}" 2>/dev/null || true
  echo "Removed. Log out and back in to finish. Sounds are still in $SOUNDS, time played in ~/.local/state/sekai-extras."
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
