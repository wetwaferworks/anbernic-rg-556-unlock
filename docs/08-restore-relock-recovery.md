# 08 — Restore, re-lock, and recovery

Goal: know the way back **before** you need it.

## Level 1 — Undo unlock only (restore `miscdata`)

Restores your saved pre-unlock `miscdata.bin` using **stock** download loaders.

**Status:** follows from how the lock flag is stored. Treat end-to-end re-lock via this path as something you must verify on your own unit after writing; confirm with guide 07 expecting locked.

### Manual command

From the folder that has stock loaders (`fdl1-dl.bin`, `fdl2-dl.bin`, `spd_dump.exe`, `Channel9.dll`, `custom_exec_no_verify_65012f48.bin`):

1. Cold start into download mode (guide 04).
2. Run (adjust the miscdata path):

```
spd_dump --wait 600 exec_addr 0x65012f48 fdl fdl1-dl.bin 0x65000800 fdl fdl2-dl.bin 0xb4fffe00 exec write_part miscdata "C:\RG556-Backup\pass2\miscdata.bin" reset
```

3. When asked, type `yes` and Enter to confirm.
4. Success line to look for:

```
load_partition: miscdata, target: 0x100000, written: 0x100000
```

5. Boot Android. If data/encryption is confused after earlier wipes, factory reset again from recovery rather than restoring old `metadata`.
6. Confirm:

```
adb shell getprop ro.boot.flash.locked
```

Expect `1` if re-lock worked.

Only write a `miscdata.bin` you dumped **before** unlock from **this** unit, and that still shows a locked record at offset 8192.

## Level 2 — Full restore from your dumps

Use when the unit no longer boots after later flashing experiments.

1. Download mode.
2. `write_part` each needed image from your backup (or `write_parts` if you use a directory of dumps).
3. Prefer your **own** dumps over a generic PAC.
4. Do **not** write the kit `pgpt.bin`.
5. Skip restoring volatile runtime dumps you do not need (`uboot_log`, etc.).
6. Finish with erase/factory reset of `userdata` / `metadata` as appropriate so Android can create fresh data.
7. Whether every partition accepts a write on every RG556 is **unit-specific**; go slowly and keep logs.

## Author's fastboot re-lock notes (upstream)

TheGammaSqueeze's release notes also describe:

1. Flash original firmware first (to avoid a brick when re-locking).
2. `adb reboot bootloader`
3. `fastboot flashing lock`
4. Confirm with HOME/BACK
5. `fastboot reboot`

Prefer restoring known-good images from **your** backup when possible. Fastboot lock after random custom state is risky.

## Last resort: 1.11 PAC via Research Download

The unlock release links an Anbernic **1.11** stock package (SPD Research Download + `.pac`).

Use only if you cannot recover with your backup.

Risks:

- Overwrites device-unique NV with PAC contents
- Puts 1.11 boot chain onto a unit that was on V1.16 (rollback / acceptance **unverified**)
- May require extra FixOTA / NVDATA steps before official OTAs work again

High-level unbrick pattern (from public GammaOS docs):

1. Extract the 1.11 zip; use bundled **ResearchDownload** (not "Upgrade Download").
2. Load the `.pac`.
3. Start, then HOME+BACK while connecting USB (or during a boot loop to force bootrom).
4. Wait for Passed; do not unplug mid-flash.

## If unlock seemed to fail

1. Power off 30+ seconds.
2. Try booting stock Android.
3. If it boots locked, you likely did not complete unlock; fix USB and retry **once** carefully.
4. If it does not boot, use Level 2 or PAC last resort.
5. Do not write experimental GPTs.

## Fallback research if unlock never works on a newer firmware

(Plan only; stop before inventing flashes.)

1. Read-only dump boot-chain partitions.
2. Compare U-Boot unlock patch site (kit `fdl2-cboot.bin` offset `0x61a0` on the reviewed image).
3. If the site moved, regenerate loaders with TomKing062's tools from the device's own images.
4. Ask upstream maintainers whether your firmware build is known-good.

---

## Credits

Unlock methods and documentation by **Jaydee Wetwork**, **Cortana**, **Grok Bot**, and **SpaceXAI**, building on work by **TheGammaSqueeze**, **TomKing062**, the CVE-2022-38694 researchers (including NCC Group), **Ilya Kurdyukov** (`spreadtrum_flash`), and the FixOTA / GammaOS Next community. See [CREDITS.md](../CREDITS.md) for the full list.
