# 03 — Back up every partition (and verify)

Goal: a private, verified copy of the unit's partitions **before** unlock, so you can restore your own bytes instead of relying on a generic 1.11 PAC.

**Privacy:** keep `C:\RG556-Backup` on your PC only. Never commit it, never upload it, never paste hashes from device-unique partitions into public chat.

## Why backup first

- Unlock wipes userdata.
- The unlock writes the lock flag in `miscdata`.
- A full PAC unbrick can overwrite **device-unique** areas (`prodnv`, `calinv`, and others) with another unit's data.
- Your own dumps put back exactly what this chip already accepted.

Expected size for the required set (without `userdata`): on the order of **~7.4 GiB per pass**. Two passes ≈ **15 GiB**.

## What this backup uses

- Stock download loaders: `fdl1-dl.bin`, `fdl2-dl.bin` (not the unlock loaders)
- Host tool: `spd_dump.exe` + `Channel9.dll` + `custom_exec_no_verify_65012f48.bin`
- Commands: `partition_list` then many `read_part` calls (read-only)

## Step 1 — Record device facts while Android still boots

With the handheld on, USB debugging enabled, and authorized:

```
adb shell getprop ro.build.display.id
adb shell getprop ro.boot.slot_suffix
adb shell getprop ro.boot.flash.locked
adb shell getprop ro.boot.verifiedbootstate
```

**What you should see (example on stock locked V1.16):**

- display id mentioning V1.16
- `ro.boot.flash.locked` = `1`
- verified boot usually green while locked

Save the output yourself as `C:\RG556-Backup\device-facts.txt`. Do not put serial numbers into public documents.

## Step 2 — Stage the tools folder

Working directory for backup commands:

```
C:\RG556-Unlock\tools\
```

Must contain:

| File | Role |
|---|---|
| spd_dump.exe | host tool |
| Channel9.dll | required by spd_dump |
| custom_exec_no_verify_65012f48.bin | BootROM bypass payload (spd_dump looks next to the exe) |
| fdl1-dl.bin | stock FDL1 |
| fdl2-dl.bin | stock FDL2 |

Open Command Prompt **in that folder** (`cd /d C:\RG556-Unlock\tools`).

## Step 3 — Partition list (read-only)

1. Power the RG556 **fully off**. Unplug USB. Wait **30+ seconds**.
2. Start the command below.
3. Within the wait window, enter download mode (guide 04): hold **HOME + BACK**, plug USB into the rear port, release when Windows detects the device.

```
spd_dump --wait 600 exec_addr 0x65012f48 fdl fdl1-dl.bin 0x65000800 fdl fdl2-dl.bin 0xb4fffe00 exec path "C:\RG556-Backup\pass1" partition_list partition_list.xml reset
```

**What you should see in the console:**

- `CHECK_BAUD bootrom` / `CMD_CONNECT bootrom`
- `SEND fdl1-dl.bin ...` then FDL1 connect
- `SEND fdl2-dl.bin ...`
- A partition list written under `C:\RG556-Backup\pass1\`

**If you don't:** see [09 — Troubleshooting](09-troubleshooting.md). Do not unlock until this works.

Open `partition_list.xml` and confirm it lists the expected names (prodnv, miscdata, trustos_a/b, sml_a/b, uboot_a/b, super, userdata, …). If names/sizes look wildly wrong, **stop**.

## Step 4 — Dump partitions (pass 1)

Still from `C:\RG556-Unlock\tools`, cold-start again (off, 30+ seconds, HOME+BACK, plug in).

Run one long `spd_dump` line with `read_part` for each partition you intend to keep. Pattern:

```
spd_dump --wait 600 exec_addr 0x65012f48 fdl fdl1-dl.bin 0x65000800 fdl fdl2-dl.bin 0xb4fffe00 exec path "C:\RG556-Backup\pass1" read_part miscdata 0 0x100000 miscdata.bin read_part prodnv 0 0x4000000 prodnv.bin ... reset
```

A practical approach used on this platform:

1. Dump **small** partitions in one or more sessions into `pass1`.
2. Dump `super` separately (it is multi-gigabyte). On some setups people split `super` by size; if your `spd_dump` build supports reading the full `super` in one `read_part`, do that into `super.bin` (or documented pieces).
3. Skip `userdata` (encrypted / wiped by unlock anyway).
4. Optional runtime areas (`cache`, `metadata`, `blackbox`, `uboot_log`) can be skipped for unlock prep; they are not needed to re-lock.

**Suggested minimum set for unlock safety:**

- All boot-chain and AVB-related partitions: `sml_*`, `teecfg_*`, `trustos_*`, `uboot_*`, `vbmeta*`, `boot_*`, `vendor_boot_*`, `dtbo_*`, `super`, …
- Device-unique / NV: `miscdata`, `prodnv`, `calinv`, `persist`, `isedata`, `nr_fixnv*`, …

Exact sizes for a matching GPT layout are listed in many Unisoc dump writeups; cross-check against **your** `partition_list.xml` sizes. Prefer the XML sizes over any copied table if they disagree.

Also try:

```
read_part splloader 0 0x40000 splloader.bin
```

Whether `splloader` is readable on every RG556 UFS layout is **unverified**. If it errors, record the message and continue; the unlock itself does not write `splloader`.

## Step 5 — Hash pass 1

```powershell
cd C:\RG556-Backup\pass1
Get-ChildItem -File | Get-FileHash -Algorithm SHA256 |
  ForEach-Object { "{0}  {1}" -f $_.Hash.ToLower(), $_.Path.Split('\')[-1] } |
  Set-Content SHA256SUMS.txt
```

Check:

- No zero-length files you expected to be large
- Boot-chain files have plausible sizes
- Keep `SHA256SUMS.txt` **private** if it covers device-unique partitions

## Step 6 — Pass 2 (required)

Repeat the dump into `C:\RG556-Backup\pass2`, hash it, compare:

```powershell
Compare-Object (Get-Content C:\RG556-Backup\pass1\SHA256SUMS.txt) (Get-Content C:\RG556-Backup\pass2\SHA256SUMS.txt)
```

**Expected:** boot-chain / `super` hashes match across passes.

**Often differs (runtime rewrite):** small differences in areas such as `miscdata`, `persist`, `prodnv`, modem NV, `uboot_log`. That can be normal if Android ran between passes.

**STOP if** `sml`, `trustos`, `teecfg`, `uboot`, `vbmeta`, `boot`, or `super` differ between passes.

## Step 7 — Second physical copy

Copy `pass1` (and ideally `pass2`) to a second drive. Confirm the copy's hashes.

## Step 8 — Sanity-check miscdata locally (do not publish)

`miscdata` is 1 MiB (`0x100000`). The lock record sits at **offset 8192**, length **64 bytes**:

- All zeros → locked (common)
- ASCII `VerifiedBoot-LOCK...` → locked
- ASCII `VerifiedBoot-UNLOCK...` → unlocked

You can inspect with a hex editor **offline**. Never paste the full file or its hash into a public repo.

## Stop rules before unlock

- [ ] Two passes complete
- [ ] Boot-chain hashes match across passes
- [ ] `miscdata.bin` present in the pass you will use for Level-1 restore
- [ ] Second disk copy exists
- [ ] You still have **not** run `unlock.bat`

Next: [04 — Enter download mode](04-enter-download-mode.md) (you already practiced this during backup; keep the same muscle memory for unlock)

---

## Credits

Unlock methods and documentation by **Jaydee Wetwork**, **Cortana**, **Grok Bot**, and **SpaceXAI**, building on work by **TheGammaSqueeze**, **TomKing062**, the CVE-2022-38694 researchers (including NCC Group), **Ilya Kurdyukov** (`spreadtrum_flash`), and the FixOTA / GammaOS Next community. See [CREDITS.md](../CREDITS.md) for the full list.
