# 10 — Dual boot with Windows 11 and Secure Boot

Everything here is firmware and bootloader work: confirm each step with the owner, back up first, and never guess
(AGENTS.md rules 3 and 6). It comes from a field journal of setting up the owner's **desktop** on 11-12 Oct 2026, not
the laptop the rest of this repo describes. The laptop runs Limine with Secure Boot off; its Windows entry and menu
look are in `06`.

Goal of that setup: Windows 11 and Omarchy on separate NVMe drives, one menu that waits with Windows on top, and
Secure Boot on so Valorant's Vanguard anti-cheat runs in Windows. Secure Boot as real protection for Linux was
explicitly **not** a goal. It took about two days; half of it went on one problem (stale Windows boot-policy
variables in the board's NVRAM, root cause 1 below).

## Which route

- **Omarchy 4.6 or later: Track A**, Omarchy's built-in Secure Boot (systemd-boot, Omarchy-signed kernels).
- **Track B** (Limine plus your own sbctl keys) is what the desktop runs, because it was set up on Omarchy 4.0.4.
  Only worth it if the machine must stay on Limine or already manages its own keys.

Shortest correct path today: update the BIOS, install Windows first, then Omarchy 4.6 on the second disk, clear all
Secure Boot keys the MSI way, then `sudo omarchy boot secure enable`.

## Five lessons that would have saved the most time

1. If the Windows installer USB refuses to boot on a board that has run Windows before, **dump the firmware
   variables first** (UEFI Shell + `dmpstore`). Don't start by rebuilding USB sticks.
2. On MSI boards, turn off **Provision Factory Default keys** before deleting keys, and always answer **No** to
   "Reset without saving?". Otherwise the board restores its keys and switches Secure Boot back on.
3. MSI's own **UEFI Hard Disk Drive BBS Priorities** list decides the boot order; `efibootmgr` changes from Linux
   get overridden.
4. This MSI firmware refused key writes from Linux even in Setup Mode. Loading the certificates through the
   **BIOS key menu** worked.
5. Omarchy 4.6 ships its own Secure Boot (Track A); use it instead of the Limine + sbctl route on new installs.

## Requirements set at the start

- One EFI partition per drive. Windows never touches the Omarchy drive, and Omarchy never writes to the Windows
  drive.
- Windows installed first, then Omarchy, so Windows can't overwrite the Linux boot entry.
- No BitLocker, so changing Secure Boot keys can never trigger a 48-digit recovery prompt.
- Windows on top and selected by default in the menu, which waits for a choice.
- Keep Microsoft's keys, so Windows and the graphics card's firmware stay trusted.

## Before either track

1. **Update the BIOS** to the latest stable release (not a beta). Flashing usually resets BIOS settings, so do it
   first.
2. **One drive per OS.** Unplug every other drive, data disks included, during both installs.
3. **BitLocker**: keep it off, or save the 48-digit recovery key somewhere off the machine and suspend it before any
   firmware change: `manage-bde -protectors -disable C: -RebootCount 0`.
4. **BIOS**: TPM 2.0 (AMD fTPM) on, IOMMU (AMD-Vi) on, CSM off.

## Track A: Omarchy 4.6 built-in Secure Boot (recommended)

How it works (Omarchy 4.6 release notes, the Omarchy manual under Security > Secure Boot, Omarchy Central):

- Omarchy ships a public **Omarchy Root CA**. `sudo omarchy boot secure enable` enrolls it **alongside Microsoft's
  keys**, so Windows keeps booting.
- The kernel is built for anti-cheat checks (IOMMU DMA protection, kernel lockdown); Fortnite on Linux is the stated
  reason.
- Needs an x86 PC with TPM 2.0 and IOMMU on. For now all Secure Boot keys must be cleared in the BIOS once; Omarchy
  plans a Microsoft-signed shim that would remove that step.

```bash
sudo omarchy boot secure --check     # prints nothing when the machine is ready
sudo omarchy boot secure enable      # after clearing the keys in the BIOS
sudo omarchy boot secure status      # every line should say PASS
sudo omarchy boot secure disable     # only after turning Secure Boot off in the BIOS
```

The Omarchy menu path Setup > Security > Secure Boot walks through the same steps and reopens after each reboot.

Steps:

1. Install Windows on its own drive with Secure Boot on. If the installer refuses to boot on a board that has run
   Windows before, check the NVRAM for leftover Windows policy variables (root cause 1) before rebuilding the stick.
2. In Windows: Windows Update, chipset and GPU drivers, **Fast Startup off**, clock on UTC (`RealTimeIsUniversal`).
3. Turn Secure Boot **off** in the BIOS; the Omarchy installer still needs it off.
4. Install Omarchy 4.6 on the second drive. It boots with systemd-boot and encrypts the disk.
5. `omarchy update`, then `sudo omarchy boot secure --check` and fix what it reports. On NVIDIA use Omarchy's
   signed driver package (for example `linux-omarchy-nvidia-open`), not a DKMS one.
6. Clear all keys (MSI): Settings > Security > Secure Boot > Secure Boot Mode = Custom; Provision Factory Default
   keys = Disabled; Key Management > Delete All Secure Boot Variables; answer **No** to "Reset without saving?";
   save with F10. Never pick a "restore factory keys" option here.
7. Back in Omarchy: `sudo omarchy boot secure enable`. If the first run says PK enrollment didn't complete, reboot
   and run it again (reported by StarryHope). If MSI refuses the write the way it refused sbctl's (root cause 4),
   check the Omarchy guide and issue tracker before improvising: their tool manages the enrollment, and loading
   keys by hand is untested with it.
8. Turn Secure Boot on in the BIOS if it isn't already; `sudo omarchy boot secure status` must show PASS everywhere.
9. In Windows: `Confirm-SecureBootUEFI` returns True and `Get-Tpm` is all True. Then install the anti-cheat game
   and test it.

Trade-offs against Track B:

| Topic | Track B (desktop, Omarchy 4.0.4) | Track A (Omarchy 4.6 built-in) |
|---|---|---|
| Boot loader | Limine with a signed UKI | systemd-boot, Omarchy-signed |
| Who signs | Own sbctl keys, via omasecboot | Omarchy's CA; packages arrive signed |
| Key setup | Microsoft's KEK and db kept, own cert appended, own PK | All keys cleared, then Omarchy CA plus Microsoft's keys |
| Windows in the menu | Limine entry handing off to Windows Boot Manager | May drop off the menu during the move; firmware boot menu still works |
| Snapshots | Old snapshots unsigned, boot only with Secure Boot off | Snapshots older than the move are deleted |
| Kernel lockdown | Not enforced | Enforced: self-built (DKMS) modules won't load |
| Hibernation | Unaffected | Off while Secure Boot is on |

**Anti-cheat caution:** a 3 Dec 2026 report (Heyday) said Fortnite rejected the Secure Boot keys on the 4.6 release
candidate even with all 14 Omarchy checks passing. Anti-cheat can judge the keys themselves, not only whether Secure
Boot is on; the same risk applies to Vanguard with a custom PK.

### Moving a Track B machine to Track A

1. `omarchy-boot-backend` shows the bootloader. If it says `limine`, the move to systemd-boot takes two reboots and
   **can't be undone** (and leaves the Limine customizations in `06` behind).
2. Make sure the firmware boot menu (F11 on MSI) can start Windows: the Limine Windows entry goes away.
3. Remove the old signing setup first (omasecboot, any sbctl hooks). Re-signing Omarchy's files with `sbctl sign`
   causes an "extra signature" error (manual).
4. On NVIDIA, swap a DKMS driver for Omarchy's signed one.
5. Keys already managed with sbctl: the manual says the key-clearing step can be skipped. Run `--check` first.

## Track B: Limine with your own keys (what the desktop runs)

1. Install Windows, then Omarchy, exactly as in Track A steps 1 to 4.
2. Add Windows to `/boot/limine.conf` by hand with `protocol: efi_boot_entry` (see the reference below). Don't rely
   on `limine-scan`: it crashed on 4.0.4 (omacom/omarchy issue #7906).
3. Set the boot order in **both** places: `efibootmgr` and MSI's UEFI Hard Disk Drive BBS Priorities.
4. Install a signing helper (the desktop uses omasecboot, peregrinus879/omarchy-secureboot) and **read it before
   running it as root**. It creates sbctl keys, seals the Limine config, signs the UKI and Limine, and adds update
   hooks. Back up the factory keys first (omasecboot keeps them in `/var/lib/omasecboot/firmware-backup/`).
5. In the BIOS, restore factory keys, then delete **only the PK** to enter Setup Mode.
6. Let the tool enroll keys, appending to Microsoft's (`sbctl enroll-keys -m` style).
7. If the firmware refuses (`permission denied` on efivars), use the BIOS key menu:
   - Export the certificates as DER to the EFI partition, for `k` in PK, KEK, db:
     `sudo openssl x509 -in /var/lib/sbctl/keys/$k/$k.pem -outform DER -out /boot/sbkeys/$k.cer`
   - BIOS > Key Management: db > Append > **No** (load from file) > `db.cer` > Public Key Certificate > Yes. Then
     KEK the same way.
   - Set the PK **last**: Platform Key > Set New Var > `PK.cer`. System Mode becomes User.
8. Boot Omarchy, check `sbctl status` shows Setup Mode disabled, then turn Secure Boot on.
9. Verify both systems boot, then delete `/boot/sbkeys` and take a snapshot.

## Timeline (11-12 Oct 2026)

| # | Phase | What was done | Outcome |
|---|---|---|---|
| 1 | BIOS update | Flashed the stable 7E26v1N release via M-Flash, 1.G0 to 1.N0 | Worked; beta builds avoided |
| 2 | Windows installer stick | Built a Windows 11 USB with Rufus 4.15 | Wouldn't boot the installer with Secure Boot on |
| 3 | Theory: 2023 certificates | Rebuilt with Rufus's "Use Windows CA 2023 signed bootloaders" | No change: the boot manager is still 2011-signed |
| 4 | Fighting the switch | Tried to turn Secure Boot off; it kept coming back as Enabled | Cause: Provision Factory Default keys and "Reset without saving" (root cause 2) |
| 5 | Theory: revocation list | Deleted the Forbidden Signatures list (dbx) | No change; dbx restored from factory defaults later |
| 6 | Looking at the firmware | Enrolled the UEFI Shell's hash with "Enroll Efi Image", booted it, listed all variables with `dmpstore` | Found Microsoft boot-policy variables in NVRAM. The turning point: until then every fix was a guess about the stick |
| 7 | The fix for Windows | Deleted those variables with `dmpstore -d` | Windows setup booted and finished; Secure Boot could now be switched off and stayed off |
| 8 | Omarchy install | `omarchy-4.0.4.iso` (SHA256 checked) in Rufus DD mode, data disk unplugged, installed to the 990 PRO | Worked; the installer encrypted the disk with LUKS, kept as is |
| 9 | Boot menu | Boot order, a hand-written Windows entry in `limine.conf` (`limine-scan` crashed, issue #7906), Windows on top, menu waits | Worked after also changing MSI's drive priority list |
| 10 | Secure Boot keys | Installed and audited omasecboot, restored factory keys, deleted the PK, let sbctl write keys | sbctl's write was refused; certificates loaded through the BIOS key menu instead (stored under the BIOS default GUID) |
| 11 | Finishing | Secure Boot on, Windows checks, Valorant, 180 Hz display | All checks passed |

## Root causes found on the desktop

Six separate causes; only the first blocked Windows, the rest were MSI firmware behaviour and tool quirks.

1. **Windows boot-policy variables left in NVRAM.** Under vendor GUID `77fa9abd-0359-4d32-bd60-28f4e78f784b`:
   `CiPolicyIDs`, `{8f9cb695…}PolicyVersion`, `{8f9cb695…}PolicyUpdateSigners`, `ConfigCIPolicyIndiv`,
   `RevocationList`. These are Windows code-integrity policy records, which Windows can keep in firmware so its boot
   manager enforces policy across reinstalls. They were stale: the installer stopped while they were there and
   booted as soon as they were gone (which earlier install wrote them was never confirmed). Found and fixed by
   enrolling the UEFI Shell's hash into db (BIOS "Enroll Efi Image"), booting the shell, listing everything with
   `dmpstore`, backing the variables up, then deleting them with `dmpstore -d`.
2. **MSI restoring keys on its own.** Provision Factory Default keys = Enabled reloads the factory keys whenever none
   are present, and deleting a key ends with "Reset without saving?", where Yes throws the change away. Fix: Secure
   Boot Mode Custom, Provision Disabled, always answer No.
3. **MSI's own drive priority list.** `efibootmgr` set Limine, Windows Boot Manager, UEFI OS, but the board still
   booted the wrong drive: the UEFI Hard Disk Drive BBS Priorities list (under Fixed Boot Order) wins. Setting Limine
   as Option #1 there fixed it.
4. **Firmware refusing key writes from Linux.** In Setup Mode, sbctl got `permission denied` writing db under
   `/sys/firmware/efi/efivars/`. SetupMode was 1, db had no immutable flag and lockdown was off; others report the
   same error when the firmware rejects the write, with no reliable Linux-side fix. The BIOS key menu, loading DER
   certificates from the EFI partition, worked first time.
5. **The owner GUID label.** The BIOS stored the certificates under its default owner GUID
   `26DC4851-195F-4AE1-9A19-FBF883BBB35E`, not sbctl's `3813a332-a0f7-400e-ba50-95dcb1238478`. Firmware ignores the
   owner when checking signatures, so booting works, but omasecboot matches certificate plus owner and reports the
   keys as "not enrolled". Untested but likely fix: export ESL files with sbctl (they carry sbctl's GUID) and load
   them as EFI_SIGNATURE_LIST.
6. **FQ0001: MSI runs boot files that fail the check.** `sbctl status` flags this firmware as "defaults to executing
   on Secure Boot policy violation" (sbctl wiki FQ0001). With the default "Hardware/OS Compatibility" preset a
   successful boot doesn't prove the signature was trusted. Windows and Vanguard only see that Secure Boot is on, so
   it didn't matter for this goal; for real protection switch the preset to Maximum Security and test that an
   unsigned file is refused.

Red herring: Microsoft is replacing its 2011 Secure Boot certificates with 2023 ones, so 2026 boot failures are easy
to blame on that. Here the installer's boot manager was 2011-signed (build 26100 base) and the 2011 certificates
were still in db; rebuilding the stick with Rufus's "Use Windows CA 2023 signed bootloaders" changed nothing.

## Mistakes and the better move

The biggest mistake was guessing instead of looking: three theories about the USB stick came before anyone read the
firmware's variables.

| Mistake | Cost | Better move |
|---|---|---|
| Rebuilt the installer stick for the 2023-certificate theory | A rebuild that changed nothing | Read the firmware state first: `dmpstore` from a UEFI Shell, or `Confirm-SecureBootUEFI` and the variable list from any working OS |
| Deleted dbx to test the revocation theory | A security list removed for nothing (restored later from factory defaults) | Only delete what evidence points at, and back it up first |
| Turned Secure Boot off before setting Provision to Disabled | The board kept re-enabling it | MSI order: Custom mode, Provision Disabled, delete keys, answer No to "Reset without saving?" |
| Trusted `efibootmgr` for the boot order | Board kept booting the wrong drive | Check MSI's UEFI Hard Disk Drive BBS Priorities as well |
| Retried sbctl writes after a permission error | Time on Linux-side checks | When the firmware refuses, go straight to the BIOS key menu with DER certificates |
| Loaded certificates as "Public Key Certificate" | A permanent false "not enrolled" warning (root cause 5) | Load sbctl-exported signature lists instead (untested) |
| Gave a monitor rule a fixed `scale = 1` | Omarchy's display widget stopped changing the scale | Use the config's own variable: `scale = omarchy_monitor_scale` |
| Assumed Hyprland's old `monitor =` syntax | First suggestion didn't fit the Lua config | Read the existing config file before suggesting edits |

Worth repeating: read-only checks before every firmware or disk write; a firmware backup of the factory keys before
any key change; appending to Microsoft's keys instead of replacing them (kept Windows and the GPU trusted); auditing
the third-party tool before running it as root (omasecboot: no network access, no writes to the Windows drive); and
stopping at "Secure Boot on" once the actual goal (Valorant) was met.

## MSI BIOS reference (PRO B650-S WIFI, BIOS 1.N0)

Every Secure Boot setting lives under Settings > Security > Secure Boot. Press F7 for Advanced mode if the BIOS
opens in EZ mode. Most surprises came from its confirmation dialogs.

| Setting | Path | Value on the desktop |
|---|---|---|
| Secure Boot on or off | Settings > Security > Secure Boot > Secure Boot | Enabled |
| Secure Boot Mode | same page | Custom |
| Enforcement preset | same page, Secure Boot preset | Hardware/OS Compatibility (default, allows FQ0001) |
| Auto-restore of keys | Key Management > Provision Factory Default keys | Disabled |
| Key table | Key Management, bottom half | PK 1 External, KEK 4 Mixed, db 7 Mixed, dbx 431 Factory |
| Restore factory keys | Key Management > Enroll all Factory Default keys | Used once, before the own keys |
| Run an unsigned EFI file once | Key Management > Enroll Efi Image | Used for the UEFI Shell |
| Drive boot order | Settings > Boot > UEFI Hard Disk Drive BBS Priorities | #1 Limine (990 PRO), #2 Windows Boot Manager, #3 UEFI OS |
| One-time boot menu | F11 at power-on | For rescue |
| Memory profile | EXPO on the main screen | Off during setup; Profile 1 when ready |

| Dialog | Answer | Why |
|---|---|---|
| "Removing 'PK' will reset the System to Setup/Audit Mode" | Yes | Deleting the PK is how you enter Setup Mode |
| "Reset without saving?" after deleting a key | **No** | Yes throws the deletion away |
| "Load factory default db?" during Append | No | No means "load from a file", which is what you want |
| File system list during Append | The `PCI(1\|2)` entry | That was the 990 PRO's EFI partition; the `PCI(2\|2)` entries were the Windows drive |
| Input File Format | Public Key Certificate | Accepts DER `.cer` files (and, per the help text, signature lists) |
| GUID prompt (default `26DC4851-…`) | Enter | The field couldn't be edited; it's only a label |
| "Press 'Yes' to update 'db' with content from db.cer" | Yes | Appends, keeping the factory keys |
| Platform Key when empty | Set New Var | The only option when no PK exists |

Key table states: **Factory** = only MSI's and Microsoft's original keys; **Mixed** = factory plus added ones;
**External** = only keys you loaded; **No Key** = empty (an empty PK means Setup Mode).

## The desktop as built (12 Oct 2026, MACHINE-SPECIFIC)

| Part | Detail |
|---|---|
| CPU, board | AMD Ryzen 7 7700; MSI PRO B650-S WIFI (MS-7E26), BIOS 1.G0 → 1.N0 (E7E26AMS.1N0, stable, via M-Flash) |
| Memory | 16 GB DDR5, EXPO off during setup |
| Graphics, monitor | NVIDIA RTX 4060 on DisplayPort (DP-3); ASUS VG27AQ3A 27" 2560x1440 up to 180 Hz |
| Drive 1 | Samsung 990 PRO 1 TB: Omarchy 4.0.4, LUKS (the 4.0.4 installer encrypted it even though "no encryption" was picked; 4.6 makes encryption mandatory), own EFI partition with Limine + signed UKI |
| Drive 2 | Samsung 980 PRO 1 TB: Windows 11 Pro, own EFI partition, MSR, C:, recovery; BitLocker off |
| Drive 3 | ADATA HD710 PRO 3.64 TB data disk, unplugged during installs |
| Install media | One HP 128 GB USB stick: Windows (Rufus 4.15), then a UEFI Shell, then `omarchy-4.0.4.iso` (SHA256 checked, Rufus DD mode) |

Firmware boot entries (`efibootmgr`), matching MSI's drive priority list; the stale USB entry Boot0001 was deleted:

| Entry | Target | Order |
|---|---|---|
| Boot0002 Limine | `\EFI\limine\limine_x64.efi` on the 990 PRO | 1st |
| Boot0000 Windows Boot Manager | Windows EFI partition on the 980 PRO | 2nd |
| Boot0003 UEFI OS | `\EFI\BOOT\BOOTX64.EFI` on the 990 PRO (raw fallback loader) | 3rd |

Top of `/boot/limine.conf` (backup of the original: `/boot/limine.conf.pre-menu`):

```
timeout: no
default_entry: 1

/Windows
    comment: Windows Boot Manager (firmware handoff)
    protocol: efi_boot_entry
    entry: Windows Boot Manager

/+Omarchy
    ...generated entries below...
```

- `timeout: no` makes the menu wait; `default_entry: 1` selects Windows.
- `efi_boot_entry` asks the firmware to start its own Windows Boot Manager entry, so Limine never loads Windows'
  files from the other drive. (The laptop instead uses `limine-entry-tool --add-efi` with `bootmgfw.efi`, `06`.)
- Avoid `omarchy refresh limine` / `omarchy-refresh-limine`: it rewrites the file from a template.

Secure Boot pieces:

| Item | Location or value |
|---|---|
| Signing keys | `/var/lib/sbctl/keys` (PK, KEK, db); owner GUID `3813a332-a0f7-400e-ba50-95dcb1238478` |
| Factory key backup | `/var/lib/omasecboot/firmware-backup/20261012T173636Z` |
| Signed files | `/boot/EFI/Linux/omarchy_linux-omarchy.efi`, `/boot/EFI/limine/limine_x64.efi` |
| Left unsigned on purpose | `/boot/EFI/BOOT/BOOTX64.EFI`, the rescue loader for when Secure Boot is off |
| `/etc/default/limine` | `ENABLE_VERIFICATION=no`, `ENABLE_ENROLL_LIMINE_CONFIG=yes` (config checksum sealed into Limine) |
| `/etc/limine-entry-tool.d/omarchy-defaults.conf` | `CUSTOM_UKI_NAME=omarchy`, `MAX_SNAPSHOT_ENTRIES=6`, `ENABLE_LIMINE_FALLBACK=yes`, `FIND_BOOTLOADERS=yes` |
| Re-signing after updates | Post-hook `/etc/boot/hooks/post.d/90-omasecboot-sign`, plus `omasecboot-watch@.path` watchers |
| Tool | omasecboot 0.1.1-1, built from source at commit bc72e33 |

Boot chain: Limine and the Omarchy kernel are trusted through the own certificate in db; Windows Boot Manager is
trusted through Microsoft's certificate, which stayed in db. With the config hash sealed, Limine also needs the
`#<hash>` on every wallpaper path (`06`).

Display, in the monitors file (the journal names it `monitors.conf`; on Omarchy's Lua config it is
`~/.config/hypr/monitors.lua`):

```lua
local omarchy_gdk_scale = 1
local omarchy_monitor_scale = 1

hl.env("GDK_SCALE", tostring(omarchy_gdk_scale))
hl.monitor({ output = "", mode = "preferred", position = "auto", scale = omarchy_monitor_scale })
hl.monitor({ output = "DP-3", mode = "2560x1440@180", position = "0x0", scale = omarchy_monitor_scale, vrr = 2 })
```

`vrr = 2` turns adaptive sync on only for fullscreen apps, which the Hyprland FAQ recommends against desktop
flicker; `hyprctl monitors` showing `vrr: false` on the desktop is expected. The monitor's own Adaptive-Sync setting
must also be on. Omarchy 4.6 moves monitor settings into its display panel automatically.

Windows: Secure Boot True; TPM present, ready and enabled; BitLocker Fully Decrypted with no key protectors. Worth
checking: Fast Startup off, `RealTimeIsUniversal` set so the clock agrees with Linux, 180 Hz in Display settings.

## Maintenance and recovery (Track B)

Turning Secure Boot off in the BIOS is the universal escape hatch.

| When | Do this | Expect |
|---|---|---|
| After a kernel or Limine update, before rebooting | `sudo sbctl verify` | Every Omarchy file shows ✓ signed |
| A file shows ✗ | `sudo omasecboot sign` | Files re-signed and the Limine config resealed |
| Any time | `sudo omasecboot status` | A "keys not enrolled, don't reboot" warning: the owner-GUID label (root cause 5), safe to ignore |
| After editing `/boot/limine.conf` | Wait a few seconds, or `sudo omasecboot sign` | The watcher reseals the config; Limine refuses an edited config that isn't resealed |
| Never | `sudo omasecboot setup` | It would try to enroll keys again and expects Setup Mode |

| Symptom | Fix |
|---|---|
| Omarchy won't boot with Secure Boot on | BIOS: Secure Boot Disabled. Boot, run `sudo sbctl verify` and `sudo omasecboot sign`, then turn Secure Boot back on |
| Limine itself won't start | F11 boot menu > UEFI OS, the unsigned rescue loader (works with Secure Boot off) |
| The Limine menu stops appearing after an Omarchy update | Later updates can add `quiet: yes` to `limine.conf`, which hides the menu on dual-boot machines (Omarchy discussion #17981). Set `quiet: no`, then reseal |
| Vanguard rejects the machine despite Secure Boot True | BIOS Key Management > Enroll all Factory Default keys. Windows becomes fully stock; Linux then needs Secure Boot off unless the own keys are re-appended |
| After a BIOS update the keys are factory again | Repeat the Track B BIOS steps with the DER certificates; recreate them from `/var/lib/sbctl/keys` with `openssl x509 … -outform DER` |
| Old snapshot entry won't boot | Expected for the snapshot from 12 Oct 2026 21:50: it predates signing, boots only with Secure Boot off, and leaves with rotation. To remove it: `sudo snapper -c root list`, then `sudo snapper -c root delete NUMBER` |
| Windows asks for a BitLocker recovery key | Only possible if BitLocker gets turned on. Keep the recovery key off this machine and suspend BitLocker before any firmware change |

Optional later: EXPO Profile 1 for the RAM's rated speed; real enforcement (Secure Boot preset Maximum Security, then
confirm an unsigned file such as the old snapshot is refused; a black screen means the GPU firmware was blocked, so
use the motherboard's video output to get back into the BIOS); fixing the GUID label with sbctl-exported signature
lists; moving to Track A (one-way, removes the Limine Windows entry).

## Sources

The setup session itself (command output, BIOS screens, tool messages), plus: Omarchy 4.6 release notes; the Omarchy
manual, Security > Secure Boot; Omarchy Central (Omarchy Root CA, 14 status checks); StarryHope, "What's new in
Omarchy 4.6" (enable needing a retry); Heyday, "Omarchy 4.6 security trade-offs" (Fortnite key rejection); omasecboot
(peregrinus879/omarchy-secureboot); sbctl wiki FQ0001; Omarchy discussions #5306 and #2296 (community Limine + Windows
Secure Boot guides) and #17981 (update hiding the Limine menu); Hyprland FAQ and monitor docs (Lua rules, VRR mode 2).
