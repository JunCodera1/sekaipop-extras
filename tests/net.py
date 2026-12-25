"""The network check: what is blamed for what, and moving between radios. Nothing real is touched. Usage: net.py path/to/sekai-net"""
import sys; sys.dont_write_bytecode = True
import copy, importlib.machinery, importlib.util, os, socket, struct, tempfile, threading

T = tempfile.TemporaryDirectory(); H = os.path.realpath(T.name)
loader = importlib.machinery.SourceFileLoader("net", sys.argv[1])
n = importlib.util.module_from_spec(importlib.util.spec_from_loader("net", loader)); loader.exec_module(n)

def p(usual, swing=1, lost=0): return {"sent": 25, "lost": lost, "usual": usual, "swing": swing, "worst": usual * 2}
fine = {"card": "w0", "link": {"kind": "wifi", "level": -50, "mhz": 5180, "rate": 800}, "router": p(2), "away": p(30), "names": [{"server": "192.0.2.1", "lost": 0, "usual": 30}, {"server": "192.0.2.2", "lost": 0, "usual": 30}],
        "web": "ok", "knock": 30, "down": 0, "up": 0, "who": ""}
none = p(0, 0, 100)
def said(**change):
    m = copy.deepcopy(fine); m["link"].update(change.pop("link", {})); m.update(change); return n.judge(m)
def dns(*pairs): return [{"server": "192.0.2.1", "lost": l, "usual": u} for l, u in pairs]
for want, m in [
    ("good", {}), ("good", dict(router=p(2, 1, 4), away=p(30, 2, 4))),                      # one lost packet of 25
    ("good", dict(router=p(90, 60))), ("good", dict(router=none)), ("good", dict(router=None)),      # a router that does not care for pings
    ("line", dict(away=p(300))), ("line", dict(away=p(30, 1, 20))), ("line", dict(away=p(40, 60))), ("line", dict(router=none, away=p(300))),
    ("air", dict(router=p(60, 40), away=p(120, 50))), ("air", dict(router=p(60, 40), away=p(120, 50), link={"mhz": 0})), ("crowded", dict(router=p(60, 40), away=p(120, 50), link={"mhz": 2437})), ("weak", dict(router=p(5, 1, 16), away=p(40, 5, 16), link={"mhz": 2437, "level": -78})),
    ("uneven", dict(router=p(14, 18), away=p(39, 17))), ("good", dict(router=p(14, 18), away=p(39, 9))), ("good", dict(router=p(5, 9), away=p(39, 17))), ("faint", dict(router=p(14, 18), away=p(39, 17), link={"level": -75})),
    ("router", dict(router=p(60, 40), away=p(120, 50), link={"kind": "wire"})),
    ("busy", dict(router=p(60, 40), away=p(200, 50), down=9e6)), ("busy", dict(away=p(200), up=1e6)), ("good", dict(down=9e6)),        # a download that slows nothing down
    ("noline", dict(away=none, knock=-1, web="none", names=dns((100, 0)))), ("norouter", dict(router=none, away=none, knock=-1, web="none", names=dns((100, 0)))), ("noline", dict(router=None, away=None, knock=-1, web="none")),
    ("namesdown", dict(web="none", names=dns((100, 0), (100, 0)))), ("namesslow", dict(names=dns((100, 0), (0, 20)))), ("namesslow", dict(names=dns((0, 900)))), ("good", dict(names=dns((0, 30), (100, 0)))), ("good", dict(names=[])),
    ("portal", dict(web="portal", away=none, knock=-1)), ("portal", dict(web="portal")), ("faint", dict(link={"level": -75})), ("silent", dict(away=none)), ("offline", dict(link={"kind": "none"}))]:
    assert said(**m)[0] == want, (want, said(**m), m)
assert said(router=p(90, 60))[1]["router"] == "good" and said(router=none)[1]["router"] == "unknown" and said(away=p(300))[1] == {"link": "good", "router": "good", "away": "poor", "names": "good"}
assert said(router=none, away=none, knock=-1, web="none")[1]["router"] == "bad" and said(link={"level": -85})[1]["link"] == "bad"

assert n.summary([10, 12, 10, 50], 5) == {"sent": 5, "lost": 20, "usual": 11.0, "swing": 14.7, "worst": 50} and n.summary([], 4)["lost"] == 100 and n.summary([1, 1, 1], 2)["lost"] == 0
assert n.fields(r"*:AA\:01:My\: Wi-Fi \\ 1:5180 MHz:70")[:5] == ["*", "AA:01", "My: Wi-Fi \\ 1", "5180 MHz", "70"]
assert n.loudest({"k": ("a", 5, 0)}, {"k": ("a", 3000005, 0), "l": ("b", 2000000, 9)}, 1) == "a" and n.loudest({}, {"l": ("b", 100, 0)}, 1) == ""

# ---- NetworkManager, played by a script that writes down what it was asked
os.makedirs(H + "/bin"); radios = ["*:AA\\:00\\:00\\:00\\:00\\:01:Home\\: 1:2437 MHz:90", "", " :AA\\:00\\:00\\:00\\:00\\:02:Home\\: 1:5180 MHz:55", " :AA\\:00\\:00\\:00\\:00\\:03:Home\\: 1:5500 MHz:80", " :BB\\:00\\:00\\:00\\:00\\:04:Other:5500 MHz:99", " :AA\\:00\\:00\\:00\\:00\\:05::5500 MHz:99"]
def air(lines):
    with open(H + "/radios", "w") as f: f.write("\n".join(lines) + "\n")
def tool(name, text):
    with open(f"{H}/bin/{name}", "w") as f: f.write("#!/bin/sh\n" + text)
    os.chmod(f"{H}/bin/{name}", 0o755)
tool("nmcli", f"""echo "$*" >> {H}/asked
case "$*" in *"wifi list"*) cat {H}/radios;; *"show --active"*) printf 'docker0:1-1\\n'; cat {H}/active;; *STATE*) cat {H}/cards;; *"connection up"*) exit $(cat {H}/exit);; esac\n""")
os.environ["PATH"] = H + "/bin:" + os.environ["PATH"]; n.route = lambda: ("w0", "192.0.2.254"); n.link = lambda c: {"kind": "wifi"}
def asked():
    with open(H + "/asked") as f: got = [l.strip() for l in f if "connection up" in l]
    os.unlink(H + "/asked"); return got
def leave(code):
    with open(H + "/exit", "w") as f: f.write(str(code))
def cards(text, active="w0:2-2\n"):
    for name, what in (("cards", text), ("active", active)):
        with open(f"{H}/{name}", "w") as f: f.write(what)
air(radios); leave(0); cards("w0:wifi:connected\n")
assert n.faster("w0") == {"id": "AA:00:00:00:00:03", "signal": 80}
assert n.connect(False) == "connected" and asked() == ["--wait 25 connection up uuid 2-2 ifname w0"]
assert n.connect(True) == "connected" and asked() == ["--wait 25 connection up uuid 2-2 ifname w0 ap AA:00:00:00:00:03"]
leave(4); assert n.connect(False) == "failed"; asked()
air(radios[:1]); assert n.faster("w0") is None and n.connect(True) == "nofast" and not asked()
air([radios[0].replace("2437", "5180")] + radios[1:]); assert n.faster("w0") is None                 # already there
leave(0); n.route = lambda: ("tun0", ""); kinds = {"tun0": "tunnel", "w0": "wifi"}; n.link = lambda c: {"kind": kinds[c]}      # below a VPN
assert n.mendable() == ("w0", "2-2")
n.route = lambda: ("", "")                                          # no way out: connected to something, or to nothing at all
cards("docker0:bridge:connected (externally)\ne0:ethernet:unavailable\nw0:wifi:connected\n"); asked(); assert n.connect(False) == "connected" and asked() == ["--wait 25 connection up uuid 2-2 ifname w0"]
cards("docker0:bridge:connected (externally)\ne0:ethernet:unavailable\nw0:wifi:disconnected\n", ""); assert n.connect(False) == "connected" and asked() == ["--wait 25 connection up ifname w0"]
cards("e0:ethernet:unavailable\nw0:wifi:unavailable\n", ""); assert n.mendable() == ("", "") and n.connect(False) == "unmanaged"
n.route = lambda: ("w0", "192.0.2.254"); cards("w0:wifi:unmanaged\n", ""); assert n.connect(False) == "unmanaged" and not asked()

# ---- a name server of our own: answers, says "no such name", fails, says nothing
def serve(code):
    s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM); s.bind(("127.0.0.1", 0))
    def run():
        while True:
            try: q, who = s.recvfrom(999)
            except OSError: return
            if code is not None: s.sendto(b"\0\0" + q[2:], who); s.sendto(q[:2] + struct.pack(">H", 0x8180 | code) + q[4:], who)     # first an answer to somebody else
    threading.Thread(target=run, daemon=True).start(); return s
real = socket.socket.connect
def to(s): n.socket.socket.connect = lambda self, where: real(self, s.getsockname() if where[1] == 53 else where)
for code, want in ((0, 0), (3, 0), (2, 100), (None, 100)):
    s = serve(code); to(s); got = n.names("127.0.0.1") if code is not None else (setattr(n.ask, "__defaults__", (0.1,)), n.names("127.0.0.1"))[1]
    assert got["lost"] == want, (code, got)
n.socket.socket.connect = real
print("ok")
