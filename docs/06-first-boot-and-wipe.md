# 06 — First boot, wipe prompt, and factory reset

Goal: finish the unlock path Android expects after the lock flag changes.

## Step 1 — Power on

After the unlock host session ends, the unit may show a **charging** screen. That is normal.

Turn the handheld on with the power button.

## Step 2 — Expect a second reboot / recovery wipe prompt

On the path documented by TheGammaSqueeze (and seen on our unit):

1. First wake may look odd (charging screen, brief boot).
2. A later reboot enters a recovery-style prompt asking to wipe / reset data.

On our V1.16 unit the recovery UI referenced an `init_user0_failed` style wipe prompt. That is **expected after unlock** when userdata/encryption state no longer matches. It is not automatically a hard brick.

## Step 3 — Do the factory data reset

1. Use **volume** buttons to highlight the wipe / factory data reset option.
2. Press **power** to confirm.
3. Wait. First boot after wipe can take several minutes.

**What you should see:** Android setup as if new (stock launcher / first-run screens).

**If you don't:** wait longer; keep battery on a charger. If it loops forever without a wipe screen, see [08 — Restore / recovery](08-restore-relock-recovery.md) and [09 — Troubleshooting](09-troubleshooting.md).

## Step 4 — Complete Android setup far enough for USB debugging

You need enough setup to enable **Developer options** and **USB debugging** so guide 07 can run `adb`.

1. Settings → About → tap Build number seven times
2. Settings → Developer options → enable USB debugging
3. Connect USB; accept the RSA prompt on the handheld

## Notes

- Unlock warning on boot is normal and may persist while unlocked.
- Everything that was on the device before unlock is gone.
- Do not flash custom firmware until guide 07 confirms unlocked.

Next: [07 — Confirm unlocked](07-confirm-unlocked.md)

---

## Credits

Unlock methods and documentation by **Jaydee Wetwork**, **Cortana**, **Grok Bot**, and **SpaceXAI**, building on work by **TheGammaSqueeze**, **TomKing062**, the CVE-2022-38694 researchers (including NCC Group), **Ilya Kurdyukov** (`spreadtrum_flash`), and the FixOTA / GammaOS Next community. See [CREDITS.md](../CREDITS.md) for the full list.
