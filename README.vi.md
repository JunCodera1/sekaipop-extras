# sekaipop-extras

Vài món thêm cho [SekaiPop](https://github.com/Blapples/SekaiPop), giao diện desktop dùng Hyprland + Quickshell.

[English](README.md)

> Dự án cá nhân, không chính thức, không liên quan tới SekaiPop, SEGA hay Colorful Palette. Không kèm hình hay nhạc của game.

![Danh sách cửa sổ với bốn cửa sổ mẫu](docs/window-list.png)

<img src="docs/devices.png" width="420" alt="Bảng thiết bị với USB và điện thoại mẫu">

![Game Hub với bốn game mẫu](docs/games.png)

![Bảng Chăm máy: RAM, ổ đĩa, app đang mở, dọn dẹp](docs/care.png)

![Miyu: bình thường, nhảy, ngủ, nóng](docs/chibi.png)

*Cửa sổ, thiết bị, game và số liệu trong ảnh đều là mẫu.*

## Có gì

- **Danh sách cửa sổ**: Alt+Tab hiện mọi cửa sổ kèm hình xem trước, ở tất cả workspace. Bấm nhanh thì chuyển thẳng về cửa sổ trước đó. Để chuột ở góc trên bên trái cũng mở được.
- **Bảng thiết bị**: cắm USB, thẻ nhớ hoặc điện thoại Android thì hiện một thẻ nhỏ. Mở ổ, tháo an toàn, xem file hoặc chiếu màn hình điện thoại.
- **Thẻ cứu ổ**: ổ bị rút khi đang được dùng thì thẻ chỉ ra ai còn giữ nó, kiểm tra rồi gắn lại, và liệt kê các file nên xem lại.
- **Game Hub**: các game thành thẻ. Mở, đóng, xem tiến độ tải và giờ chơi. Chế độ game dọn bộ nhớ trong lúc bạn chơi.
- **Chăm máy**: app nào đang ngốn RAM, kèm nút tắt, một nút để dọn dẹp, và nút kiểm tra xem mạng chậm do đâu.
- **Bảng dự án**: các project git của bạn, cái nào chưa commit hay chưa đẩy, bấm một cái là mở bằng trình viết code, có nút để chạy, và tổng kết tuần để viết báo cáo.
- **Thẻ máy chiếu**: cắm máy chiếu hoặc TV là màn hình tự hiện lên. Thông báo được ẩn, máy không tự ngủ, và bạn chọn tiếng phát ở đâu. Chỉ dành cho Hyprland chạy trong KWin.
- **Công cụ trình chiếu**: chấm laser, rọi sáng, vẽ lên màn hình, màn hình nghỉ có đếm ngược, và bảng canh nét máy chiếu. Dùng được cả khi gọi video.
- **Miyu**, bạn chibi: ngủ khi bạn rời máy, nhảy theo nhạc, đổ mồ hôi khi máy nóng.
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
| Ctrl+Super+X | Bảng Chăm máy, cũng có trong menu ứng dụng |
| Ctrl+Super+P | Bảng dự án, cũng có trong menu ứng dụng |
| Ctrl+Super+H | Thẻ máy chiếu |
| Ctrl+Super+L | Trình chiếu: laser, rồi rọi sáng, rồi tắt |
| Ctrl+Super+B | Trình chiếu: vẽ lên màn hình |
| Ctrl+Super+N | Trình chiếu: màn hình nghỉ |
| Ctrl+Super+C | Bật/tắt Miyu |
| Ctrl+Super+M | Bật/tắt toàn bộ âm thanh |

## Ổ đĩa và điện thoại

- Chỉ mở ổ khi bạn bấm Mở, và không có chức năng nào format hay xóa.
- Ổ đang được dùng thì vẫn giữ kết nối, bảng sẽ ghi tên chương trình đang dùng.
- Ổ có trong `/etc/fstab`, hoặc được gắn ngoài `/run/media` và `/media`, được coi là gắn cố định và không tháo được từ bảng.
- Ổ mã hóa có hiện ra nhưng không mở khóa được ở đây.
- Xem file điện thoại cần Dolphin, kio-extras và chọn "Truyền tệp" trên máy. Chiếu màn hình cần scrcpy, android-tools và bật Gỡ lỗi USB.
- Bảng theo ngôn ngữ hệ thống (Anh hoặc Việt). Muốn chọn thì ghi `en` hoặc `vi` vào `~/.config/sekai-extras/lang`.

### Ổ bị rút ngang

Rút một ổ có trong `/etc/fstab` khi còn chương trình dùng nó thì thư mục của ổ vẫn trỏ tới ổ đã mất. Cắm lại cũng không hết: cứ báo "Input/output error" cho tới khi mọi chương trình nhả ra. Lúc đó một thẻ sẽ hiện lên giúp bạn:

- Thẻ nêu tên chương trình còn giữ ổ và file nào đang mở để ghi. **Đóng** là nhờ chương trình tự đóng; chỉ khi nó không chịu mới có **Buộc đóng**, và phải bấm hai lần. Terminal thì bạn tự gõ `cd`.
- **Kiểm tra và gắn lại** gỡ ổ đã mất, để systemd kiểm tra ổ thật rồi gắn lại. Màn hình sẽ hỏi mật khẩu của bạn. Không bao giờ gỡ kiểu ép buộc.
- Sau đó thẻ liệt kê các file ghi trong hai phút trước lúc rút, vì chúng có thể bị cụt hoặc rỗng. Kiểm tra ổ không nói lên nội dung file còn nguyên hay không: hãy mở thử.
- Nếu ổ có lỗi mà bước kiểm tra không tự sửa, ổ sẽ không được gắn lại và thẻ báo rõ.
- Ổ không ai dùng thì hệ thống tự gỡ nên không có thẻ. USB mở từ bảng thiết bị do udisks lo. Chưa hỗ trợ Btrfs và thư mục mạng.

## Máy chiếu hoặc TV

- Chỉ dùng được khi Hyprland chạy trong KWin và có `kscreen-doctor` (gói libkscreen). Chạy trực tiếp thì Hyprland tự lo màn hình, thẻ này không làm gì.
- Màn hình được chiếu một lần lúc cắm dây. Sau đó bạn tự sắp xếp khác đi thì được giữ nguyên.
- **Chỉnh hình** để lật ngược khi máy treo trần, đổi trái phải khi chiếu từ sau màn, chỉnh kiểu màu và độ sáng nếu KWin hỗ trợ cổng đó. "Phòng sáng" làm rõ vùng tối, "Xem phim" cho hình đậm và ấm hơn một chút. Được nhớ riêng cho từng máy chiếu và không đụng tới màn hình laptop.
- Tiếng vẫn phát ở chỗ cũ cho tới khi bạn chọn máy chiếu. Lựa chọn này được nhớ cho lần sau, và lúc đó phím âm lượng chỉnh tiếng của máy chiếu.
- Rút dây thì thông báo và âm thanh về như cũ. Trạng thái cũ được ghi lại trước, nên máy treo hay mất điện cũng không sao: lần đăng nhập sau sẽ được trả lại.
- Những gì bạn tự đổi trong lúc đó thì không bị đụng tới.

### Khi đang trình chiếu

![Laser, rọi sáng, vẽ và màn hình nghỉ trên trang chiếu mẫu](docs/present.png)

- **Laser** và **Rọi sáng** đi theo con trỏ. Bấm chuột và gõ phím vẫn tới thẳng trang chiếu.
- **Vẽ**: bút, mũi tên, khung với bốn màu. Ctrl+Z hoàn tác, C xóa hết, lăn chuột chỉnh độ dày, T ẩn thanh, Esc kết thúc và xóa nét vẽ. Trong lúc vẽ, trang chiếu không nhận phím.
- **Nghỉ** che màn hình: đen hẳn, hoặc có "Quay lại lúc 15:10" và đếm ngược. Đây không phải khóa máy: bấm chuột hoặc Esc là hết.
- **Canh nét** hiện khung viền, vòng tròn, các mức xám và chữ nhỏ, để lấy nét và xem hình có bị cắt mép không.
- Muốn phóng to thì dùng Super+= và Super+− có sẵn của SekaiPop; laser và rọi sáng phóng theo.
- Máy chiếu chép nguyên màn hình của bạn, nên người xem thấy mọi thứ bạn thấy. Vì vậy không có ghi chú riêng, đồng hồ riêng, và không giữ yên hình được khi bạn làm việc khác.
- Không cắm máy chiếu vẫn dùng được. Rút máy chiếu thì công cụ đang mở tự tắt.
- Phần vẽ và cách khoét vòng sáng lấy từ [Presenter Overlay](https://github.com/andreas-bylund/presenter-overlay) của Andreas Bylund (MIT, ghi công trong `StageDraw.qml`). Ý tưởng từ [Projecteur](https://github.com/gbin/Projecteur), [hyprlaser](https://github.com/dcaixinha/hyprlaser), [pdfpc](https://github.com/pdfpc/pdfpc) và [Present the Screen](https://github.com/akashanil-dev/omarchy-present).

## Game Hub

Ctrl+Super+G hiện các game thành thẻ; nút tay cầm trên thanh trên cùng hiện cùng danh sách và tiến độ tải.

- Tự tìm game Steam, [An Anime Game Launcher](https://github.com/an-anime-team/an-anime-game-launcher), Sleepy Launcher và [rok-linux](https://github.com/JunCodera1/rok-linux).
- Với hai launcher trên, nó mở cửa sổ launcher để bạn cập nhật và chỉnh cài đặt được.
- Báo khi ổ chứa game chưa kết nối, thay vì để launcher báo lỗi.
- Đếm giờ chơi theo từng ngày kể từ lúc cài (xem trong mục Tuần của Bảng dự án; `~/.local/state/sekai-extras/playtime.json`).
- Không cho máy tự ngủ khi đang chơi hoặc đang tải. Gập máy thì máy vẫn ngủ.
- Nút Close hỏi lại một lần rồi mới đóng game. Phần chưa lưu sẽ mất.
- **Chế độ game**, có nút bật tắt trong bảng, dọn chỗ cho game đang chơi:
  - Hình nền động của SekaiPop tắt khi có game chạy và trở lại 15 giây sau khi game cuối cùng đóng. Dù đang tạm dừng, nó vẫn giữ vài trăm MB bộ nhớ card. Máy treo hay mất điện giữa chừng thì lần đăng nhập sau nó tự trở lại.
  - Mở game mới mà game cũ còn chạy thì một thẻ nhỏ ở góc hỏi có đóng game cũ không.
  - Khi game bắt đầu khựng vì thiếu RAM, hoặc bộ nhớ card gần đầy kéo dài (chỉ NVIDIA), thẻ nói app nào đang giữ nhiều nhất. Thẻ không tự đóng gì, không chiếm bàn phím, và im lặng khi không có gì để đóng.

Ảnh bìa riêng: `~/.config/sekai-extras/covers/ID.png` (hoặc jpg, webp). Thêm game: `~/.config/sekai-extras/games.json`:

```json
[
  { "id": "my-game", "name": "My Game", "run": "/path/to/game --fullscreen", "exe": "game" },
  { "id": "steam-10", "hide": true }
]
```

`exe` là tên file chương trình, dùng để biết game đang chạy. `sekai-games list` in ra các id.

## Chăm máy

Ctrl+Super+X hiện RAM, ổ đĩa, nhiệt độ, pin, các app đang mở xếp theo độ nặng, và những gì dọn được. Nút trên thanh trên cùng sáng lên khi RAM sắp đầy.

![Trang CPU: năm phút gần nhất, từng luồng, ai đang dùng](docs/care-processor.png)

![Trang của ổ USB: tình trạng, tốc độ, ai đang dùng, thư mục lớn, quyền](docs/care-drive.png)

- **Tắt** là yêu cầu app đóng lại, giống nút đóng của nó, nên app vẫn kịp hỏi lưu bài. Chỉ khi app không chịu đóng thì nút mới đổi thành **Ép tắt**. Cả hai đều phải bấm hai lần.
- Mỗi app được tính cùng mọi thứ nó mở ra: trình duyệt với các tab, game Windows với Wine. Các phần của màn hình không bao giờ có nút tắt.
- Game một tiếng không ai ngó tới sẽ có viền đỏ, và Miyu nhắc bạn.
- **Dọn** chỉ xóa mục được chọn, trong một danh sách cố định: ảnh xem trước, cache trình duyệt (chỉ khi trình duyệt đó đang tắt), cache tải về của công cụ lập trình, và thùng rác. Không tự dọn gì, và không bao giờ đi theo liên kết.
- Cố ý không đụng tới: cache của pacman (cần để quay về bản cũ), cache shader (thiếu thì game giật), và mọi thứ khác trong `~/.cache`.
- Bấm vào một ô hoặc một app để xem trang riêng: biểu đồ năm phút gần nhất, từng luồng CPU, ai đang dùng RAM, CPU hay bộ nhớ đồ họa, độ bền pin, tốc độ mạng và ổ đĩa, các tiến trình và cửa sổ của app.
- Trang ổ hệ thống đo các file và thư mục lớn trong thư mục nhà khi bạn bấm. Nó chỉ xem.
- Ổ cắm ngoài còn hiện tốc độ USB, số lỗi, đã cắm bao lâu, đã ghi bao nhiêu, và app nào của bạn còn đang dùng nó: xem ở đây trước khi rút.
- **Tháo an toàn** gỡ ổ USB rồi tắt nguồn nó, không bao giờ ép: còn app nào của bạn đang dùng thì nó nói tên. Ổ ghi trong `/etc/fstab` do hệ thống gắn, nên màn hình sẽ hỏi mật khẩu của bạn trước.
- Trang của ổ như vậy có hai công tắc: **tự gắn khi cắm vào** (một luật udev) và **tháo không cần mật khẩu** (một luật polkit). Mỗi cái là một file nhỏ trong `/etc`, chỉ cho ổ đó và tài khoản của bạn; tắt công tắc là xóa file (nên tắt trước khi gỡ cài đặt). Mật khẩu chỉ đi vào khung của hệ thống, chương trình này không thấy.
- Card đồ họa chỉ hiện với NVIDIA.
- Lúc không mở thì gần như không tốn gì: chỉ đọc hai file nhỏ mỗi 20 giây. Lúc chơi game thì nó còn đo độ trễ mạng, xem bên dưới.

### Mạng chậm do đâu?

![Trang Mạng: Wi-Fi 2.4 GHz đang nghẽn](docs/care-network.png)

Bấm vào ô Mạng, rồi bấm **Kiểm tra**. Trong khoảng sáu giây nó đo Wi-Fi hoặc dây mạng, router, đường Internet và việc tra tên miền, rồi nói bằng một câu là chậm ở đâu.

- Router không trả lời ping thì không bị đổ lỗi nếu mọi thứ phía sau vẫn tốt. Nếu chính máy này đang chiếm hết đường truyền thì nó nêu tên chương trình.
- Biểu đồ cho thấy độ trễ trong năm phút gần nhất, vạch đỏ là gói bị mất. Lúc chơi game nó cũng đo, nên vừa bị giật là xem được có phải do mạng không.
- **Kết nối lại**, và **Dùng 5 GHz** khi bạn đang ở băng tần 2.4 GHz của mạng có cả hai. Cả hai đều hỏi lại trước, vì mạng sẽ ngắt vài giây. Cần có NetworkManager.
- Những gì nó gửi đi: vài gói nhỏ tới 1.1.1.1 (Cloudflare) và 8.8.8.8 (Google), vài tên bịa dưới example.com tới máy chủ tên miền của bạn, và một yêu cầu tới `http://cp.cloudflare.com/generate_204`. Chỉ gửi khi bạn bấm kiểm tra, khi trang Mạng đang mở, hoặc khi đang chơi game (ba giây một gói tới router và một gói tới 1.1.1.1). Không đo tốc độ tải.

## Bảng dự án

Ctrl+Super+P liệt kê các project git, cái vừa làm gần đây nhất đứng đầu. Gõ để tìm, Enter để mở.

![Bảng dự án với các project mẫu](docs/projects.png)

![Một project mẫu đang chạy, kèm log](docs/projects-run.png)

![Tuần: commit và giờ chơi theo từng ngày, kèm danh sách để viết báo cáo](docs/week.png)

- Đỏ: có commit chưa kho trên mạng nào có, hoặc project chưa có kho trên mạng. Vàng: có thứ chưa commit hoặc đang stash. Xanh: không còn gì dở dang.
- Commit đã đẩy rồi mới rebase hay sửa lời nhắn thì được nhận ra theo nội dung và không bị đếm.
- Các thư mục phụ (`git worktree`) nằm chung với project của nó.
- Mở bằng VS Code, VSCodium, Cursor, Zed, IntelliJ, Android Studio hoặc PyCharm, tùy máy có gì, và nhớ lựa chọn cho từng project. Có cả terminal, thư mục và trang GitHub.
- Không bao giờ commit, đẩy hay fetch, nên các con số so với lần `git fetch` gần nhất của bạn.
- **Chạy** khởi động project: script npm, pnpm, yarn hoặc bun, Expo, Flutter, Spring Boot, Django, Cargo, Go hoặc Docker Compose. Lệnh luôn hiện ra trước, và bạn lưu được lệnh của riêng mình. Không có gì chạy khi bạn chưa bấm nút (hoặc Ctrl+Enter).
- Khi đang chạy, bảng hiện cổng, RAM và log. Bấm vào cổng để mở trình duyệt. Dừng là tắt hết những gì nó đã mở, kể cả container.
- Nếu bị lỗi, Miyu và một thông báo sẽ cho biết, kèm mấy dòng nói lý do. Nếu cổng bị chiếm thì hiện ra ai đang giữ.
- Lệnh cần bấm phím, như `flutter run`, mở trong terminal. Các lệnh khác chạy như một dịch vụ của riêng bạn (`sekai-run-….service`): vẫn sống khi khởi động lại shell và tắt khi đăng xuất. Log nằm trong journal.
- **Cổng** liệt kê mọi cổng đang mở, chương trình đứng sau, và máy khác có vào được không.
- **Tuần** cho thấy commit của bạn ở từng project và giờ chơi game theo từng ngày: tuần này, tuần trước, tháng này, hoặc khoảng ngày bất kỳ tới một năm. Chỉ tính commit viết bằng địa chỉ git của bạn, vào đúng ngày bạn viết; không tính merge, stash và bản sao do rebase. Nếu bạn có địa chỉ khác: thêm `{"emails": ["me@work.example"]}` vào `projects.json`.
- **Chép báo cáo** chép các commit đó thành danh sách, bỏ những tiền tố như `feat(shop):`. Bỏ tick để không đưa một project vào, hoặc bấm vào tên để chỉ lấy project đó. Trong terminal: `sekai-projects report 2026-12-21 2026-12-27`.
- Hiện mọi thứ trong `~/projects` và các thư mục tương tự. Ở `~`, `~/Documents` và `~/Desktop` thì chỉ hiện project có commit của bạn, hoặc chưa có commit nào. Thêm thư mục: `~/.config/sekai-extras/projects.json`, ví dụ `{"folders": ["~/work"]}`.

## Miyu

Một bạn nhỏ đứng ở mép dưới màn hình. Bấm để xoa đầu, kéo thì bạn ấy chạy theo, chuột phải để cho đi nghỉ, Ctrl+Super+C để gọi lại.

- Nhảy khi có nhạc, ngủ khi bạn rời máy 3 phút (15 phút nếu có nhạc), đổ mồ hôi khi CPU tới 90 °C, đói khi pin dưới 15%.
- Nhảy lên reo mừng khi một game tải xong.
- Tối Chủ nhật nhắc bạn xem lại tuần vừa rồi.
- Tự ẩn khi có cửa sổ toàn màn hình, và chỉ đổi hình vài lần mỗi giây: khoảng 0,2% một nhân CPU lúc đứng yên, 1% lúc nhảy.

**Hình vẽ**: Miyu Codex Pet của Ryu JaeHyun, lấy từ [codex-chibi-girl-pets](https://github.com/springtiger07/codex-chibi-girl-pets), giữ nguyên bản, giấy phép [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). Giấy phép MIT của kho này không áp dụng cho hình.

Đổi nhân vật: bộ đó còn mười một bạn nữa. Lưu `spritesheet.webp` của bạn đó vào `~/.config/sekai-extras/chibi/` rồi đăng nhập lại. Hoặc dùng ảnh lẻ tên `calm`, `sleep`, `dance`, `hot`, `hungry`, `happy`, `wave` (png, gif, webp, jpg hoặc svg), bắt buộc có `calm`. Cỡ: `size` trong `~/.config/sekai-extras/chibi.json`.

## Âm thanh

Âm thanh mặc định được tạo ngay trên máy bạn bằng [tools/make-sounds.py](tools/make-sounds.py).
Muốn dùng tiếng riêng thì đặt file như `open.ogg` vào `~/Music/sekai-sounds`. Các tên: `login open close workspace notify screenshot plug unplug device device-off on`.

```bash
sekai-sound play notify
sekai-sound mute close          # hoặc: unmute close
```

## Các file được thêm

- `~/.local/bin/`: `sekai-devices`, `sekai-games`, `sekai-care`, `sekai-net`, `sekai-projects`, `sekai-projector`, `sekai-sound`, `sekai-swipe`, `sekai-tabs-run`
- `~/.config/quickshell/sekai-tabs/`: danh sách cửa sổ, các bảng và Miyu
- `~/.config/sekaipop/plugins/sekai-devices/`, `sekai-games/`, `sekai-care/`, `sekai-projects/`: nút trên thanh. Hiện, ẩn hoặc đổi chỗ trong Settings > Bar > Modules
- `~/.local/share/applications/sekai-devices.desktop`, `sekai-games.desktop`, `sekai-care.desktop`, `sekai-projects.desktop`
- `~/.config/hypr/custom/sekai-extras.lua`, và một dòng trong `custom/keybinds.lua` để nạp nó
- `~/.local/share/sekai-sounds/` (giữ lại khi gỡ)
- `~/.config/sekai-extras/projector.json`, lựa chọn của bạn trong thẻ máy chiếu, các file màu trong `~/.local/share/sekai-extras/color/`, và khi đang cắm thì có thêm `~/.local/state/sekai-extras/projector.json`
- `/etc/udev/rules.d/70-sekai-touchpad.rules`, chỉ khi `swipe on`

## Đã thử trên

Một laptop: Arch Linux, Hyprland 0.57 bên trong KWin, Quickshell 0.3.2. Chưa thử Hyprland chạy trực tiếp. Phần tháo ổ mới thử với ổ giả lập, phần cứu ổ mới thử bằng USB ảo trong máy ảo; **Kết nối lại** và **Dùng 5 GHz** mới thử với NetworkManager giả. Thẻ máy chiếu mới thử với màn hình ảo và loa giả; màn hình ảo không có màu và độ sáng để chỉnh, nên hai phần này chưa được xem trên màn hình thật. Công cụ trình chiếu được thử trong một phiên ẩn với trang mẫu, chưa thử trước người xem.

Kiểm tra: `tests/run.sh`

## Giấy phép

[MIT](LICENSE) cho phần mã, gồm cả lớp vẽ của Andreas Bylund; hình Miyu theo CC BY 4.0, xem ở trên
