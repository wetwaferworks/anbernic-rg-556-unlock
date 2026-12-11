# 3-relock-proof.ps1
# RE-LOCK (Level 1): writes YOUR saved pre-unlock miscdata back using stock loaders.
# This is the only helper script that writes to the device, and it writes only miscdata (1 MiB).
# Without -Confirmed it only does the checks (dry run).
#
# Dry run : powershell -NoProfile -ExecutionPolicy Bypass -File .\3-relock-proof.ps1
# Real run: powershell -NoProfile -ExecutionPolicy Bypass -File .\3-relock-proof.ps1 -Confirmed -UnitIsOff
param(
  [switch]$Confirmed,
  [switch]$UnitIsOff,
  [int]$WaitSeconds = 600,
  [int]$CooldownSeconds = 60
)

. (Join-Path $PSScriptRoot 'shared-checks.ps1')
Start-RunLog '3-relock'
Write-Log 'STEP 3: re-lock (write back saved miscdata, stock loaders).' 'STEP'

Write-Log 'Guard 1: re-lock folder must be exactly the five reviewed files.' 'STEP'
$problems = @(Test-FolderAgainstSet $RelockDir $RelockSet)
if ($problems.Count -gt 0) { $problems | ForEach-Object { Write-Log $_ 'FAIL' }; Stop-Refuse 'The re-lock folder does not match the table. Run 1-stage-and-check.ps1 again.' }

Write-Log 'Guard 2: saved miscdata must be 1 MiB with a locked-looking lock record.' 'STEP'
Assert-MiscdataInput

Write-Log 'Guard 3: no leftover Unisoc device or spd_dump process.' 'STEP'
Assert-NoVid1782 'before the run'
Assert-NoSpdDumpRunning

if (-not $Confirmed) {
  Write-Log 'DRY RUN ONLY: every check passed. Nothing was started. Re-run with -Confirmed when ready.' 'OK'
  exit 0
}

Write-Log '================ WHAT YOU DO NOW ================' 'STEP'
Write-Log '  A. Battery 50% or more; good cable in a rear PC port.'
Write-Log '  B. Unplug USB. Turn the RG556 COMPLETELY OFF.'
Write-Log ("  C. Leave it alone for {0} seconds after you confirm it is off." -f $CooldownSeconds)
Write-Log '  D. When the script says "NOW HOLD HOME + BACK", hold HOME and BACK, then plug in USB.'
Write-Log '  E. Release when detected. Do not unplug until finished.'
Write-Log '  F. Afterwards boot and confirm lock state with adb (expect locked).'
Write-Log '==================================================' 'STEP'

Confirm-UnitOff $UnitIsOff.IsPresent
Show-Countdown $CooldownSeconds 'Cold-start wait (unit must be fully off, cable unplugged)'
Assert-NoVid1782 'after the cold-start wait'

$yesFile = Join-Path $LogDir 'answer-yes.txt'
[IO.File]::WriteAllBytes($yesFile, [byte[]](0x79,0x65,0x73,0x0A))
$yb = [IO.File]::ReadAllBytes($yesFile)
if ($yb.Length -ne 4 -or $yb[0] -ne 0x79 -or $yb[1] -ne 0x65 -or $yb[2] -ne 0x73 -or $yb[3] -ne 0x0A) { Stop-Refuse 'Answer file is not exactly "yes" + LF.' }

$spdArgs = "--wait $WaitSeconds exec_addr 0x65012f48 fdl fdl1-dl.bin 0x65000800 fdl fdl2-dl.bin 0xb4fffe00 exec write_part miscdata `"$MiscdataPath`" reset"
Write-Log 'NOW HOLD HOME + BACK, then plug in the USB cable.' 'STEP'
$r = Invoke-SpdDump $RelockDir $spdArgs $yesFile ($WaitSeconds + 600)
if ($r.StillRunning) { Write-Log "spd_dump is still running; the answer file is kept: $yesFile" 'WARN' }
else { Remove-Item -LiteralPath $yesFile -Force -ErrorAction SilentlyContinue }

Write-Log '================ RESULT ================' 'STEP'
$exitText = if ($r.ExitKnown) { $r.ExitCode } else { 'unknown' }
Write-Log ("spd_dump exit code: {0}   device seen: {1}   still running: {2}" -f $exitText, $r.SawDevice, $r.StillRunning)
$notConfirmed = ($r.Output -match 'operation is not confirmed')
$writeLine = ($r.Output -match '(?m)^load_partition: miscdata, target: 0x100000, written: 0x100000\s*$')
if ($notConfirmed) { Write-Log 'spd_dump reports the write was NOT confirmed, so nothing was written.' 'FAIL' }
if ($writeLine) { Write-Log 'Found: load_partition: miscdata, target: 0x100000, written: 0x100000' 'OK' } else { Write-Log 'Success line NOT found: load_partition: miscdata, target: 0x100000, written: 0x100000' 'FAIL' }
$hints = @(Get-ErrorHints $r.Output)
if ($hints.Count -gt 0) { Write-Log 'Lines that look like errors (warning only):' 'WARN'; $hints | ForEach-Object { Write-Log ("  " + $_) 'WARN' } }

if ($r.StillRunning) {
  Write-Log 'spd_dump is STILL RUNNING and was NOT killed (it may be mid-write). Read the log first; do not start another run.' 'WARN'
  exit 5
}
if ($writeLine -and -not $notConfirmed -and $r.ExitKnown -and $r.ExitCode -eq 0) {
  Write-Log 'WRITE CONFIRMED by the tool. NOT proof of lock state yet. Boot, then run 4-check-lock-state.ps1 -Expect locked.' 'OK'
  exit 0
}
if ($writeLine -and -not $notConfirmed -and -not $r.ExitKnown) {
  Write-Log 'The written line is there but Windows did not report the exit code. Check with 4-check-lock-state.ps1 -Expect locked.' 'WARN'
  exit 11
}
Write-Log 'The write was NOT confirmed. STOP. Download mode stays reachable; you can retry after a cold start once you understand the log.' 'FAIL'
exit 3
