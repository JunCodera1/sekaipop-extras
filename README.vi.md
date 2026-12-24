# sekaipop-extras

Vài món thêm cho [SekaiPop](https://github.com/Blapples/SekaiPop), giao diện desktop dùng Hyprland + Quickshell.

[English](README.md)

> Dự án cá nhân, không chính thức, không liên quan tới SekaiPop, SEGA hay Colorful Palette. Không kèm hình hay nhạc của game.

![Danh sách cửa sổ với bốn cửa sổ mẫu](docs/window-list.png)

<img src="docs/devices.png" width="420" alt="Bảng thiết bị với USB và điện thoại mẫu">

![Game Hub với bốn game mẫu](docs/games.png)

*Cửa sổ, thiết bị và game trong ảnh là mẫu.*

## Có gì

- **Danh sách cửa sổ**: Alt+Tab hiện mọi cửa sổ kèm hình xem trước, ở tất cả workspace. Bấm nhanh thì chuyển thẳng về cửa sổ trước đó. Để chuột ở góc trên bên trái cũng mở được.
- **Bảng thiết bị**: cắm USB, thẻ nhớ hoặc điện thoại Android thì hiện một thẻ nhỏ. Mở ổ, tháo an toàn, xem file hoặc chiếu màn hình điện thoại.
- **Game Hub**: các game thành thẻ. Mở, đóng, xem tiến độ tải và giờ chơi.
- **Âm thanh** khi đăng nhập, mở/đóng cửa sổ, đổi workspace, có thông báo, chụp màn hình, cắm/rút thiết bị và sạc. Tự im khi đang chơi game hoặc xem toàn màn hình.
- **Vuốt 3 ngón** (tùy chọn): trái/phải đổi workspace, lên mở danh sách, xuống đóng. Chỉ dành cho Hyprland chạy *bên trong* trình quản lý khác như KWin; chạy trực tiếp thì SekaiPop đã có sẵn cử chỉ.

## Cài

Cần SekaiPop với cấu hình Lua của Hyprland (0.55 trở lên).

```bash
git clone https://github.com/JunCodera1/sekaipop-extras.git
cd sekaipop-extras
./install.sh check      # xem còn thiếu gì
./install.sh
```

Đăng xuất rồi vào lại. Cập nhật: `git pull` rồi chạy lại `./install.sh`. Gỡ: `./install.sh uninstall`.

Vuốt 3 ngón, chỉ bật khi cần:

```bash
sudo ./install.sh swipe on      # tắt bằng: swipe off
```

Lệnh này thêm một quy tắc udev cho người đang ngồi tại máy đọc bàn rê. Khi đó mọi chương trình bạn chạy cũng đọc được chuyển động trên bàn rê. Bàn phím không bị ảnh hưởng.

## Phím

| Phím | Tác dụng |
|---|---|
| Alt+Tab, Alt+Shift+Tab | Danh sách cửa sổ, tới hoặc lùi; thả Alt để chuyển |
| Mũi tên, Enter, Esc | Di chuyển, chọn, đóng khi mở danh sách từ góc màn hình |
| Ctrl+Super+D | Bảng thiết bị, cũng có trong menu ứng dụng với tên "Thiết bị" |
| Nút USB trên thanh trên | Các thiết bị đó, trong thẻ thả xuống dưới thanh |
| Ctrl+Super+G | Game Hub, cũng có trong menu ứng dụng |
| Ctrl+Super+M | Bật/tắt toàn bộ âm thanh |

## Ổ đĩa và điện thoại

- Chỉ mở ổ khi bạn bấm Mở, và không có chức năng nào format hay xóa.
- Ổ đang được dùng thì vẫn giữ kết nối, bảng sẽ ghi tên chương trình đang dùng.
- Ổ có trong `/etc/fstab`, hoặc được gắn ngoài `/run/media` và `/media`, được coi là gắn cố định và không tháo được từ bảng.
- Ổ mã hóa có hiện ra nhưng không mở khóa được ở đây.
- Xem file điện thoại cần Dolphin, kio-extras và chọn "Truyền tệp" trên máy. Chiếu màn hình cần scrcpy, android-tools và bật Gỡ lỗi USB.
- Bảng theo ngôn ngữ hệ thống (Anh hoặc Việt). Muốn chọn thì ghi `en` hoặc `vi` vào `~/.config/sekai-extras/lang`.

## Game Hub

Ctrl+Super+G hiện các game thành thẻ; nút tay cầm trên thanh trên cùng hiện cùng danh sách và tiến độ tải.

- Tự tìm game Steam, [An Anime Game Launcher](https://github.com/an-anime-team/an-anime-game-launcher), Sleepy Launcher và [rok-linux](https://github.com/JunCodera1/rok-linux).
- Với hai launcher trên, nó mở cửa sổ launcher để bạn cập nhật và chỉnh cài đặt được.
- Báo khi ổ chứa game chưa kết nối, thay vì để launcher báo lỗi.
- Đếm giờ chơi kể từ lúc cài (`~/.local/state/sekai-extras/playtime.json`).
- Không cho máy tự ngủ khi đang chơi hoặc đang tải. Gập máy thì máy vẫn ngủ.
- Nút Close hỏi lại một lần rồi mới đóng game. Phần chưa lưu sẽ mất.

Ảnh bìa riêng: `~/.config/sekai-extras/covers/ID.png` (hoặc jpg, webp). Thêm game: `~/.config/sekai-extras/games.json`:

```json
[
  { "id": "my-game", "name": "My Game", "run": "/path/to/game --fullscreen", "exe": "game" },
  { "id": "steam-10", "hide": true }
]
```

`exe` là tên file chương trình, dùng để biết game đang chạy. `sekai-games list` in ra các id.

## Âm thanh

Âm thanh mặc định được tạo ngay trên máy bạn bằng [tools/make-sounds.py](tools/make-sounds.py).
Muốn dùng tiếng riêng thì đặt file như `open.ogg` vào `~/Music/sekai-sounds`. Các tên: `login open close workspace notify screenshot plug unplug device device-off on`.

```bash
sekai-sound play notify
sekai-sound mute close          # hoặc: unmute close
```

## Các file được thêm

- `~/.local/bin/`: `sekai-devices`, `sekai-games`, `sekai-sound`, `sekai-swipe`, `sekai-tabs-run`
- `~/.config/quickshell/sekai-tabs/`: `shell.qml`, `Devices.qml`, `DeviceState.qml`, `DeviceList.qml`
- `~/.config/sekaipop/plugins/sekai-devices/`, `sekai-games/`: nút trên thanh. Hiện, ẩn hoặc đổi chỗ trong Settings > Bar > Modules
- `~/.local/share/applications/sekai-devices.desktop`, `sekai-games.desktop`
- `~/.config/hypr/custom/sekai-extras.lua`, và một dòng trong `custom/keybinds.lua` để nạp nó
- `~/.local/share/sekai-sounds/` (giữ lại khi gỡ)
- `/etc/udev/rules.d/70-sekai-touchpad.rules`, chỉ khi `swipe on`

## Đã thử trên

Một laptop: Arch Linux, Hyprland 0.57 bên trong KWin, Quickshell 0.3.2. Chưa thử Hyprland chạy trực tiếp. Phần tháo ổ mới thử với ổ giả lập.

Kiểm tra: `tests/run.sh`

## Giấy phép

[MIT](LICENSE)
