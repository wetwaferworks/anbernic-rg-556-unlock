# Easy mode wizard

**Files:** `scripts/easy-mode.ps1`, `scripts/easy-mode.bat`  
**Recommended path** for first-time unlockers who want prompts at every step.

## What it is

A guided wizard that walks you through the unlock in order:

1. Check PC / config / tools
2. Stage and hash-check the kit (calls `1-stage-and-check.ps1`)
3. Two-pass read-only backup + SHA-256 compare
4. Unlock (calls `2-run-unlock.ps1` only after you type `UNLOCK`)
5. First-boot / wipe guidance
6. Confirm unlocked with adb (calls `4-check-lock-state.ps1`)

It reuses the existing helper scripts. It does **not** write `pgpt.bin` and does **not** flash custom partitions.

## Setup

1. Follow [docs/01](../01-prepare-pc-and-drivers.md) and [docs/02](../02-download-and-verify-the-kit.md) far enough that the kit is extracted and Unisoc drivers are installed.
2. Copy `scripts/config.ps1.example` → `scripts/config.ps1` and set paths (`$WorkRoot`, `$UnlockSrc`, `$StockSrc`, `$BackupRoot`).
3. Charge the RG556 to 50%+. Use a rear USB port.

## How to run

Double-click `easy-mode.bat`, or in PowerShell:

```powershell
cd <repo>\scripts
powershell -NoProfile -ExecutionPolicy Bypass -File .\easy-mode.ps1
```

Dry run (no device, no writes — prints every stage):

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\easy-mode.ps1 -DryRun -SkipPrompts
```

Resume after a stop: run the same command again. Completed stages are stored in `<WorkRoot>\easy-mode-state.json`. To start over:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\easy-mode.ps1 -ResetState
```

## Parameters

| Switch | Meaning |
|---|---|
| `-DryRun` | Print every step; do not start `spd_dump`, do not write flash, do not call unlock |
| `-SkipPrompts` | Do not wait for Enter (use with `-DryRun` for a full printout) |
| `-ResetState` | Clear the resume file before starting |

## What you will see (real run)

### Stage A — Prepare

Explains folders and drivers. Press Enter when ready.  
**PASS:** config loads, kit folders exist, workspace writable, `adb` found (warning only if missing until the confirm stage).

### Stage B — Stage kit

Runs script 1.  
**PASS:** `ALL HASHES OK`.  
**FAIL:** see [docs/02](../02-download-and-verify-the-kit.md) and [docs/scripts/1-stage-and-check.md](1-stage-and-check.md).

### Stage C — Backup pass 1 / pass 2

Explains: power off → wait → hold **HOME + BACK** → plug rear USB when told.  
Uses **stock** loaders (`fdl1-dl.bin` / `fdl2-dl.bin`) and **read-only** `read_part` / `partition_list`.  
**PASS:** dumps land under `$BackupRoot\pass1` and `pass2` with `SHA256SUMS.txt`.

### Stage D — Compare backups

Compares hashes. Boot-chain / `super` must match. Some NV areas may differ if Android ran between passes — those are listed as warnings.  
**PASS:** required match-set identical; `miscdata.bin` present (1 MiB) in both passes.  
**FAIL:** unlock is refused. See [docs/03](../03-back-up-every-partition.md).

### Stage E — Unlock

You must type the word `UNLOCK` (all caps).  
Then script 2 runs with confirmation. Same HOME+BACK plug-in as backup.  
**About USB drops:** the host log may miss `EXEC FDL2` if the cable drops after the unlock write. That alone is **not** failure. The real proof is adb after wipe/boot ([docs/05](../05-run-the-unlock.md), [docs/07](../07-confirm-unlocked.md)).

### Stage F — Wipe guidance

On-screen instructions only (volume = choose wipe, power = confirm). Press Enter when Android setup appears.

### Stage G — Confirm

Runs script 4 (`-Method adb -Expect unlocked`).  
**PASS:** `ro.boot.flash.locked=0` (typically orange verified boot).

## Safety gates

- Unlock will not start unless backup compare passed (or was already marked done in the state file from a prior successful compare).
- Unlock requires typing `UNLOCK`.
- `-DryRun` never touches the device.
- No `pgpt.bin` write path exists in this wizard.

## Logs and state (private)

Under `$WorkRoot` (default `C:\RG556-Unlock`):

- `easy-mode.log` — wizard log
- `easy-mode-state.json` — completed stages for resume
- `logs\` — helper script logs

Do not commit these. Keep `$BackupRoot` private.

## Troubleshooting

| Symptom | What to do |
|---|---|
| Config missing | Copy `config.ps1.example` → `config.ps1` |
| Hash mismatch at stage B | Re-download kit; [docs/02](../02-download-and-verify-the-kit.md) |
| Backup USB drop | Cold start; rear port; resume wizard (pass may need re-run — use `-ResetState` only if you intend to redo everything) |
| Unlock log missing EXEC FDL2 | Continue to wipe + adb confirm before retrying |
| adb unauthorized | Enable USB debugging; accept RSA prompt; [docs/07](../07-confirm-unlocked.md) |
| Want manual control | Use [scripts/README.md](../../scripts/README.md) and docs 01–10 instead |

---

## Credits

Unlock methods and documentation by **Jaydee Wetwork**, **Cortana**, **Grok Bot**, and **SpaceXAI**, building on work by **TheGammaSqueeze**, **TomKing062**, the CVE-2022-38694 researchers (including NCC Group), **Ilya Kurdyukov** (`spreadtrum_flash`), and the FixOTA / GammaOS Next community. See [CREDITS.md](../../CREDITS.md) for the full list.
