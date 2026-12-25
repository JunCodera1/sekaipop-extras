"""Running projects, with real services of the user's systemd and throwaway programs. Usage: runs.py path/to/sekai-projects"""
import sys; sys.dont_write_bytecode = True
import json, os, shutil, socket, subprocess, tempfile, time

BOARD = os.path.realpath(sys.argv[1]); T = tempfile.TemporaryDirectory(); H = os.path.realpath(T.name)
BUS = os.environ.get("DBUS_SESSION_BUS_ADDRESS") or f"unix:path=/run/user/{os.getuid()}/bus"
for k in list(os.environ):
    if k.startswith(("XDG_", "GIT_")): del os.environ[k]
os.environ.update(HOME=H, XDG_RUNTIME_DIR=H + "/run", XDG_CONFIG_HOME=H + "/.config", XDG_STATE_HOME=H + "/state", XDG_DATA_HOME=H + "/data", XDG_DATA_DIRS=H + "/none", LANG="C.UTF-8", SHELL="/bin/sh", DBUS_SESSION_BUS_ADDRESS=BUS, PATH=H + "/bin:" + os.environ["PATH"])

for part in ("systemd", "bus"):          # a runtime folder of its own, but the real systemd
    os.makedirs(H + "/run", exist_ok=True); os.symlink(f"/run/user/{os.getuid()}/{part}", f"{H}/run/{part}")


def put(path, text, mode=0o644):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w") as f: f.write(text)
    os.chmod(path, mode)


def ask(*args): return json.loads(subprocess.run([sys.executable, BOARD, *args], capture_output=True, text=True).stdout)
def trees(): return {t["path"]: t for p in ask("look")["projects"] for t in p["trees"]}
def now(key): return next((r for r in ask("runs")["runs"] if r["id"] == key), None)


def until(what, seconds=8):
    end = time.time() + seconds
    while time.time() < end:
        got = what()
        if got: return got
        time.sleep(0.15)
    raise AssertionError("waited too long: " + json.dumps(ask("runs")))


def project(name):
    p = f"{H}/projects/{name}"; os.makedirs(p); subprocess.run(["git", "init", "-q", p], check=True); return p


# ---- what can be run -------------------------------------------------------------------------------
web = project("web"); put(web + "/package.json", '{"scripts": {"dev": "x", "build": "x", "dev:api": "x", "dev:a;b": "x"}, "dependencies": {"y": "1"}}'); put(web + "/pnpm-lock.yaml", "")
expo = project("expo"); put(expo + "/package.json", '{"scripts": {"start": "expo start", "web": "x"}, "dependencies": {"expo": "1"}}'); os.makedirs(expo + "/node_modules")
many = project("many"); put(many + "/one/pubspec.yaml", ""); put(many + "/one/lib/main.dart", ""); put(many + "/api server/pom.xml", "<a>spring-boot-starter</a>"); put(many + "/api server/mvnw", "", 0o755); put(many + "/compose.yaml", "")
odd = project("odd"); put(odd + "/package.json", '{"scripts": ["dev"]}')
t = trees(); said = lambda p: [(r["name"], r["command"], r["window"], r["missing"]) for r in t[p]["runs"]]
assert said(web) == [("install", "pnpm install", False, False), ("dev", "pnpm run dev", False, True), ("dev:api", "pnpm run dev:api", False, True)], said(web)
assert said(expo) == [("web", "npm run web", False, False), ("start", "npm run start", True, False)], said(expo)
assert said(many) == [("api server: Spring Boot", "./mvnw spring-boot:run", False, False), ("one", "flutter run", True, False), ("Docker", "docker compose up", False, False)], said(many)
assert t[many]["runs"][0]["folder"] == many + "/api server" and said(odd) == []
assert ask("run", web, t[web]["runs"][1]["id"])["code"] == "install"
assert ask("run", "/etc", t[web]["runs"][0]["id"])["code"] == "unknown" == ask("run", expo, t[web]["runs"][0]["id"])["code"] and not ask("stop", "../../x")["ok"]
assert ask("command", web, "quiet", " echo hi ")["ok"] and [r["command"] for r in trees()[web]["runs"]][0] == "echo hi" and ask("command", web, "quiet")["ok"] and len(trees()[web]["runs"]) == 3

if subprocess.run(["systemctl", "--user", "show", "-p", "Version"], capture_output=True).returncode or not shutil.which("ss"):
    print("SKIPPED the services: no systemd user session here"); sys.exit()

# ---- running it ------------------------------------------------------------------------------------
put(H + "/bin/notify-send", f'#!/bin/sh\nprintf "%s\\n" "$@" >> {H}/told\n', 0o755)
told = lambda: open(H + "/told").read() if os.path.exists(H + "/told") else ""
def free():
    with socket.socket() as s:
        for port in range(18300, 18400):
            try: s.bind(("127.0.0.1", port)); return port
            except OSError: pass
PORT = free()
put(H + "/server.py", """import http.server, os, signal, sys
if sys.argv[2:] == ["stubborn"]: signal.signal(signal.SIGTERM, lambda *a: os._exit(143))
s = http.server.ThreadingHTTPServer(("127.0.0.1", int(sys.argv[1])), http.server.BaseHTTPRequestHandler)
print("\\033[32mready\\033[0m on http://localhost:" + sys.argv[1], "in", os.getcwd(), flush=True); s.serve_forever()
""")
def custom(p, text): assert ask("command", p, "quiet", text)["ok"]; return trees()[p]["runs"][0]["id"]
started = []
def go(p, key): started.append(key); return ask("run", p, key)
try:
    # a folder and a command full of signs that shells and systemd treat in their own ways; the server is a child of a child
    hard = project("it's $HOME 100% \"odd\""); key = custom(hard, f'A=5 && sh -c "python3 {H}/server.py {PORT} stubborn; true" & echo "a=$A 50%h %% \\"q\\" $$HOME"; wait')
    assert go(hard, key)["ok"]
    r = until(lambda: (lambda r: r if r and r["ports"] else None)(now(key)))
    assert r["state"] == "running" and r["ports"] == [PORT] and r["memory"] > 0 and r["tree"] == hard, r
    lines = ask("log", key)["lines"]
    assert f"ready on http://localhost:{PORT} in {hard}" in lines and any("%h %%" in l for l in lines), lines
    assert ask("run", hard, key)["code"] == "running"           # pressed twice: still one
    assert json.load(open(H + "/run/sekai-runs/news"))["running"] == 1
    assert any(p["port"] == PORT and p["run"] == key and p["project"] == os.path.basename(hard) for p in ask("ports")["ports"])

    # the port is taken: a real crash, with the reason
    second = project("second"); two = custom(second, f"echo '> run Error: not me'; python3 {H}/server.py {PORT}"); go(second, two)
    r = until(lambda: (lambda r: r if r and r["state"] == "failed" else None)(now(two)))
    assert r["code"] == "1" and r["ports"] == [], r
    until(lambda: "second stopped with an error" in told() and "in use" in told() and "not me" not in told())
    assert json.load(open(H + "/run/sekai-runs/news"))["ended"]["name"] == "second"
    assert ask("stop", two)["ok"] and now(two) is None           # put away

    # the same with a message that names the port
    three = custom(second, f"echo 'Error: listen EADDRINUSE: address already in use :::{PORT}'; exit 1"); go(second, three)
    r = until(lambda: (lambda r: r if r and r["state"] == "failed" else None)(now(three)))
    assert r["clash"]["port"] == PORT and r["clash"]["run"] == key, r

    # stopping: everything goes, although it ends with 143, and nobody calls it an error
    before = told(); assert ask("stop", key)["ok"]
    until(lambda: now(key) is None); until(lambda: not os.path.exists(f"{H}/run/sekai-runs/{key}.json"))
    assert PORT not in [p["port"] for p in ask("ports")["ports"]] and not subprocess.run(["pgrep", "-f", f"{H}/server.py"], capture_output=True).stdout and told() == before, told()
    n = json.load(open(H + "/run/sekai-runs/news")); assert n["running"] == 0 and n["ended"]["asked"] and not n["ended"]["bad"], n

    # over by itself, without an error; and started again after that
    four = custom(second, "echo fine"); go(second, four)
    until(lambda: (now(four) or {}).get("state") == "done"); assert ask("log", four)["lines"] == ["fine"] and told() == before
    assert go(second, four)["code"] == "started"; until(lambda: (now(four) or {}).get("state") == "done")

    # in a terminal window (a stand-in): Stop closes it, and what runs in it
    put(H + "/bin/xterm", f'#!/bin/sh\n[ "$1" = -e ] || exit 9\nshift; systemd-run --user --quiet --scope -p KillMode=process --unit=sekai-test-$$ "$@" > {H}/window 2>&1 < /dev/null; true\n', 0o755); os.environ["TERMINAL"] = "xterm"
    assert ask("command", second, "window", f"trap '' HUP; echo in $PWD; python3 {H}/server.py {PORT}")["ok"]; five = trees()[second]["runs"][0]["id"]; go(second, five)
    until(lambda: os.path.exists(H + "/window") and f"in {second}" in open(H + "/window").read())
    until(lambda: now(five)["ports"] == [PORT])             # moved into another group by the terminal, and still known
    assert ask("stop", five)["ok"]; until(lambda: now(five) is None)
    until(lambda: not subprocess.run(["pgrep", "-f", f"{H}/server.py"], capture_output=True).stdout); assert told() == before
    # other ways to say that a port is taken
    six = custom(second, "echo 'Port 18399 is being used by another process'; exit 1"); go(second, six)
    assert until(lambda: (lambda r: r if r and r["state"] == "failed" else None)(now(six)))["clash"] == {"port": 18399, "by": "", "run": ""}
finally:
    for k in started:
        subprocess.run(["systemctl", "--user", "stop", f"sekai-run-{k}.service"], capture_output=True)
        subprocess.run(["systemctl", "--user", "reset-failed", f"sekai-run-{k}.service"], capture_output=True)
print("ok")
