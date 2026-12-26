# sekaipop-extras

Small add-ons for [SekaiPop](https://github.com/Blapples/SekaiPop), a Hyprland + Quickshell desktop.

[Tiếng Việt](README.vi.md)

> Personal, unofficial project. Not affiliated with SekaiPop, SEGA or Colorful Palette. No game art or music is included.

![Window list with four sample windows](docs/window-list.png)

<img src="docs/devices.png" width="420" alt="Device panel with a sample USB drive and phone">

![Game hub with four sample games](docs/games.png)

![Care panel: memory, drives, open programs, cleaning](docs/care.png)

![Miyu: calm, dancing, asleep, too hot](docs/chibi.png)

*Sample windows, devices, games and numbers.*

## What you get

- **Window list**: Alt+Tab shows every window with a preview, across workspaces. A quick tap switches straight to the last window. Resting the pointer in the top-left corner opens it too.
- **Device panel**: plugging in a USB drive, memory card or Android phone shows a small card. Open a drive, remove it safely, browse a phone's files or mirror its screen.
- **Rescue card**: when a drive was pulled out while in use, it names who still holds on to it, checks the drive, mounts it again, and lists the files to look at.
- **Game hub**: your games as cards. Play, close, see download progress and time played. Game mode frees memory while you play.
- **Care**: which programs fill the memory, with a button to close them, one button to clean up, and a check that says why the network is slow.
- **Project board**: your git projects, what is not committed or pushed, one click to open them in your editor, a button to run them, and your week as a report.
- **Projector card**: plug in a projector or TV and your screen appears on it. Notifications hide, the computer stays awake, and you choose where the sound goes. Only for Hyprland running inside KWin.
- **Presenting tools**: a laser dot, a spotlight, drawing on the screen, a pause screen with a countdown, and a card to focus the projector. Also for a video call.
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
| Ctrl+Super+X | Care panel, also in the application menu |
| Ctrl+Super+P | Project board, also in the application menu |
| Ctrl+Super+H | Projector card |
| Ctrl+Super+L | Presenting: laser, then spotlight, then off |
| Ctrl+Super+B | Presenting: draw on the screen |
| Ctrl+Super+N | Presenting: pause screen |
| Ctrl+Super+C | Miyu on or off |
| Ctrl+Super+M | All sounds on or off |

## Drives and phones

- Nothing is mounted until you press Open, and nothing here can format or delete.
- If a drive is busy it stays connected, and the panel names the programs using it.
- A drive listed in `/etc/fstab`, or mounted outside `/run/media` and `/media`, counts as always connected and cannot be removed from the panel.
- Encrypted drives are shown but cannot be unlocked here.
- Phone files need Dolphin and kio-extras, and "File transfer" chosen on the phone. Mirroring needs scrcpy, android-tools, and USB debugging turned on.
- The panel follows your system language (English or Vietnamese). To choose, put `en` or `vi` in `~/.config/sekai-extras/lang`.

### Pulled out too early

Pull out a drive from `/etc/fstab` while a program uses it, and its folder keeps pointing at a drive that is gone. Plugging it in again does not help: you get "Input/output error" until every program lets go. A card then helps you out of it:

- It names who still holds on to the drive, and which file they had open for writing. **Close** asks a program to close; only if it stays open does it become **Force**, which needs a second press. A terminal is left to you: type `cd` there.
- **Check and mount again** lets go of the dead drive, has systemd check the real one, and mounts it. Your desktop asks for your password. Nothing is ever unmounted by force.
- Then it lists the files written in the two minutes before, because those are the ones that may be cut short or empty. That the drive was checked says nothing about what is inside your files: open them.
- If the check finds damage it will not repair by itself, the drive stays unmounted, and the card says so.
- A drive that nobody used lets go by itself, so there is no card. USB sticks opened from the panel are left to udisks. Btrfs and network folders are not covered.

## Projector or TV

- Only when Hyprland runs inside KWin, and with `kscreen-doctor` (package libkscreen). On its own, Hyprland handles screens itself and the card does nothing.
- Your screen is copied once, when the cable goes in. If you arrange the screens differently afterwards, that stays.
- **Adjust the picture** turns it upside down for a projector on the ceiling, swaps left and right for one behind the screen, and sets colours and brightness if KWin offers them for that connection. "Bright room" lifts the darker shades, "Film" makes the picture a little deeper and warmer. It is remembered for each projector and never touches the laptop screen.
- Sound stays where it was until you pick the projector. That choice is remembered for the next time, and the volume keys then control the projector.
- Unplugging puts notifications and sound back. What they were is written down first, so a crash or a power cut does not leave them changed: it is put right at the next login.
- Anything you change yourself in between is left alone.

### While you present

![Laser, spotlight, drawing and the pause screen over sample slides](docs/present.png)

- **Laser** and **Spotlight** follow your pointer. Clicks and keys go straight through to your slides.
- **Draw**: pen, arrow and box in four colours. Ctrl+Z takes back, C clears, the wheel sets the thickness, T hides the bar, Esc ends it and wipes the drawing. Your slides get no keys meanwhile.
- **Pause** covers the screen, black or with "Back at 15:10" and a countdown. It is not a lock: any click or Esc ends it.
- **Focus** shows a frame, a circle, grey steps and small text, to sharpen the picture and see whether its edges are cut off.
- To zoom in, use SekaiPop's own Super+= and Super+−; the laser and the spotlight go along.
- A projector shows a copy of your screen, so the audience sees everything you see. There are no private notes, no private clock, and the picture cannot be frozen while you do something else.
- They work without a projector too. Unplugging one ends the tool in use.
- Drawing comes from [Presenter Overlay](https://github.com/andreas-bylund/presenter-overlay) by Andreas Bylund (MIT, notice in `StageDraw.qml`), and so does the way the spotlight is cut out. Ideas from [Projecteur](https://github.com/gbin/Projecteur), [hyprlaser](https://github.com/dcaixinha/hyprlaser), [pdfpc](https://github.com/pdfpc/pdfpc) and [Present the Screen](https://github.com/akashanil-dev/omarchy-present).

## Game hub

Ctrl+Super+G shows your games as cards; the gamepad in the top bar shows the same list and the progress of a download.

- Finds Steam games, [An Anime Game Launcher](https://github.com/an-anime-team/an-anime-game-launcher), Sleepy Launcher and [rok-linux](https://github.com/JunCodera1/rok-linux) by itself.
- For the two launchers it opens the launcher's own window, so updates and settings are at hand.
- Says so when the drive a game is on is not connected, instead of letting its launcher fail.
- Counts the time played from now on, for each day (your week is on the project board; `~/.local/state/sekai-extras/playtime.json`).
- Keeps the computer from going to sleep by itself while a game runs or downloads. Closing the lid still puts it to sleep.
- Close asks twice, then ends the game. Unsaved progress is lost.
- **Game mode**, with a button in the hub, helps the game in front:
  - SekaiPop's video wallpaper is switched off while a game runs and returns 15 seconds after the last one ends. Even paused it holds a few hundred MB of video memory. After a crash or a power cut it returns at the next login.
  - If another game is still open when you start one, a small card asks whether to close it.
  - If the game begins to stutter because memory is short, or the graphics card's memory stays almost full (NVIDIA only), the card names the program that holds the most. It closes nothing by itself, never takes the keyboard, and stays quiet when there is nothing to close.

Your own picture: `~/.config/sekai-extras/covers/ID.png` (or jpg, webp). Your own games: `~/.config/sekai-extras/games.json`:

```json
[
  { "id": "my-game", "name": "My Game", "run": "/path/to/game --fullscreen", "exe": "game" },
  { "id": "steam-10", "hide": true }
]
```

`exe` is the program's file name, used to see that it is running. `sekai-games list` prints the ids.

## Care

Ctrl+Super+X shows memory, drives, heat and battery, the open programs by size, and what can be cleaned. The sign in the top bar lights up when memory is almost full.

![Processor page: the last five minutes, every thread, who keeps it busy](docs/care-processor.png)

![Page of a USB drive: state, speed, who uses it, big folders, permissions](docs/care-drive.png)

- **Close** asks a program to close, like its own close button, so it can still ask about unsaved work. Only if it stays open does the button become **Force**. Both need a second press.
- A program counts with everything it started: a browser with its tabs, a Windows game with Wine. The desktop itself is never offered.
- A game nobody has looked at for an hour gets a red frame, and Miyu mentions it.
- **Clean** empties only what is ticked, from a fixed list: picture previews, browser caches (only while that browser is closed), download caches of programming tools, and the trash. Nothing is cleaned by itself, and links are never followed.
- Left alone on purpose: the pacman cache (you need it to go back to an older package), shader caches (games stutter without them), and anything else in `~/.cache`.
- Press a tile or a program for its own page: the last five minutes as a line, every processor thread, who uses the memory, the processor or the video memory, battery health, network and drive speed, the parts and windows of a program.
- The page of the system drive measures the big files and folders in your home when you ask for it. It only looks.
- A plugged-in drive also shows its USB speed, errors, how long it has been connected, how much was written, and which of your programs still use it: look there before you pull it out.
- **Remove safely** unmounts a USB drive and switches it off, never by force: if one of your programs still uses it, it names the program. A drive listed in `/etc/fstab` was mounted by the system, so your desktop asks for your password first.
- Such a drive has two switches on its page: **mount it when plugged in** (a udev rule) and **remove it without a password** (a polkit rule). Each is one small file in `/etc` about that drive and your user only; turning the switch off deletes it (do that before you uninstall). The password goes to your desktop's own dialog, never to this program.
- The graphics card is shown for NVIDIA only.
- Costs almost nothing while closed: it reads two small files every 20 seconds. While a game runs it also measures the delay, see below.

### Why is the network slow?

![Network page: the check found crowded 2.4 GHz Wi-Fi](docs/care-network.png)

Press the network tile, then **Check now**. For about six seconds it looks at the Wi-Fi or cable, the router, the internet line and looking up names, and says in one sentence which of them is slow.

- A router that ignores pings is not blamed when everything behind it is fine. If this computer itself fills the line, it names the program.
- The chart shows the delay of the last five minutes; red marks are lost packets. It is also measured while a game runs, so after a stutter you can see whether it was the network.
- **Reconnect**, and **Use 5 GHz** when you are on the 2.4 GHz radio of a network that has both. Both ask first, because they cut the network for a few seconds. They need NetworkManager.
- What it sends: small packets to 1.1.1.1 (Cloudflare) and 8.8.8.8 (Google), made-up names below example.com to your own name server, and a request to `http://cp.cloudflare.com/generate_204`. Only while you check, while the network page is open, or (one packet to your router and one to 1.1.1.1 every three seconds) while a game runs. No speed test.

## Project board

Ctrl+Super+P lists your git projects, the one you worked on last first. Type to search, Enter opens the chosen one.

![Project board with sample projects](docs/projects.png)

![A sample project running, with its log](docs/projects-run.png)

![The week: commits and play time on each day, and a list for a report](docs/week.png)

- Red: commits that no remote has, or a project without a remote. Yellow: something not committed, or stashed. Teal: nothing waiting.
- Commits that were rebased or reworded after pushing are recognised by their content and not counted.
- Extra working folders (`git worktree`) are listed under their project.
- Opens in VS Code, VSCodium, Cursor, Zed, IntelliJ, Android Studio or PyCharm, whichever you have, and remembers your choice for each project. Also a terminal, the folder, or the page on GitHub.
- It never commits, pushes or fetches, so the numbers compare with your last `git fetch`.
- **Run** starts the project: npm, pnpm, yarn or bun scripts, Expo, Flutter, Spring Boot, Django, Cargo, Go or Docker Compose. The command is always shown first, and you can save your own. Nothing runs until you press the button (or Ctrl+Enter).
- While it runs you see its port, memory and log. The port opens in your browser. Stop ends everything it started, containers too.
- If it breaks, Miyu and a notification tell you, with the lines that say why. If its port was taken, you see by whom.
- Commands that need keys, such as `flutter run`, open in a terminal. The others run as a service of your own (`sekai-run-….service`): they survive a restart of the shell and end when you log out. Their output goes to the journal.
- **Ports** lists every open port, the program behind it, and whether other computers can reach it.
- **Week** shows your commits in each project and the time played on each day, for this week, last week, this month or any days up to a year. Only commits written with your git address count, on the day you wrote them; merges, stashes and rebased copies do not. Other addresses of yours: `{"emails": ["me@work.example"]}` in `projects.json`.
- **Copy report** puts those commits on the clipboard as a list, without prefixes such as `feat(shop):`. Untick a project to leave it out, or press its name to have only that one. In a terminal: `sekai-projects report 2026-12-21 2026-12-27`.
- Shows everything in `~/projects` and similar folders. In `~`, `~/Documents` and `~/Desktop` it shows only projects with commits of yours, or with none yet. More folders: `~/.config/sekai-extras/projects.json`, for example `{"folders": ["~/work"]}`.

## Miyu

A small friend at the bottom of the screen. Click to pat, drag and she runs along, right-click to send her away, Ctrl+Super+C to call her back.

- Dances while music plays, sleeps after 3 minutes without you (15 with music), sweats when the processor reaches 90 °C, gets hungry below 15% battery.
- Jumps for joy when a game has finished downloading.
- Reminds you on Sunday evening that you can look at your week.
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

- `~/.local/bin/`: `sekai-devices`, `sekai-games`, `sekai-care`, `sekai-net`, `sekai-projects`, `sekai-projector`, `sekai-sound`, `sekai-swipe`, `sekai-tabs-run`
- `~/.config/quickshell/sekai-tabs/`: the window list, the panels and Miyu
- `~/.config/sekaipop/plugins/sekai-devices/`, `sekai-games/`, `sekai-care/`, `sekai-projects/`: the bar entry. Show, hide or move it in Settings > Bar > Modules
- `~/.local/share/applications/sekai-devices.desktop`, `sekai-games.desktop`, `sekai-care.desktop`, `sekai-projects.desktop`
- `~/.config/hypr/custom/sekai-extras.lua`, and one line in `custom/keybinds.lua` that loads it
- `~/.local/share/sekai-sounds/` (kept when you uninstall)
- `~/.config/sekai-extras/projector.json`, your choices in the projector card, its colour files in `~/.local/share/sekai-extras/color/`, and while one is plugged in `~/.local/state/sekai-extras/projector.json`
- `/etc/udev/rules.d/70-sekai-touchpad.rules`, only with `swipe on`

## Tested on

One laptop: Arch Linux, Hyprland 0.57 inside KWin, Quickshell 0.3.2. Hyprland on its own has not been tried. Removing drives has only been tested with simulated ones so far, the rescue card with a virtual USB drive in a virtual machine, and **Reconnect** and **Use 5 GHz** only with a stand-in for NetworkManager. The projector card has only been tested with virtual screens and made-up sound outputs; those cannot show colours or brightness, so these two have not been seen on a real screen. The presenting tools were tested in a hidden session with sample slides, not in front of an audience.

Tests: `tests/run.sh`

## License

[MIT](LICENSE) for the code, including the drawing layer by Andreas Bylund; Miyu's artwork is CC BY 4.0, see above
