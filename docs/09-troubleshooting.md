# 09 — Troubleshooting

## USB never connects (`Waiting for connection`)

1. Wrong mode → redo cold start (off 30–60 s).
2. Drivers → reinstall `UnisocDrivers\Win10\DriverSetup.exe` as admin; reboot PC.
3. Cable/port → rear port; try the handheld's own cable.
4. Held buttons too late → start `spd_dump` first, then hold HOME+BACK, then plug.
5. Another tool holds the device → close ResearchDownload / other SPD tools; kill stray `spd_dump` only if you are sure it is stuck and not mid-write.

## Connects then drops mid-transfer

Common during large reads/writes (also reported in GammaOS Next issues).

1. Change cable and use a rear port or powered hub.
2. Do not ignore drops during `write_part`.
3. For unlock: if drops happen **after** all FDL sends, check lock state after boot before retrying (guide 05 / 07).

## `find port failed` / `usb_send failed`

Usually host USB / driver / timing. Cold start, different port, reinstall drivers. If Android still boots normally afterward, flash was likely not damaged by a failed early connect.

## Missing `EXEC FDL2` in the log

Not proof of failure by itself. On our successful V1.16 unlock, USB removed the device before that marker was logged. Confirm with `adb` props after wipe/boot.

## `unauthorized` adb after wipe

Normal. Re-enable USB debugging and accept the new RSA prompt.

## `init_user0_failed` / wipe screen after unlock

Expected path. Perform factory data reset (guide 06).

## Hash mismatch on kit files

Delete and re-download. Never "fix" binaries by hand.

## Wrong `unlock.bat` (≈1440 bytes)

**Stop.** That script is not the reviewed Anbernic T820 unlock and may erase `splloader`. Use only the 182-byte hash-checked script.

## Temptation to write `pgpt.bin`

**Don't.** Wrong disk geometry for the RG556.

## `spd_dump` still running after a long time

Do not kill it during a write if you can avoid it. Killing mid-`write_part` is a way to half-write a partition. Read the console, check Device Manager, and decide calmly.

## Still locked after a "successful" looking run

1. Confirm you completed the wipe/reboot path.
2. Re-read props.
3. Confirm you used unlock loaders (`fdl2-cboot.bin`), not only stock `fdl2-dl.bin`.
4. One careful retry after cold start; then stop and dump/compare before more attempts.

## Device won't boot

1. Battery charge via cable; wait.
2. Force download mode during a loop (start host tool, hold HOME+BACK while it reboots) — public unbrick tip from TheGammaSqueeze.
3. Level 2 restore from your backup.
4. 1.11 PAC last resort (guide 08).

---

## Credits

Unlock methods and documentation by **Jaydee Wetwork**, **Cortana**, **Grok Bot**, and **SpaceXAI**, building on work by **TheGammaSqueeze**, **TomKing062**, the CVE-2022-38694 researchers (including NCC Group), **Ilya Kurdyukov** (`spreadtrum_flash`), and the FixOTA / GammaOS Next community. See [CREDITS.md](../CREDITS.md) for the full list.
