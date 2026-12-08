param([switch]$Remove)
$ErrorActionPreference = 'Stop'
$run = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run'
$name = 'mybar-topbar'
$exe = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..\bin\topbar.exe'))
if ($Remove) {
  Remove-ItemProperty -Path $run -Name $name -ErrorAction SilentlyContinue
  'autostart removed (the running bar is untouched; use tools\stop-topbar.ps1 to close it)'
  return
}
if (-not (Test-Path $exe)) { throw "missing $exe - build it first" }
Set-ItemProperty -Path $run -Name $name -Value ('"' + $exe + '"')
'autostart set: ' + $exe
'It starts with your sign-in, alongside explorer.exe: the bar hides explorer taskbar and takes its tray.'
'Remove it with: tools\set-autostart.ps1 -Remove'
