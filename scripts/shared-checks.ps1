# shared-checks.ps1
# Shared helpers for scripts 1-4. Do not run this file on its own.
# Public scrubbed edition for wetwaferworks/anbernic-rg-556-unlock.
# Writes only under $WorkRoot. Never prints miscdata contents.

$ErrorActionPreference = 'Stop'

$configPath = Join-Path $PSScriptRoot 'config.ps1'
if (-not (Test-Path -LiteralPath $configPath -PathType Leaf)) {
  Write-Host "Missing config.ps1 next to the scripts. Copy config.ps1.example to config.ps1 and edit the paths." -ForegroundColor Red
  exit 2
}
. $configPath

if (-not $WorkRoot) { Write-Host 'config.ps1: $WorkRoot is required' -ForegroundColor Red; exit 2 }
if (-not $UnlockSrc) { Write-Host 'config.ps1: $UnlockSrc is required' -ForegroundColor Red; exit 2 }
if (-not $StockSrc) { Write-Host 'config.ps1: $StockSrc is required' -ForegroundColor Red; exit 2 }

$CleanDir  = Join-Path $WorkRoot 'clean'
$RelockDir = Join-Path $WorkRoot 'relock'
$LogDir    = Join-Path $WorkRoot 'logs'

$MiscdataExpectedSize = 1048576

# Public kit hashes (TheGammaSqueeze release). See hashes/kit-files.sha256 in the repo.
$UnlockScriptSha  = 'd7197676a53d33a2875db68d1efcb10bba112acc26283c044f9acddbfb4b8704'
$UnlockScriptSize = 182
$UnlockScriptLine = 'spd_dump exec_addr 0x65012f48 fdl fdl1-boot.bin 0x65000800 fdl fdl2-cboot.bin 0xb4fffe00 fdl trustos_a.bin 0xbd05fe00 fdl teecfg_a.bin 0xbd03fe00 fdl sml_a.bin 0xbcfffe00 exec'
$UnlockScriptStagedName = 'UnlockBootloader.bat'

$UnlockSet = @(
  @{ Name='spd_dump.exe';                       Size=44544;   Sha='0124a60d2a9590cf82d9cd320cb891a3a51c48209581a3c09076bdeadb08700d'; Src=$UnlockSrc },
  @{ Name='Channel9.dll';                       Size=252928;  Sha='2ea32417ee9d81751d936d318b1147c1ba5066bfdba84bfad1136254a4f33c20'; Src=$UnlockSrc },
  @{ Name='custom_exec_no_verify_65012f48.bin'; Size=96;      Sha='a22242fd44ee4c9139168b92e3d3cb963a1ab21730ae599b5468c29d40b5228e'; Src=$UnlockSrc },
  @{ Name='fdl1-boot.bin';                      Size=55816;   Sha='e756cd06a373a029f45862c4f0f9a3b9d5bdfedfa0958e3f0aa131aeac8fdae8'; Src=$UnlockSrc },
  @{ Name='fdl2-cboot.bin';                     Size=1078984; Sha='eee2924d01d9e20256b4482958355c645079c6725095033d536772bdb3c12c0e'; Src=$UnlockSrc },
  @{ Name='sml_a.bin';                          Size=142216;  Sha='f3f2fcfa3a18905f61a77436023d977a3ed0391c4c68fb8e4ca29c20a498e14e'; Src=$UnlockSrc },
  @{ Name='teecfg_a.bin';                       Size=124568;  Sha='a465bfb2785dadf652504cd04f193e1f955bdca1d0335282048ee4e0f8d3fadc'; Src=$UnlockSrc },
  @{ Name='trustos_a.bin';                      Size=5035672; Sha='b74f31ddd275ef2fadf9d918d5348c23d99591aa133673c1018b6c64f25f0807'; Src=$UnlockSrc },
  @{ Name=$UnlockScriptStagedName;              Size=$UnlockScriptSize; Sha=$UnlockScriptSha; Src='BYHASH' }
)

$RelockSet = @(
  @{ Name='spd_dump.exe';                       Size=44544;   Sha='0124a60d2a9590cf82d9cd320cb891a3a51c48209581a3c09076bdeadb08700d'; Src=$StockSrc },
  @{ Name='Channel9.dll';                       Size=252928;  Sha='2ea32417ee9d81751d936d318b1147c1ba5066bfdba84bfad1136254a4f33c20'; Src=$StockSrc },
  @{ Name='custom_exec_no_verify_65012f48.bin'; Size=96;      Sha='a22242fd44ee4c9139168b92e3d3cb963a1ab21730ae599b5468c29d40b5228e'; Src=$StockSrc; AltSrc=$UnlockSrc },
  @{ Name='fdl1-dl.bin';                        Size=54168;   Sha='ff085040355358e91b654a6f06d65090a34cd6c062fe7a5d568e5b3a521413dd'; Src=$StockSrc },
  @{ Name='fdl2-dl.bin';                        Size=1091576; Sha='f028e89de3c0045dbd737667b71616e60c935858ae2dca17091c5b473f79a1d5'; Src=$StockSrc }
)

$ForbiddenInUnlock = @('write_part','write_parts','erase_part','repartition','pgpt','read_part','read_parts','poweroff','reset','skip_confirm')

$script:LogFile = $null
function Start-RunLog([string]$Step) {
  if (-not (Test-Path -LiteralPath $LogDir)) { New-Item -ItemType Directory -Path $LogDir -Force | Out-Null }
  $stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
  $script:LogFile = Join-Path $LogDir ("{0}-{1}.log" -f $Step, $stamp)
  Write-Log ("Log file: {0}" -f $script:LogFile)
  Write-Log ("Local time {0}" -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'))
}
function Write-Log([string]$Message, [string]$Level = 'INFO') {
  $line = "{0} [{1}] {2}" -f (Get-Date -Format 'HH:mm:ss'), $Level, $Message
  switch ($Level) {
    'FAIL' { Write-Host $line -ForegroundColor Red }
    'WARN' { Write-Host $line -ForegroundColor Yellow }
    'OK'   { Write-Host $line -ForegroundColor Green }
    'STEP' { Write-Host $line -ForegroundColor Cyan }
    default { Write-Host $line }
  }
  if ($script:LogFile) { Add-Content -LiteralPath $script:LogFile -Value $line -Encoding UTF8 }
}
function Stop-Refuse([string]$Message) {
  Write-Log $Message 'FAIL'
  Write-Log 'REFUSED: nothing was started and the device was not touched.' 'FAIL'
  exit 2
}

function Get-Sha256Lower([string]$Path) {
  return (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLower()
}

function Test-FolderAgainstSet([string]$Dir, $Set) {
  $problems = @()
  if (-not (Test-Path -LiteralPath $Dir -PathType Container)) { return @("folder missing: $Dir") }
  $items = @(Get-ChildItem -LiteralPath $Dir -Force -Recurse)
  $expectedNames = @($Set | ForEach-Object { $_.Name })
  foreach ($it in $items) {
    if ($it.PSIsContainer) { $problems += "unexpected sub-folder: $($it.FullName)"; continue }
    if ($expectedNames -cnotcontains $it.Name) { $problems += "EXTRA file not in the list: $($it.Name) ($($it.Length) bytes)" }
  }
  foreach ($e in $Set) {
    $p = Join-Path $Dir $e.Name
    if (-not (Test-Path -LiteralPath $p -PathType Leaf)) { $problems += "MISSING: $($e.Name)"; continue }
    $f = Get-Item -LiteralPath $p
    if ($f.Length -ne $e.Size) { $problems += "SIZE MISMATCH: $($e.Name) is $($f.Length), expected $($e.Size)"; continue }
    $h = Get-Sha256Lower $p
    if ($h -ne $e.Sha) { $problems += "HASH MISMATCH: $($e.Name) is $h, expected $($e.Sha)" }
    else { Write-Log ("hash OK  {0,-38} {1,9} bytes  {2}" -f $e.Name, $f.Length, $h) 'OK' }
  }
  $count = @($items | Where-Object { -not $_.PSIsContainer }).Count
  if ($count -ne $Set.Count) { $problems += "file count is $count, expected exactly $($Set.Count)" }
  return $problems
}

function Get-Vid1782Devices {
  $found = @()
  try { $found = @(Get-PnpDevice -PresentOnly -ErrorAction Stop | Where-Object { $_.InstanceId -match 'VID_1782' }) }
  catch { $found = @(Get-CimInstance Win32_PnPEntity | Where-Object { $_.PNPDeviceID -match 'VID_1782' }) }
  return $found
}
function Assert-NoVid1782([string]$When) {
  $d = @(Get-Vid1782Devices)
  if ($d.Count -gt 0) {
    foreach ($x in $d) {
      $id = if ($x.InstanceId) { $x.InstanceId } else { $x.PNPDeviceID }
      Write-Log ("VID_1782 device present: {0}" -f $id) 'FAIL'
    }
    Stop-Refuse ("A Unisoc (VID_1782) device is already connected ({0}). Unplug, power fully off, wait 30+ seconds, start again." -f $When)
  }
  Write-Log ("No VID_1782 device present ({0})." -f $When) 'OK'
}
function Assert-NoSpdDumpRunning {
  $p = @(Get-Process -Name 'spd_dump' -ErrorAction SilentlyContinue)
  if ($p.Count -gt 0) { Stop-Refuse 'spd_dump.exe is already running. Not starting a second one.' }
  Write-Log 'No spd_dump process is running.' 'OK'
}

function Invoke-ToolWithTimeout([string]$Exe, [string]$ToolArgs, [int]$TimeoutSec) {
  if (-not (Test-Path -LiteralPath $LogDir)) { New-Item -ItemType Directory -Path $LogDir -Force | Out-Null }
  $o = Join-Path $LogDir ("tool-out-{0}.tmp" -f [Guid]::NewGuid().ToString('N'))
  $e = Join-Path $LogDir ("tool-err-{0}.tmp" -f [Guid]::NewGuid().ToString('N'))
  try {
    $p = Start-Process -FilePath $Exe -ArgumentList $ToolArgs -NoNewWindow -PassThru -RedirectStandardOutput $o -RedirectStandardError $e
    $null = $p.Handle
    $done = $p.WaitForExit($TimeoutSec * 1000)
    if (-not $done) { try { $p.Kill() } catch {} }
    $text = ((Get-Content -LiteralPath $o -Raw -ErrorAction SilentlyContinue) + "`n" + (Get-Content -LiteralPath $e -Raw -ErrorAction SilentlyContinue)).Trim()
    $code = if ($done) { $p.ExitCode } else { -1 }
    return @{ ExitCode = $code; Output = $text; TimedOut = (-not $done) }
  } finally { Remove-Item -LiteralPath $o,$e -Force -ErrorAction SilentlyContinue }
}

function Invoke-SpdDump([string]$Dir, [string]$SpdArgs, [string]$StdinFile, [int]$SoftCapSec) {
  $exe = Join-Path $Dir 'spd_dump.exe'
  $o = Join-Path $LogDir ("spd_dump-stdout-{0}.tmp" -f (Get-Date -Format 'HHmmss'))
  $e = Join-Path $LogDir ("spd_dump-stderr-{0}.tmp" -f (Get-Date -Format 'HHmmss'))
  Write-Log ("COMMAND: spd_dump.exe {0}" -f $SpdArgs) 'STEP'
  $sp = @{ FilePath=$exe; ArgumentList=$SpdArgs; WorkingDirectory=$Dir; NoNewWindow=$true; PassThru=$true; RedirectStandardOutput=$o; RedirectStandardError=$e }
  if ($StdinFile) { $sp['RedirectStandardInput'] = $StdinFile }
  $p = Start-Process @sp
  $null = $p.Handle
  $el = 0; $start = Get-Date; $seenDevice = $false; $shown = @{ o=0; e=0 }; $lastTick = 0
  while (-not $p.HasExited) {
    Start-Sleep -Milliseconds 1000
    foreach ($pair in @(@('o',$o),@('e',$e))) {
      $lines = @(Get-Content -LiteralPath $pair[1] -ErrorAction SilentlyContinue)
      if ($lines.Count -gt $shown[$pair[0]]) {
        $lines[$shown[$pair[0]]..($lines.Count-1)] | ForEach-Object { Write-Log ("spd_dump: {0}" -f $_) }
        $shown[$pair[0]] = $lines.Count
      }
    }
    if (-not $seenDevice -and @(Get-Vid1782Devices).Count -gt 0) { $seenDevice = $true; Write-Log 'Device detected on USB (VID_1782). Keep the cable still.' 'OK' }
    $el = [int]((Get-Date) - $start).TotalSeconds
    if ($el -ge $lastTick + 15) { $lastTick = $el; if (-not $seenDevice) { Write-Log ("Still waiting for the device... {0}s" -f $el) } }
    if ($el -ge $SoftCapSec) {
      Write-Log ("Soft time cap of {0}s reached. spd_dump.exe (pid {1}) is STILL RUNNING and is NOT being killed." -f $SoftCapSec, $p.Id) 'WARN'
      break
    }
  }
  Start-Sleep -Milliseconds 500
  foreach ($pair in @(@('o',$o),@('e',$e))) {
    $lines = @(Get-Content -LiteralPath $pair[1] -ErrorAction SilentlyContinue)
    if ($lines.Count -gt $shown[$pair[0]]) { $lines[$shown[$pair[0]]..($lines.Count-1)] | ForEach-Object { Write-Log ("spd_dump: {0}" -f $_) } }
  }
  $all = @(Get-Content -LiteralPath $o -ErrorAction SilentlyContinue) + @(Get-Content -LiteralPath $e -ErrorAction SilentlyContinue)
  $code = $null; $known = $false
  if ($p.HasExited) { try { $code = $p.ExitCode; if ($code -ne $null) { $known = $true } } catch {} }
  if ($p.HasExited) { Remove-Item -LiteralPath $o,$e -Force -ErrorAction SilentlyContinue }
  return @{ ExitCode = $code; ExitKnown = $known; Output = ($all -join "`n"); StillRunning = (-not $p.HasExited); SawDevice = $seenDevice }
}

function Get-ErrorHints([string]$Text) {
  $t = $Text -replace 'Answer "yes" to confirm the "[a-z_ ]+" command: ', ''
  return @($t -split "`n" | Where-Object {
    $_ -match '(?i)(error|fail|timeout reached|not confirmed|cannot|unable|denied|invalid)' -and
    $_ -notmatch 'FDL2: incompatible partition'
  })
}

function Assert-MiscdataInput {
  if (-not $MiscdataPath) { Stop-Refuse 'config.ps1: $MiscdataPath is not set' }
  if (-not (Test-Path -LiteralPath $MiscdataPath -PathType Leaf)) { Stop-Refuse "Saved miscdata not found: $MiscdataPath" }
  $f = Get-Item -LiteralPath $MiscdataPath
  if ($f.Length -ne $MiscdataExpectedSize) { Stop-Refuse "Saved miscdata has the wrong size: $($f.Length)" }
  $bytes = [IO.File]::ReadAllBytes($MiscdataPath)
  if ($MiscdataSha -and $MiscdataSha.Trim().Length -eq 64) {
    $sha = [Security.Cryptography.SHA256]::Create()
    $hex = ([BitConverter]::ToString($sha.ComputeHash($bytes)) -replace '-','').ToLower()
    if ($hex -ne $MiscdataSha.Trim().ToLower()) { Stop-Refuse 'Saved miscdata does not match $MiscdataSha from config.ps1. Not continuing.' }
  }
  $rec = $bytes[8192..8255]
  $txt = [Text.Encoding]::ASCII.GetString($rec)
  $nonZero = @($rec | Where-Object { $_ -ne 0 }).Count
  if ($txt.StartsWith('VerifiedBoot-UNLOCK', [StringComparison]::Ordinal)) { Stop-Refuse 'Saved miscdata holds an UNLOCKED record. Restoring it would not re-lock. Refusing.' }
  elseif ($nonZero -eq 0) { $kind = 'all zeros = locked' }
  elseif ($txt.StartsWith('VerifiedBoot-LOCK', [StringComparison]::Ordinal)) { $kind = 'VerifiedBoot-LOCK record = locked' }
  else { Stop-Refuse 'Saved miscdata lock record (bytes 8192-8255) is neither all zeros nor a VerifiedBoot-LOCK record. Refusing.' }
  Write-Log ("miscdata input OK: path configured; {0} bytes; lock record looks locked ({1}). Contents and hash not printed." -f $f.Length, $kind) 'OK'
}

function Confirm-UnitOff([bool]$UnitIsOffSwitch) {
  if ($UnitIsOffSwitch) { Write-Log 'Confirmed on the command line (-UnitIsOff): unit is fully off and the USB cable is unplugged.' 'OK'; return }
  $interactive = [Environment]::UserInteractive -and -not [Console]::IsInputRedirected
  if (-not $interactive) { Stop-Refuse 'No typed confirmation. Confirm the unit is fully OFF and unplugged, then run again with -UnitIsOff.' }
  $ans = Read-Host 'Type OFF and press Enter once the RG556 is fully powered off and the USB cable is unplugged'
  if ($ans.Trim().ToUpper() -ne 'OFF') { Stop-Refuse 'Confirmation not given.' }
  Write-Log 'Typed confirmation received: unit is fully off and unplugged.' 'OK'
}

function Show-Countdown([int]$Seconds, [string]$Label) {
  for ($i = $Seconds; $i -gt 0; $i--) {
    if ($i % 5 -eq 0 -or $i -le 3) { Write-Log ("{0}: {1} s left" -f $Label, $i) }
    Start-Sleep -Seconds 1
  }
}
