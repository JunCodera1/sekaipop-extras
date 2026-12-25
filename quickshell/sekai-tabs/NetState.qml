// Where the network is slow. The delay is measured while the network page is open and while a game runs, so
// that after a stutter you can see whether it was the network. All the work is done by ~/.local/bin/sekai-net.
import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: root
    readonly property string helper: Quickshell.env("SEKAI_NET") || Quickshell.env("HOME") + "/.local/bin/sekai-net"
    property bool looking: false     // the network page is open
    property bool playing: false     // a game runs
    property bool vi: false
    property var router: []          // milliseconds, one every 3 s; -1: lost, null: not measured
    property var away: []
    property real last: 0            // when the newest value came
    property var found: null         // what the last check said
    property bool failed: false
    property string sure: ""         // what was pressed once: reconnect or fast
    property string busy: ""
    property string result: ""
    property bool resultBad: false
    readonly property bool checking: checker.running

    readonly property var words: ({
        title: ["Where is it slow?", "Chậm ở đâu?"], check: ["Check now", "Kiểm tra"], recheck: ["Check again", "Kiểm tra lại"], checking: ["Measuring, about 6 seconds…", "Đang đo, khoảng 6 giây…"], intro: ["Finds out whether the Wi-Fi, the router, the internet line or looking up names is slow.", "Tìm xem chậm do Wi-Fi, router, đường Internet hay do tra tên miền."],
        delay: ["Delay", "Độ trễ"], router: ["Router", "Router"], away: ["Internet", "Internet"], lost: ["lost", "mất gói"], gamenote: ["The delay is also measured while a game runs: after a stutter, look here.", "Độ trễ cũng được đo lúc chơi game: vừa bị giật thì vào đây xem."],
        wifi: ["Wi-Fi", "Wi-Fi"], wire: ["Cable", "Dây mạng"], tunnel: ["VPN", "VPN"], names: ["Looking up names", "Tra tên miền"], noanswer: ["no answer", "không trả lời"], noping: ["does not answer pings", "không trả lời ping"],
        loses: ["%1% lost", "mất %1%"], swings: ["swings by %1 ms", "dao động %1 ms"], again: ["%1% sent twice", "%1% phải gửi lại"], ownserver: ["asks the router", "hỏi router"], tailscale: ["asks Tailscale", "hỏi Tailscale"], asks: ["asks %1", "hỏi %1"],
        good: ["The network is fine", "Mạng đang tốt"], good2: ["If something is slow now, it is the other side or this computer.", "Nếu vẫn chậm thì do phía bên kia hoặc do máy này."],
        faint: ["Fine now, but the Wi-Fi is weak", "Đang ổn, nhưng sóng Wi-Fi yếu"], faint2: ["Closer to the router it will be steadier.", "Lại gần router thì sẽ ổn định hơn."],
        silent: ["The internet works", "Internet vẫn vào được"], silent2: ["This network does not let pings through, so the delay cannot be judged.", "Mạng này chặn ping nên không đánh giá được độ trễ."],
        weak: ["The Wi-Fi is too weak here", "Sóng Wi-Fi ở đây quá yếu"], weak2: ["Move closer to the router, or use a cable.", "Lại gần router hơn, hoặc cắm dây mạng."],
        crowded: ["The 2.4 GHz Wi-Fi is crowded", "Wi-Fi 2.4 GHz đang nghẽn"], crowded2: ["Neighbours and Bluetooth share it. 5 GHz is usually better.", "Hàng xóm và Bluetooth dùng chung băng tần này. 5 GHz thường tốt hơn."],
        air: ["The Wi-Fi is uneven", "Wi-Fi đang chập chờn"], air2: ["The way to the router is already slow. Reconnecting may help, or restarting the router.", "Từ máy tới router đã chậm. Thử kết nối lại, hoặc khởi động lại router."],
        routerslow: ["The router is slow", "Router đang chậm"], routerslow2: ["The way to it is already slow, by cable. Restarting it may help.", "Cắm dây mà tới router đã chậm. Thử khởi động lại router."],
        uneven: ["Fine, but the Wi-Fi is a little uneven", "Ổn, nhưng Wi-Fi hơi chập chờn"], uneven2: ["Pages will not notice, a game may. A cable or a spot closer to the router is steadier.", "Lướt web không thấy, chơi game có thể thấy. Cắm dây hoặc lại gần router thì đều hơn."], near2: ["Pages will not notice, a game may. The signal is strong, so only a cable is steadier.", "Lướt web không thấy, chơi game có thể thấy. Sóng đã mạnh sẵn, muốn đều hơn thì cắm dây."],
        line: ["The internet line is slow", "Đường Internet đang chậm"], line2: ["Your Wi-Fi and router are not to blame. Somebody else at home may be downloading, or it is the provider.", "Không phải do Wi-Fi hay router. Có thể ai đó trong nhà đang tải, hoặc do nhà mạng."],
        busyline: ["This computer is using the line", "Máy này đang chiếm đường truyền"], busyline2: ["↓ %1  ↑ %2. Pause it and check again.", "↓ %1  ↑ %2. Tạm dừng rồi kiểm tra lại."],
        namesslow: ["Looking up names is slow", "Tra tên miền chậm"], namesslow2: ["Pages start late and then load normally. Reconnecting may help.", "Trang web mở chậm lúc đầu rồi tải bình thường. Thử kết nối lại."],
        namesdown: ["Names cannot be looked up", "Không tra được tên miền"], namesdown2: ["The line works, but no name server answers. Reconnecting may help.", "Đường truyền vẫn chạy nhưng máy chủ tên miền không trả lời. Thử kết nối lại."],
        noline: ["No internet behind the router", "Router không có Internet"], noline2: ["Your connection to the router works. Restart the router or ask the provider.", "Máy vẫn nối được tới router. Khởi động lại router hoặc hỏi nhà mạng."],
        norouter: ["The router does not answer", "Router không trả lời"], norouter2: ["Connected, but nothing gets through. Reconnect first.", "Đã nối nhưng không gửi được gì. Thử kết nối lại trước."],
        portal: ["This network wants you to sign in", "Mạng này cần đăng nhập"], portal2: ["Open its page and sign in there.", "Mở trang của mạng rồi đăng nhập ở đó."],
        offline: ["Not connected", "Chưa có mạng"], offline2: ["Reconnect, or choose a network by hand.", "Bấm kết nối lại, hoặc tự chọn một mạng."], broken: ["The check did not work", "Không kiểm tra được"],
        reconnect: ["Reconnect", "Kết nối lại"], fast: ["Use 5 GHz", "Dùng 5 GHz"], signin: ["Open its page", "Mở trang đó"], sure: ["Cut the network briefly?", "Ngắt mạng vài giây nhé?"], connecting: ["Connecting…", "Đang kết nối…"], warning: ["Games and downloads notice it.", "Game và file đang tải sẽ bị ngắt."],
        failed: ["Could not connect again. Choose the network by hand.", "Không kết nối lại được. Thử tự chọn mạng nhé."], connected: ["Connected again", "Đã kết nối lại"], unmanaged: ["NetworkManager does not run this connection", "NetworkManager không quản lý kết nối này"], nofast: ["No 5 GHz signal of this network any more", "Không còn thấy sóng 5 GHz của mạng này"]
    })
    function t(key, a, b) { return (words[key] ?? words.broken)[vi ? 1 : 0].replace("%1", () => a ?? "").replace("%2", () => b ?? "") }
    function size(n) { return n < 1e6 ? Math.round(n / 1e3) + " KB/s" : (n / 1e6).toFixed(1) + " MB/s" }
    function ms(v) { return v === null || v === undefined ? "–" : v < 0 ? t("lost") : (v < 10 ? v.toFixed(1) : Math.round(v)) + " ms" }

    readonly property string code: found?.code ?? ""
    readonly property bool bad: !["", "good", "silent", "faint", "uneven"].includes(code)
    readonly property string verdict: failed ? t("broken") : code ? t({ router: "routerslow", busy: "busyline" }[code] ?? code) + (code === "busy" && found.who ? ": " + found.who : "") : ""
    readonly property string advice: failed || !code ? "" : t(({ router: "routerslow", busy: "busyline", uneven: found.link.level >= -60 ? "near" : "uneven" }[code] ?? code) + "2", size(found.down ?? 0), size(found.up ?? 0))
    // the way out, step by step: { name, value, note, state }
    readonly property var steps: {
        if (!found || code === "offline") return []
        const l = found.link, s = found.steps, list = [], loss = p => [p.lost ? t("loses", p.lost) : "", t("swings", p.swing < 10 ? p.swing : Math.round(p.swing))].filter(x => x).join(" · ")
        list.push({ name: t(l.kind), value: l.kind === "wifi" ? !l.level ? "" : Math.max(0, Math.min(100, 2 * (l.level + 100))) + "%" : l.rate ? l.rate + " Mbit/s" : "", note: l.kind === "wifi" ? [l.mhz ? (l.mhz < 3000 ? "2.4" : l.mhz < 5925 ? "5" : "6") + " GHz" : "", l.rate ? l.rate + " Mbit/s" : "", found.again ? t("again", found.again) : ""].filter(x => x).join(" · ") : found.card, state: s.link })
        for (const k of ["router", "away"]) {
            const p = found[k], up = p && p.lost < 100
            if (k === "router" && !p) continue
            list.push({ name: t(k), value: up ? ms(p.usual) : "–", note: up ? loss(p) : t(s[k] === "bad" ? "noanswer" : "noping"), state: s[k] })
        }
        const d = found.names[0]
        if (d) list.push({ name: t("names"), value: d.lost < 100 ? ms(d.usual) : "–", note: [d.lost === 100 ? t("noanswer") : d.lost ? t("loses", d.lost) : "", /^100\.100\.100\.100$|^fd7a:115c:a1e0::53$/.test(d.server) ? t("tailscale") : t("asks", d.server)].filter(x => x).join(" · "), state: s.names })
        return list
    }

    function check() { if (busy) return; sure = ""; result = ""; if (!checker.running) checker.running = true }
    function forget() { found = null; failed = false; sure = ""; result = "" }
    function press(what) {
        if (busy || checking) return
        if (what === "signin") { Quickshell.execDetached(["xdg-open", "http://cp.cloudflare.com/"]); return }
        if (sure !== what) { sure = what; result = t("warning"); resultBad = false; unsure.restart(); return }
        unsure.stop(); sure = ""; busy = what; result = t("connecting"); resultBad = false; mender.command = [helper, what]; mender.running = true
    }
    Timer { id: unsure; interval: 5000; onTriggered: { root.sure = ""; root.result = "" } }
    Timer { id: settle; interval: 2500; onTriggered: checker.running = true }
    Process {
        id: checker
        command: [root.helper, "check"]
        stdout: StdioCollector { id: checked }
        onExited: { try { const f = JSON.parse(checked.text); root.vi = f.lang === "vi"; root.found = f; root.failed = false } catch (e) { root.found = null; root.failed = true } }
    }
    Process {
        id: mender
        stdout: StdioCollector { id: mended }
        onExited: {
            let r = { ok: false, code: "broken" }
            try { r = JSON.parse(mended.text) } catch (e) {}
            root.busy = ""; root.resultBad = !r.ok; root.result = root.t(r.code)
            settle.restart()
        }
    }

    // ---- the delay, kept for five minutes
    Process {
        running: root.looking || root.playing
        command: [root.helper, "watch"]
        stdout: SplitParser {
            onRead: line => {
                try {
                    const v = JSON.parse(line), now = Date.now(), hole = root.last ? Math.min(100, Math.round((now - root.last) / 3000) - 1) : 0      // nobody measured for a while
                    const push = (list, x) => list.concat(Array(Math.max(0, hole)).fill(null), [x]).slice(-100)
                    root.vi = v.lang === "vi"; root.router = push(root.router, v.router); root.away = push(root.away, v.away); root.last = now
                } catch (e) { console.warn("sekai-net:", e) }
            }
        }
    }
}
