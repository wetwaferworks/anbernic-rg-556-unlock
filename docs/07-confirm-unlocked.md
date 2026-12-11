# 07 — Confirm unlocked with adb

Goal: prove the bootloader is unlocked using Android properties. This is the authoritative check after first boot.

## Step 1 — Authorize adb

1. Handheld booted into Android
2. USB debugging on
3. `adb devices` shows `device` (not `unauthorized`)

```
adb devices
```

**What you should see:**

```
List of devices attached
XXXXXXXX    device
```

(Your serial will differ; do not publish it.)

## Step 2 — Read lock props

```
adb shell getprop ro.boot.flash.locked
adb shell getprop ro.boot.verifiedbootstate
```

### Unlocked (success)

| Property | Value |
|---|---|
| `ro.boot.flash.locked` | `0` |
| `ro.boot.verifiedbootstate` | `orange` (typical) |

### Still locked

| Property | Value |
|---|---|
| `ro.boot.flash.locked` | `1` |
| `ro.boot.verifiedbootstate` | often `green` on stock |

## Our V1.16 result (reference)

On 2026-12-09 at about 8:09 PM America/New_York, after unlock + wipe:

```
ro.boot.flash.locked = 0
ro.boot.verifiedbootstate = orange
```

That confirmed success even though the unlock log had missed `EXEC FDL2` after a USB drop.

## Optional: helper script

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\4-check-lock-state.ps1 -Method adb -Expect unlocked
```

## If adb cannot connect

- After wipe, debugging defaults off → turn it back on
- Wrong cable/port
- Still in download mode (VID_1782 present) → unplug, boot Android normally

### Download-mode read (advanced)

You can also read 64 bytes of `miscdata` at offset 8192 with stock loaders (`read_part`). That path is documented in [docs/scripts/4-check-lock-state.md](scripts/4-check-lock-state.md). Prefer adb when Android boots.

## Checklist

- [ ] `ro.boot.flash.locked` is `0`
- [ ] You saved a private note of the result (optional)
- [ ] You understand orange boot warnings can continue while unlocked

Next: keep [08 — Restore / re-lock / recovery](08-restore-relock-recovery.md) bookmarked before any custom flashing.

---

## Credits

Unlock methods and documentation by **Jaydee Wetwork**, **Cortana**, **Grok Bot**, and **SpaceXAI**, building on work by **TheGammaSqueeze**, **TomKing062**, the CVE-2022-38694 researchers (including NCC Group), **Ilya Kurdyukov** (`spreadtrum_flash`), and the FixOTA / GammaOS Next community. See [CREDITS.md](../CREDITS.md) for the full list.
