"""The week: which commits count, on which day, and the report. Usage: week.py path/to/sekai-projects"""
import sys; sys.dont_write_bytecode = True
import datetime, importlib.machinery, importlib.util, json, os, subprocess, tempfile, time

T = tempfile.TemporaryDirectory(); H = os.path.realpath(T.name)
for k in list(os.environ):
    if k.startswith(("XDG_", "GIT_")): del os.environ[k]
os.environ.update(HOME=H, XDG_RUNTIME_DIR=H + "/run", XDG_DATA_DIRS=H + "/none", LANG="C.UTF-8", GIT_CONFIG_NOSYSTEM="1", TZ="Asia/Ho_Chi_Minh"); time.tzset()
loader = importlib.machinery.SourceFileLoader("board", sys.argv[1])
spec = importlib.util.spec_from_loader("board", loader); b = importlib.util.module_from_spec(spec); loader.exec_module(b)


def at(day, clock="12:00"): return int(datetime.datetime.fromisoformat(f"2026-12-{day:02}T{clock}:00").timestamp())


def sh(where, *args, when=1700000000, late=None, mail="me@example.org"):
    env = {**os.environ, "GIT_AUTHOR_DATE": f"{when} +0000", "GIT_COMMITTER_DATE": f"{late or when} +0000", "GIT_AUTHOR_EMAIL": mail, "GIT_AUTHOR_NAME": "X"}
    return subprocess.run(["git", "-C", where, *args], check=True, capture_output=True, text=True, env=env).stdout.strip()


def put(path, text):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w") as f: f.write(text)


def repo(name):
    p = f"{H}/projects/{name}"; os.makedirs(p); sh(p, "init", "-q", "-b", "main"); return p


def commit(p, subject, when, **more): sh(p, "commit", "-q", "--allow-empty", "-m", subject, when=when, **more)


put(H + "/.gitconfig", "[user]\n name = Me\n email = Me@example.org\n[commit]\n gpgsign = false\n")
first, last = datetime.date(2026, 12, 21), datetime.date(2026, 12, 27)
shop = repo("shop")
commit(shop, "before", at(20, "23:59")); commit(shop, "feat(cart): add a cart", at(21, "00:00")); commit(shop, "somebody else", at(22), mail="you@example.org")
commit(shop, "fix(cart): count twice", at(23)); commit(shop, "same words", at(24)); commit(shop, "same words", at(25)); commit(shop, "late on Sunday", at(27, "23:59")); commit(shop, "after", at(28, "00:00"))
# written before, rebased this week: it belongs to the day it was written
commit(shop, "old work", at(10), late=at(24))
# the same commit after a rebase, on another branch: once
sh(shop, "checkout", "-q", "-b", "copy", "HEAD~7"); commit(shop, "fix(cart): count twice", at(23), late=at(26))
# a stash is no work done, a commit on no branch is
put(shop + "/f", "1"); sh(shop, "add", "-A"); sh(shop, "stash", "-q", when=at(24))
sh(shop, "worktree", "add", "-q", "--detach", H + "/projects/shop-loose"); commit(H + "/projects/shop-loose", "on no branch", at(26))
# a second clone, a merge, another address of mine in one project, one that is hidden, one that cannot be read
sh(H, "clone", "-q", shop, H + "/projects/shop-again")
side = repo("side"); sh(side, "config", "user.email", "me@work.example"); commit(side, "root", at(1)); sh(side, "checkout", "-q", "-b", "x"); commit(side, "docs: say how", at(22), mail="me@work.example")
sh(side, "checkout", "-q", "main"); commit(side, "Đặt tên", at(22, "13:00")); sh(side, "merge", "-q", "--no-ff", "-m", "merge x", "x", when=at(22, "14:00"))
away = repo("away"); commit(away, "hidden", at(22)); b.hide(away, True)
os.makedirs(H + "/projects/broken/.git"); repo("empty")
put(b.PLAYED, json.dumps({"rok": {"seconds": 9000, "last": 1, "days": {"2026-12-20": 1000, "2026-12-26": 5400, "2026-12-27": 30.5}}, "old": {"seconds": 7200, "last": 1}, "short": {"seconds": 5, "last": 1, "days": {"2026-12-26": 5}}}))
put(b.RUN + "/sekai-games.json", json.dumps({"games": [{"id": "rok", "name": "Rise"}]}))

w = b.week(first, last); by = {p["name"]: p for p in w["projects"]}
assert [p["name"] for p in w["projects"]] == ["shop", "side"], w
assert by["shop"]["days"] == [1, 0, 1, 1, 1, 1, 1] and by["shop"]["total"] == 6, by["shop"]
assert by["shop"]["commits"] == ["Add a cart", "Fix: count twice", "Same words", "On no branch", "Late on Sunday"], by["shop"]
assert by["side"]["days"] == [0, 2, 0, 0, 0, 0, 0] and by["side"]["commits"] == ["Docs: say how", "Đặt tên"], by["side"]
assert w["unread"] == ["broken"]
assert [(g["name"], g["days"], g["total"]) for g in w["games"]] == [("Rise", [0, 0, 0, 0, 0, 5400, 30], 5430)] and w["start"] == "2026-12-20", w["games"]
assert w["before"] == int(9000 - 6430.5 + 7200), w["before"]
put(b.SETTINGS, json.dumps({"emails": ["you@example.org"]})); assert next(p for p in b.week(first, last)["projects"] if p["name"] == "shop")["total"] == 7

assert [b.tidy(s) for s in ("feat!: x", "chore: y", "fix: z", "Fixed: it", "feature: q", "ci(x): run", "feat:", "")] == ["X", "Y", "Fix: z", "Fixed: it", "Feature: q", "Ci: run", "Feat:", ""]
put(b.CONFIG + "/lang", "vi"); text = b.report(first, last, [side])
assert text == "Công việc từ 21/12/2026 đến 27/12/2026\n\nside (2 commit)\n- Docs: say how\n- Đặt tên\n", text
assert "Không có commit nào" in b.report(first, last, ["/nowhere"])
assert b.dates("2026-12-27", "2026-12-21") is None and b.dates("x", "y") is None and b.dates("2020-01-01", "2026-01-01") is None and b.dates("2026-12-21", "2027-01-03")

# copying: a program that stays in the background, as wl-copy does, holds nothing up
put(H + "/copy", f"#!/bin/sh\ncat > {H}/clip\n(sleep 20.125) &\n"); os.chmod(H + "/copy", 0o755); os.environ["SEKAI_COPY"] = H + "/copy"
start = time.time(); assert b.main(["copy", "2026-12-21", "2026-12-27", side]) == 0 and open(H + "/clip").read() == text and time.time() - start < 5
subprocess.run(["pkill", "-f", "sleep 20.125"])
print("ok")
