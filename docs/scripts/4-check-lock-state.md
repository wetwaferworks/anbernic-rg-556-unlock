# Script 4 — check lock state

**File:** `scripts/4-check-lock-state.ps1`  
**Device contact:** read-only

## What it does

Reads lock state via:

1. **adb** — `getprop ro.boot.flash.locked`
2. **fastboot** — `getvar unlocked` / `is-unlocked`
3. **download** — `read_part miscdata 8192 64` with stock loaders (opt-in)

## Parameters

| Parameter | Values | Default |
|---|---|---|
| `-Expect` | locked / unlocked / any | any |
| `-Method` | auto / adb / fastboot / download | auto |
| `-ToolTimeoutSeconds` | integer | 30 |

## How to run

After unlock + wipe + USB debugging:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\4-check-lock-state.ps1 -Method adb -Expect unlocked
```

Download-mode read (unit already in download mode):

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\4-check-lock-state.ps1 -Method download -Expect unlocked
```

## Expected unlocked output

```
ro.boot.flash.locked = 0 ; ro.boot.verifiedbootstate = orange
LOCK STATE: UNLOCKED
```

## Manual equivalent

```
adb shell getprop ro.boot.flash.locked
adb shell getprop ro.boot.verifiedbootstate
```

See [docs/07](../07-confirm-unlocked.md).

## Exit codes

| Code | Meaning |
|---:|---|
| 0 | State matches `-Expect` |
| 1 | State readable but does not match |
| 2 | Guard refused |
| 4 | Could not read state |
| 5 | spd_dump still running (download method) |

---

## Credits

Unlock methods and documentation by **Jaydee Wetwork**, **Cortana**, **Grok Bot**, and **SpaceXAI**, building on work by **TheGammaSqueeze**, **TomKing062**, the CVE-2022-38694 researchers (including NCC Group), **Ilya Kurdyukov** (`spreadtrum_flash`), and the FixOTA / GammaOS Next community. See [CREDITS.md](../../CREDITS.md) for the full list.
