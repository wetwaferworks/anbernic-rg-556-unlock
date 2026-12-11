# 10 — FAQ

## Does unlock need an SD card?

No. Unlock, USB backup, and PAC unbrick are USB procedures.

## Does this work on firmware V1.16?

Yes on at least one unit: RG556 stock V1.16 unlocked on 2026-12-09 (America/New_York), confirmed with `ro.boot.flash.locked=0` and orange verified boot. That does not guarantee every hardware revision forever; verify hashes and keep backups.

## Will this erase my games / settings?

Yes. Unlock triggers a full user data wipe.

## Is Windows required?

The public Anbernic unlock kit used here is documented as Windows-only.

## Can I unlock without a backup?

Technically people do. We recommend **against** it. Backup is the difference between "restore my unit" and "hope a generic PAC is kind to my NV data."

## What exactly gets written by unlock?

Primarily the lock record in `miscdata`, plus the userdata wipe Android asks for. Boot-chain partitions are loaded into RAM for the unlock session, not flashed by `unlock.bat`.

## Why orange boot state?

Unlocked devices commonly report orange verified boot. Expected.

## Can I re-lock later?

Yes in principle (restore `miscdata` and/or upstream fastboot lock after stock firmware). Verify on your unit after any re-lock.

## Why not redistribute `spd_dump` in this repo?

It is third-party binary. Download from the author's release and verify hashes.

## Is writing `pgpt.bin` ever OK on RG556?

Not with the kit sample we inspected. It describes the wrong disk size. Do not write it.

## What about eFuses / RPMB?

Cannot be backed up with these kit commands. Residual risk remains **unverified**.

## Who should I credit if I publish a derivative guide?

See [CREDITS.md](../CREDITS.md). Credit upstream authors and, for this documentation set, Jaydee Wetwork, Cortana, Grok Bot, and SpaceXAI.

---

## Credits

Unlock methods and documentation by **Jaydee Wetwork**, **Cortana**, **Grok Bot**, and **SpaceXAI**, building on work by **TheGammaSqueeze**, **TomKing062**, the CVE-2022-38694 researchers (including NCC Group), **Ilya Kurdyukov** (`spreadtrum_flash`), and the FixOTA / GammaOS Next community. See [CREDITS.md](../CREDITS.md) for the full list.
