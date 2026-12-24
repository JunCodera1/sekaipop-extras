# sekaipop-extras

Small add-ons for [SekaiPop](https://github.com/Blapples/SekaiPop), a Hyprland + Quickshell desktop.

[Tiếng Việt](README.vi.md)

> Personal, unofficial project. Not affiliated with SekaiPop, SEGA or Colorful Palette. No game art or music is included.

![Window list with four sample windows](docs/window-list.png)

<img src="docs/devices.png" width="420" alt="Device panel with a sample USB drive and phone">

![Game hub with four sample games](docs/games.png)

![Miyu: calm, dancing, asleep, too hot](docs/chibi.png)

*Sample windows, devices and games.*

## What you get

- **Window list**: Alt+Tab shows every window with a preview, across workspaces. A quick tap switches straight to the last window. Resting the pointer in the top-left corner opens it too.
- **Device panel**: plugging in a USB drive, memory card or Android phone shows a small card. Open a drive, remove it safely, browse a phone's files or mirror its screen.
- **Game hub**: your games as cards. Play, close, see download progress and time played.
- **Miyu**, a chibi friend: sleeps when you leave, dances to your music, sweats when the laptop is hot.
- **Sound effects** for login, windows, workspaces, notifications, screenshots, devices and the charger. They stay silent while a game or full-screen window is in front.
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
| Ctrl+Super+D | Device panel, also in the application menu as "Devices" |
| USB sign in the top bar | The same devices in a card under the bar |
| Ctrl+Super+G | Game hub, also in the application menu |
| Ctrl+Super+C | Miyu on or off |
| Ctrl+Super+M | All sounds on or off |

## Drives and phones

- Nothing is mounted until you press Open, and nothing here can format or delete.
- If a drive is busy it stays connected, and the panel names the programs using it.
- A drive listed in `/etc/fstab`, or mounted outside `/run/media` and `/media`, counts as always connected and cannot be removed from the panel.
- Encrypted drives are shown but cannot be unlocked here.
- Phone files need Dolphin and kio-extras, and "File transfer" chosen on the phone. Mirroring needs scrcpy, android-tools, and USB debugging turned on.
- The panel follows your system language (English or Vietnamese). To choose, put `en` or `vi` in `~/.config/sekai-extras/lang`.

## Game hub

Ctrl+Super+G shows your games as cards; the gamepad in the top bar shows the same list and the progress of a download.

- Finds Steam games, [An Anime Game Launcher](https://github.com/an-anime-team/an-anime-game-launcher), Sleepy Launcher and [rok-linux](https://github.com/JunCodera1/rok-linux) by itself.
- For the two launchers it opens the launcher's own window, so updates and settings are at hand.
- Says so when the drive a game is on is not connected, instead of letting its launcher fail.
- Counts the time played from now on (`~/.local/state/sekai-extras/playtime.json`).
- Keeps the computer from going to sleep by itself while a game runs or downloads. Closing the lid still puts it to sleep.
- Close asks twice, then ends the game. Unsaved progress is lost.

Your own picture: `~/.config/sekai-extras/covers/ID.png` (or jpg, webp). Your own games: `~/.config/sekai-extras/games.json`:

```json
[
  { "id": "my-game", "name": "My Game", "run": "/path/to/game --fullscreen", "exe": "game" },
  { "id": "steam-10", "hide": true }
]
```

`exe` is the program's file name, used to see that it is running. `sekai-games list` prints the ids.

## Miyu

A small friend at the bottom of the screen. Click to pat, drag and she runs along, right-click to send her away, Ctrl+Super+C to call her back.

- Dances while music plays, sleeps after 3 minutes without you (15 with music), sweats when the processor reaches 90 °C, gets hungry below 15% battery.
- Jumps for joy when a game has finished downloading.
- Hidden behind full-screen windows, and changes picture only a few times a second: about 0.2% of one processor core when calm, 1% when dancing.

**Artwork**: Miyu Codex Pet by Ryu JaeHyun, from [codex-chibi-girl-pets](https://github.com/springtiger07/codex-chibi-girl-pets), unchanged, licensed under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). The MIT license here does not cover it.

Another character: that collection has eleven more. Save one's `spritesheet.webp` in `~/.config/sekai-extras/chibi/`, then log out and in. Or use single pictures named `calm`, `sleep`, `dance`, `hot`, `hungry`, `happy`, `wave` (png, gif, webp, jpg or svg); `calm` is needed. Size: `size` in `~/.config/sekai-extras/chibi.json`.

## Sounds

The default sounds are generated on your computer by [tools/make-sounds.py](tools/make-sounds.py).
To use your own, put a file such as `open.ogg` in `~/Music/sekai-sounds`. Names: `login open close workspace notify screenshot plug unplug device device-off on`.

```bash
sekai-sound play notify
sekai-sound mute close          # or: unmute close
```

## Files it adds

- `~/.local/bin/`: `sekai-devices`, `sekai-games`, `sekai-sound`, `sekai-swipe`, `sekai-tabs-run`
- `~/.config/quickshell/sekai-tabs/`: `shell.qml`, `Devices.qml`, `DeviceState.qml`, `DeviceList.qml`, `Games.qml`, `GameState.qml`, `GameCover.qml`, `Chibi.qml`, `ChibiSprite.qml`, `chibi/`
- `~/.config/sekaipop/plugins/sekai-devices/`, `sekai-games/`: the bar entry. Show, hide or move it in Settings > Bar > Modules
- `~/.local/share/applications/sekai-devices.desktop`, `sekai-games.desktop`
- `~/.config/hypr/custom/sekai-extras.lua`, and one line in `custom/keybinds.lua` that loads it
- `~/.local/share/sekai-sounds/` (kept when you uninstall)
- `/etc/udev/rules.d/70-sekai-touchpad.rules`, only with `swipe on`

## Tested on

One laptop: Arch Linux, Hyprland 0.57 inside KWin, Quickshell 0.3.2. Hyprland on its own has not been tried. Removing drives has only been tested with simulated ones so far.

Tests: `tests/run.sh`

## License

[MIT](LICENSE) for the code; Miyu's artwork is CC BY 4.0, see above
