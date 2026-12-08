param([string]$Exe = 'C:\Users\user\Desktop\mybar\bin\topbar.exe', [int]$IdleSeconds = 8, [int]$SampleSeconds = 6)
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
  public static bool TaskbarVisible() { var h = FindWindow("Shell_TrayWnd", null); return h != IntPtr.Zero && IsWindowVisible(h); }
}
'@
function Close-Bar {
  $p = Get-Process topbar -ErrorAction SilentlyContinue
  if (-not $p) { return $true }
  [void][BarWin]::PostClose('topbar')
  for ($i = 0; $i -lt 50; $i++) {
    if (-not (Get-Process topbar -ErrorAction SilentlyContinue)) { return $true }
    Start-Sleep -Milliseconds 100
  }
  return $false
}

$p = Get-Process topbar -ErrorAction SilentlyContinue
if ($p) { 'pre-cleanup: topbar was running; closing it first'; if (-not (Close-Bar)) { Stop-Process -Name topbar -Force; Start-Sleep 1; & $Exe --restore }; Start-Sleep 1 }
"BEFORE: taskbar visible=$([BarWin]::TaskbarVisible())"
Get-Process explorer -ErrorAction SilentlyContinue |
  ForEach-Object { 'explorer.exe WS={0:N1} MB Private={1:N1} MB' -f ($_.WorkingSet64/1MB), ($_.PrivateMemorySize64/1MB) }

Start-Process -FilePath $Exe
Start-Sleep -Seconds $IdleSeconds
$p = Get-Process topbar -ErrorAction SilentlyContinue
if (-not $p) { throw 'topbar did not start' }
$p.Refresh()
$cpu1 = $p.CPU
Start-Sleep -Seconds $SampleSeconds
$p.Refresh()
$cpu2 = $p.CPU
'topbar PID={0} WS={1:N1} MB Private={2:N1} MB Handles={3} CPU({4}s)={5:N4}s' -f $p.Id, ($p.WorkingSet64/1MB), ($p.PrivateMemorySize64/1MB), $p.HandleCount, $SampleSeconds, ($cpu2-$cpu1)
"DURING: taskbar visible=$([BarWin]::TaskbarVisible())"

if (-not (Close-Bar)) { 'graceful close failed; killing + restore'; Stop-Process -Name topbar -Force; Start-Sleep 1; & $Exe --restore }
Start-Sleep -Seconds 2
"AFTER: taskbar visible=$([BarWin]::TaskbarVisible()); topbar running=$([bool](Get-Process topbar -ErrorAction SilentlyContinue))"
if (-not [BarWin]::TaskbarVisible()) { & $Exe --restore; Start-Sleep 1; "RESTORED: taskbar visible=$([BarWin]::TaskbarVisible())" }
