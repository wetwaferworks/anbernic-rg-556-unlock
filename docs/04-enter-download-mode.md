# 04 — Enter boot ROM download mode

Goal: put the RG556 into the Unisoc boot ROM USB mode that `spd_dump` expects.

This is the same entry used for unlock, backup, and many unbrick flows. **USB only. No SD card.**

## Button map

On the RG556, the unlock guides refer to the **HOME / BACK** button under the screen (the Back control used in TheGammaSqueeze's instructions). Hold that control together with the connection sequence below.

Practical sequence we used successfully:

1. Handheld **fully powered off** (not sleep, not charging-only confusion).
2. USB cable **unplugged**.
3. Wait **at least 30 seconds** (60 seconds is safer after a failed attempt).
4. On the PC, start `spd_dump ... --wait ...` **first** so it is listening.
5. Hold **HOME + BACK**.
6. While holding, plug the cable into the handheld and into a **rear** PC USB port.
7. Release the buttons when the PC detects the device / `spd_dump` shows bootrom connect.

## What you should see on the PC

In Device Manager: a Unisoc / Spreadtrum device appear (USB `VID_1782`).

In `spd_dump` output, lines similar to:

```
CHECK_BAUD bootrom
BSL_REP_VER: "SPRD3"
CMD_CONNECT bootrom
```

Then sends of FDL files.

## What you should see on the handheld

Often little or nothing useful on-screen during bootrom. Do not wait for an Android boot animation. Keep the cable still.

## Common mistakes

| Mistake | Result |
|---|---|
| Unit was only sleeping | Wrong USB mode; `spd_dump` waits forever |
| Plugged in before starting `spd_dump` | Missed the window; retry cold |
| Front USB port / bad cable | Connect then drop mid-transfer |
| Holding the wrong buttons | No bootrom |
| Second `spd_dump` while one is running | Refuse / fight over the device |

## Cold-start rule

Every download-mode session: **fully off → wait 30+ seconds → start host tool → hold buttons → plug in**.

If a Unisoc device is **already** listed while the unit should be off, unplug, power off, wait, and start over.

## Practice without writing

Your backup sessions in guide 03 are the practice. Do not practice with `unlock.bat` until backup verification is done.

Next: [05 — Run the unlock](05-run-the-unlock.md)

---

## Credits

Unlock methods and documentation by **Jaydee Wetwork**, **Cortana**, **Grok Bot**, and **SpaceXAI**, building on work by **TheGammaSqueeze**, **TomKing062**, the CVE-2022-38694 researchers (including NCC Group), **Ilya Kurdyukov** (`spreadtrum_flash`), and the FixOTA / GammaOS Next community. See [CREDITS.md](../CREDITS.md) for the full list.
