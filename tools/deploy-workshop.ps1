param(
  [string]$Name = 'mybar',
  [string]$Workshop = 'C:\workshop',
  [switch]$NoBump,
  [switch]$BumpOnly
)
$ErrorActionPreference = 'Stop'
$root = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
$upstream = Join-Path $root 'upstream'
$cargo = Join-Path $upstream 'plugins\topbar\Cargo.toml'
$built = Join-Path $upstream 'target\release\topbar.exe'
$binDir = Join-Path $root 'bin'
$licenseFiles = @((Join-Path $upstream 'LICENSE-MIT'), (Join-Path $upstream 'LICENSE-APACHE'))
if (-not (Test-Path $cargo)) { throw "missing $cargo" }

function Get-PackageVersion {
  $text = [IO.File]::ReadAllText($cargo)
  $section = [regex]::Match($text, '(?ms)^\[package\][ \t]*\r?\n(.*?)(?=^\[|\Z)')
  if (-not $section.Success) { throw "no [package] section in $cargo" }
  $m = [regex]::Match($section.Groups[1].Value, '(?m)^[ \t]*version[ \t]*=[ \t]*"([^"]+)"')
  if (-not $m.Success) { throw "no version in [package] of $cargo" }
  return [pscustomobject]@{
    Version = $m.Groups[1].Value
    Start   = $section.Groups[1].Index + $m.Groups[1].Index
    Text    = $text
  }
}

function Step-PatchVersion {
  $v = Get-PackageVersion
  $parts = $v.Version.Split('.')
  if ($parts.Count -ne 3 -or ($parts | Where-Object { $_ -notmatch '^\d+$' })) {
    throw "version is not x.y.z, cannot bump patch: $($v.Version)"
  }
  $next = '{0}.{1}.{2}' -f $parts[0], $parts[1], ([int]$parts[2] + 1)
  $text = $v.Text.Substring(0, $v.Start) + $next + $v.Text.Substring($v.Start + $v.Version.Length)
  [IO.File]::WriteAllText($cargo, $text, (New-Object System.Text.UTF8Encoding($false)))
  return [pscustomobject]@{ Old = $v.Version; New = $next }
}

$bumped = $null
if (-not $NoBump) {
  $bumped = Step-PatchVersion
  'version {0} -> {1} ({2})' -f $bumped.Old, $bumped.New, $cargo
}
$version = (Get-PackageVersion).Version
if ($BumpOnly) { 'bumped to ' + $version; exit 0 }

Push-Location $upstream
try {
  & cargo build --release -p topbar
  if ($LASTEXITCODE -ne 0) { throw "cargo build failed (exit $LASTEXITCODE)" }
} finally {
  Pop-Location
}
if (-not (Test-Path $built)) { throw "missing build output: $built" }

New-Item -ItemType Directory -Force -Path $binDir | Out-Null
Copy-Item -Path $built -Destination (Join-Path $binDir 'topbar.exe') -Force

$dest = Join-Path $Workshop ("{0}-{1}" -f $Name, $version)
New-Item -ItemType Directory -Force -Path $dest | Out-Null
try {
  Copy-Item -Path $built -Destination (Join-Path $dest 'topbar.exe') -Force
} catch {
  throw "cannot write $dest\topbar.exe - is the bar running from this folder? Run 'just stop' first. ($($_.Exception.Message))"
}
foreach ($f in $licenseFiles) {
  if (Test-Path $f) { Copy-Item -Path $f -Destination (Join-Path $dest (Split-Path -Leaf $f)) -Force }
}
if (-not (Test-Path (Join-Path $dest 'topbar.exe'))) { throw "deployment check failed: $dest" }
'deployed {0} {1} -> {2}' -f $Name, $version, $dest
