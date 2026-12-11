# Script 3 — re-lock (miscdata restore)

**File:** `scripts/3-relock-proof.ps1`  
**Device contact:** yes — **writes** `miscdata` after `-Confirmed`

## What it does

Writes your configured pre-unlock `miscdata.bin` back using stock `fdl1-dl.bin` / `fdl2-dl.bin`.

Guards:

- `relock\` hash table must match
- miscdata must be 1 MiB
- lock record at offset 8192 must look **locked** (zeros or `VerifiedBoot-LOCK`), never `VerifiedBoot-UNLOCK`
- optional `$MiscdataSha` pin in `config.ps1`

## Parameters

Same pattern as script 2: `-Confirmed`, `-UnitIsOff`, `-WaitSeconds`, `-CooldownSeconds`.

## How to run

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\3-relock-proof.ps1
powershell -NoProfile -ExecutionPolicy Bypass -File .\3-relock-proof.ps1 -Confirmed -UnitIsOff
```

## Expected success line

```
load_partition: miscdata, target: 0x100000, written: 0x100000
```

Then boot and run script 4 with `-Expect locked`.

## Manual equivalent

See [docs/08](../08-restore-relock-recovery.md) Level 1.

```
spd_dump --wait 600 exec_addr 0x65012f48 fdl fdl1-dl.bin 0x65000800 fdl fdl2-dl.bin 0xb4fffe00 exec write_part miscdata "C:\RG556-Backup\pass2\miscdata.bin" reset
```

Type `yes` when asked.

## Warning

This is a real flash write. Use only your own pre-unlock dump from this unit. Keep that file private.

---

## Credits

Unlock methods and documentation by **Jaydee Wetwork**, **Cortana**, **Grok Bot**, and **SpaceXAI**, building on work by **TheGammaSqueeze**, **TomKing062**, the CVE-2022-38694 researchers (including NCC Group), **Ilya Kurdyukov** (`spreadtrum_flash`), and the FixOTA / GammaOS Next community. See [CREDITS.md](../../CREDITS.md) for the full list.
