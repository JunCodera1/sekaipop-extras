"""Game hub: finding games, download progress, missing drives, time played, starting and closing. All in a made-up home."""
import importlib.machinery, importlib.util, json, os, shutil, subprocess, sys, tempfile, time

tool = os.path.abspath(sys.argv[1])
home = tempfile.mkdtemp()
running = []
try:
    data = home + "/.local/share"; games = home + "/drive/games"
    for d in (data + "/anime-game-launcher", data + "/Steam/steamapps", data + "/applications", home + "/.config/sekai-extras/covers", home + "/bin", home + "/run"):
        os.makedirs(d)
    def write(path, text, mode=0o644):
        os.makedirs(os.path.dirname(path), exist_ok=True)
        with open(path, "w") as f: f.write(text)
        os.chmod(path, mode)
    write(data + "/anime-game-launcher/config.json", json.dumps({"launcher": {"edition": "Global"}, "game": {"path": {"global": games + "/G", "china": "/x"}}}))
    manifest = '"AppState"\n{\n\t"appid"\t\t"%s"\n\t"name"\t\t"%s"\n\t"StateFlags"\t\t"%s"\n\t"BytesToDownload"\t\t"200"\n\t"BytesDownloaded"\t\t"50"\n\t"LastPlayed"\t\t"99"\n}\n'
    for app, name, flags in (("10", "Good\u2122 Game", 4), ("11", "Half Game", 1026), ("12", "Proton 10.0", 4)):
        write(f"{data}/Steam/steamapps/appmanifest_{app}.acf", manifest % (app, name, flags))
    shutil.copy(shutil.which("bash"), home + "/bin/Own.exe")        # not sleep: some systems have one program for all such tools, which goes by its name
    write(home + "/.config/sekai-extras/games.json", json.dumps([{"id": "own", "name": "Own", "run": home + "/bin/Own.exe -c 'sleep 20; :'", "exe": "Own.exe"}, {"id": "Bad Id", "run": "x"}, {"id": "broken", "run": "/no/such/program"}]))
    write(home + "/.config/sekai-extras/covers/own.png", "x")
    write(home + "/fstab", f"# note\nUUID=1 / ext4 defaults 0 1\nUUID=2 {home}/drive ext4 defaults 0 2\n")
    write(home + "/bin/hyprctl", "#!/bin/sh\necho '[]'\n", 0o755)
    env = {"HOME": home, "PATH": home + "/bin:" + os.environ["PATH"], "XDG_RUNTIME_DIR": home + "/run", "SEKAI_FSTAB": home + "/fstab", "LANG": "en_US.UTF-8"}
    os.environ.clear(); os.environ.update(env)

    def call(*args):
        r = subprocess.run([sys.executable, "-I", tool, *args], capture_output=True, text=True, timeout=30)
        return json.loads(r.stdout)
    def state():
        return {g["id"]: g for g in call("list")["games"]}

    s = state()
    assert set(s) == {"genshin", "steam-10", "steam-11", "own", "broken"}, set(s)
    assert s["steam-10"]["name"] == "Good Game" and s["steam-10"]["state"] == "ready" and s["steam-10"]["last"] == 99
    assert s["steam-11"]["state"] == "partial" and (s["steam-11"]["have"], s["steam-11"]["all"]) == (50, 200)
    assert s["own"]["cover"].endswith("covers/own.png")
    assert s["genshin"]["state"] == "drive" and s["genshin"]["drive"] == home + "/drive"
    assert call("play", "genshin") == {"ok": False, "code": "drive"}

    write(home + "/fstab", "")
    assert state()["genshin"]["state"] == "absent"
    write(games + "/G/pkg_version", "".join(json.dumps({"remoteName": n, "fileSize": 100}) + "\n" for n in ("a", "b", "c", "d")) + "not json\n")
    write(games + "/G/a", "x" * 100)
    g = state()["genshin"]
    assert g["state"] == "partial" and (g["have"], g["all"]) == (100, 400), g
    for n in "bcd": write(f"{games}/G/{n}", "x" * 100)
    assert state()["genshin"]["state"] == "ready" and state()["genshin"]["launcher"]
    write(home + "/bin/an-anime-game-launcher", '#!/bin/sh\necho "args:$*" > "$HOME/started"\n', 0o755)
    assert call("play", "genshin")["ok"] and open(home + "/started").read() == "args:\n"      # the launcher's window, not the game itself

    assert call("stop", "own")["code"] == "notrunning"
    assert call("play", "broken") == {"ok": False, "code": "nostart"}
    assert call("play", "own") == {"ok": True, "code": "started"}
    assert state()["own"]["state"] == "playing"
    assert call("play", "own")["code"] == "running"                 # never a second copy
    assert call("stop", "own") == {"ok": True, "code": "stopped"}
    assert state()["own"]["state"] == "ready"
    assert call("play", "nothing")["code"] == "unknown"

    # the watcher itself, with a clock of our own
    loader = importlib.machinery.SourceFileLoader("hub", tool); sys.dont_write_bytecode = True
    hub = importlib.util.module_from_spec(importlib.util.spec_from_loader("hub", loader)); loader.exec_module(hub)
    clock = [1000.0]; table = {}; sent = []; bytes_out = [0]
    hub.time.monotonic = lambda: clock[0]
    hub.programs = lambda: table; hub.notify = lambda *a: sent.append(a); hub.written = lambda pids: bytes_out[0]
    w = hub.Watcher()
    def look(seconds):
        clock[0] += seconds; items = w.look(); w.news(items); return {i["id"]: i for i in items}
    table[1] = (0, ["/x/Own.exe", "60"])
    look(3); look(3)
    assert look(3)["own"]["seconds"] == 9
    assert look(5000)["own"]["seconds"] == 18                       # a long gap is not play time
    front = [{1}]; hub.front_program = lambda: front[0]
    assert look(20)["own"]["unseen"] == 0
    front[0] = {77}; look(20); assert look(3600)["own"]["unseen"] == 3600      # open for an hour behind something else
    front[0] = {1}; assert look(20)["own"]["unseen"] == 0
    table.clear()
    table.update({5: (1, ["/s/reaper", "SteamLaunch", "AppId=10"]), 6: (5, ["wine", "game"]), 7: (1, ["bash", "AppId=10"])})
    assert look(3)["steam-10"]["state"] == "playing" and hub.pids_of(hub.games()["steam-10"], table) == {5, 6}

    table.clear(); table[9] = (1, ["/usr/bin/an-anime-game-launcher"])
    for n in "bcd": os.unlink(f"{games}/G/{n}")
    look(3); assert look(12)["genshin"]["state"] == "partial"       # open, but writing nothing
    for _ in range(4): bytes_out[0] += 50_000_000; g = look(12)["genshin"]
    assert g["state"] == "downloading" and g["speed"] == 0
    write(games + "/G/b", "x" * 100); hub.TICK = 3
    for _ in range(2): bytes_out[0] += 50_000_000; g = look(12)["genshin"]
    assert g["state"] == "downloading" and g["have"] == 200 and g["speed"] >= 1 and g["left"] > 0, g
    # the last few percent are still a download, not "ready"
    write(games + "/G/pkg_version", "".join(json.dumps({"remoteName": n, "fileSize": s}) + "\n" for n, s in (("a", 100), ("b", 100), ("c", 1800), ("d", 40))))
    write(games + "/G/c", "x" * 1800)
    for _ in range(2): bytes_out[0] += 50_000_000; g = look(12)["genshin"]
    assert g["state"] == "downloading" and not sent, g
    assert look(12)["genshin"]["state"] == "downloading" and not sent   # nor is a short pause
    write(games + "/G/d", "x" * 40)
    assert look(12)["genshin"]["state"] == "ready" and len(sent) == 1, sent
    os.unlink(games + "/G/d")                                       # a game that lives without a file is ready, launcher open or not
    look(100); assert look(12)["genshin"]["state"] == "ready"
    # a look that fails is skipped, not fatal
    looks = []
    def shaky():
        looks.append(1)
        if len(looks) == 1: raise OSError("pulled out")
        raise KeyboardInterrupt
    w.look = shaky; hub.time.sleep = lambda s: None
    try: w.run()
    except KeyboardInterrupt: pass
    assert len(looks) == 2
    w.flush(); assert json.load(open(hub.TIMES))["own"]["seconds"] == 54
    print("ok")
finally:
    subprocess.run(["pkill", "-f", home + "/bin/Own.exe"])
    shutil.rmtree(home)
