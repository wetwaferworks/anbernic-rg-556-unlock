# Script 2 — run unlock

**File:** `scripts/2-run-unlock.ps1`  
**Device contact:** yes, after `-Confirmed`

## What it does

1. Verifies `clean\` matches the nine-file hash table.
2. Verifies staged `UnlockBootloader.bat` line 1 is the reviewed command.
3. Refuses if a Unisoc device is already connected or `spd_dump` is already running.
4. Without `-Confirmed`: dry run only.
5. With `-Confirmed`: cold-start countdown, then runs `spd_dump` with the reviewed argument list.

## Parameters

| Parameter | Default | Meaning |
|---|---|---|
| `-Confirmed` | off | Actually start `spd_dump` |
| `-UnitIsOff` | off | You already confirmed the unit is off (non-interactive). Interactive runs can type `OFF` instead. |
| `-WaitSeconds` | 600 | `spd_dump --wait` |
| `-CooldownSeconds` | 60 | Powered-off wait before download mode |

## How to run

Dry run:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\2-run-unlock.ps1
```

Real run (unit off, unplugged):

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\2-run-unlock.ps1 -Confirmed -UnitIsOff
```

When prompted `NOW HOLD HOME + BACK`, hold HOME+BACK and plug into a rear USB port.

## Expected output

- Dry run: `DRY RUN ONLY…` exit `0`
- Real run after sends: exit `10` with a note that outcome is unknown until adb confirmation
- If `EXEC FDL2` is missing after a USB drop but all `SEND` lines appeared: treat as **needs adb confirmation**, not automatic failure (see docs/05)

## Manual equivalent

From `clean\`:

```
spd_dump --wait 600 exec_addr 0x65012f48 fdl fdl1-boot.bin 0x65000800 fdl fdl2-cboot.bin 0xb4fffe00 fdl trustos_a.bin 0xbd05fe00 fdl teecfg_a.bin 0xbd03fe00 fdl sml_a.bin 0xbcfffe00 exec
```

Same button sequence as [docs/05](../05-run-the-unlock.md).

## Exit codes

| Code | Meaning |
|---:|---|
| 0 | Dry run passed |
| 2 | Guard refused |
| 3 | Required SEND markers missing |
| 5 | spd_dump still running (not killed) |
| 10 | Files sent; confirm with boot + adb |

---

## Credits

Unlock methods and documentation by **Jaydee Wetwork**, **Cortana**, **Grok Bot**, and **SpaceXAI**, building on work by **TheGammaSqueeze**, **TomKing062**, the CVE-2022-38694 researchers (including NCC Group), **Ilya Kurdyukov** (`spreadtrum_flash`), and the FixOTA / GammaOS Next community. See [CREDITS.md](../../CREDITS.md) for the full list.
