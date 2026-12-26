"""Care panel: what it measures, what it may clean, and whom it may close. All in a made-up home with made-up programs."""
import sys; sys.dont_write_bytecode = True
import importlib.machinery, importlib.util, json, os, shutil, subprocess, sys, tempfile, time

tool = os.path.abspath(sys.argv[1])
home = os.path.realpath(tempfile.mkdtemp()); outside = os.path.realpath(tempfile.mkdtemp())
running = []
try:
    def write(path, size=5000, mode=0o644, text=None):
        os.makedirs(os.path.dirname(path), exist_ok=True)
        with open(path, "w") as f: f.write(text if text is not None else "x" * size)
        os.chmod(path, mode)
    bash = shutil.which("bash")
    write(home + "/bin/hyprctl", mode=0o755, text='#!/bin/sh\necho "$*" >> "$HOME/said"\n[ "$1" = clients ] && cat "$HOME/windows"\n[ "$1" = dispatch ] && [ -e "$HOME/obeys" ] && { echo "[]" > "$HOME/windows"; kill $(cat "$HOME/obeys") 2>/dev/null; }\nexit 0\n')
    write(home + "/windows", text="[]")
    write(home + "/fstab", text=f"UUID=1 / ext4 defaults 0 1\nUUID=2 /mnt/no-such-drive ext4 defaults 0 2\nUUID=3 none swap sw 0 0\n")
    env = {"HOME": home, "PATH": home + "/bin:" + os.environ["PATH"], "XDG_RUNTIME_DIR": home, "SEKAI_FSTAB": home + "/fstab", "LANG": "en_US.UTF-8"}
    os.environ.clear(); os.environ.update(env)

    def call(*args):
        r = subprocess.run([sys.executable, "-I", tool, *args], capture_output=True, text=True, timeout=40)
        return json.loads(r.stdout)

    # ---- cleaning
    cache = home + "/.cache"
    write(cache + "/thumbnails/large/a.png", 3_000_000)
    write(cache + "/BraveSoftware/Brave-Browser/Default/Cache/b", 3_000_000); write(cache + "/BraveSoftware/Brave-Browser/Default/keep")
    write(cache + "/my-models/precious", 3_000_000); write(home + "/.cargo/registry/src/keep"); write(home + "/.npm/_cacache/c", 3_000_000)
    write(outside + "/precious", 3_000_000)
    os.symlink(outside, cache + "/thumbnails/link"); os.symlink(outside + "/precious", cache + "/thumbnails/large/file-link")
    os.symlink(outside, cache + "/pip"); os.makedirs(cache + "/chromium"); os.symlink(outside, cache + "/chromium/Default")      # a whole cache that is a link
    os.makedirs(outside + "/Cache"); write(outside + "/Cache/precious", 3_000_000)
    write(home + "/.local/share/Trash/files/old", 2_000_000); write(home + "/.local/share/Trash/info/old.trashinfo", 10)
    old = home + "/Downloads/old.zip"; write(old, 2_000_000); os.utime(old, (1, 1)); write(home + "/Downloads/new.zip", 1_000_000)

    s = call("scan"); items = {i["id"]: i for i in s["items"]}
    assert set(items) == {"thumbnails", "brave", "tools", "trash"}, items           # chromium only through a link: not offered
    assert items["thumbnails"]["pick"] and not items["trash"]["pick"] and not items["tools"]["pick"]
    assert 3_000_000 <= items["thumbnails"]["size"] < 3_200_000, items            # links are not counted
    assert s["downloads"]["count"] == 1 and 2_000_000 <= s["downloads"]["old"] < 2_100_000 < s["downloads"]["size"], s

    for wrong in ("nothing", "/", "../..", cache, "my-models", "thumbnails/../.."):
        assert call("clean", wrong)["code"] == "unknown", wrong
    assert call("clean", "thumbnails", "nothing")["code"] == "unknown" and os.path.exists(cache + "/thumbnails/large/a.png")     # one wrong name: nothing is touched
    assert call("clean")["code"] == "unknown"

    shutil.copy(bash, home + "/bin/brave")
    browser = subprocess.Popen([home + "/bin/brave", "-c", "sleep 60; :"], start_new_session=True); running.append(browser); time.sleep(0.2)
    assert {i["id"]: i for i in call("scan")["items"]}["brave"]["busy"]
    r = call("clean", "brave", "thumbnails")
    assert r["code"] == "busy" and r["busy"] == ["brave"] and r["freed"] >= 3_000_000, r
    assert os.path.exists(cache + "/BraveSoftware/Brave-Browser/Default/Cache/b") and os.path.islink(cache + "/thumbnails/link")
    assert os.listdir(cache + "/thumbnails/large") == []
    os.killpg(browser.pid, 9); browser.wait()
    r = call("clean", "brave", "tools", "trash"); assert r["ok"] and r["freed"] >= 8_000_000, r
    assert os.listdir(cache + "/BraveSoftware/Brave-Browser/Default/Cache") == [] and os.path.exists(cache + "/BraveSoftware/Brave-Browser/Default/keep")
    assert os.listdir(home + "/.local/share/Trash/files") == []
    call("clean", "chromium")
    assert call("clean", "thumbnails") == {"ok": True, "code": "cleaned", "freed": 0, "busy": []}      # already gone
    for kept in (outside + "/precious", outside + "/Cache/precious", cache + "/my-models/precious", home + "/.cargo/registry/src/keep", old):
        assert os.path.getsize(kept) > 0, kept

    # ---- big folders: only from 100 MB, and only looked at
    os.makedirs(home + "/big/inside")
    with open(home + "/big/inside/file", "wb") as f: os.posix_fallocate(f.fileno(), 0, 120_000_000)
    f = call("folders"); assert f["home"] == home and set(f["folders"]) == {"big", "big/inside", "big/inside/file"} and f["files"] == ["big/inside/file"] and f["folders"]["big"] >= 120_000_000, f
    shutil.rmtree(home + "/big")

    # ---- drives
    look = call("look"); drives = {d["path"]: d for d in look["drives"]}
    assert drives["/"]["here"] and 0 < drives["/"]["free"] < drives["/"]["total"]
    gone = drives["/mnt/no-such-drive"]; assert not gone["here"] and not gone["plugged"] and gone["name"] == "no-such-drive" and gone["total"] == gone["free"] == 0, gone
    assert len(look["processor"]["cores"]) >= 1 and all(0 <= c <= 100 for c in look["processor"]["cores"]) and look["processor"]["uptime"] > 0
    assert 0 < look["memory"]["available"] < look["memory"]["total"] and not [p for p in look["programs"] if p["windows"]]

    # ---- a second drive that is plugged in: a space in its name, a real partition, a missing one
    loader = importlib.machinery.SourceFileLoader("care", tool); care = importlib.util.module_from_spec(importlib.util.spec_from_loader("care", loader)); loader.exec_module(care)
    disk = next((n for n in care.disks() if os.path.exists(f"/sys/dev/block/{n}/partition") or os.path.exists(f"/sys/dev/block/{n}/device")), "")
    device = "/dev/" + os.path.basename(os.path.realpath(f"/sys/dev/block/{disk}")) if disk else "/dev/none"
    real, statvfs = care.read, os.statvfs
    care.read = lambda p, *a: f"/dev/none / ext4 rw 0 0\n{device} /run/media/me/USB\\040KEY fuseblk rw 0 0\n" if p == care.PROC + "/mounts" else real(p, *a)
    os.statvfs = lambda p: statvfs("/")
    try:
        both = {d["path"]: d for d in care.drives()}
    finally:
        care.read, os.statvfs = real, statvfs
    usb = both["/run/media/me/USB KEY"]
    assert both["/"]["files"] >= 0 and usb["kindOf"] in ("SSD", "HDD", "") and usb["locked"] is False, usb
    other = subprocess.Popen(["sleep", "60"], cwd=home); running.append(other)
    assert care.on_drive(other.pid, [home, home + "/bin", "/nowhere"]) == {home}; other.kill()
    assert call("folders", home + "/bin") == {"ok": False, "code": "unknown"}

    # ---- pulling it out: never the system drive, never while in use, and it says why
    assert call("unplug", "/") == {"ok": False, "code": "unknown"} and call("unplug", "/mnt/no-such-drive") == {"ok": False, "code": "unknown"}
    write(home + "/bin/udisksctl", mode=0o755, text='#!/bin/sh\necho "$1 $3" >> "$HOME/udisks"\n[ "$1" = unmount ] && [ -e "$HOME/refuse" ] && { cat "$HOME/refuse" >&2; exit 1; }\nexit 0\n')
    key = dict(usb, path=home + "/stick", here=True, usb=5000); os.makedirs(home + "/stick"); care.drives = lambda: [key]
    def pull():
        said = []; care.say = lambda ok, code="", **more: said.append(dict(more, ok=ok, code=code)) or 0
        care.unplug(home + "/stick"); return said[0]
    reader = subprocess.Popen(["sleep", "60"], cwd=home + "/stick"); running.append(reader)
    assert pull() == {"ok": False, "code": "used", "users": ["sleep"]} and not os.path.exists(home + "/udisks")
    reader.kill(); reader.wait()
    write(home + "/refuse", text="Error unmounting: GDBus.Error:org.freedesktop.UDisks2.Error.NotAuthorizedCanObtain: Not authorized"); assert pull()["code"] == "rights"
    write(home + "/refuse", text="Error unmounting /dev/x: target is busy"); assert pull()["code"] == "used"
    assert "power-off" not in open(home + "/udisks").read(); os.unlink(home + "/refuse")
    write(home + "/refuse", text="GDBus.Error:org.freedesktop.UDisks2.Error.NotAuthorizedDismissed: no"); assert pull()["code"] == "cancelled"; os.unlink(home + "/refuse")
    assert pull() == {"ok": True, "code": "safe"} and open(home + "/udisks").read().splitlines()[-1].startswith("power-off /dev/")
    assert both["/"]["here"] and both["/"]["total"] > 0 and usb["here"] and usb["name"] == "USB KEY" and usb["kind"] == "fuseblk" and usb["total"] > 0, both
    if os.path.exists(device): assert usb["number"] == disk, (usb, disk)
    assert care.plain(r"T\xc3\xb4 H\xe1\xbb\x93ng 5G") == "Tô Hồng 5G" and care.plain("Plain_1") == "Plain_1"

    # ---- permissions: one small rule for one drive, only after the password, and taken back completely
    care.UDEV, care.POLKIT, care.TRUSTED = home + "/udev", home + "/polkit", home + "/.config/sekai-extras/trusted.json"
    os.makedirs(care.UDEV); os.makedirs(care.POLKIT); key.update(path="/mnt/stick", uuid="AB-12"); care.ADMIN = ["env"]
    def ask(*args):
        said = []; care.say = lambda ok, code="", **more: said.append((ok, code)) or 0
        care.allow(*args); return said[0]
    care.ADMIN = ["sh", "-c", "exit 126"]
    assert ask("/mnt/stick", "unplug", True) == ask("/mnt/stick", "mount", True) == (False, "cancelled") and care.trusted() == {} and not os.listdir(care.POLKIT)
    care.ADMIN = ["env"]
    write(care.UDEV + "/10-other.rules", text='ENV{ID_FS_UUID}=="AB-12", ENV{SYSTEMD_WANTS}+="x.mount"\nKERNEL=="mine"\n')
    assert ask("/mnt/stick", "mount", False) == (False, "failed") and os.path.exists(care.UDEV + "/10-other.rules"); os.unlink(care.UDEV + "/10-other.rules")
    if shutil.which("systemd-escape"):
        assert ask("/mnt/stick", "mount", True) == (True, "done") and care.mounts_itself("AB-12")[1]
        rule = open(care.mounts_itself("AB-12")[0]).read(); assert '=="AB-12"' in rule and '+="mnt-stick.mount"' in rule, rule
        assert ask("/mnt/stick", "mount", False) == (True, "done") and not os.listdir(care.UDEV)
    assert ask("/mnt/stick", "unplug", True) == (True, "done") and '"AB-12"' in open(care.trusted()["AB-12"]).read()
    assert ask("/mnt/stick", "unplug", False) == (True, "done") and care.trusted() == {} and not os.listdir(care.POLKIT)
    write(care.TRUSTED, text='{"AB-12": "/etc/passwd"}'); assert ask("/mnt/stick", "unplug", False) == (False, "failed")
    assert ask("/", "unplug", True) == (False, "unknown"); os.unlink(care.TRUSTED)

    # ---- programs: found by window, with all their children
    def app(name, script="trap 'kill $!; exit 0' TERM; sleep 60 & wait"):
        path = f"{home}/bin/{name}"; shutil.copy(bash, path)
        p = subprocess.Popen([path, "-c", script], start_new_session=True); running.append(p); time.sleep(0.3)
        return p
    def show(*wins): write(home + "/windows", text=json.dumps([{"pid": p.pid, "class": c, "address": a, "mapped": True} for p, c, a in wins]))
    def listed(): return {p["class"]: p for p in call("look")["programs"] if p["windows"]}

    editor = app("editor"); show((editor, "Editor", "0x1"), (editor, "Editor", "0x2"))
    got = listed(); assert set(got) == {"Editor"} and got["Editor"]["windows"] == 2 and got["Editor"]["size"] > 0, got
    assert got["Editor"]["count"] == 2 and {p["name"] for p in got["Editor"]["parts"]} == {"editor", "sleep"} and got["Editor"]["age"] < 60, got
    name = got["Editor"]["id"]
    assert call("close", "1-1")["code"] == "gone"
    assert call("close", name.split("-")[0] + "-1")["code"] == "gone" and editor.poll() is None        # same number, another start: a different program
    assert call("close", name)["code"] == "open" and editor.poll() is None                             # it did not want to: nothing is forced
    said = open(home + "/said").read(); assert "address:0x1" in said and "address:0x2" in said
    write(home + "/obeys", text=str(editor.pid)); assert call("close", name) == {"ok": True, "code": "closed"}
    editor.wait(5); os.unlink(home + "/obeys")

    player = app("player"); show((player, "Player", "0x5")); name = listed()["Player"]["id"]
    write(home + "/obeys", text="")                       # the window goes, the program stays
    assert call("close", name) == {"ok": True, "code": "tray"} and player.poll() is None; os.unlink(home + "/obeys")

    stuck = app("stuck", "trap '' TERM; while :; do sleep 1; done"); bystander = app("bystander"); show((stuck, "Stuck", "0x3"))
    assert call("close", listed()["Stuck"]["id"], "force") == {"ok": True, "code": "closed"}
    assert stuck.wait(5) != 0 and bystander.poll() is None

    # ---- a drive that was pulled out while in use: who holds it, and nothing by force
    top = home + "/gone drive"; os.makedirs(top + "/deep"); dead = dict(path=top, name="gone drive", device=""); there = [dead]
    care.devices.lost = lambda: there; asked = []; care.ADMIN = ["sh", "-c", 'echo "$@" >> "$HOME/asked"; exit $(cat "$HOME/code")', "sh"]
    def do(verb, *args):
        said = []; care.say = lambda ok, code="", **more: said.append(dict(more, ok=ok, code=code)) or 0
        getattr(care, verb)(*args); return said[0]
    viewer = app("viewer", f"cd '{top}'; trap 'kill $!; exit 0' TERM; sleep 60 & wait"); show((viewer, "Viewer", "0x6"))
    copy = subprocess.Popen(["sleep", "60"], stdout=open(top + "/half", "w"), start_new_session=True); term = subprocess.Popen([bash], cwd=top, stdin=subprocess.PIPE, start_new_session=True)
    looker = subprocess.Popen(["sleep", "60"], stdin=open(top + "/half"), start_new_session=True); running += [copy, term, looker]; time.sleep(0.3)
    who = {h["id"].split("-")[0]: h for h in care.holders(top)}
    assert {p: h["kind"] for p, h in who.items()} == {str(viewer.pid): "app", str(copy.pid): "work", str(term.pid): "shell", str(looker.pid): "work"}, who       # and not the viewer's own sleep
    assert who[str(copy.pid)]["writing"] == [top + "/half"] and who[str(looker.pid)]["writing"] == [], who
    assert do("rescue", top)["code"] == "absent"; dead["device"] = "/dev/sdz1"
    r = do("rescue", top); assert r["code"] == "used" and len(r["users"]) == 4 and not os.path.exists(home + "/asked"), r
    assert do("release", top, who[str(term.pid)]["id"], True)["code"] == "unknown" and term.poll() is None
    assert do("release", top, f"{os.getpid()}-1")["code"] == do("release", top, f"{copy.pid}-1", True)["code"] == do("release", home, who[str(copy.pid)]["id"])["code"] == "gone" and copy.poll() is None
    for p in (copy, looker): assert do("release", top, who[str(p.pid)]["id"])["ok"]
    for p in (viewer, term): os.killpg(p.pid, 9); p.wait()
    assert care.holders(top) == []
    if shutil.which("systemd-escape"):
        for code, answer in (("126", "cancelled"), ("127", "failed"), ("11", "used"), ("12", "mountfail"), ("0", "mountfail")):        # 0: it says done, but the dead drive is still there
            write(home + "/code", text=code); assert do("rescue", top)["code"] == answer, (code, answer)
        said = open(home + "/asked").read(); assert ".mount " + top in said and " -l" not in said and "umount" not in care.RESCUE, said
    there.clear(); assert do("rescue", top)["code"] == do("rescue", "/")["code"] == "unknown"
    write(top + "/deep/new.jpg", 10); os.symlink(outside, top + "/link"); now = int(time.time())
    r = care.written(top, now); assert r["whole"] and {f["name"]: f["size"] for f in r["files"]}.get("deep/new.jpg") == 10 and "half" in {f["name"] for f in r["files"]} and not any("precious" in f["name"] for f in r["files"]), r
    assert care.written(top, now - 1000)["count"] == 0 and care.written(top, now, seconds=-1)["whole"] is False

    # ---- the desktop itself is never listed, whatever has a window
    for vital in ("Hyprland", "qs", "fcitx5"):
        p = app(vital); show((p, vital, "0x4"))
        assert listed() == {}, vital
        born = open(f"/proc/{p.pid}/stat").read().rpartition(")")[2].split()[19]
        assert call("close", f"{p.pid}-{born}", "force")["code"] == "gone" and p.poll() is None, vital
    print("ok")
finally:
    for p in running:
        try: os.killpg(p.pid, 9) if os.getpgid(p.pid) == p.pid else p.kill()
        except OSError: pass
    shutil.rmtree(home, ignore_errors=True); shutil.rmtree(outside, ignore_errors=True)
