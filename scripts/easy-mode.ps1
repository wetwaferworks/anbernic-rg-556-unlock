# easy-mode.ps1
# Guided unlock wizard for Anbernic RG556. Reuses scripts 1, 2, and 4.
# Does NOT write pgpt.bin. Does NOT flash custom partitions.
#
#   powershell -NoProfile -ExecutionPolicy Bypass -File .\easy-mode.ps1
#   powershell -NoProfile -ExecutionPolicy Bypass -File .\easy-mode.ps1 -DryRun -SkipPrompts
#   powershell -NoProfile -ExecutionPolicy Bypass -File .\easy-mode.ps1 -ResetState
param(
  [switch]$DryRun,
  [switch]$SkipPrompts,
  [switch]$ResetState
)

$ErrorActionPreference = 'Stop'
$ScriptDir = $PSScriptRoot

function Write-Easy([string]$Message, [string]$Level = 'INFO') {
  $line = '{0} [{1}] {2}' -f (Get-Date -Format 'HH:mm:ss'), $Level, $Message
  switch ($Level) {
    'FAIL' { Write-Host $line -ForegroundColor Red }
    'WARN' { Write-Host $line -ForegroundColor Yellow }
    'OK'   { Write-Host $line -ForegroundColor Green }
    'STEP' { Write-Host $line -ForegroundColor Cyan }
    'ASK'  { Write-Host $line -ForegroundColor Magenta }
    default { Write-Host $line }
  }
  if ($script:EasyLog) { Add-Content -LiteralPath $script:EasyLog -Value $line -Encoding UTF8 }
}

function Wait-Enter([string]$Prompt = 'Press Enter to continue...') {
  Write-Easy $Prompt 'ASK'
  if ($SkipPrompts) { Write-Easy '(SkipPrompts: continuing)' 'INFO'; return }
  [void](Read-Host)
}

function Show-Banner {
  Write-Host ''
  Write-Host '============================================================' -ForegroundColor Cyan
  Write-Host ' RG556 unlock - EASY MODE' -ForegroundColor Cyan
  if ($DryRun) { Write-Host ' DRY RUN - no device writes, spd_dump will not start' -ForegroundColor Yellow }
  Write-Host '============================================================' -ForegroundColor Cyan
  Write-Host ''
}

function Get-StateObject {
  if (-not (Test-Path -LiteralPath $script:StatePath)) {
    return [ordered]@{ version = 1; completed = @(); updated = (Get-Date -Format 'o') }
  }
  $raw = Get-Content -LiteralPath $script:StatePath -Raw -ErrorAction Stop
  $obj = $raw | ConvertFrom-Json
  $completed = @()
  if ($obj.completed) { $completed = @($obj.completed) }
  return [ordered]@{ version = 1; completed = $completed; updated = $obj.updated }
}

function Save-StateObject($State) {
  $State.updated = (Get-Date -Format 'o')
  ($State | ConvertTo-Json -Depth 5) | Set-Content -LiteralPath $script:StatePath -Encoding UTF8
}

function Test-StageDone([string]$Name) {
  return ($script:State.completed -contains $Name)
}

function Complete-Stage([string]$Name) {
  if (-not (Test-StageDone $Name)) {
    $script:State.completed = @($script:State.completed + $Name)
  }
  if (-not $DryRun) { Save-StateObject $script:State }
  Write-Easy ("STAGE PASS: {0}" -f $Name) 'OK'
}

function Fail-Stage([string]$Name, [string]$Message, [string]$DocHint) {
  Write-Easy ("STAGE FAIL: {0} - {1}" -f $Name, $Message) 'FAIL'
  if ($DocHint) { Write-Easy ("See: {0}" -f $DocHint) 'FAIL' }
  Write-Easy 'Stopped safely. Fix the issue, then re-run easy-mode (it resumes completed stages).' 'WARN'
  exit 2
}

function Invoke-Helper([string]$FileName, [string[]]$HelperArgs) {
  $path = Join-Path $ScriptDir $FileName
  if (-not (Test-Path -LiteralPath $path)) { Fail-Stage 'helper' "Missing $FileName" 'scripts/README.md' }
  Write-Easy ("Running helper: {0} {1}" -f $FileName, ($HelperArgs -join ' ')) 'STEP'
  if ($DryRun) {
    Write-Easy ('DRY RUN: would execute: powershell -NoProfile -ExecutionPolicy Bypass -File "{0}" {1}' -f $path, ($HelperArgs -join ' ')) 'WARN'
    return @{ ExitCode = 0; Dry = $true }
  }
  $argLine = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', $path) + $HelperArgs
  $p = Start-Process -FilePath 'powershell.exe' -ArgumentList $argLine -NoNewWindow -Wait -PassThru
  return @{ ExitCode = $p.ExitCode; Dry = $false }
}

$script:BackupParts = @(
  @{ Name='miscdata'; Size='0x100000' },
  @{ Name='misc'; Size='0x100000' },
  @{ Name='prodnv'; Size='0x4000000' },
  @{ Name='persist'; Size='0x200000' },
  @{ Name='calinv'; Size='0xF00000' },
  @{ Name='isedata'; Size='0x2200000' },
  @{ Name='trustos_a'; Size='0x600000' },
  @{ Name='trustos_b'; Size='0x600000' },
  @{ Name='sml_a'; Size='0x100000' },
  @{ Name='sml_b'; Size='0x100000' },
  @{ Name='teecfg_a'; Size='0x100000' },
  @{ Name='teecfg_b'; Size='0x100000' },
  @{ Name='uboot_a'; Size='0x300000' },
  @{ Name='uboot_b'; Size='0x300000' },
  @{ Name='boot_a'; Size='0x4000000' },
  @{ Name='boot_b'; Size='0x4000000' },
  @{ Name='vendor_boot_a'; Size='0x6400000' },
  @{ Name='vendor_boot_b'; Size='0x6400000' },
  @{ Name='dtbo_a'; Size='0x800000' },
  @{ Name='dtbo_b'; Size='0x800000' },
  @{ Name='vbmeta_a'; Size='0x100000' },
  @{ Name='vbmeta_b'; Size='0x100000' },
  @{ Name='vbmeta_system_a'; Size='0x100000' },
  @{ Name='vbmeta_system_b'; Size='0x100000' },
  @{ Name='vbmeta_vendor_a'; Size='0x100000' },
  @{ Name='vbmeta_vendor_b'; Size='0x100000' },
  @{ Name='super'; Size='0x15E000000' }
)

$script:MustMatch = @(
  'trustos_a','trustos_b','sml_a','sml_b','teecfg_a','teecfg_b',
  'uboot_a','uboot_b','boot_a','boot_b','vendor_boot_a','vendor_boot_b',
  'dtbo_a','dtbo_b','vbmeta_a','vbmeta_b','vbmeta_system_a','vbmeta_system_b',
  'vbmeta_vendor_a','vbmeta_vendor_b','super'
)

function Get-StockLoaderArgs {
  return 'exec_addr 0x65012f48 fdl fdl1-dl.bin 0x65000800 fdl fdl2-dl.bin 0xb4fffe00 exec'
}

function Build-BackupCommand([string]$OutDir) {
  $parts = New-Object System.Text.StringBuilder
  [void]$parts.Append('partition_list partition_list.xml')
  foreach ($p in $script:BackupParts) {
    [void]$parts.Append((' read_part {0} 0 {1} {0}.bin' -f $p.Name, $p.Size))
  }
  $loader = Get-StockLoaderArgs
  return ('--wait 600 {0} path "{1}" {2} reset' -f $loader, $OutDir, $parts.ToString())
}

function Write-ShaSums([string]$Dir) {
  $out = Join-Path $Dir 'SHA256SUMS.txt'
  $lines = @()
  Get-ChildItem -LiteralPath $Dir -File | Where-Object { $_.Name -ne 'SHA256SUMS.txt' } | Sort-Object Name | ForEach-Object {
    $h = (Get-FileHash -LiteralPath $_.FullName -Algorithm SHA256).Hash.ToLower()
    $lines += ('{0}  {1}' -f $h, $_.Name)
  }
  Set-Content -LiteralPath $out -Value $lines -Encoding ASCII
  return $out
}

function Compare-BackupPasses([string]$Pass1, [string]$Pass2) {
  $s1 = Join-Path $Pass1 'SHA256SUMS.txt'
  $s2 = Join-Path $Pass2 'SHA256SUMS.txt'
  if (-not (Test-Path $s1) -or -not (Test-Path $s2)) {
    return @{ Ok = $false; Failures = @('SHA256SUMS.txt missing in pass1 or pass2'); Warnings = @() }
  }
  $map1 = @{}
  Get-Content $s1 | ForEach-Object {
    if ($_ -match '^([0-9a-f]{64})\s+(\S+)\s*$') { $map1[$Matches[2]] = $Matches[1] }
  }
  $map2 = @{}
  Get-Content $s2 | ForEach-Object {
    if ($_ -match '^([0-9a-f]{64})\s+(\S+)\s*$') { $map2[$Matches[2]] = $Matches[1] }
  }
  $failures = @()
  $warnings = @()
  foreach ($name in $script:MustMatch) {
    $f1 = '{0}.bin' -f $name
    if (-not $map1.ContainsKey($f1) -or -not $map2.ContainsKey($f1)) {
      $failures += "missing $f1 in one of the passes"
      continue
    }
    if ($map1[$f1] -ne $map2[$f1]) { $failures += "hash mismatch on required file $f1" }
  }
  foreach ($f in @('miscdata.bin')) {
    if (-not $map1.ContainsKey($f) -or -not $map2.ContainsKey($f)) { $failures += "missing $f" }
    else {
      $p1 = Join-Path $Pass1 $f
      $p2 = Join-Path $Pass2 $f
      if ((Get-Item $p1).Length -ne 1048576 -or (Get-Item $p2).Length -ne 1048576) {
        $failures += 'miscdata.bin is not 1 MiB in both passes'
      }
      if ($map1[$f] -ne $map2[$f]) {
        $warnings += 'miscdata.bin differs between passes (can be normal if Android ran between dumps). Prefer pass2 for Level-1 restore. Contents not printed.'
      }
    }
  }
  return @{ Ok = ($failures.Count -eq 0); Failures = $failures; Warnings = $warnings }
}

function Invoke-BackupPass([string]$Label, [string]$OutDir) {
  Write-Easy ("=== {0} ===" -f $Label) 'STEP'
  Write-Easy 'This pass is READ-ONLY. It uses stock download loaders (not the unlock loaders).' 'INFO'
  Write-Easy 'What you will do on the device:' 'INFO'
  Write-Easy '  1. Battery 50%+. Good cable. Prefer a rear USB port.' 'INFO'
  Write-Easy '  2. Unplug USB. Power the RG556 FULLY OFF (not sleep).' 'INFO'
  Write-Easy '  3. Wait at least 30 seconds (60 is safer).' 'INFO'
  Write-Easy '  4. When told, hold HOME + BACK, then plug USB in while holding.' 'INFO'
  Write-Easy '  5. Release when the PC detects the device. Keep the cable still.' 'INFO'
  Write-Easy ('Output folder: {0}' -f $OutDir) 'INFO'
  Write-Easy 'Docs: docs/03-back-up-every-partition.md and docs/04-enter-download-mode.md' 'INFO'
  Wait-Enter 'When the unit is OFF and unplugged, press Enter to start the backup wait...'

  if (-not (Test-Path -LiteralPath $OutDir)) {
    if ($DryRun) { Write-Easy ('DRY RUN: would create {0}' -f $OutDir) 'WARN' }
    else { New-Item -ItemType Directory -Path $OutDir -Force | Out-Null }
  }

  $cmd = Build-BackupCommand $OutDir
  Write-Easy ('spd_dump command (stock loaders, read-only): spd_dump {0}' -f $cmd) 'STEP'

  if ($DryRun) {
    Write-Easy 'DRY RUN: would cold-start, wait for HOME+BACK plug-in, run the command above, then hash files.' 'WARN'
    Write-Easy 'DRY RUN: pretending SHA256SUMS.txt was written for this pass.' 'WARN'
    return
  }

  . (Join-Path $ScriptDir 'shared-checks.ps1')
  $problems = @(Test-FolderAgainstSet $RelockDir $RelockSet)
  if ($problems.Count -gt 0) {
    $problems | ForEach-Object { Write-Easy $_ 'FAIL' }
    Fail-Stage $Label 'relock/ stock-loader folder is not ready. Run stage kit first.' 'docs/scripts/1-stage-and-check.md'
  }
  Assert-NoSpdDumpRunning
  Assert-NoVid1782 'before backup pass'
  Confirm-UnitOff $true
  Show-Countdown 60 'Cold-start wait'
  Assert-NoVid1782 'after cold-start wait'
  Write-Easy 'NOW HOLD HOME + BACK, then plug in the USB cable.' 'STEP'
  $r = Invoke-SpdDump $RelockDir $cmd $null 900
  if ($r.StillRunning) {
    Fail-Stage $Label 'spd_dump still running at soft cap (not killed). Read the log before retrying.' 'docs/09-troubleshooting.md'
  }
  if (-not $r.SawDevice) {
    Fail-Stage $Label 'No Unisoc device was seen. Check drivers, cable, rear port, button timing.' 'docs/04-enter-download-mode.md'
  }
  Write-ShaSums $OutDir | Out-Null
  Write-Easy ('Wrote hashes: {0}' -f (Join-Path $OutDir 'SHA256SUMS.txt')) 'OK'
}

Show-Banner

$configPath = Join-Path $ScriptDir 'config.ps1'
$examplePath = Join-Path $ScriptDir 'config.ps1.example'
if (-not (Test-Path -LiteralPath $configPath)) {
  if ($DryRun -and (Test-Path -LiteralPath $examplePath)) {
    Write-Easy 'config.ps1 missing - DryRun will load config.ps1.example placeholders only.' 'WARN'
    # .ps1.example is not a PowerShell script extension; load via scriptblock
    . ([scriptblock]::Create((Get-Content -Raw -LiteralPath $examplePath)))
  } else {
    Write-Host 'Missing config.ps1. Copy config.ps1.example to config.ps1 and edit the paths.' -ForegroundColor Red
    Write-Host 'See docs/scripts/easy-mode.md' -ForegroundColor Red
    exit 2
  }
} else {
  . $configPath
}

if (-not $WorkRoot) { Write-Host '$WorkRoot missing in config.ps1' -ForegroundColor Red; exit 2 }
if (-not $BackupRoot) {
  $BackupRoot = Join-Path $WorkRoot 'backup'
  Write-Easy ('$BackupRoot not set; defaulting to {0}' -f $BackupRoot) 'WARN'
}

if (-not (Test-Path -LiteralPath $WorkRoot)) {
  if ($DryRun) { Write-Easy ('DRY RUN: would create WorkRoot {0}' -f $WorkRoot) 'WARN' }
  else { New-Item -ItemType Directory -Path $WorkRoot -Force | Out-Null }
}

$script:StatePath = Join-Path $WorkRoot 'easy-mode-state.json'
if ($DryRun) {
  $script:EasyLog = $null
  Write-Easy 'DRY RUN: not writing easy-mode.log or state file' 'WARN'
} else {
  if (-not (Test-Path -LiteralPath $WorkRoot)) { New-Item -ItemType Directory -Path $WorkRoot -Force | Out-Null }
  $script:EasyLog = Join-Path $WorkRoot 'easy-mode.log'
  Add-Content -LiteralPath $script:EasyLog -Value ('---- easy-mode start {0} ----' -f (Get-Date -Format 'o')) -Encoding UTF8
}

if ($ResetState) {
  if ($DryRun) { Write-Easy 'DRY RUN: would clear easy-mode-state.json' 'WARN' }
  elseif (Test-Path -LiteralPath $script:StatePath) { Remove-Item -LiteralPath $script:StatePath -Force; Write-Easy 'State cleared.' 'OK' }
}

if ($DryRun) {
  $script:State = [ordered]@{ version = 1; completed = @(); updated = (Get-Date -Format 'o') }
} else {
  $script:State = Get-StateObject
}

Write-Easy ('WorkRoot={0}' -f $WorkRoot) 'INFO'
Write-Easy ('BackupRoot={0}' -f $BackupRoot) 'INFO'
Write-Easy ('Log={0}' -f $script:EasyLog) 'INFO'
Write-Easy ('Already completed: {0}' -f (($script:State.completed -join ', '))) 'INFO'

$stage = 'prepare'
if (-not (Test-StageDone $stage)) {
  Write-Easy 'STAGE A - Prepare the PC' 'STEP'
  Write-Easy 'Checks: config paths, kit folders, adb availability, no pgpt write path.' 'INFO'
  Write-Easy 'You should already have installed Unisoc drivers (docs/01) and extracted the kit (docs/02).' 'INFO'
  Wait-Enter

  if ($DryRun) {
    Write-Easy ('DRY RUN: would require UnlockSrc={0}' -f $UnlockSrc) 'WARN'
    Write-Easy ('DRY RUN: would require StockSrc={0}' -f $StockSrc) 'WARN'
  } else {
    if (-not (Test-Path -LiteralPath $UnlockSrc)) { Fail-Stage $stage "Unlock kit folder not found: $UnlockSrc" 'docs/02-download-and-verify-the-kit.md' }
    if (-not (Test-Path -LiteralPath $StockSrc)) { Fail-Stage $stage "Stock loader folder not found: $StockSrc" 'docs/02-download-and-verify-the-kit.md' }
  }
  $adb = Get-Command adb.exe -ErrorAction SilentlyContinue
  if (-not $adb) {
    $guess = Join-Path $env:LOCALAPPDATA 'Android\Sdk\platform-tools\adb.exe'
    if (Test-Path $guess) { Write-Easy ("adb found at $guess") 'OK' }
    else { Write-Easy 'adb not on PATH (needed later to confirm unlock). Install Platform Tools - docs/01.' 'WARN' }
  } else { Write-Easy 'adb on PATH' 'OK' }

  Write-Easy 'Safety: this wizard never writes pgpt.bin and never repartitions the disk.' 'OK'
  Complete-Stage $stage
} else { Write-Easy "Skipping $stage (already done)" 'INFO' }

$stage = 'stage-kit'
if (-not (Test-StageDone $stage)) {
  Write-Easy 'STAGE B - Stage and hash-check the unlock kit' 'STEP'
  Write-Easy 'Next: script 1 copies exactly nine unlock files and five stock-loader files, and verifies SHA-256.' 'INFO'
  Write-Easy 'Device is NOT touched in this stage.' 'INFO'
  Wait-Enter
  $r = Invoke-Helper '1-stage-and-check.ps1' @()
  if ($r.ExitCode -ne 0) { Fail-Stage $stage "1-stage-and-check.ps1 exited $($r.ExitCode)" 'docs/scripts/1-stage-and-check.md' }
  Complete-Stage $stage
} else { Write-Easy "Skipping $stage (already done)" 'INFO' }

$stage = 'backup-pass1'
$pass1 = Join-Path $BackupRoot 'pass1'
if (-not (Test-StageDone $stage)) {
  Invoke-BackupPass 'Backup pass 1' $pass1
  Complete-Stage $stage
} else { Write-Easy "Skipping $stage (already done)" 'INFO' }

$stage = 'backup-pass2'
$pass2 = Join-Path $BackupRoot 'pass2'
if (-not (Test-StageDone $stage)) {
  Write-Easy 'Leave the unit powered off between passes when possible so fewer NV areas change.' 'INFO'
  Invoke-BackupPass 'Backup pass 2' $pass2
  Complete-Stage $stage
} else { Write-Easy "Skipping $stage (already done)" 'INFO' }

$stage = 'backup-compare'
if (-not (Test-StageDone $stage)) {
  Write-Easy 'STAGE E - Compare backup passes (required before unlock)' 'STEP'
  Write-Easy 'Required boot-chain and super hashes must match. Unlock is refused if they do not.' 'INFO'
  Wait-Enter
  if ($DryRun) {
    Write-Easy 'DRY RUN: would compare SHA256SUMS between pass1 and pass2 for the must-match set.' 'WARN'
    Write-Easy 'DRY RUN: treating compare as PASS so later stages can be printed.' 'WARN'
    Complete-Stage $stage
  } else {
    $cmp = Compare-BackupPasses $pass1 $pass2
    foreach ($w in @($cmp.Warnings)) { Write-Easy $w 'WARN' }
    if (-not $cmp.Ok) {
      foreach ($f in @($cmp.Failures)) { Write-Easy $f 'FAIL' }
      Fail-Stage $stage 'Backup passes do not satisfy the unlock gate.' 'docs/03-back-up-every-partition.md'
    }
    $md = Join-Path $pass2 'miscdata.bin'
    Write-Easy ('For Level-1 re-lock later, set $MiscdataPath in config.ps1 to: {0}' -f $md) 'INFO'
    Complete-Stage $stage
  }
} else { Write-Easy "Skipping $stage (already done)" 'INFO' }

$stage = 'unlock'
if (-not (Test-StageDone $stage)) {
  if (-not (Test-StageDone 'backup-compare')) {
    Fail-Stage $stage 'Refusing unlock: backup-compare is not complete.' 'docs/scripts/easy-mode.md'
  }
  Write-Easy 'STAGE F - Unlock' 'STEP'
  Write-Easy 'This will change the lock flag in miscdata and lead to a full userdata wipe.' 'WARN'
  Write-Easy 'What you will do:' 'INFO'
  Write-Easy '  1. Unit fully OFF, USB unplugged, 30-60 second wait.' 'INFO'
  Write-Easy '  2. Type the confirmation word UNLOCK when asked.' 'INFO'
  Write-Easy '  3. When told, hold HOME + BACK and plug into a rear USB port.' 'INFO'
  Write-Easy '  4. If the log shows device removed or misses EXEC FDL2 after the file SEND lines,' 'INFO'
  Write-Easy '     do NOT panic-retry. Continue to wipe + adb confirmation (real proof).' 'INFO'
  Write-Easy 'Docs: docs/05-run-the-unlock.md' 'INFO'
  Wait-Enter

  if ($DryRun) {
    Write-Easy 'DRY RUN: would require you to type UNLOCK, then call 2-run-unlock.ps1 -Confirmed -UnitIsOff' 'WARN'
    Complete-Stage $stage
  } else {
    $ans = Read-Host 'Type UNLOCK (all caps) to allow the unlock write path, or anything else to abort'
    if ($ans -cne 'UNLOCK') {
      Fail-Stage $stage 'Confirmation word not given. No unlock was started.' 'docs/scripts/easy-mode.md'
    }
    Write-Easy 'Confirmation accepted.' 'OK'
    $r = Invoke-Helper '2-run-unlock.ps1' @('-Confirmed', '-UnitIsOff')
    if ($r.ExitCode -ne 0 -and $r.ExitCode -ne 10) {
      Fail-Stage $stage "2-run-unlock.ps1 exited $($r.ExitCode). Read logs under WorkRoot\logs. Cold-start before any retry." 'docs/05-run-the-unlock.md'
    }
    if ($r.ExitCode -eq 10) {
      Write-Easy 'Helper reported files sent / outcome unknown until adb. That can be normal after a USB drop.' 'WARN'
    }
    Complete-Stage $stage
  }
} else { Write-Easy "Skipping $stage (already done)" 'INFO' }

$stage = 'wipe-guide'
if (-not (Test-StageDone $stage)) {
  Write-Easy 'STAGE G - First boot and factory wipe' 'STEP'
  Write-Easy '1. Turn the unit on (it may show a charging screen first - that is normal).' 'INFO'
  Write-Easy '2. On a later reboot, recovery asks to wipe (init_user0_failed style prompt is expected).' 'INFO'
  Write-Easy '3. Volume buttons highlight wipe / factory reset; Power confirms.' 'INFO'
  Write-Easy '4. Wait for Android setup. Enable Developer options + USB debugging.' 'INFO'
  Write-Easy 'Docs: docs/06-first-boot-and-wipe.md' 'INFO'
  Wait-Enter 'Press Enter when Android is up and USB debugging is authorized...'
  Complete-Stage $stage
} else { Write-Easy "Skipping $stage (already done)" 'INFO' }

$stage = 'confirm-unlocked'
if (-not (Test-StageDone $stage)) {
  Write-Easy 'STAGE H - Confirm unlocked with adb (authoritative)' 'STEP'
  Write-Easy 'Expect ro.boot.flash.locked=0 and usually orange verified boot.' 'INFO'
  Write-Easy 'This is the real proof - not the EXEC FDL2 log marker.' 'INFO'
  Wait-Enter
  $r = Invoke-Helper '4-check-lock-state.ps1' @('-Method', 'adb', '-Expect', 'unlocked')
  if ($r.ExitCode -ne 0) {
    Fail-Stage $stage "Lock state check failed (exit $($r.ExitCode))." 'docs/07-confirm-unlocked.md'
  }
  Complete-Stage $stage
} else { Write-Easy "Skipping $stage (already done)" 'INFO' }

Write-Host ''
Write-Easy 'Easy mode finished. All required stages passed (or were simulated in DryRun).' 'OK'
Write-Easy 'Keep BackupRoot private. Do not publish dumps or device hashes.' 'WARN'
Write-Easy 'Manual path and recovery notes: README.md and docs/08-restore-relock-recovery.md' 'INFO'
if ($DryRun) { Write-Easy 'DRY RUN complete - device was not touched.' 'OK' }
exit 0

