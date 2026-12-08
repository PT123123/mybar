param([string]$Root)
$ErrorActionPreference = 'Stop'
if (-not $Root) { $Root = Join-Path $PSScriptRoot '..' }
$root = [IO.Path]::GetFullPath($Root)
$upstream = Join-Path $root 'upstream'
if (-not (Test-Path (Join-Path $upstream 'Cargo.toml'))) { throw "missing upstream workspace: $upstream" }
Push-Location $upstream
try {
  & cargo build --release -p topbar
  if ($LASTEXITCODE -ne 0) { throw "cargo build failed (exit $LASTEXITCODE)" }
} finally {
  Pop-Location
}
$built = Join-Path $upstream 'target\release\topbar.exe'
if (-not (Test-Path $built)) { throw "missing build output: $built" }
$binDir = Join-Path $root 'bin'
New-Item -ItemType Directory -Force -Path $binDir | Out-Null
Copy-Item -Path $built -Destination (Join-Path $binDir 'topbar.exe') -Force
'built ' + (Join-Path $binDir 'topbar.exe')
