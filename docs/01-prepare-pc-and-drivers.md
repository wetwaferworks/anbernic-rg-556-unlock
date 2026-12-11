# 01 — Prepare the PC and drivers

Goal: a Windows PC that can talk to the RG556 in download mode, with enough disk space and a stable USB path.

## What you need before this step

- Windows 10 or Windows 11
- Admin rights to install drivers
- About 25 GB free on the drive you will use for the kit and backups
- A good USB-A → USB-C cable
- Prefer a **rear USB port** on a desktop, or a powered hub

## Step 1 — Pick folders

Create two folders. Exact names are up to you; these docs use:

```
C:\RG556-Unlock\          workspace (staging, logs, tools)
C:\RG556-Backup\          private partition dumps (NEVER publish)
```

In PowerShell:

```powershell
New-Item -ItemType Directory -Force -Path C:\RG556-Unlock\tools, C:\RG556-Unlock\logs, C:\RG556-Backup\pass1, C:\RG556-Backup\pass2 | Out-Null
```

**What you should see:** the folders exist; no error.

**If you don't:** check the drive letter and free space (`Get-PSDrive C`).

## Step 2 — Install Android Platform Tools (recommended)

You will use `adb` after unlock to confirm lock state.

1. Open https://developer.android.com/tools/releases/platform-tools
2. Download **SDK Platform-Tools for Windows**
3. Unzip to something short, for example `C:\platform-tools`
4. Open a new Command Prompt and run:

```
C:\platform-tools\adb.exe version
```

**What you should see:** a version line (for example `Android Debug Bridge version 1.0.41`).

**If you don't:** fix the path; do not continue until `adb` runs.

Optional: add `C:\platform-tools` to your user PATH so you can type `adb` without the full path.

## Step 3 — Install Unisoc USB drivers

You get these from the unlock kit (next guide). After the kit is extracted:

1. Open the kit folder `UnisocDrivers\Win10\` on Windows 10/11 (use `Win8` or `Win7` only if you are actually on those OS versions).
2. Right-click `DriverSetup.exe` → **Run as administrator**.
3. Accept prompts. Reboot if the installer asks.

You can also open an elevated Command Prompt in that folder and run `DriverSetup.exe`.

## Step 4 — Confirm the PC can see Unisoc devices

1. Open **Device Manager**.
2. Leave it open. You will check again when the handheld is in download mode (guide 04).
3. With the handheld **unplugged and off**, Device Manager should **not** show a live Unisoc download-mode device.

Later, in download mode, Windows typically shows a Unisoc / Spreadtrum / SPRD device under Ports or Universal Serial Bus devices (USB vendor ID `1782`).

## Step 5 — Disable sleep during long USB jobs

Backup can take a long time. Set the PC so it will not sleep while plugged in:

- Settings → System → Power → Screen and sleep → **Sleep: Never** while on power (or at least long enough for a multi-GB USB transfer).

## Step 6 — Charge the handheld

Charge the RG556 to **50% or more**. Do not start unlock or restore on a near-empty battery.

## Checklist before guide 02

- [ ] `C:\RG556-Unlock` and `C:\RG556-Backup` exist
- [ ] `adb version` works (recommended)
- [ ] You know which physical USB port you will use (rear preferred)
- [ ] Handheld battery ≥ 50%
- [ ] You have not plugged the handheld into download mode yet

Next: [02 — Download and verify the kit](02-download-and-verify-the-kit.md)

---

## Credits

Unlock methods and documentation by **Jaydee Wetwork**, **Cortana**, **Grok Bot**, and **SpaceXAI**, building on work by **TheGammaSqueeze**, **TomKing062**, the CVE-2022-38694 researchers (including NCC Group), **Ilya Kurdyukov** (`spreadtrum_flash`), and the FixOTA / GammaOS Next community. See [CREDITS.md](../CREDITS.md) for the full list.
