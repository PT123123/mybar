param([string]$Exe)
$ErrorActionPreference = 'Stop'
Add-Type @'
using System;
using System.Text;
using System.Runtime.InteropServices;
public static class BarWin {
  public delegate bool EnumProc(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc p, IntPtr l);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetClassName(IntPtr h, StringBuilder s, int n);
  public static bool Has(string cls) {
    bool found = false;
    EnumWindows((h, l) => { var sb = new StringBuilder(256); GetClassName(h, sb, 256); if (sb.ToString() == cls) { found = true; return false; } return true; }, IntPtr.Zero);
    return found;
  }
}
'@
if (-not $Exe) { $Exe = Join-Path $PSScriptRoot '..\bin\topbar.exe' }
$Exe = [IO.Path]::GetFullPath($Exe)
if (-not (Test-Path $Exe)) { throw "missing $Exe - build it first (see README)" }
if (Get-Process topbar -ErrorAction SilentlyContinue) { 'topbar is already running'; exit 0 }
Start-Process -FilePath $Exe
for ($i = 0; $i -lt 50; $i++) {
  if ([BarWin]::Has('topbar')) { break }
  Start-Sleep -Milliseconds 100
}
if (-not [BarWin]::Has('topbar')) { throw 'topbar did not come up (check the build)' }
'topbar is running. The Windows taskbar is hidden and its strip is reserved.'
'Stop it with tools\stop-topbar.ps1 (or right-click the bar -> Close the bar).'
