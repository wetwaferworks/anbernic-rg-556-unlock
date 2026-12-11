# 2-run-unlock.ps1
# THE UNLOCK. Runs the one reviewed spd_dump command from the hash-checked script.
# Without -Confirmed it only does the checks (dry run) and exits; nothing is started.
#
# Dry run : powershell -NoProfile -ExecutionPolicy Bypass -File .\2-run-unlock.ps1
# Real run: powershell -NoProfile -ExecutionPolicy Bypass -File .\2-run-unlock.ps1 -Confirmed -UnitIsOff
#
# Exit codes: 0 dry run passed | 2 refused by a guard | 3 loader did NOT start (stop) |
#             5 spd_dump still running at the time cap (not killed) |
#             10 files sent; outcome UNKNOWN until script 4 / adb proves it
# NOTE: A missing "EXEC FDL2" marker after a USB drop can still be a successful unlock.
#       Always confirm with adb after boot (see docs/05 and docs/07).
param(
  [switch]$Confirmed,
  [switch]$UnitIsOff,
  [int]$WaitSeconds = 600,
  [int]$CooldownSeconds = 60
)

. (Join-Path $PSScriptRoot 'shared-checks.ps1')
Start-RunLog '2-unlock'
Write-Log 'STEP 2: bootloader unlock run.' 'STEP'

Write-Log 'Guard 1: clean folder must be exactly the nine reviewed files.' 'STEP'
$problems = @(Test-FolderAgainstSet $CleanDir $UnlockSet)
if ($problems.Count -gt 0) { $problems | ForEach-Object { Write-Log $_ 'FAIL' }; Stop-Refuse 'The clean folder does not match the table. Run 1-stage-and-check.ps1 again.' }

Write-Log 'Guard 2: the script in the folder must be the 182-byte reviewed one and line 1 must be exactly the reviewed command.' 'STEP'
$scriptPath = Join-Path $CleanDir $UnlockScriptStagedName
$lines = @(Get-Content -LiteralPath $scriptPath)
if ($lines.Count -lt 1 -or $lines[0].Trim() -cne $UnlockScriptLine) { Stop-Refuse 'Unlock script line 1 differs from the reviewed command.' }
$tokens = @($lines[0].Trim() -split '\s+')
if ($tokens[0] -ne 'spd_dump') { Stop-Refuse 'Unexpected first word in the unlock command.' }
$cmdTokens = $tokens[1..($tokens.Count-1)]
foreach ($t in $cmdTokens) { if ($ForbiddenInUnlock -contains $t) { Stop-Refuse "Forbidden word in the unlock command: $t" } }
Write-Log ('Command words (exact, from the verified script): ' + ($cmdTokens -join ' ')) 'OK'

Write-Log 'Guard 3: no leftover Unisoc device or spd_dump process.' 'STEP'
Assert-NoVid1782 'before the run'
Assert-NoSpdDumpRunning

if (-not $Confirmed) {
  Write-Log 'DRY RUN ONLY: every check passed. Nothing was started. Re-run with -Confirmed when ready.' 'OK'
  exit 0
}

Write-Log '================ WHAT YOU DO NOW ================' 'STEP'
Write-Log '  A. Battery 50% or more; good cable in a rear PC port.'
Write-Log '  B. Unplug USB. Turn the RG556 COMPLETELY OFF (not sleep).'
Write-Log ("  C. Leave it alone for {0} seconds after you confirm it is off." -f $CooldownSeconds)
Write-Log '  D. When the script says "NOW HOLD HOME + BACK", hold HOME and BACK, then plug in USB.'
Write-Log '  E. Release the buttons once the device is detected. Do not unplug until the tool finishes.'
Write-Log '  F. Afterwards: turn the unit on. On a later reboot it asks to wipe. Volume chooses, Power confirms.'
Write-Log '==================================================' 'STEP'

Confirm-UnitOff $UnitIsOff.IsPresent
Show-Countdown $CooldownSeconds 'Cold-start wait (unit must be fully off, cable unplugged)'
Assert-NoVid1782 'after the cold-start wait'

$spdArgs = "--wait $WaitSeconds " + ($cmdTokens -join ' ')
Write-Log 'NOW HOLD HOME + BACK, then plug in the USB cable.' 'STEP'
$softCap = $WaitSeconds + 300
$r = Invoke-SpdDump $CleanDir $spdArgs $null $softCap

Write-Log '================ RESULT ================' 'STEP'
$exitText = if ($r.ExitKnown) { $r.ExitCode } else { 'unknown' }
Write-Log ("spd_dump exit code: {0}   device seen: {1}   still running: {2}" -f $exitText, $r.SawDevice, $r.StillRunning)
$hints = @(Get-ErrorHints $r.Output)
if ($hints.Count -gt 0) {
  Write-Log 'Lines that look like errors (information only; a timeout or "device removed" at the end can be normal):' 'WARN'
  $hints | ForEach-Object { Write-Log ("  " + $_) 'WARN' }
}

$missing = @()
for ($k = 0; $k -lt $cmdTokens.Count - 2; $k++) {
  if ($cmdTokens[$k] -eq 'fdl') {
    $file = $cmdTokens[$k+1]; $addr = $cmdTokens[$k+2] -replace '^0x',''
    $addr = $addr.TrimStart('0')
    if ($r.Output -notmatch ('(?im)SEND\s+' + [regex]::Escape($file) + '\s+to\s+0x0*' + [regex]::Escape($addr) + '\b')) { $missing += "$file to 0x$addr" }
  }
}
$execSeen = ($r.Output -match '(?m)EXEC FDL2')
foreach ($m in $missing) { Write-Log ("Marker missing: SEND {0}" -f $m) 'FAIL' }
if (-not $execSeen) { Write-Log 'Marker missing: EXEC FDL2 (not proof of failure by itself if all SEND lines appeared and USB dropped afterward).' 'WARN' }

if ($r.StillRunning) {
  Write-Log 'spd_dump is STILL RUNNING and was NOT killed. Read the log before doing anything; do not start another run.' 'WARN'
  exit 5
}
if ($missing.Count -eq 0) {
  Write-Log 'LOADER FILES SENT. Outcome is UNKNOWN until you boot, wipe if prompted, then confirm with adb (script 4 or docs/07).' 'OK'
  if (-not $execSeen) {
    Write-Log 'USB may have dropped before EXEC FDL2 was logged. Do not spam retries. Continue to first boot + adb confirmation.' 'WARN'
  }
  exit 10
}
Write-Log 'Required SEND markers missing. STOP. Cold start (off 30+ s) returns to a normal state if only RAM was loaded.' 'FAIL'
exit 3
