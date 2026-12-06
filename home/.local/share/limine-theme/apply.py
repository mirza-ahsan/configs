#!/usr/bin/env python3
"""Root step: install what build.py made. Copies the wallpapers to the boot partition and replaces only the look
settings in the Limine header; boot entries, timeout and default entry are checked to be unchanged.

  pkexec python3 -I ~/.local/share/limine-theme/apply.py      (or with sudo, in a terminal)
"""
import os, sys, shutil, time, hashlib, re
src = sys.argv[1] if len(sys.argv) > 1 else os.path.dirname(os.path.abspath(__file__)) + "/out"
conf = "/boot/limine.conf"
LOOK = {"term_font_scale","wallpaper","wallpaper_style","term_margin","term_margin_gradient","term_background",
        "backdrop","term_palette","term_palette_bright","term_foreground","term_foreground_bright","term_background_bright"}
old = open(conf).read()
lines = old.split("\n")
first = next(i for i, l in enumerate(lines) if l.lstrip().startswith("/"))
header, entries = lines[:first], "\n".join(lines[first:])
branding = dict(l.split(": ", 1) for l in open(src + "/branding.txt").read().split("\n") if l)
kept, inblock = [], False
for l in header:
    if l.startswith("# >>> limine look"): inblock = True; continue
    if l.startswith("# <<< limine look"): inblock = False; continue
    if inblock or not l.strip() or (l.startswith("#") and not l.startswith("###")): continue
    key = l.split(":", 1)[0].strip()
    if key in LOOK: continue
    kept.append(f"{key}: {branding[key]}" if key in branding else l)
new_header = "\n".join(kept) + "\n\n" + open(src + "/look.conf").read() + "\n"
new = new_header + entries
settings = lambda text: {l.split(":",1)[0]: l.split(":",1)[1].strip() for l in text.split("\n") if ":" in l and not l.startswith("#")}
before, after = settings("\n".join(header)), settings(new_header)
for k in ("timeout", "quiet", "default_entry", "interface_branding", "hash_mismatch_panic"):
    assert before.get(k) == after.get(k), f"{k} would change: {before.get(k)} -> {after.get(k)}"
assert new.endswith(entries) and new.count("\n/") == old.count("\n/"), "boot entries would change"
images = sorted(os.listdir(src + "/limine-theme"))
need = sum(os.path.getsize(f"{src}/limine-theme/{n}") for n in images)
assert shutil.disk_usage("/boot").free > need + 300_000_000, "not enough free space on /boot"

os.makedirs("/var/backups/limine", mode=0o700, exist_ok=True)
stamp = time.strftime("%Y%m%d-%H%M%S")
shutil.copyfile(conf, f"/var/backups/limine/limine.conf.{stamp}")
shutil.copyfile(conf, "/boot/limine.conf.pre-theme")
os.makedirs("/boot/limine-theme", exist_ok=True)
sha = lambda p: hashlib.sha256(open(p, "rb").read()).hexdigest()
for n in images:
    shutil.copyfile(f"{src}/limine-theme/{n}", f"/boot/limine-theme/{n}")
    assert sha(f"{src}/limine-theme/{n}") == sha(f"/boot/limine-theme/{n}"), "image copy differs: " + n
assert open(conf).read() == old, "limine.conf changed while working; nothing written"
with open(conf + ".new", "w") as f:
    f.write(new); f.flush(); os.fsync(f.fileno())
os.replace(conf + ".new", conf)
for n in os.listdir("/boot/limine-theme"):  # wallpapers of an earlier look
    if n.endswith(".jpg") and n not in images:
        os.remove("/boot/limine-theme/" + n)
os.sync()
check = open(conf).read()
assert check == new
print(new_header)
print("entries unchanged:", check.endswith(entries), "| entry lines:", check.count("\n/"))
for m in re.findall(r"^wallpaper: boot\(\):([^#\s]+)", check, re.M):
    print("exists" if os.path.isfile("/boot" + m) else "MISSING", m)
print("backup:", f"/var/backups/limine/limine.conf.{stamp}", "and /boot/limine.conf.pre-theme")
