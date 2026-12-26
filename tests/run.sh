#!/usr/bin/env bash
# Runs in a throwaway home folder: nothing of yours is touched.
set -uo pipefail
HERE=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
T=$(mktemp -d) || exit 1
trap 'rm -rf "${T:?}"' EXIT
fails=0
ok() { local what=$1; shift; if said=$("$@" 2>&1); then echo "ok   $what"; else echo "FAIL $what"; printf '%s\n' "$said" | tail -8; fails=$((fails + 1)); fi; }
not() { ! "$@"; }

# stand-ins for programs the test machine may not have
mkdir -p "$T/fake"
for p in hyprctl qs pw-play dbus-monitor notify-send udisksctl wl-copy pactl pw-metadata; do printf '#!/bin/sh\nexit 0\n' > "$T/fake/$p"; chmod +x "$T/fake/$p"; done
export PATH="$T/fake:$PATH" HOME="$T/home"; unset XDG_CONFIG_HOME
C=$HOME/.config/hypr/custom
inst() { "$HERE/install.sh" "$@"; }

mkdir -p "$HOME"
ok "refuses without SekaiPop" not inst
ok "and leaves nothing behind" test ! -e "$HOME/.local"
mkdir -p "$C"; printf -- '-- mine\nhl.bind("X", 1)' > "$C/keybinds.lua"; cp "$C/keybinds.lua" "$T/before"; echo >> "$T/before"
ok "installs" inst
for p in sekai-devices sekai-games sekai-care sekai-net sekai-projects sekai-projector sekai-sound sekai-swipe sekai-tabs-run; do ok "$p is runnable" test -x "$HOME/.local/bin/$p"; done
ok "window list in place" test -s "$HOME/.config/quickshell/sekai-tabs/shell.qml" -a -s "$HOME/.config/quickshell/sekai-tabs/Devices.qml"
ok "menu entry uses the full path" grep -qxF "Exec=\"$HOME/.local/bin/sekai-devices\" panel" "$HOME/.local/share/applications/sekai-devices.desktop"
for p in plugin.json Bar.qml Popup.qml Service.qml DeviceState.qml DeviceList.qml; do ok "bar entry has $p" test -s "$HOME/.config/sekaipop/plugins/sekai-devices/$p"; done
ok "game card in place" test -s "$HOME/.config/quickshell/sekai-tabs/GameGuard.qml"
ok "projector card in place" test -s "$HOME/.config/quickshell/sekai-tabs/Projector.qml"
ok "presenting tools in place" test -s "$HOME/.config/quickshell/sekai-tabs/Stage.qml" -a -s "$HOME/.config/quickshell/sekai-tabs/StageDraw.qml"
ok "rescue card in place" test -s "$HOME/.config/quickshell/sekai-tabs/Rescue.qml"
for p in plugin.json Bar.qml Popup.qml Service.qml GameState.qml GameCover.qml; do ok "games entry has $p" test -s "$HOME/.config/sekaipop/plugins/sekai-games/$p"; done
ok "games menu entry uses the full path" grep -qxF "Exec=\"$HOME/.local/bin/sekai-games\" panel" "$HOME/.local/share/applications/sekai-games.desktop"
for p in plugin.json Bar.qml Popup.qml Service.qml CareState.qml; do ok "care entry has $p" test -s "$HOME/.config/sekaipop/plugins/sekai-care/$p"; done
for p in plugin.json Bar.qml Popup.qml Service.qml ProjectState.qml; do ok "projects entry has $p" test -s "$HOME/.config/sekaipop/plugins/sekai-projects/$p"; done
ok "project board in place" test -s "$HOME/.config/quickshell/sekai-tabs/Projects.qml" -a -s "$HOME/.config/quickshell/sekai-tabs/ProjectState.qml" -a -s "$HOME/.config/quickshell/sekai-tabs/ProjectRun.qml" -a -s "$HOME/.config/quickshell/sekai-tabs/ProjectWeek.qml"
ok "Miyu is there, unchanged, with her credits" sh -c "cd \"$HOME/.config/quickshell/sekai-tabs/chibi\" && test -s CREDITS.md && echo bec59029a3da3efdb9ba4eaefdf71c6590caf2cf182af5578a148bc63d1fd1ce  miyu.webp | sha256sum -c"
ok "my own binds are kept" grep -qx 'hl.bind("X", 1)' "$C/keybinds.lua"
ok "every sound made" test "$(find "$HOME/.local/share/sekai-sounds" -name '*.wav' | wc -l)" = 11
echo own > "$HOME/.local/share/sekai-sounds/open.wav"
ok "installs again" inst
ok "loaded only once" test "$(grep -c sekaipop-extras "$C/keybinds.lua")" = 1
ok "a changed sound is kept" grep -qx own "$HOME/.local/share/sekai-sounds/open.wav"

S=$HOME/.local/bin/sekai-sound
ok "mutes a sound" "$S" mute close
ok "remembers it" grep -qx close "$HOME/.config/sekai-extras/muted"
ok "unmutes it" "$S" unmute close
ok "forgets it" test ! -s "$HOME/.config/sekai-extras/muted"
ok "refuses an unknown sound" not "$S" mute nothing

# a stand-in: the real one would stop the projects you are running right now
mkdir "$T/quiet"; printf '#!/bin/sh\necho "$@" >> %s/asked\n' "$T" > "$T/quiet/systemctl"; chmod +x "$T/quiet/systemctl"
ok "uninstalls" env PATH="$T/quiet:$PATH" "$HERE/install.sh" uninstall
ok "and stops what runs" grep -qF -- '--user stop sekai-run-*.service' "$T/asked"
ok "scripts are gone" test ! -e "$S"
ok "menu entry is gone" test ! -e "$HOME/.local/share/applications/sekai-devices.desktop"
ok "bar entry is gone" test ! -e "$HOME/.config/sekaipop/plugins/sekai-devices"
ok "games entries are gone" test ! -e "$HOME/.config/sekaipop/plugins/sekai-games" -a ! -e "$HOME/.local/share/applications/sekai-games.desktop"
ok "care entries are gone" test ! -e "$HOME/.config/sekaipop/plugins/sekai-care" -a ! -e "$HOME/.local/share/applications/sekai-care.desktop"
ok "projects entries are gone" test ! -e "$HOME/.config/sekaipop/plugins/sekai-projects" -a ! -e "$HOME/.local/share/applications/sekai-projects.desktop"
ok "window list is gone" test ! -e "$HOME/.config/quickshell/sekai-tabs"
ok "own binds unchanged" cmp "$T/before" "$C/keybinds.lua"
ok "sounds stay" test -s "$HOME/.local/share/sekai-sounds/open.wav"
echo 'hl.dsp.global("sekai-tabs:next")' >> "$C/keybinds.lua"
ok "refuses to bind twice" not inst
[ "$(id -u)" = 0 ] || ok "swipe asks for sudo" not inst swipe on
ok "unknown command fails" not inst nonsense

ok "swipe logic" python3 -I "$HERE/tests/swipe.py" "$HERE/bin/sekai-swipe"
ok "drives and phones" python3 -I "$HERE/tests/devices.py" "$HERE/bin/sekai-devices"
ok "care" python3 -I "$HERE/tests/care.py" "$HERE/bin/sekai-care"
ok "network" python3 -I "$HERE/tests/net.py" "$HERE/bin/sekai-net"
ok "projects" python3 -I "$HERE/tests/projects.py" "$HERE/bin/sekai-projects"
ok "week" python3 -I "$HERE/tests/week.py" "$HERE/bin/sekai-projects"
ok "running projects" python3 -I "$HERE/tests/runs.py" "$HERE/bin/sekai-projects"
case $said in *SKIPPED*) echo "     ($said)" ;; esac
ok "projector" python3 -I "$HERE/tests/projector.py" "$HERE/bin/sekai-projector"
ok "games" python3 -I "$HERE/tests/games.py" "$HERE/bin/sekai-games"
if command -v luac >/dev/null; then ok "lua is valid" luac -p "$HERE/hypr/sekai-extras.lua"; fi

echo; if [ "$fails" = 0 ]; then echo "All tests passed"; else echo "$fails failed"; exit 1; fi
