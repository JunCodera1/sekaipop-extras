"""Check the projector rules with a made-up computer. No real screen, sound or setting is touched."""
import ctypes, ctypes.util, importlib.machinery, importlib.util, json, os, subprocess, sys, tempfile, time
sys.dont_write_bytecode = True
loader = importlib.machinery.SourceFileLoader("projector", sys.argv[1])
pro = importlib.util.module_from_spec(importlib.util.spec_from_loader("projector", loader)); loader.exec_module(pro)
box = tempfile.TemporaryDirectory(); pro.PREFS, pro.BEFORE, pro.COLORS = box.name + "/a/prefs.json", box.name + "/b/before.json", box.name + "/.c/color"

def out(name, kind, rank): return (rank, dict(id=name, kind=kind, name=name))
SPK, JACK, BT = out("spk", "speaker", 1009), out("jack", "jack", 1009), out("bt", "bluetooth", 1010)
HDMI_HI, HDMI_LO = out("hdmi", "screen", 1100), out("hdmi", "screen", 700)

class World:
    """What the real programs would say and do."""
    def __init__(self, sink="ee", outs=(SPK,), notes=True):
        for f in (pro.PREFS, pro.BEFORE):
            if os.path.exists(f): os.remove(f)
        self.sink, self.outs, self.notes, self.time = sink, list(outs), notes, 100
        self.edid = {}; self.others, self.sent, self.deaf, self.answers, self.inner = [], [], False, True, True
        pro.screens = lambda: None if self.deaf else (dict(id=1, name="eDP-1", enabled=self.inner, replicationSource=0), [dict(o) for o in self.others])
        pro.kscreen, pro.host, pro.screen_name = self.kscreen, lambda: "wayland-0", lambda o: "BeamerX"
        pro.screen_key = lambda o: self.edid.get(o, o)
        pro.sound_outputs = lambda: [o for _, o in sorted(self.outs, key=lambda o: -o[0])]
        pro.chosen_sink, pro.choose_sink = lambda: self.sink, self.choose
        pro.notifying, pro.notify = lambda: self.notes if self.answers else None, self.set_notes
        pro.Projector.stay_awake = lambda me, on: setattr(self, "awake", on)
        self.awake = self.stuck = self.starting = False; self.start()
    def start(self): self.me = pro.Projector()
    def kscreen(self, *args):
        self.sent.append(args)
        for a in args:
            _, name, verb, *more = a.split("."); value = ".".join(more)
            for o in self.others:
                if o["name"] == name and not o.get("stuck"):
                    if verb == "rotation": o["rotation"] = dict(none=1, inverted=4, flipped=16, flipped180=64)[value]
                    elif verb == "iccprofile": assert not value or os.path.exists(value); o["iccProfilePath"] = value
                    elif verb == "colorProfileSource": o["source"] = value
                    elif verb == "brightness": o["brightness"] = int(value) / 100
                    elif verb == "mirror": o["replicationSource"] = 1
                    else: o["enabled"] = verb == "enable"
    def choose(self, name):
        if self.stuck or not self.sink and self.starting: return False
        self.sink = name; return True
    def set_notes(self, on):
        if self.answers: self.notes = on
        return self.answers
    def plug(self, **more): self.others = [dict(dict(id=2, name="HDMI-A-1", enabled=True, replicationSource=0), **more)]
    def go(self, seconds=5):
        for _ in range(int(seconds)): self.time += 1; self.state, self.again = self.me.step(self.time)
        return self.state
    def set(self, name, to): self.me.change(json.dumps(dict(set=name, to=to))); return self.go(2)
    def clean(self): return not os.path.exists(pro.BEFORE)
    def as_before(self, sink="ee", notes=True): return self.sink == sink and self.notes == notes and not self.awake and self.clean()

# plug in, unplug
w = World(); s = w.go()
assert not s["on"] and w.as_before() and not w.sent and not w.again, "nothing plugged in, nothing done"
w.plug(); s = w.go()
assert s["on"] and s["screens"] == [dict(id="HDMI-A-1", name="BeamerX", shown=True, down=False, back=False, color=None, light=None)] and len(w.sent) == 1, w.sent
assert w.awake and w.notes is False and w.sink == "ee" and not w.clean() and not w.again
w.others = []; w.go(2); assert not w.notes and w.awake, "a cable that blinks changes nothing"
w.plug(); w.go(); assert len(w.sent) == 2 and not w.notes, "a new screen after a blink is set up too"
w.others = []; s = w.go(); assert not s["on"] and w.as_before() and not w.again

# a screen that is already set up is left alone, and what you arrange later stays
w = World(); w.plug(replicationSource=1); w.go(); assert not w.sent
w.others[0]["replicationSource"] = 0; w.go(); assert not w.sent, "your own arrangement stays"
w = World(); w.plug(stuck=True); w.go(20); assert len(w.sent) == 4 and not w.again, "gives up"
w = World(); w.inner = False; w.plug(); w.go(); assert not w.sent and not w.again, "lid closed: nothing to copy from"

# hiding the picture
w = World(); w.plug(); w.go(); s = w.set("picture", False)
assert not w.others[0]["enabled"] and not s["picture"] and not s["screens"][0]["shown"]
s = w.set("picture", True); assert w.others[0]["enabled"] and s["screens"][0]["shown"]
w.set("picture", False); w.others = []; w.go(); w.plug(enabled=False); s = w.go()
assert s["picture"] and w.others[0]["enabled"], "the next time it shows again"

# adjusting the picture of one projector
w = World(); w.plug(rotation=1, iccProfilePath="", brightness=1.0); w.others.append(dict(id=3, name="DP-3", enabled=True, replicationSource=0, rotation=1)); w.go()
def adjust(name, to, screen="HDMI-A-1"):
    w.me.change(json.dumps(dict(set=name, to=to, screen=screen))); s = w.go(1)
    return [s["screens"][0 if screen == "HDMI-A-1" else 1][k] for k in ("down", "back", "color", "light")]
assert adjust("down", True) == [True, False, "", 100] and adjust("back", True) == [True, True, "", 100] and adjust("down", False) == [False, True, "", 100]
assert adjust("color", "bright") == [False, True, "bright", 100] and w.others[0]["source"] == "ICC"
assert adjust("light", 70)[3] == 70 and adjust("light", 5)[3] == 30 and adjust("light", 900)[3] == 100 and adjust("light", 60)[3] == 60
assert adjust("color", "../x")[2] == "bright" and adjust("light", "9.disable")[3] == 60 and adjust("color", ["film"])[2] == "bright"
assert adjust("color", "film")[2] == "film" and adjust("color", "")[2] == "" and w.others[0]["source"] == "sRGB"
adjust("color", "film"); assert adjust("reset", True) == [False, False, "", 100]
assert w.others[1]["rotation"] == 1, "the other screen is left alone"
assert adjust("color", "film", "DP-3") == [False, False, None, None] and adjust("light", 50, "DP-3")[3] is None and adjust("down", True, "DP-3")[0]
before = len(w.sent); adjust("down", True, "eDP-1"); adjust("down", True, "nothing"); assert len(w.sent) == before, "never the laptop's own screen"
adjust("down", True); adjust("color", "film"); adjust("light", 70); w.others = []; w.go(); w.start()
fresh = dict(rotation=1, iccProfilePath="", brightness=1.0); look = lambda: [w.state["screens"][0][k] for k in ("down", "back", "color", "light")]
w.plug(**fresh); w.go(); assert look() == [True, False, "film", 70] and not w.again, "remembered for the next time"
w.others = []; w.go(); w.edid = {"HDMI-A-1": "another"}; w.plug(**fresh); w.go(); assert look() == [False, False, "", 100], "another projector starts afresh"
w.others = []; w.go(); w.edid = {"HDMI-A-1": "HDMI-A-1"}; w.plug(**fresh); w.go(); assert look()[0]; adjust("reset", True); w.others = []; w.go(); w.plug(rotation=16); w.go(); assert look()[1], "after a reset nothing is forced"
assert pro.sane({"a": dict(down=1, back=False), "b": 3, "c": dict(down=True, back=False, color="x"), "d": dict(down=True, back=False, color="", light=5), "e": dict(down=True, back=False, color=None, light=None)}).keys() == {"e"} and pro.sane([]) == {}
w = World(); w.plug(rotation=1, iccProfilePath="", brightness=1.0); w.go()
w.others[0]["iccProfilePath"] = "/mine/bright-1.icc"; assert w.go(1)["screens"][0]["color"] == "own"

# the colour files, read by the library KWin reads them with
for name, shades in pro.SHADES.items():
    data = open(pro.color_file(name), "rb").read(); assert int.from_bytes(data[:4], "big") == len(data) and data[36:40] == b"acsp"
    if not ctypes.util.find_library("lcms2"): continue
    lcms = ctypes.CDLL(ctypes.util.find_library("lcms2"))
    for f in ("cmsOpenProfileFromMem", "cmsReadTag", "cmsReverseToneCurve"): getattr(lcms, f).restype = ctypes.c_void_p
    lcms.cmsEvalToneCurveFloat.restype = ctypes.c_float; lcms.cmsGetPCS.restype = lcms.cmsGetDeviceClass.restype = ctypes.c_uint32
    icc = ctypes.c_void_p(lcms.cmsOpenProfileFromMem(data, len(data))); assert icc
    assert lcms.cmsGetPCS(icc).to_bytes(4, "big") == b"XYZ " and lcms.cmsGetDeviceClass(icc).to_bytes(4, "big") == b"mntr"
    tag = lambda key: ctypes.c_void_p(lcms.cmsReadTag(icc, ctypes.c_uint32(int.from_bytes(key, "big"))))
    assert all(tag(k) for k in (b"wtpt", b"chad", b"rXYZ", b"gXYZ", b"bXYZ"))
    for key, shade in zip((b"rTRC", b"gTRC", b"bTRC"), shades):
        back = ctypes.c_void_p(lcms.cmsReverseToneCurve(tag(key)))
        for v in (0, 0.25, 0.5, 0.75, 1): assert abs(lcms.cmsEvalToneCurveFloat(back, ctypes.c_float(v ** 2.2)) - v ** shade) < 0.01, (name, key, v)

# sound stays here unless asked, whichever output the system prefers
for hdmi in (HDMI_HI, HDMI_LO):
    w = World(); w.plug(); w.go(); w.outs.append(hdmi); s = w.go()
    assert w.sink == ("spk" if hdmi is HDMI_HI else "ee") and s["sound"] == "spk", (hdmi, w.sink)
    s = w.set("sound", "hdmi"); assert s["sound"] == "hdmi"
    w.others = []; w.outs = [SPK]; w.go(); assert w.as_before()
    w.plug(); w.outs.append(hdmi); s = w.go(); assert s["sound"] == "hdmi", "remembered for the next time"
    s = w.set("sound", "spk"); assert s["sound"] == "spk"
    w.outs = [SPK]; w.others = []; w.go(); assert w.as_before()
w = World(outs=(SPK, HDMI_HI)); w.plug(); w.go(); w.outs.append(BT); s = w.go(1)
assert s["sound"] == "bt", "headphones that join are used"
w.outs = [JACK, HDMI_HI]; s = w.go(1); assert s["sound"] == "jack", "the speaker gives way to the cable"
w = World(sink="spk", outs=(SPK, HDMI_HI)); w.plug(); w.go(); assert w.sink == "spk", "without EasyEffects"
w.set("sound", "hdmi"); assert w.sink == "hdmi"; w.others = []; w.go(); assert w.as_before("spk")
w = World(sink="", outs=(SPK, HDMI_HI)); w.plug(); w.go(12); assert w.sink == "spk" and not w.again
w.others = []; w.go(); assert w.as_before(""), "no choice before, no choice after"
w = World(outs=(SPK, HDMI_HI)); w.plug(); w.go(); w.sink = "ee"; w.go(); assert w.sink == "ee", "a choice made elsewhere wins"
w.others = []; w.go(); assert w.as_before()
w = World(outs=(SPK, BT, HDMI_HI)); w.plug(); w.go(); w.sink = "spk"; w.go(); w.set("sound", "hdmi"); w.others = []; w.go(); assert w.as_before(), "picking in the panel takes over again"
w = World(); w.plug(); w.go(); w.set("sound", "nothing"); assert w.sink == "ee"

# the sound server restarts, as it does here after every sleep
for ending in (False, True):
    w = World(outs=(SPK, HDMI_HI)); w.plug(); w.go(); assert w.sink == "spk"; w.starting = True
    if ending: w.others = []; w.go(2)
    for nothing in (None, ""): w.sink = nothing; w.go(5); assert w.again and not w.clean() and not w.me.hands_off, nothing
    w.starting = False; w.sink = "spk"; w.go()
    if ending: assert w.as_before()
    else: assert w.set("sound", "hdmi")["sound"] == "hdmi"; w.others = []; w.go(); assert w.as_before()
w = World(sink=None, outs=(SPK, HDMI_HI)); w.plug(); w.go(); w.sink = ""; w.go(3); w.sink = "ee"; w.go(); assert w.sink == "spk"; w.others = []; w.go(); assert w.as_before()
w = World(outs=(SPK, HDMI_HI)); w.stuck = True; w.plug(); w.go(); assert w.again and w.sink == "ee"
w.stuck = False; w.go(); assert w.sink == "spk" and not w.me.hands_off, "a choice that failed is tried again"
w = World(sink="", outs=(SPK, HDMI_LO)); w.plug(); w.go(12); assert w.sink == "" and not w.again; w.go(12); assert not w.again
w.set("sound", "hdmi"); assert w.sink == "hdmi"; w.others = []; w.go(); assert w.as_before("")
w = World(outs=(SPK, HDMI_HI)); w.plug(); w.go(); w.sink = ""; w.go(20); assert w.sink == "" and not w.again, "cleared by somebody else: left alone"
w.others = []; w.go(20); assert w.as_before("")
# headphones that are switched off before the cable is pulled
w = World(sink="bt", outs=(SPK, BT)); w.plug(); w.outs.append(HDMI_LO); w.go(); assert w.sink == "bt"; w.set("sound", "hdmi")
w.outs = [SPK]; w.others = []; w.go(); assert w.as_before("bt") and not w.again

# notifications
w = World(notes=False); w.plug(); w.go(); w.others = []; w.go(); assert w.as_before(notes=False), "they were off already"
w = World(); w.plug(); w.go(); w.set("quiet", False); assert w.notes; w.set("quiet", True); assert not w.notes
w.others = []; w.go(); assert w.as_before()
w = World(); w.plug(); w.go(); w.notes = True; w.go(); assert w.notes, "you turned them on yourself"
w = World(); w.answers = False; w.plug(); w.go(); assert w.notes and w.again; w.answers = True; w.go(); assert not w.notes and not w.again
w.answers = False; w.others = []; w.go(9); assert w.again and not w.clean(), "keeps trying"
w.answers = True; w.go(1); assert w.as_before()
w = World(); w.plug(); w.go(); w.set("awake", False); assert not w.awake
w.start(); assert w.me.prefs["awake"] is False, "remembered"

# killed, and started again
w = World(outs=(SPK, HDMI_HI)); w.plug(); w.go(); w.start(); w.go(); assert w.sink == "spk" and not w.notes
w.others = []; w.go(); assert w.as_before(), "still knows how things were"
w = World(outs=(SPK, HDMI_HI)); w.plug(); w.go(); w.awake = False; w.others = []; w.start(); w.go(1); assert w.as_before(), "unplugged while nobody looked"
w = World(); w.plug(); w.go(); w.deaf = True; w.go(9); assert not w.notes and w.again, "no answer is not the same as unplugged"
w.deaf = False; w.others = []; w.go(); assert w.as_before()
for bad in ("", "[]", "{", '"x"'):
    os.makedirs(os.path.dirname(pro.PREFS), exist_ok=True); open(pro.PREFS, "w").write(bad); assert pro.Projector().prefs["sound"] == "here"
for bad in ("", "x", "[1]", '{"set": "picture"}', '{"set": "nonsense", "to": 1}', "5"): w.me.change(bad)

# reading what the real programs print
def sink(name, rank=1000, port=("Speaker", "availability unknown"), **info):
    return dict(name=name, description=name, active_port="p", ports=[dict(name="p", type=port[0], availability=port[1])],
                properties=dict({"device.id": "1", "priority.session": str(rank)}, **{k.replace("_", "."): v for k, v in info.items()}))
got = pro.outputs([dict(name="ee", properties={"node.virtual": "true"}, ports=[], active_port=None), sink("a"), sink("b", 1100, ("HDMI", "available")),
                   sink("c", 1200, ("HDMI", "not available")), sink("d", 1010, ("Headset", "available"), device_bus="bluetooth")])
assert [(o["id"], o["kind"]) for o in got] == [("b", "screen"), ("d", "bluetooth"), ("a", "speaker")], got
block = lambda text: b"\0\0\0\xfc\0" + text.ljust(13, b" ")
assert pro.edid_name(b"\1" * 72 + block(b"T749-fHD720\n") + b"\1" * 38) == "T749-fHD720" and pro.edid_name(b"") == "" and pro.edid_name(b"\0" * 128) == ""

# the real program: starts, answers, and leaves when its input closes, taking its helpers along
fake = box.name + "/bin"; os.mkdir(fake); home = box.name + "/home"; os.mkdir(home)
def script(name, text):
    with open(fake + "/" + name, "w") as f: f.write("#!/bin/sh\n" + text + "\n")
    os.chmod(fake + "/" + name, 0o755)
panel = dict(id=1, name="eDP-1", connected=True, enabled=True, replicationSource=0)
def screens_say(*o):
    with open(box.name + "/k.new", "w") as f: json.dump(dict(outputs=[panel, *o]), f)
    os.replace(box.name + "/k.new", box.name + "/k")
beamer = dict(id=2, name="HDMI-A-9", connected=True, enabled=True, replicationSource=1)
script("kscreen-doctor", '[ "$1" = -j ] && exec cat %s/k' % box.name)
script("pactl", 'case "$*" in *list*) echo "[]" ;; subscribe) echo x >> %s/heard; [ $(wc -l < %s/heard) = 1 ] && exit; exec sleep 60 ;; esac' % (box.name, box.name))
# keeps what it is told, like the real one
script("pw-metadata", 'd=%s/sink; [ "$1 $2" = "-n default" ] || exit 1; [ "$3" = -d ] && exec rm -f $d; [ $# = 6 ] && echo "$5" > $d; echo "Found \\"default\\" metadata 51"; [ -e $d ] && echo "update: id:0 key:\'$4\' value:\'$(cat $d)\' type:\'Spa:String:JSON\'"; exit 0' % box.name)
script("qs", 'f=%s/notify; case "$*" in *get*) echo "notify.on = $(cat $f)" ;; *set*) echo "$8" > $f ;; esac' % box.name)
script("udevadm", "exec sleep 60")
script("systemd-inhibit", 'echo $$ > %s/awake; exec cat' % box.name)
with open(box.name + "/notify", "w") as f: f.write("true\n")
env = dict(PATH=fake + ":" + os.environ["PATH"], HOME=home, XDG_RUNTIME_DIR=box.name, SEKAI_PROJECTOR_HOST="wayland-9", LANG="vi_VN.UTF-8")
screens_say(beamer)
p = subprocess.Popen([sys.executable, "-I", sys.argv[1], "watch"], stdin=subprocess.PIPE, stdout=subprocess.PIPE, text=True, env=env)
first = json.loads(p.stdout.readline()); assert first["on"] and first["screens"][0]["shown"] and first["lang"] == "vi", first
said = lambda: open(box.name + "/notify").read().strip()
assert said() == "false"; awake = int(open(box.name + "/awake").read()); os.kill(awake, 0)
kept = home + "/.local/state/sekai-extras/projector.json"; assert os.path.exists(kept)
p.stdin.write('{"set": "awake", "to": false}\n'); p.stdin.flush(); assert json.loads(p.stdout.readline())["awake"] is False
p.stdin.write('{"set": "awake", "to": true}\n'); p.stdin.flush(); assert json.loads(p.stdout.readline())["awake"] is True
time.sleep(2.6); assert open(box.name + "/heard").read().count("x") == 2, "listens again after the sound server restarts"
p.kill(); p.wait(); time.sleep(0.3)
awake = int(open(box.name + "/awake").read())
try: os.kill(awake, 0); raise SystemExit("still kept awake after a crash")
except ProcessLookupError: pass
assert said() == "false" and os.path.exists(kept)
screens_say()
p = subprocess.Popen([sys.executable, "-I", sys.argv[1], "watch"], stdin=subprocess.PIPE, stdout=subprocess.PIPE, text=True, env=env)
assert json.loads(p.stdout.readline())["on"] is False and said() == "true" and not os.path.exists(kept)
p.stdin.close(); assert p.wait(5) == 0
os.environ["PATH"] = env["PATH"]
again = importlib.util.module_from_spec(importlib.util.spec_from_loader("projector", loader)); loader.exec_module(again)
assert again.chosen_sink() == "" and again.choose_sink("away") and again.chosen_sink() == "away" and again.choose_sink("") and again.chosen_sink() == ""
script("pw-metadata", "exit 0"); assert again.chosen_sink() is None

# where the pointer is: said once for every move, asked of Hyprland's own socket, and over as soon as nobody listens
import socket, threading
door = box.name + "/hypr/sig/.socket.sock"; os.makedirs(os.path.dirname(door)); places = ["5, 6"] * 5 + ["7, 8"]; asked = []
ear = socket.socket(socket.AF_UNIX); ear.bind(door); ear.listen()
def answer():
    while True:
        try: c, _ = ear.accept()
        except OSError: return
        with c: asked.append(c.recv(99)); c.sendall((places.pop(0) if len(places) > 1 else places[0]).encode())
threading.Thread(target=answer, daemon=True).start()
p = subprocess.Popen([sys.executable, "-I", sys.argv[1], "pointer"], stdin=subprocess.PIPE, stdout=subprocess.PIPE, text=True, env=dict(env, HYPRLAND_INSTANCE_SIGNATURE="sig"))
assert [p.stdout.readline(), p.stdout.readline()] == ["5 6\n", "7 8\n"] and set(asked) == {b"cursorpos"}
p.stdin.close(); assert p.wait(3) == 0 and p.stdout.read() == ""
p = subprocess.run([sys.executable, "-I", sys.argv[1], "pointer"], stdin=subprocess.PIPE, capture_output=True, env=dict(env, HYPRLAND_INSTANCE_SIGNATURE="gone"), timeout=5); assert not p.stdout
