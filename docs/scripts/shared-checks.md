# shared-checks.ps1

**File:** `scripts/shared-checks.ps1`  
**Run alone?** No — dotted-sourced by scripts 1–4.

## What it provides

- Loads `config.ps1`
- Public kit hash tables (`$UnlockSet`, `$RelockSet`)
- Logging under `<WorkRoot>\logs`
- Folder hash verification
- Unisoc `VID_1782` presence checks
- `Invoke-SpdDump` (never kills mid-run after soft cap; returns `StillRunning`)
- Miscdata size / lock-record checks (does not print contents or hashes unless you set an optional pin)

## Config keys (`config.ps1`)

| Variable | Required | Purpose |
|---|---|---|
| `$WorkRoot` | yes | Staging root (`clean`, `relock`, `logs`) |
| `$UnlockSrc` | yes | Extracted unlock kit path |
| `$StockSrc` | yes | Folder with stock `fdl1-dl.bin` / `fdl2-dl.bin` |
| `$MiscdataPath` | for script 3 | Your private 1 MiB dump |
| `$MiscdataSha` | optional | If set (64 hex chars), miscdata must match |

## Manual equivalent

There is no single command — this file is shared library code. The behaviors map to the manual steps in docs 02–08.

---

## Credits

Unlock methods and documentation by **Jaydee Wetwork**, **Cortana**, **Grok Bot**, and **SpaceXAI**, building on work by **TheGammaSqueeze**, **TomKing062**, the CVE-2022-38694 researchers (including NCC Group), **Ilya Kurdyukov** (`spreadtrum_flash`), and the FixOTA / GammaOS Next community. See [CREDITS.md](../../CREDITS.md) for the full list.
