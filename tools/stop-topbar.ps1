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
  [DllImport("user32.dll")] public static extern bool PostMessage(IntPtr h, uint m, IntPtr w, IntPtr l);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern IntPtr FindWindow(string cls, string title);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  public static long PostClose(string cls) {
    long used = 0;
    EnumWindows((h, l) => { var sb = new StringBuilder(256); GetClassName(h, sb, 256); if (sb.ToString() == cls) { used = (long)h; PostMessage(h, 0x10, IntPtr.Zero, IntPtr.Zero); return false; } return true; }, IntPtr.Zero);
    return used;
  }
  public static bool TaskbarVisible() {
    var h = FindWindow("Shell_TrayWnd", null);
    return h != IntPtr.Zero && IsWindowVisible(h);
  }
}
'@
if (-not $Exe) { $Exe = Join-Path $PSScriptRoot '..\bin\topbar.exe' }
$Exe = [IO.Path]::GetFullPath($Exe)
if (-not (Get-Process topbar -ErrorAction SilentlyContinue)) {
  'topbar is not running'
} else {
  $h = [BarWin]::PostClose('topbar')
  for ($i = 0; $i -lt 50; $i++) {
    if (-not (Get-Process topbar -ErrorAction SilentlyContinue)) { break }
    Start-Sleep -Milliseconds 100
  }
  if (Get-Process topbar -ErrorAction SilentlyContinue) {
    'graceful close did not finish; killing it and restoring the taskbar'
    Stop-Process -Name topbar -Force
    Start-Sleep -Milliseconds 500
    if (Test-Path $Exe) { & $Exe --restore }
  } else {
    'topbar closed'
  }
}
if (-not [BarWin]::TaskbarVisible()) {
  # a crash can leave the taskbar hidden / the work area reserved: --restore puts both back
  if (Test-Path $Exe) { & $Exe --restore; Start-Sleep -Seconds 1 }
}
if ([BarWin]::TaskbarVisible()) { 'Windows taskbar is visible again' } else { 'WARNING: the Windows taskbar is still hidden' }
