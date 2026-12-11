# Helper scripts

Optional PowerShell helpers that stage the kit, run the unlock, re-lock via miscdata, and check lock state.

You can do every step by hand using the numbered guides under `docs/`. These scripts add hash guards and clearer prompts.

## Easy mode

Recommended guided path: easy-mode.ps1 / easy-mode.bat. See docs/scripts/easy-mode.md.
## Setup

1. Copy `config.ps1.example` to `config.ps1`.
2. Edit paths: kit folder, stock-loader folder, workspace, and (for re-lock) your private `miscdata.bin`.
3. Open PowerShell in this `scripts` directory.

## Order

| # | Script | Touches device? | Purpose |
|---|---|---|---|
| 1 | `1-stage-and-check.ps1` | No | Copy + hash-check clean/ and relock/ folders |
| 2 | `2-run-unlock.ps1` | Yes (after `-Confirmed`) | Run the reviewed unlock command |
| 3 | `3-relock-proof.ps1` | Yes (writes miscdata only, after `-Confirmed`) | Level-1 restore of your miscdata |
| 4 | `4-check-lock-state.ps1` | Read-only | adb / fastboot / download-mode lock check |

Shared code: `shared-checks.ps1` (do not run alone).

## Dry run habit

Scripts 2 and 3 refuse to talk to the device until you pass `-Confirmed`. Always run once without it.

## Docs for each script

- [1-stage-and-check](../docs/scripts/1-stage-and-check.md)
- [2-run-unlock](../docs/scripts/2-run-unlock.md)
- [3-relock-proof](../docs/scripts/3-relock-proof.md)
- [4-check-lock-state](../docs/scripts/4-check-lock-state.md)
- [shared-checks](../docs/scripts/shared-checks.md)

## What we scrubbed for the public repo

- No personal usernames in default paths
- No device backup hashes baked in
- No redistribution of `spd_dump` or FDL binaries

---

## Credits

Unlock methods and documentation by **Jaydee Wetwork**, **Cortana**, **Grok Bot**, and **SpaceXAI**, building on work by **TheGammaSqueeze**, **TomKing062**, the CVE-2022-38694 researchers (including NCC Group), **Ilya Kurdyukov** (`spreadtrum_flash`), and the FixOTA / GammaOS Next community. See [CREDITS.md](../CREDITS.md) for the full list.

