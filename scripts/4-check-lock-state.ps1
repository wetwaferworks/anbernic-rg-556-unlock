# 4-check-lock-state.ps1
# READ-ONLY lock-state check. Never writes, erases, or flashes.
# Methods:
#   adb      : getprop ro.boot.flash.locked (1=locked, 0=unlocked)
#   fastboot : getvar unlocked / is-unlocked
#   download : read 64 bytes of miscdata at offset 8192 with stock loaders
#   auto     : try adb then fastboot
param(
  [ValidateSet('locked','unlocked','any')][string]$Expect = 'any',
  [ValidateSet('auto','adb','fastboot','download')][string]$Method = 'auto',
  [int]$ToolTimeoutSeconds = 30
)

. (Join-Path $PSScriptRoot 'shared-checks.ps1')
Start-RunLog '4-lockstate'
Write-Log ("STEP 4: read-only lock-state check. Expecting: {0}. Method: {1}." -f $Expect, $Method) 'STEP'

function Find-Tool([string]$Name) {
  $c = Get-Command $Name -ErrorAction SilentlyContinue
  if ($c) { return $c.Source }
  $candidates = @(
    (Join-Path (Join-Path $env:LOCALAPPDATA 'Android\Sdk\platform-tools') $Name),
    (Join-Path 'C:\platform-tools' $Name)
  )
  foreach ($p in $candidates) {
    if ($p -and (Test-Path -LiteralPath $p)) { return $p }
  }
  return $null
}

$state = 'unknown'; $how = 'none'
$vid = @(Get-Vid1782Devices)

if ($Method -eq 'download') {
  if ($vid.Count -eq 0) { Write-Log 'No VID_1782 device present. Put the unit in download mode first.' 'FAIL'; exit 4 }
  $problems = @(Test-FolderAgainstSet $RelockDir $RelockSet)
  if ($problems.Count -gt 0) { $problems | ForEach-Object { Write-Log $_ 'FAIL' }; Stop-Refuse 'Re-lock folder does not match the table.' }
  Assert-NoSpdDumpRunning
  $tmp = Join-Path $LogDir 'lockrecord-64.tmp'
  Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue
  $a = "--wait 120 exec_addr 0x65012f48 fdl fdl1-dl.bin 0x65000800 fdl fdl2-dl.bin 0xb4fffe00 exec read_part miscdata 8192 64 `"$tmp`" reset"
  $r = Invoke-SpdDump $RelockDir $a $null 300
  if ($r.StillRunning) { Write-Log 'spd_dump is still running and was not killed. State unknown.' 'WARN'; exit 5 }
  if (Test-Path -LiteralPath $tmp) {
    $bytes = [IO.File]::ReadAllBytes($tmp)
    Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue
    $how = 'download-mode read of miscdata lock record'
    if ($bytes.Length -eq 64) {
      $text = [Text.Encoding]::ASCII.GetString($bytes)
      if (-not ($bytes | Where-Object { $_ -ne 0 })) { $state = 'locked' }
      elseif ($text.StartsWith('VerifiedBoot-UNLOCK', [StringComparison]::Ordinal)) { $state = 'unlocked' }
      elseif ($text.StartsWith('VerifiedBoot-LOCK', [StringComparison]::Ordinal)) { $state = 'locked' }
      else { Write-Log 'Lock record is neither all zeros nor a known string. Treating as unknown.' 'WARN' }
    } else { Write-Log ("Lock record file has {0} bytes, expected 64." -f $bytes.Length) 'WARN' }
  } else { Write-Log 'spd_dump did not produce the 64-byte read. State unknown.' 'WARN' }
}
else {
  if ($vid.Count -gt 0) {
    Write-Log 'A Unisoc (VID_1782) device is connected (download mode). Re-run with -Method download, or boot Android.' 'WARN'
    exit 4
  }
  $adb = Find-Tool 'adb.exe'; $fb = Find-Tool 'fastboot.exe'
  Write-Log ("Tools found: adb={0}  fastboot={1}" -f $adb, $fb)

  if (($Method -eq 'auto' -or $Method -eq 'adb') -and $adb) {
    $gs = Invoke-ToolWithTimeout $adb 'get-state' $ToolTimeoutSeconds
    Write-Log ("adb get-state -> {0}" -f $gs.Output)
    if ($gs.Output -match '(?m)^device\r?$') {
      $lk = Invoke-ToolWithTimeout $adb 'shell getprop ro.boot.flash.locked' $ToolTimeoutSeconds
      $vb = Invoke-ToolWithTimeout $adb 'shell getprop ro.boot.verifiedbootstate' $ToolTimeoutSeconds
      Write-Log ("ro.boot.flash.locked = {0} ; ro.boot.verifiedbootstate = {1}" -f $lk.Output.Trim(), $vb.Output.Trim())
      $how = 'adb getprop ro.boot.flash.locked'
      if ($lk.Output.Trim() -eq '1') { $state = 'locked' } elseif ($lk.Output.Trim() -eq '0') { $state = 'unlocked' }
    } else { Write-Log 'No authorised adb device (Android not booted, or USB debugging is off).' 'WARN' }
  }
  if ($state -eq 'unknown' -and ($Method -eq 'auto' -or $Method -eq 'fastboot') -and $fb) {
    $dv = Invoke-ToolWithTimeout $fb 'devices' $ToolTimeoutSeconds
    Write-Log ("fastboot devices -> {0}" -f $dv.Output)
    if ($dv.Output -match 'fastboot') {
      foreach ($v in @('unlocked','is-unlocked')) {
        $g = Invoke-ToolWithTimeout $fb ("getvar $v") $ToolTimeoutSeconds
        Write-Log ("fastboot getvar {0} -> {1}" -f $v, ($g.Output -replace "`n",' | '))
        if ($g.Output -match "(?i)$v\s*:\s*(yes|true|1)") { $state = 'unlocked'; $how = "fastboot getvar $v"; break }
        if ($g.Output -match "(?i)$v\s*:\s*(no|false|0)") { $state = 'locked'; $how = "fastboot getvar $v"; break }
      }
    } else { Write-Log 'No fastboot device seen.' 'WARN' }
  }
}

Write-Log ("LOCK STATE: {0}   (method: {1})" -f $state.ToUpper(), $how) 'STEP'
if ($state -eq 'unknown') { Write-Log 'Could not read the lock state. This is NOT a pass.' 'WARN'; exit 4 }
if ($Expect -eq 'any' -or $Expect -eq $state) { Write-Log ("State matches expectation ({0})." -f $Expect) 'OK'; exit 0 }
Write-Log ("State is {0} but {1} was expected. STOP and read the log." -f $state, $Expect) 'FAIL'
exit 1
