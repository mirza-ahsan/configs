# 06 — System tweaks (need sudo; confirm with the user first)

Everything here is machine-level. The repo cannot apply it automatically, and each item is optional.

## Updates

`omarchy update` runs package upgrades, then migrations, and stops at the first migration that fails; everything
after it stays pending even though the new packages are installed. Do not reboot in that state. `omarchy-migrate
--pending` lists what is left; fix the cause and run `omarchy update` again. Keep mise installed (`05`).

The update takes a Btrfs snapshot first; it appears in the boot menu under Snapshots.

## Boot splash and login screen (4.6)

Omarchy 4.6 draws the disk password prompt with its own splash (initramfs hook `omarchy-splash`) instead of
Plymouth, and greetd replaces SDDM, carrying over autologin from `/etc/sddm.conf.d/autologin.conf`
(`omarchy system login` manages it). On the reference Intel + NVIDIA laptop the upgrade booted normally.

If the splash hangs or stays black: at the boot menu highlight `linux-omarchy`, press `e`, add `plymouth.enable=0`
to the **end of the `cmdline:` line** (keep the rest), and press `F10` for a text prompt. Or boot the snapshot from
before the upgrade.

## Limine boot menu

This section applies to Limine installs. New Omarchy 4.6 UEFI installs use systemd-boot instead, and
`omarchy boot switch` moves a Limine machine to it, which would leave the menu customizations below behind.
Dual boot on separate drives and Secure Boot (Omarchy 4.6's built-in route, or Limine with your own keys) are in
`10`.

Omarchy generates `/boot/limine.conf` (root only); boot entries come from limine-entry-tool and
limine-snapper-sync. Only edit the **header** (the lines before the first entry, a line starting with `/`), and make
a backup first (`sudo cp /boot/limine.conf /boot/limine.conf.bak`). `omarchy refresh limine` replaces the whole file
with Omarchy's default (`timeout: 1`, `default_entry: 2`) and rebuilds the Linux entries, so redo the look, `timeout`,
`default_entry` and the Windows entry after running it.

### Look: colors and wallpapers from the Omarchy theme

Omarchy's theme switch does not touch `limine.conf`, so two scripts in `~/.local/share/limine-theme/` carry the
current theme over (needs `python-pillow`):

```bash
cd ~/.local/share/limine-theme
python3 -I build.py                       # as the user: every still wallpaper of the current theme, into ./out
python3 -I build.py 1-on-pole 3-climb     # or only some of them
python3 -I build.py --shade 0 3-climb     # one picture, without the darkening behind the menu (0 to 1)
pkexec python3 -I "$PWD/apply.py"         # root: copies them to /boot/limine-theme and rewrites the look settings
```

The owner's choice (theme Solitude): `build.py 1-on-pole 2-wreakage 3-climb`. Run both again after changing the
desktop theme, if the boot menu should follow.

- `build.py` crops each picture to 2560x1600 (16:10), shades it in the middle and along the top and bottom, and saves
  a **baseline JPEG** (Limine also takes PNG, BMP and QOI). Limine centers the menu, which is why the middle is shaded.
  `--shade` scales that darkening: 1 (default) is full, 0 shows the picture as it is, which suits a picture that is
  already dark or plain behind the menu.
- The pictures are the theme's own plus your extra ones for it in `~/.config/omarchy/backgrounds/<theme>/` (the
  folder Omarchy's background cycling also reads; `<theme>` is the name in `~/.local/state/omarchy/current/theme.name`).
- Several `wallpaper:` lines make Limine pick **one at random on each boot**.
- Each `wallpaper:` path ends in `#<BLAKE2B hash>` of the file. With Secure Boot on and the config hash enrolled
  (sbctl or omasecboot setups), Limine **silently skips** a wallpaper without a hash, and the menu shows the colors
  on a plain background (`10` covers that Secure Boot setup). Without Secure Boot the hash is optional. Checked on 2026-12-07 in QEMU with OVMF enforcing
  Secure Boot with test keys: no wallpaper without the hash, wallpaper with it.
- Colors come from the theme's `colors.toml`. `term_font_scale: 3x3` (readable on a 3840x2400 panel; 4x4 is bigger
  but not sharper, a scaled 8x16 bitmap font), `term_margin: 0` (otherwise an untinted 64 px frame surrounds the
  picture) and `term_background: c0<theme background>` (TTRRGGBB, first byte is transparency). Screen shape and text
  scale are MACHINE-SPECIFIC: edit them in `build.py`.
- The title and highlight colors come from the theme's yellows, unless they are too hard to read (WCAG 4.5:1) on
  the theme background or on the pictures themselves: `build.py` measures the brightness behind the title and the
  entries on each picture, after Limine's tint. Then it takes the next readable color: the accent, then the bright
  foreground, then the foreground. Last Horizon, for example, has a dark purple yellow (1.3:1 on the selection
  color), and its rose accent reads only 2.4:1 on a bright red wallpaper. Solitude reads fine and keeps its yellows.
  The build prints the contrast it reached and warns when the entries are below 4.5:1; build again with a higher
  `--shade` then. Checked on halo at 2560x1440 in QEMU: unshaded red/black wallpaper, entries 7.5:1, title 5.7:1.
- `apply.py` changes only the look settings. It refuses to write if the boot entries, `timeout`, `quiet`,
  `default_entry`, the title or `hash_mismatch_panic` would change, and keeps a copy of the previous file in
  `/var/backups/limine/` and at `/boot/limine.conf.pre-theme`.
- The owner uses `timeout: no`: no countdown, the menu waits for a key with the default entry preselected. Set it
  by hand in the header; the scripts leave it as it is.

If the menu looks wrong, the entries still boot. To go back, copy a backup over `/boot/limine.conf`, then run
`sudo limine-snapper-sync`, because an old copy also holds an old snapshot list. Changes show on the next reboot. To
preview without rebooting, boot `/usr/share/limine/BOOTX64.EFI` with a copy of the config in QEMU with OVMF.

### Boot order: Windows first, Omarchy still the default

Entry order comes from each entry's `order-priority` comment (Omarchy 50, Windows 50, EFI fallback 10; ties keep
Omarchy first), and it is applied when an entry is *inserted*, so re-add the Windows entry with a higher priority:

```bash
sudo cp /boot/limine.conf /boot/limine.conf.bak
sudo limine-entry-tool --remove-entry "Windows 11"
sudo limine-entry-tool --add-efi "Windows 11" /boot/EFI/Microsoft/Boot/bootmgfw.efi --comment "Windows 11" --priority 60
```

`default_entry` counts menu rows, so with Windows as row 1 the Omarchy kernel is row 3: set `default_entry: 3`
(it was 2 when Omarchy was first). Rows are Windows, Omarchy, its kernel, then the fallback; collapsed snapshots
are not counted. Redo the `default_entry` edit after `omarchy refresh limine`, and recheck it if kernels are added
or removed. The 4.6 upgrade kept the header and the entry order.

With Windows on its **own drive and EFI partition**, a hand-written `protocol: efi_boot_entry` entry is the
alternative: it asks the firmware to start its Windows Boot Manager entry, so Limine never reads the other drive
(`10`). If the menu stops appearing after an update, check for `quiet: yes` in the header (Omarchy discussion
#17981) and set `quiet: no`.

## Firewall for the hotspot (ufw)

ufw drops INPUT and FORWARD by default, which blocks DHCP/DNS for hotspot clients and their routing. Replace
`<wifi-iface>` with the Wi-Fi interface (`ip -br link`; the owner's was `wlp0s20f3`):

```bash
sudo ufw allow in on <wifi-iface> to any port 67 proto udp   # DHCP
sudo ufw allow in on <wifi-iface> to any port 53             # DNS
sudo ufw route allow in on <wifi-iface>                      # forward client traffic
```

`sudo ufw status` should then list ports 67/udp and 53 on the interface and one forward rule.

Needs the `dnsmasq` package (NetworkManager shared mode) — see `07`.

## Bluetooth

- On Dell laptops Omarchy's Bluetooth "off" (`omarchy-bluetooth-power off`, still an rfkill block in 4.6; the
  behaviour below was observed on 4.5) is `rfkill block bluetooth`, which
  hits the `dell-bluetooth` platform switch and cuts power to the USB adapter: the kernel logs
  `Error when powering off device on rfkill (-110)` and `USB disconnect`, and `hci0` vanishes ("adapter not found").
  `rfkill unblock bluetooth` brings it back within a few seconds. systemd-rfkill saves the block under
  `/var/lib/systemd/rfkill/` and restores it at boot, which can interrupt the adapter's firmware download
  (`Failed to send firmware data (-19)`) and leave no controller until you unblock.
- If the bar icon disappears or Bluetooth "vanishes", the radio is soft-blocked: `rfkill list`, then
  `rfkill unblock bluetooth` and `sudo systemctl restart bluetooth`.
- Low-energy mice change their address when put into pairing mode; remove the old pairing
  (`bluetoothctl remove <MAC>`) before pairing again. If BlueZ pairs a mouse but never creates an input device
  (log line `No matching connection for device`), use the mouse's USB dongle.

## Docker

Omarchy installs docker. The owner does not use it: `docker.service` is disabled (the socket stays enabled so it
starts on demand). Do not enable it unless asked.

The owner is in the `docker` group (`sudo usermod -aG docker $USER`, then log out and back in) so
`overleaf-pdf` (LaTeX in a TeX Live container) runs without a sudo password. The group is root-equivalent.

## Removable media

To make a USB stick usable on Linux, Windows and macOS: wipe it, create one partition and format it exFAT with a
label, for example `sudo wipefs -a /dev/sdX && sudo parted -s /dev/sdX mklabel gpt mkpart USB 1MiB 100% &&
sudo mkfs.exfat -L USB /dev/sdX1`. **Double-check the device with `lsblk` first**; this destroys its contents.

## OBS (lecture recording)

The owner's profile "Lectures": 3840x2400 canvas scaled to 1920x1200, NVENC H.264 hardware encoder, hybrid MP4
into `~/Videos`, audio on a USB headset (HyperX Cloud III). The scene file contains device IDs, so it is not
stored here; recreate it in OBS and pick the local audio devices.
