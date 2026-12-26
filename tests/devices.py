"""Check the drive rules with made-up drives and a pretend udisksctl. No real drive is touched."""
import importlib.machinery, importlib.util, sys
sys.dont_write_bytecode = True
loader = importlib.machinery.SourceFileLoader("devices", sys.argv[1])
dev = importlib.util.module_from_spec(importlib.util.spec_from_loader("devices", loader)); loader.exec_module(dev)

def part(path, fs="ext4", at=None, **more):
    return dict(path=path, name=path[5:], type="part", size=10**9, fstype=fs, mountpoints=[at], **more)
def disk(path, *parts, tran="usb", **more):
    return dict(dict(path=path, name=path[5:], type="disk", size=2 * 10**9, tran=tran, rm=False, hotplug=tran == "usb", mountpoints=[None], children=list(parts)), **more)
def one(d, fstab=""): return dev.drives([d], fstab)[0]

# which disks are listed, and which are protected
assert dev.drives([disk("/dev/nvme0n1", part("/dev/nvme0n1p1", at="/"), tran="nvme")], "") == []
assert dev.drives([disk("/dev/sdb", size=0)], "") == [], "empty card reader"
assert not one(disk("/dev/sdb", part("/dev/sdb1", at="/run/media/me/A")))["fixed"]
assert not one(disk("/dev/sdb", part("/dev/sdb1")))["fixed"]
assert one(disk("/dev/sdb", part("/dev/sdb1", at="/mnt/data")))["fixed"], "mounted by hand"
assert one(disk("/dev/sdb", part("/dev/sdb1", fs="swap", at="[SWAP]")))["fixed"]
for line in ("UUID=ab-1 /x ext4", 'UUID="ab-1" /x ext4', "LABEL=DATA /x ext4", "/dev/sdb1 /x ext4", "  PARTUUID=p1 /x ext4"):
    assert one(disk("/dev/sdb", part("/dev/sdb1", uuid="ab-1", label="DATA", partuuid="p1")), line)["fixed"], line
assert not one(disk("/dev/sdb", part("/dev/sdb1", uuid="ab-1")), "# UUID=ab-1 /x\n\nUUID=ab-12 /y ext4")["fixed"]
inner = dict(part("/dev/mapper/x", at="/mnt/secret"), type="crypt")
assert one(disk("/dev/sdb", part("/dev/sdb1", fs="crypto_LUKS", children=[inner])))["fixed"], "mounted inside an unlocked partition"
assert [v["locked"] for v in one(disk("/dev/sdb", part("/dev/sdb1", fs="crypto_LUKS")))["volumes"]] == [True]
assert one(disk("/dev/sdb", fstype="vfat", label="STICK"))["volumes"][0]["id"] == "/dev/sdb", "no partition table"

# ejecting
calls = []
def world(d, fstab="", stuck=()):
    calls.clear()
    def run(*cmd, timeout=None):
        calls.append((cmd[1], cmd[3]))
        if cmd[1] == "unmount":
            if cmd[3] in stuck: return 1, "target is busy"
            for n in dev.tree(d):
                if n["path"] == cmd[3]: n["mountpoints"] = [None]
        return 0, ""
    dev.LEAVING = "/dev/null"
    dev.run, dev.blocks, dev.read, dev.users_of = run, lambda: [d], lambda path: fstab, lambda points: ["editor"]

world(disk("/dev/sdb", part("/dev/sdb1", at="/run/media/me/A"), part("/dev/sdb2", at="/run/media/me/B")))
assert dev.eject("/dev/sdb") is None
assert sorted(calls[:2]) == [("unmount", "/dev/sdb1"), ("unmount", "/dev/sdb2")] and calls[2:] == [("power-off", "/dev/sdb")], calls
world(disk("/dev/sdb", part("/dev/sdb1", at="/run/media/me/A")), stuck=["/dev/sdb1"])
assert dev.eject("/dev/sdb") == ("busy", ["editor"]) and calls == [("unmount", "/dev/sdb1")], "a busy drive stays on"
world(disk("/dev/sdb", part("/dev/sdb1", at="/run/media/me/A"), rm=True))
assert dev.eject("/dev/sdb") is None and calls == [("unmount", "/dev/sdb1")], "readers keep their power"
world(disk("/dev/sdb", part("/dev/sdb1", at="/mnt/data")))
assert dev.eject("/dev/sdb") == "fixed" and calls == []
world(disk("/dev/sdb", part("/dev/sdb1", uuid="u")), fstab="UUID=u /mnt/data ext4")
assert dev.eject("/dev/sdb") == "fixed" and calls == []
assert dev.eject("/dev/sdz") == "gone" and dev.eject("/dev/sdb1") == "gone" and calls == []
assert dev.open_volume("/dev/sdb") == "gone" and calls == [], "only listed volumes open"

# pulled out while in use: still mounted, but its device number is gone
import os, tempfile
world(disk("/dev/sdb", part("/dev/sdb1", uuid="u")))
box = tempfile.mkdtemp(); os.makedirs(box + "/numbers/8:17"); os.makedirs(box + "/by-uuid")
dev.NUMBERS, dev.BY, dev.MOUNTS, dev.FSTAB = box + "/numbers/", box + "/by-", "mounts", "fstab"
table = {"fstab": "UUID=root / ext4\nUUID=u /mnt/my\\040data ext4 defaults 0 2\n# UUID=x /mnt/old ext4\nUUID=net /mnt/net btrfs"}
dev.read = lambda path: table.get(path, "")
def mounted(*rows): table["mounts"] = "\n".join(f"50 26 {n} / {at} rw - ext4 {d} rw" for n, at, d in rows)
mounted(("259:2", "/", "/dev/nvme0n1p2"), ("8:17", "/mnt/my\\040data", "/dev/sdb1")); assert dev.lost() == [], "alive, and / is never lost"
mounted(("8:1", "/mnt/my\\040data", "/dev/sda1"), ("8:1", "/mnt/old", "/dev/sda1"), ("8:1", "/run/media/me/X", "/dev/sda1"), ("0:44", "/mnt/net", "net"))
assert dev.lost() == [dict(path="/mnt/my data", name="my data", device="")], dev.lost()
dev.device_for = lambda spec: "/dev/sdb1" if spec == "UUID=u" else ""
assert dev.lost()[0]["device"] == "/dev/sdb1"
assert dev.open_volume("/dev/sdb1") == "lost" and calls == [], "never mounted on top of its dead self"
mounted(("8:1", "/mnt/my\\040data", "/dev/sda1"), ("8:17", "/mnt/my\\040data", "/dev/sdb1")); assert dev.lost() == [], "the newest one counts"
import shutil; shutil.rmtree(box)
