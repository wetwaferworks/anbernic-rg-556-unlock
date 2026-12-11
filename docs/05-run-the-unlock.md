# 05 — Run the unlock

Goal: load the patched RAM chain and let it write the unlock flag into `miscdata`.

**Pre-flight:** guides 01–03 done, hashes match, battery ≥ 50%, rear USB port, nobody else using `spd_dump`.

## What the unlock command does

From the reviewed 182-byte `unlock.bat`:

```
spd_dump exec_addr 0x65012f48 fdl fdl1-boot.bin 0x65000800 fdl fdl2-cboot.bin 0xb4fffe00 fdl trustos_a.bin 0xbd05fe00 fdl teecfg_a.bin 0xbd03fe00 fdl sml_a.bin 0xbcfffe00 exec
```

Plain language:

1. `exec_addr` + payload → BootROM bypass (CVE-2022-38694)
2. Each `fdl` copies a file into **RAM**
3. `exec` runs that RAM chain
4. The patched FDL2 writes `VerifiedBoot-UNLOCK` into `miscdata`
5. The script itself contains **no** `write_part` / `erase_part` for `splloader`

## Manual unlock (no helper scripts)

1. Open Command Prompt in `C:\RG556-Unlock\clean` (the nine-file folder from guide 02).
2. Power the unit fully off. Unplug. Wait 30–60 seconds.
3. Run:

```
spd_dump --wait 600 exec_addr 0x65012f48 fdl fdl1-boot.bin 0x65000800 fdl fdl2-cboot.bin 0xb4fffe00 fdl trustos_a.bin 0xbd05fe00 fdl teecfg_a.bin 0xbd03fe00 fdl sml_a.bin 0xbcfffe00 exec
```

4. When it says it is waiting, hold **HOME + BACK**, plug into the rear port, release when detected.
5. Watch the log.

### What success looks like in the log

You want to see sends for:

- `fdl1-boot.bin`
- `fdl2-cboot.bin`
- `trustos_a.bin`
- `teecfg_a.bin`
- `sml_a.bin`

On many runs you also see `EXEC FDL1` and later `EXEC FDL2`.

### Important: USB can drop after the unlock write

On our V1.16 run (2026-12-09, ~8:00 PM America/New_York), `spd_dump` printed the file sends, then:

```
device removed, exiting...
```

The log **missed** the `EXEC FDL2` marker even though the unlock **worked**. Proof came later from Android props (guide 07), not from that marker alone.

**Rule:** do **not** trust "missing EXEC FDL2" by itself as failure if the device later boots and shows unlocked. Do **not** spam retries. Power off, wait 30+ seconds, then continue with first boot / wipe (guide 06) and confirmation (guide 07).

### On-device message

Some guides mention `INFO: LOCK FLAG IS: UNLOCK!!!` on the handheld screen. Treat that as a helpful sign when present; absence of a readable on-screen line is not automatic failure if USB dropped at the end of a successful write.

## Using the helper script (optional)

If you use this repo's PowerShell helpers:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\2-run-unlock.ps1
```

Dry-run first (no `-Confirmed`). Only add `-Confirmed -UnitIsOff` when you are ready and the unit is off.

See [docs/scripts/2-run-unlock.md](scripts/2-run-unlock.md).

## After the host tool exits

1. Unplug if the session is clearly finished (or leave connected if it is already rebooting/charging — either is fine; do not yank during an active write you still believe is in progress).
2. Go to [06 — First boot and wipe](06-first-boot-and-wipe.md).
3. Then [07 — Confirm unlocked](07-confirm-unlocked.md).

## Stop rules

- Hash mismatch in `clean` → do not run
- Wrong `unlock.bat` size/hash → do not run
- `spd_dump` already running → do not start another
- USB errors **before** FDL sends complete → stop, cold start, one careful retry, then stop again if it still fails mid-send
- Urge to "just try the other unlock.bat" → **no**

---

## Credits

Unlock methods and documentation by **Jaydee Wetwork**, **Cortana**, **Grok Bot**, and **SpaceXAI**, building on work by **TheGammaSqueeze**, **TomKing062**, the CVE-2022-38694 researchers (including NCC Group), **Ilya Kurdyukov** (`spreadtrum_flash`), and the FixOTA / GammaOS Next community. See [CREDITS.md](../CREDITS.md) for the full list.
