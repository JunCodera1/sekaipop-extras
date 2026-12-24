# sekaipop-extras

Small add-ons for [SekaiPop](https://github.com/Blapples/SekaiPop), a Hyprland + Quickshell desktop.

[Tiếng Việt](README.vi.md)

> Personal, unofficial project. Not affiliated with SekaiPop, SEGA or Colorful Palette. No game art or music is included.

## What you get

- **Window list**: Alt+Tab shows every window with a preview, across workspaces. A quick tap switches straight to the last window. Resting the pointer in the top-left corner opens it too.
- **Sound effects** for login, windows, workspaces, notifications, screenshots and the charger. They stay silent while a game or full-screen window is in front.
- **Three-finger swipes** (optional): left/right changes workspace, up opens the window list, down closes it. Only for Hyprland running *inside* another compositor such as KWin; on its own, SekaiPop already has gestures.

## Install

You need SekaiPop with Hyprland's Lua configuration (0.55 or newer).

```bash
git clone https://github.com/JunCodera1/sekaipop-extras.git
cd sekaipop-extras
./install.sh check      # see what is missing
./install.sh
```

Log out and back in. To update, run `git pull` and `./install.sh` again. To remove it, run `./install.sh uninstall`.

For the swipes, only if you need them:

```bash
sudo ./install.sh swipe on      # undo with: swipe off
```

This adds a udev rule that lets the person signed in at the computer read the touchpad. Any program you run can then read touchpad movement too. The keyboard is not included.

## Keys

| Key | What it does |
|---|---|
| Alt+Tab, Alt+Shift+Tab | Window list, forwards or backwards; let go of Alt to switch |
| Arrows, Enter, Esc | Move, choose or close when the list was opened from the corner |
| Ctrl+Super+M | All sounds on or off |

## Sounds

The default sounds are generated on your computer by [tools/make-sounds.py](tools/make-sounds.py).
To use your own, put a file such as `open.ogg` in `~/Music/sekai-sounds`. Names: `login open close workspace notify screenshot plug unplug on`.

```bash
sekai-sound play notify
sekai-sound mute close          # or: unmute close
```

## Files it adds

- `~/.local/bin/`: `sekai-sound`, `sekai-swipe`, `sekai-tabs-run`
- `~/.config/quickshell/sekai-tabs/shell.qml`
- `~/.config/hypr/custom/sekai-extras.lua`, and one line in `custom/keybinds.lua` that loads it
- `~/.local/share/sekai-sounds/` (kept when you uninstall)
- `/etc/udev/rules.d/70-sekai-touchpad.rules`, only with `swipe on`

## Tested on

One laptop: Arch Linux, Hyprland 0.57 inside KWin, Quickshell 0.3.2. Hyprland on its own has not been tried.

Tests: `tests/run.sh`

## License

[MIT](LICENSE)
