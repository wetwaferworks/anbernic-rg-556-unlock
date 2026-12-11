# Anbernic RG556 bootloader unlock

Step-by-step documentation and helper scripts for unlocking the bootloader on an **Anbernic RG556** (Unisoc T820 / ums9620) from a Windows PC.

This repository does **not** ship unlock binaries. You download the public unlock kit from its author, verify it with the hashes listed here, then follow the guides.

**Tested on:** Anbernic RG556, stock firmware **V1.16** (Android 13), unlocked successfully on **2026-12-09** (about 8:09 PM America/New_York). After unlock: `ro.boot.flash.locked=0`, `ro.boot.verifiedbootstate=orange`.

---

## Recommended: Easy mode

If you want a single guided wizard (plain-English prompts, backup gate, type UNLOCK before any write, resume after a USB drop):

1. Finish driver install + kit download/hash steps in [docs/01](docs/01-prepare-pc-and-drivers.md) and [docs/02](docs/02-download-and-verify-the-kit.md).
2. Copy scripts/config.ps1.example to scripts/config.ps1 and set your paths.
3. Run [scripts/easy-mode.bat](scripts/easy-mode.bat) or see [docs/scripts/easy-mode.md](docs/scripts/easy-mode.md).

Dry run (no device):

    powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\easy-mode.ps1 -DryRun -SkipPrompts

The numbered manuals below remain the complete reference and the path to use if you prefer full hand control.

## Who this is for

People who want to unlock an RG556 carefully, by hand, without guessing. The guides assume you can run Command Prompt or PowerShell, install a driver, and follow button sequences. You do **not** need to be a developer.

If anything on this page is unclear, stop and re-read. Do not invent steps.

---

## Warnings (read before you start)

1. **This wipes the device.** Unlocking erases user data. Assume everything on the handheld is gone.
2. **This voids the warranty** (vendor language from the unlock kit author).
3. **Brick risk is real.** We took backups and used a reviewed procedure; you must do the same. Mistakes (wrong files, writing `pgpt.bin`, flaky USB mid-write) can leave the unit unbootable.
4. **Windows only** for the unlock tools in the public kit.
5. **Use the rear USB port** on a desktop (or a powered hub). Front ports and cheap hubs drop the connection.
6. **No SD card is required** for unlock, backup, or unbrick over USB.
7. **Do not write the kit's `pgpt.bin`.** It describes a ~29 GiB disk. The RG556's user data area is much larger. Writing that GPT can destroy the partition table.
8. **Residual risk:** eFuse and RPMB state cannot be backed up with the kit tools. We saw no evidence the unlock writes them, but that is **unverified**.
9. **You are responsible** for your own device. Wet Wafer Works documents what worked on one V1.16 unit. We are not liable for damage or data loss.

---

## What you need

| Item | Notes |
|---|---|
| Anbernic RG556 | Stock Android preferred for first unlock; we tested V1.16 |
| Windows 10 or 11 PC | Unlock kit is Windows-only |
| Good USB-A to USB-C cable | Device's own cable is fine if it is solid |
| Rear USB port (or powered hub) | Strongly preferred |
| ~25 GB free disk | ~15 GB for two backup passes + kit + workspace |
| Patience | Backup alone is multiple gigabytes over USB |

Optional but recommended: [Android Platform Tools](https://developer.android.com/tools/releases/platform-tools) (`adb` / `fastboot`) to confirm lock state after unlock.

---

## How the unlock works (short)

1. The RG556 enters **boot ROM download mode** (HOME + BACK held while plugging USB into a powered-off unit).
2. Host tool `spd_dump` uses a **BootROM signature-check bypass** ([CVE-2022-38694](https://github.com/TomKing062/CVE-2022-38694_unlock_bootloader)) to load patched downloaders into **RAM only**.
3. A patched U-Boot (FDL2) runs in RAM and writes the unlock record into the **`miscdata`** partition (`VerifiedBoot-UNLOCK`). It does **not** erase `splloader` (the "fdl way").
4. Userdata is wiped by Android's own factory-reset prompt on the second reboot.
5. After that, the bootloader is unlocked (orange verified boot).

Upstream packaging for Anbernic T820 devices: [TheGammaSqueeze/Bootloader_Unlock_Anbernic_T820](https://github.com/TheGammaSqueeze/Bootloader_Unlock_Anbernic_T820).

---

## Guide map (follow in order)

| Step | Guide |
|---|---|
| 1 | [Prepare the PC and drivers](docs/01-prepare-pc-and-drivers.md) |
| 2 | [Download and verify the unlock kit](docs/02-download-and-verify-the-kit.md) |
| 3 | [Back up every partition (and verify)](docs/03-back-up-every-partition.md) |
| 4 | [Enter boot ROM download mode](docs/04-enter-download-mode.md) |
| 5 | [Run the unlock](docs/05-run-the-unlock.md) |
| 6 | [First boot, wipe prompt, factory reset](docs/06-first-boot-and-wipe.md) |
| 7 | [Confirm unlocked with adb](docs/07-confirm-unlocked.md) |
| 8 | [Restore / re-lock / recover](docs/08-restore-relock-recovery.md) |
| 9 | [Troubleshooting](docs/09-troubleshooting.md) |
| FAQ | [Frequently asked questions](docs/10-faq.md) |

Helper PowerShell scripts (optional; every script has a manual equivalent): [scripts/README.md](scripts/README.md). Per-script writeups live under [docs/scripts/](docs/scripts/).

---

## What this repo contains

- Documentation only (Markdown).
- Our PowerShell helper scripts (scrubbed for public use).
- SHA-256 hashes of the **public** kit files so you can verify downloads.
- Credits and MIT license for **our** docs and scripts.

## What this repo does **not** contain

- `spd_dump.exe`, FDL binaries, Channel9.dll, or other kit binaries (download from upstream).
- Partition images, miscdata dumps, backup hashes from any real device.
- Serial numbers, IMEI, MAC addresses, Wi-Fi credentials, or private logs.

---

## License

Documentation and helper scripts in this repository are **MIT**, copyright **Wet Wafer Works**. Upstream tools and binaries remain under their authors' licenses; we do not relicense them.

---

## Credits

Unlock methods and documentation by **Jaydee Wetwork**, **Cortana**, **Grok Bot**, and **SpaceXAI**, building on work by **TheGammaSqueeze**, **TomKing062**, the CVE-2022-38694 researchers (including NCC Group), **Ilya Kurdyukov** (`spreadtrum_flash`), and the FixOTA / GammaOS Next community. See [CREDITS.md](CREDITS.md) for the full list.

