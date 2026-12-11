# Script 1 — stage and check

**File:** `scripts/1-stage-and-check.ps1`  
**Device contact:** none (copy + hash only)

## What it does

1. Finds the 182-byte unlock `.bat` **by SHA-256** under your kit folder (so a dangerous 1440-byte script cannot be chosen by filename).
2. Builds `clean\` with exactly nine unlock files.
3. Builds `relock\` with five stock-loader files.
4. Sets staged files read-only.
5. Optionally checks that your configured `miscdata.bin` looks like a locked 1 MiB image (if the path exists).

## Parameters

None.

## How to run

```powershell
cd <repo>\scripts
copy config.ps1.example config.ps1
notepad config.ps1
powershell -NoProfile -ExecutionPolicy Bypass -File .\1-stage-and-check.ps1
```

## Expected output

Lines like `hash OK` for each file, ending with:

```
RESULT: ALL HASHES OK. Staging done. Nothing was run on the device.
```

Exit code `0`.

Also writes `<WorkRoot>\logs\stage-result-latest.txt`.

## Manual equivalent

See [docs/02](../02-download-and-verify-the-kit.md) Steps 8–9: copy the nine unlock files and five stock-loader files yourself, then `Get-FileHash` each against [hashes/kit-files.sha256](../../hashes/kit-files.sha256).

## Failure modes

| Message | Meaning | What to do |
|---|---|---|
| Kit folder not found | Bad `$UnlockSrc` / `$StockSrc` | Fix `config.ps1` |
| No script with size 182… | Wrong kit / unsafe bat present only | Re-download release zip |
| HASH MISMATCH | Corrupt or substituted file | Re-copy from verified kit |
| Refusing to touch a folder outside WorkRoot | Path escape | Keep staging under `$WorkRoot` |

---

## Credits

Unlock methods and documentation by **Jaydee Wetwork**, **Cortana**, **Grok Bot**, and **SpaceXAI**, building on work by **TheGammaSqueeze**, **TomKing062**, the CVE-2022-38694 researchers (including NCC Group), **Ilya Kurdyukov** (`spreadtrum_flash`), and the FixOTA / GammaOS Next community. See [CREDITS.md](../../CREDITS.md) for the full list.
