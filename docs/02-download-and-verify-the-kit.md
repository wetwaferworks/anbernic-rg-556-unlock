# 02 — Download and verify the unlock kit

Goal: get the official Anbernic T820 unlock package and prove every critical file matches the published SHA-256 hashes.

**Do not skip hashing.** A wrong `unlock.bat` can erase `splloader` and brick the unit.

## Step 1 — Download the release zip

1. Open: https://github.com/TheGammaSqueeze/Bootloader_Unlock_Anbernic_T820/releases/tag/release
2. Download `Bootloader_Unlock_Anbernic_T820.zip`
3. Save it somewhere safe, for example `C:\RG556-Unlock\downloads\`

Optional second package (stock DTBO / stock download loaders used for backup):

- From the [analog_fix](https://github.com/TheGammaSqueeze/Bootloader_Unlock_Anbernic_T820/releases/tag/analog_fix) release, download `RG_556_STOCK_DTBO.zip`
- You need `fdl1-dl.bin` and `fdl2-dl.bin` from that package for **read-only backup** and for Level-1 restore. Do **not** run `flash_dtbo.bat` as part of unlock.

Optional last-resort unbrick package (large):

- Anbernic 1.11 PAC zip linked from the unlock release notes (Google Drive). Keep it offline. Prefer your own partition backup over this PAC (see guide 08).

## Step 2 — Hash the zip (optional but good)

In PowerShell:

```powershell
Get-FileHash -Algorithm SHA256 C:\RG556-Unlock\downloads\Bootloader_Unlock_Anbernic_T820.zip
```

**Expected SHA-256 (whole zip):**

```
9a9030bd0930a176d53880c823d90a98765cf15cc88e9b831de2f4da1e17ec92
```

**If it does not match:** delete the zip and download again. Do not extract a mismatched zip.

## Step 3 — Extract

Extract so you have a folder like:

```
C:\RG556-Unlock\kit\Bootloader_Unlock_Anbernic_T820\
```

Inside you should see at least: `unlock.bat`, `spd_dump.exe`, `Channel9.dll`, `fdl1-boot.bin`, `fdl2-cboot.bin`, `trustos_a.bin`, `teecfg_a.bin`, `sml_a.bin`, `custom_exec_no_verify_65012f48.bin`, `pgpt.bin`, `README.md`, `UnisocDrivers\`.

## Step 4 — Hash the critical files

From PowerShell, in the extracted kit folder:

```powershell
cd C:\RG556-Unlock\kit\Bootloader_Unlock_Anbernic_T820
$names = @(
  'spd_dump.exe','Channel9.dll','custom_exec_no_verify_65012f48.bin',
  'fdl1-boot.bin','fdl2-cboot.bin','sml_a.bin','teecfg_a.bin','trustos_a.bin','unlock.bat'
)
foreach ($n in $names) {
  $f = Get-Item $n
  $h = (Get-FileHash $n -Algorithm SHA256).Hash.ToLower()
  "{0,-38} {1,9}  {2}" -f $n, $f.Length, $h
}
```

Compare with [hashes/kit-files.sha256](../hashes/kit-files.sha256). Every name, size, and hash must match.

### Expected sizes and hashes (summary)

| File | Bytes | SHA-256 (prefix… you must match the full hash in the file) |
|---|---:|---|
| unlock.bat | 182 | `d7197676…b8704` |
| spd_dump.exe | 44544 | `0124a60d…700d` |
| Channel9.dll | 252928 | `2ea32417…3c20` |
| custom_exec_no_verify_65012f48.bin | 96 | `a22242fd…228e` |
| fdl1-boot.bin | 55816 | `e756cd06…dae8` |
| fdl2-cboot.bin | 1078984 | `eee2924d…2c0e` |
| sml_a.bin | 142216 | `f3f2fcfa…e14e` |
| teecfg_a.bin | 124568 | `a465bfb2…fadc` |
| trustos_a.bin | 5035672 | `b74f31dd…0807` |

## Step 5 — Reject the dangerous unlock script

Open `unlock.bat` in Notepad. Line 1 must be **exactly**:

```
spd_dump exec_addr 0x65012f48 fdl fdl1-boot.bin 0x65000800 fdl fdl2-cboot.bin 0xb4fffe00 fdl trustos_a.bin 0xbd05fe00 fdl teecfg_a.bin 0xbd03fe00 fdl sml_a.bin 0xbcfffe00 exec
```

File size must be **182 bytes**.

**STOP if you see a ~1440-byte `unlock.bat`** or any script that mentions erasing `splloader`. That other script is not the reviewed Anbernic T820 unlock and can brick the device.

## Step 6 — Do not use `pgpt.bin`

`pgpt.bin` is in the kit. Leave it alone. Never pass it to `write_part` or `repartition` on an RG556. It describes the wrong disk size (~29 GiB geometry).

## Step 7 — Install drivers from this kit

Follow [01 — Prepare the PC](01-prepare-pc-and-drivers.md) Step 3 using `UnisocDrivers\Win10\` from this extract.

## Step 8 — Stage a clean unlock folder (manual)

Copy **only** these nine files into `C:\RG556-Unlock\clean\` (create the folder first):

1. `spd_dump.exe`
2. `Channel9.dll`
3. `custom_exec_no_verify_65012f48.bin`
4. `fdl1-boot.bin`
5. `fdl2-cboot.bin`
6. `sml_a.bin`
7. `teecfg_a.bin`
8. `trustos_a.bin`
9. `unlock.bat` (you may rename the copy to `UnlockBootloader.bat`; content must stay identical)

**Do not** copy `pgpt.bin`, `chsize.exe`, DTBO images, or anything under `UnisocDrivers` into `clean`.

Re-hash the nine files in `clean` and confirm they still match.

## Step 9 — Stage stock download loaders for backup (manual)

From `RG_556_STOCK_DTBO` (extracted), copy into `C:\RG556-Unlock\relock\` (or `tools`):

- `spd_dump.exe`
- `Channel9.dll`
- `custom_exec_no_verify_65012f48.bin` (same hash as the unlock kit copy)
- `fdl1-dl.bin` (54168 bytes)
- `fdl2-dl.bin` (1091576 bytes)

Hash `fdl1-dl.bin` / `fdl2-dl.bin` against [hashes/kit-files.sha256](../hashes/kit-files.sha256).

## Checklist before guide 03

- [ ] Zip and/or file hashes match
- [ ] `unlock.bat` is 182 bytes and the exact one-line command above
- [ ] `clean` has exactly nine files
- [ ] Stock `fdl1-dl.bin` / `fdl2-dl.bin` staged for backup
- [ ] Drivers installed

Next: [03 — Back up every partition](03-back-up-every-partition.md)

---

## Credits

Unlock methods and documentation by **Jaydee Wetwork**, **Cortana**, **Grok Bot**, and **SpaceXAI**, building on work by **TheGammaSqueeze**, **TomKing062**, the CVE-2022-38694 researchers (including NCC Group), **Ilya Kurdyukov** (`spreadtrum_flash`), and the FixOTA / GammaOS Next community. See [CREDITS.md](../CREDITS.md) for the full list.
