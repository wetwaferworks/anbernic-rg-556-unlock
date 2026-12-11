# 1-stage-and-check.ps1
# Builds the clean unlock folder (exactly nine files) and a re-lock folder (five files),
# then checks every file against the public kit SHA-256 table.
# It only COPIES and HASHES files. It never starts spd_dump and never touches the device.
#
# Setup: copy config.ps1.example to config.ps1 and edit paths.
# Run:  powershell -NoProfile -ExecutionPolicy Bypass -File .\1-stage-and-check.ps1

. (Join-Path $PSScriptRoot 'shared-checks.ps1')
Start-RunLog '1-stage'
Write-Log 'STEP 1: stage the clean folders and check every hash. Device is NOT touched.' 'STEP'

foreach ($d in @($UnlockSrc, $StockSrc)) {
  if (-not (Test-Path -LiteralPath $d -PathType Container)) { Stop-Refuse "Kit folder not found: $d" }
}

$cands = @(Get-ChildItem -LiteralPath $UnlockSrc -Recurse -File -ErrorAction Stop |
           Where-Object { $_.Extension -in '.bat','.cmd' -and $_.FullName -notmatch '[\\/]UnisocDrivers[\\/]' })
Write-Log ("Script candidates under the unlock package: {0}" -f $cands.Count)
$hit = @()
foreach ($c in $cands) {
  $h = Get-Sha256Lower $c.FullName
  $match = ($c.Length -eq $UnlockScriptSize -and $h -eq $UnlockScriptSha)
  Write-Log ("  candidate {0}  {1} bytes  {2}...  match={3}" -f $c.Name, $c.Length, $h.Substring(0,8), $match)
  if ($match) { $hit += $c }
}
if ($hit.Count -lt 1) { Stop-Refuse 'No script with size 182 and the reviewed SHA-256 was found. Not continuing.' }
$scriptSource = $hit[0].FullName
$lines = @(Get-Content -LiteralPath $scriptSource)
if ($lines.Count -lt 1 -or $lines[0].Trim() -cne $UnlockScriptLine) { Stop-Refuse 'Unlock script line 1 is not the reviewed command.' }
Write-Log ("Unlock script chosen by hash: {0}" -f $scriptSource) 'OK'

function Assert-Source($Entry) {
  if ($Entry.Src -eq 'BYHASH') { return $scriptSource }
  $src = Join-Path $Entry.Src $Entry.Name
  if (-not (Test-Path -LiteralPath $src -PathType Leaf) -and $Entry.AltSrc) {
    $alt = Join-Path $Entry.AltSrc $Entry.Name
    Write-Log ("{0} not in the stock folder; using the unlock-package copy (hash checked the same way)." -f $Entry.Name) 'WARN'
    $src = $alt
  }
  if (-not (Test-Path -LiteralPath $src -PathType Leaf)) { Stop-Refuse "Source file missing: $src" }
  $f = Get-Item -LiteralPath $src
  if ($f.Length -ne $Entry.Size) { Stop-Refuse "Source size mismatch: $src is $($f.Length), expected $($Entry.Size)" }
  $h = Get-Sha256Lower $src
  if ($h -ne $Entry.Sha) { Stop-Refuse "Source hash mismatch: $src is $h, expected $($Entry.Sha)" }
  return $src
}

function Build-Folder([string]$Dir, $Set, [string]$Label) {
  Write-Log ("Building {0}: {1}" -f $Label, $Dir) 'STEP'
  $full = [IO.Path]::GetFullPath($Dir)
  $root = [IO.Path]::GetFullPath($WorkRoot)
  if (-not $full.StartsWith($root + [IO.Path]::DirectorySeparatorChar, [StringComparison]::OrdinalIgnoreCase) -and
      -not $full.StartsWith($root + '\', [StringComparison]::OrdinalIgnoreCase)) {
    Stop-Refuse "Refusing to touch a folder outside $WorkRoot : $full"
  }
  $sources = @{}
  foreach ($e in $Set) { $sources[$e.Name] = Assert-Source $e }
  if (Test-Path -LiteralPath $full) { Remove-Item -LiteralPath $full -Recurse -Force }
  New-Item -ItemType Directory -Path $full -Force | Out-Null
  foreach ($e in $Set) { Copy-Item -LiteralPath $sources[$e.Name] -Destination (Join-Path $full $e.Name) }
  $problems = @(Test-FolderAgainstSet $full $Set)
  if ($problems.Count -gt 0) {
    $problems | ForEach-Object { Write-Log $_ 'FAIL' }
    Stop-Refuse "$Label failed its check. Do not use it."
  }
  foreach ($e in $Set) { (Get-Item -LiteralPath (Join-Path $full $e.Name)).IsReadOnly = $true }
  Write-Log ("{0}: all {1} files match the table, no extra files. Files set read-only." -f $Label, $Set.Count) 'OK'
}

Build-Folder $CleanDir  $UnlockSet 'CLEAN UNLOCK FOLDER (9 files)'
Build-Folder $RelockDir $RelockSet 'RE-LOCK FOLDER (5 files, stock loaders)'

if ($MiscdataPath) {
  try { Assert-MiscdataInput } catch { Write-Log ("miscdata check skipped or failed (ok for unlock staging): {0}" -f $_) 'WARN' }
}

$res = Join-Path $LogDir 'stage-result-latest.txt'
$out = @("STAGE RESULT: ALL HASHES OK  ($(Get-Date -Format 'yyyy-MM-dd HH:mm:ss') local)", "Clean folder: $CleanDir")
foreach ($e in $UnlockSet) { $out += ("  {0}  {1}  {2}" -f $e.Sha, $e.Size, $e.Name) }
$out += "Re-lock folder: $RelockDir"
foreach ($e in $RelockSet) { $out += ("  {0}  {1}  {2}" -f $e.Sha, $e.Size, $e.Name) }
Set-Content -LiteralPath $res -Value $out -Encoding UTF8

Write-Log 'RESULT: ALL HASHES OK. Staging done. Nothing was run on the device.' 'OK'
exit 0
