"""The project board, on throwaway repositories. Usage: projects.py path/to/sekai-projects"""
import sys; sys.dont_write_bytecode = True
import importlib.machinery, importlib.util, json, os, subprocess, tempfile

T = tempfile.TemporaryDirectory(); H = os.path.realpath(T.name)
for k in list(os.environ):
    if k.startswith(("XDG_", "GIT_")): del os.environ[k]
os.environ.update(HOME=H, XDG_RUNTIME_DIR=H + "/run", XDG_DATA_DIRS=H + "/none", LANG="C.UTF-8", GIT_CONFIG_NOSYSTEM="1")
loader = importlib.machinery.SourceFileLoader("board", sys.argv[1])
spec = importlib.util.spec_from_loader("board", loader); b = importlib.util.module_from_spec(spec); loader.exec_module(b)


def sh(where, *args, when=1700000000, who="Me"):
    env = {**os.environ, "GIT_AUTHOR_DATE": f"{when} +0000", "GIT_COMMITTER_DATE": f"{when + 50} +0000", "GIT_AUTHOR_NAME": who, "GIT_AUTHOR_EMAIL": who + "@example.org"}
    return subprocess.run(["git", "-C", where, *args], check=True, capture_output=True, text=True, env=env).stdout.strip()


def put(path, text):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w") as f: f.write(text)


def repo(name, remote=True, who="Me"):
    p = f"{H}/{name}"; os.makedirs(p); sh(p, "init", "-q", "-b", "main")
    put(p + "/a.txt", "one\ntwo\nthree\n"); sh(p, "add", "-A"); sh(p, "commit", "-qm", "first", who=who)
    if remote:
        sh(H, "init", "-q", "--bare", f"{H}/far/{name}"); sh(p, "remote", "add", "origin", f"{H}/far/{name}"); sh(p, "push", "-qu", "origin", "main")
    return p


def board(): return {p["short"][2:]: p for p in b.look()["projects"]}


def commit(p, text, subject, when, file="a.txt"):
    put(f"{p}/{file}", text); sh(p, "add", "-A"); sh(p, "commit", "-qm", subject, when=when)


put(H + "/.gitconfig", "[user]\n name = Me\n email = me@example.org\n[commit]\n gpgsign = false\n")
clean = repo("projects/clean")
work = repo("projects/it's a \"test\"")
put(work + "/new file.txt", "x"); put(work + "/a.txt", "changed\n"); commit(work, "more\n", "pushed later", 1700000100, "b.txt"); put(work + "/a.txt", "again\n"); put(work + "/né w.txt", "y")

# a rebase: the same work under a new id is not "unpushed"
moved = repo("projects/moved")
commit(moved, "one\ntwo\nthree\nfour\n", "add four", 1700000200); sh(moved, "push", "-q")
sh(moved, "reset", "-q", "--hard", "HEAD~1"); commit(moved, "zero\none\ntwo\nthree\n", "add zero", 1700000300)
put(moved + "/a.txt", "zero\none\ntwo\nthree\nfour\n"); sh(moved, "add", "-A"); sh(moved, "commit", "-qm", "add four, better said", when=1700000200)

# an amended commit keeps its date and subject, but its content is not pushed
amended = repo("projects/amended")
commit(amended, "five\n", "five", 1700000400, "c.txt"); sh(amended, "push", "-q")
put(amended + "/c.txt", "five\nsix\n"); sh(amended, "add", "-A"); sh(amended, "commit", "-q", "--amend", "--no-edit")
# the same with a file git cannot show as text
raw = repo("projects/raw")
with open(raw + "/p.bin", "wb") as f: f.write(b"\0\1")
sh(raw, "add", "-A"); sh(raw, "commit", "-qm", "picture", when=1700000500); sh(raw, "push", "-q")
with open(raw + "/p.bin", "wb") as f: f.write(b"\0\2")
sh(raw, "add", "-A"); sh(raw, "commit", "-q", "--amend", "--no-edit")

# extra working folders belong to one project; a commit on no branch counts too
trees = repo("projects/trees")
sh(trees, "worktree", "add", "-q", "-b", "side", H + "/projects/trees-side"); put(H + "/projects/trees-side/n.txt", "n")
sh(trees, "worktree", "add", "-q", "--detach", H + "/projects/trees-loose"); commit(H + "/projects/trees-loose", "loose\n", "on no branch", 1700000600)
sh(trees, "stash", "list"); put(trees + "/a.txt", "stashed\n"); sh(trees, "stash", "-q")

alone = repo("projects/alone", remote=False)
os.makedirs(H + "/Desktop/fresh"); sh(H + "/Desktop/fresh", "init", "-q", "-b", "main"); put(H + "/Desktop/fresh/x", "x")
repo("theirs", who="Somebody"); repo("own", who="Me"); repo("projects/theirs", who="Somebody"); repo("projects/group/deep")
os.makedirs(H + "/projects/no-git"); os.makedirs(H + "/projects/broken/.git")

# a project may name programs for git to run: looking must not run them
trap = repo("projects/trap"); put(H + "/trap.sh", f"#!/bin/sh\ntouch {H}/sprung\n"); os.chmod(H + "/trap.sh", 0o755)
sh(trap, "config", "diff.external", H + "/trap.sh"); sh(trap, "config", "core.fsmonitor", H + "/trap.sh")
commit(trap, "later\n", "later", 1700000700)
if os.path.exists(H + "/sprung"): os.unlink(H + "/sprung")

# git cannot read what is changed here, but still knows the commits: that must not look like "all pushed"
junk = repo("projects/junk"); put(junk + "/.git/index", "junk")
# a project kept on another drive, with a link to it
os.makedirs(H + "/drive"); os.rename(repo("linked"), H + "/drive/linked"); os.symlink(H + "/drive/linked", H + "/projects/linked")
before = {p: os.stat(p + "/.git/index").st_mtime_ns for p in (clean, work, trees)}

s = board()
assert not os.path.exists(H + "/sprung")
assert before == {p: os.stat(p + "/.git/index").st_mtime_ns for p in before}, "looking wrote something"
assert set(s) == {"projects/clean", "projects/it's a \"test\"", "projects/moved", "projects/amended", "projects/raw", "projects/trees", "projects/alone", "Desktop/fresh", "own",
                  "projects/theirs", "projects/group/deep", "projects/broken", "projects/trap", "projects/junk", "drive/linked"}, set(s)
def short(name): p = s[name]; return p["unpushed"], sum(t["changed"] for t in p["trees"])
assert short("projects/clean") == (0, 0) and s["projects/clean"]["remote"]
w = s["projects/it's a \"test\""]
assert short("projects/it's a \"test\"") == (1, 2) and set(w["trees"][0]["files"]) == {"a.txt", "né w.txt"} and w["commits"][0]["branch"] == "main", w
assert [c["text"] for c in s["projects/moved"]["commits"]] == ["add zero"], s["projects/moved"]["commits"]
assert short("projects/amended") == (1, 0) and short("projects/raw") == (1, 0)
t = s["projects/trees"]
assert t["unpushed"] == 1 and t["commits"][0] == {"text": "on no branch", "time": 1700000650, "branch": ""} and t["stash"] == 1, t
assert [(x["branch"], x["changed"]) for x in t["trees"]] == [("main", 0), ("side", 1), ("", 0)] or {x["branch"] for x in t["trees"]} == {"main", "side", ""}
assert not s["projects/alone"]["remote"] and s["Desktop/fresh"]["empty"] and short("Desktop/fresh") == (0, 1)
assert not s["projects/junk"]["ok"] and s["projects/junk"]["unpushed"] == 0
assert not s["projects/broken"]["ok"] and s["projects/broken"]["time"] >= 0
assert oct(os.stat(b.CACHE).st_mode)[-3:] == "600"

# addresses: no name or token gets out, and only pages are opened
def page(url): sh(clean, "config", "remote.origin.url", url); return b.site(clean, "main")
assert page("https://me:secret@github.com/a/b.git") == "https://github.com/a/b" == page("git@github.com:a/b.git") == page("git@github-work:a/b") == page("ssh://git@github.com:22/a/b.git")
assert page("/srv/x.git") == page("file:///srv/x") == page("--upload-pack=x") == page("javascript:alert(1)") == ""
page("https://me:secret@github.com/a/b.git"); assert "secret" not in json.dumps(b.look())

# opening: only what the board shows, always as one argument
ran = []; b.start = lambda c, where: ran.append((c, where)) or True; b.show_window = lambda *a: False
put(H + "/.local/share/applications/code.desktop", "[Desktop Entry]\nExec=env -u SECRET sh --reuse %F\n[Desktop Action new]\nExec=nothing\n")
def last(*a):
    ran.clear(); ok = b.open_with(*a) == 0
    return ran[-1][0] if ok and ran else None
assert last(work, "") == ["env", "-u", "SECRET", "sh", "--reuse", work] and b.look()["editors"] == [{"id": "code", "name": "VS Code"}]
assert board()["projects/it's a \"test\""]["with"] == "code"
assert last(H + "/projects/trees-side", "folder") == ["xdg-open", H + "/projects/trees-side"] and last(clean, "web") == ["xdg-open", "https://github.com/a/b"]
assert last(H, "folder") is None and last("/etc", "folder") is None and last(H + "/theirs/../theirs", "") is None and last(work, "zed") is None
assert last(alone, "web") is None
assert all(b.known(x["path"]) == p["path"] for p in s.values() for x in p["trees"])

# hiding
assert b.hide(work, True) == 0 and board()["projects/it's a \"test\""]["hidden"] and b.hide(work, False) == 0 and not board()["projects/it's a \"test\""]["hidden"]
assert b.hide("/etc", True) == 1
put(b.SETTINGS, "{ broken"); assert b.hide(work, True) == 1 and open(b.SETTINGS).read() == "{ broken"
os.makedirs(H + "/work/one/.git"); put(b.SETTINGS, '{"folders": ["~/work"]}'); assert "work/one" in board()
print("ok")
