#!/usr/bin/env python3
"""Make Limine boot menu wallpapers and colors from an Omarchy theme. Runs as the user, writes ./out.

  build.py                      every wallpaper of the current theme
  build.py 1-on-pole 3-climb    only these (file names without extension)
  build.py --theme-dir DIR ...  another theme folder (holds colors.toml and backgrounds/)

Then apply.py (root) installs the result. Needs python-pillow.
"""
import glob, hashlib, os, shutil, subprocess, sys, tomllib
from PIL import Image

args = sys.argv[1:]
theme_dir = os.path.expanduser("~/.local/state/omarchy/current/theme")
if args[:1] == ["--theme-dir"]:
    theme_dir, args = args[1].rstrip("/"), args[2:]
    theme = os.path.basename(theme_dir)
else:
    theme = subprocess.run(["omarchy", "theme", "current"], capture_output=True, text=True, check=True).stdout.strip()
keep = set(args)

OUT = os.path.dirname(os.path.abspath(__file__)) + "/out"
shutil.rmtree(OUT, ignore_errors=True)
os.makedirs(OUT + "/limine-theme")
c = tomllib.load(open(theme_dir + "/colors.toml", "rb"))
h = lambda k: c[k].lstrip("#").lower()

W, H = 2560, 1600  # 16:10; change for a screen of another shape
TT = 0xC0  # transparency of the tint Limine adds on top
bg = tuple(int(h("background")[i:i + 2], 16) for i in (0, 2, 4))


def ramp(t, a, b, va, vb):
    t = min(max((t - a) / (b - a), 0), 1)
    t = t * t * (3 - 2 * t)
    return va + (vb - va) * t


# Limine centers the menu, so shade a soft oval in the middle toward the background color, plus bands for the title
# and key help at the top and the entry details at the bottom. The sides of each picture stay as they are.
def alpha(x, y):
    d = (((x - 0.5) / 0.24) ** 2 + ((y - 0.51) / 0.25) ** 2) ** 0.5
    return max(ramp(d, 0.55, 1.55, 0.74, 0.0), ramp(y, 0.10, 0.20, 0.62, 0.0), ramp(y, 0.90, 0.97, 0.0, 0.72))


sw, sh = 320, 200
small = Image.new("L", (sw, sh))
small.putdata([int(255 * alpha(x / sw, y / sh)) for y in range(sh) for x in range(sw)])
mask = small.resize((W, H), Image.BICUBIC)

files = sorted(f for f in glob.glob(theme_dir + "/backgrounds/*") if f.lower().endswith((".jpg", ".jpeg", ".png", ".webp")))
stems = {os.path.splitext(os.path.basename(f))[0]: f for f in files}
missing = keep - set(stems)
if missing or not stems:
    sys.exit(f"no such wallpaper: {', '.join(sorted(missing))}; this theme has: {', '.join(stems) or 'no still images'}")
names = []
for stem, f in stems.items():
    if keep and stem not in keep:
        continue
    im = Image.open(f).convert("RGB")
    s = max(W / im.width, H / im.height)
    im = im.resize((round(im.width * s), round(im.height * s)), Image.LANCZOS)
    x, y = (im.width - W) // 2, (im.height - H) // 2
    im = Image.composite(Image.new("RGB", (W, H), bg), im.crop((x, y, x + W, y + H)), mask)
    name = stem.replace(" ", "-") + ".jpg"
    # Limine needs a baseline JPEG
    im.save(f"{OUT}/limine-theme/{name}", "JPEG", quality=90, subsampling=2, progressive=False, optimize=True)
    names.append(name)

# Each wallpaper carries its BLAKE2B hash. With Secure Boot on and the config hash enrolled, Limine silently skips
# a wallpaper without one; elsewhere the hash is optional and only guards against a damaged file.
b2 = lambda n: hashlib.blake2b(open(f"{OUT}/limine-theme/{n}", "rb").read()).hexdigest()

cream, fg = h("bright_yellow"), h("foreground")
palette = [h("background"), h("bright_red"), h("green"), cream, h("accent"), h("magenta"), h("cyan"), fg]
bright = [h("green"), h("bright_red"), h("bright_foreground"), h("yellow"), h("bright_foreground"),
          h("light_foreground"), h("green"), h("yellow")]
look = f"""# >>> limine look: Omarchy theme {theme}
# Larger boot-menu text for a 3840x2400 panel (default is 2x2; 4x4 is larger but not sharper).
term_font_scale: 3x3

# Theme wallpapers; with several, Limine picks one at random on each boot. Shaded in the middle, behind the menu.
""" + "".join(f"wallpaper: boot():/limine-theme/{n}#{b2(n)}\n" for n in names) + f"""wallpaper_style: stretched
# No margin: Limine otherwise leaves a bright, untinted 64px frame around the menu.
term_margin: 0
term_margin_gradient: 0
term_background: {TT:02x}{h('background')}
backdrop: {h('background')}

term_palette: {';'.join(palette)}
term_palette_bright: {';'.join(bright)}
term_foreground: {fg}
term_foreground_bright: {h('yellow')}
term_background_bright: {h('selection')}
# <<< limine look
"""
open(OUT + "/look.conf", "w").write(look)
branding = {"interface_branding_color": cream, "interface_help_color": h("bright_foreground"),
            "interface_help_color_bright": cream}
open(OUT + "/branding.txt", "w").write("".join(f"{k}: {v}\n" for k, v in branding.items()))
print(f"{theme}: {len(names)} wallpaper(s) in {OUT}: {', '.join(names)}")
