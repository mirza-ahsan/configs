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

Omarchy generates `/boot/limine.conf` (root only); boot entries come from limine-entry-tool and
limine-snapper-sync. Only edit the **header** (the lines before the first entry, a line starting with `/`), and make
a backup first (`sudo cp /boot/limine.conf /boot/limine.conf.bak`). `omarchy refresh limine` replaces the whole file
with Omarchy's default (`timeout: 1`, `default_entry: 2`) and rebuilds the Linux entries, so repeat these edits and
re-add the Windows entry after running it.

Header options the owner uses:

```
timeout: no                       # no countdown: the menu waits until a key is pressed (default entry is preselected)
term_font_scale: 3x3              # readable on a 3840x2400 panel; 4x4 is bigger but not sharper (scaled 8x16 bitmap font)
wallpaper: boot():/limine-wallpaper.jpg
wallpaper_style: stretched
term_margin: 0                    # otherwise Limine leaves an untinted 64 px frame around the wallpaper
term_margin_gradient: 0
term_background: 601a1b26         # TTRRGGBB: first byte is transparency, tints the wallpaper so text stays readable
backdrop: 1a1b26
```

Keep the `default_entry` line and all entries untouched. The wallpaper must be a **baseline JPEG** (or PNG) on
the ESP, matching the panel aspect ratio. Make it from any image, for example for a 16:10 panel:

```bash
magick input.jpg -gravity center -crop 1728x1080+0+0 +repage -strip -interlace None \
  -sampling-factor 4:2:0 -quality 92 /tmp/limine-wallpaper.jpg
sudo cp /tmp/limine-wallpaper.jpg /boot/limine-wallpaper.jpg
```

A mistake here only affects the boot menu look; the entries still boot. Changes show on the next reboot.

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
