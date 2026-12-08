param(
  [string]$Exe = 'C:\Users\user\Desktop\mybar\bin\topbar.exe',
  [string]$Out = 'C:\Users\user\Desktop\mybar\tools\bar-shot.png',
  [int]$BarPx = 3,
  [int]$IconPct = 100,
  [int]$TrayPct = 150
)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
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
$dir = 'C:\ProgramData\WinRust'
$files = @{ 'bar-size.txt' = "$BarPx"; 'icon-size.txt' = "$IconPct"; 'tray-icon-size.txt' = "$TrayPct" }
$saved = @{}
foreach ($k in $files.Keys) {
  $p = Join-Path $dir $k
  $saved[$k] = if (Test-Path $p) { Get-Content $p -Raw } else { $null }
  Set-Content -Path $p -Value $files[$k] -NoNewline
}
try {
  if (Get-Process topbar -ErrorAction SilentlyContinue) { throw 'topbar is already running - stop it first' }
  Start-Process -FilePath $Exe
  Start-Sleep -Seconds 6
  if (-not [BarWin]::TaskbarVisible()) { 'bar is up (system taskbar hidden)' }
  $b = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds
  $h = 110
  $bmp = New-Object System.Drawing.Bitmap($b.Width, $h)
  $g = [System.Drawing.Graphics]::FromImage($bmp)
  $g.CopyFromScreen($b.Left, $b.Bottom - $h, 0, 0, $bmp.Size)
  $bmp.Save($Out, [System.Drawing.Imaging.ImageFormat]::Png)
  $g.Dispose(); $bmp.Dispose()
  "saved $Out  (screen $($b.Width)x$($b.Height), bar px=$BarPx, icons=$IconPct%, tray=$TrayPct%)"
} finally {
  [void][BarWin]::PostClose('topbar')
  for ($i = 0; $i -lt 50; $i++) {
    if (-not (Get-Process topbar -ErrorAction SilentlyContinue)) { break }
    Start-Sleep -Milliseconds 100
  }
  if (Get-Process topbar -ErrorAction SilentlyContinue) { Stop-Process -Name topbar -Force; Start-Sleep 1; & $Exe --restore }
  if (-not [BarWin]::TaskbarVisible()) { & $Exe --restore }
  foreach ($k in $files.Keys) {
    $p = Join-Path $dir $k
    if ($null -ne $saved[$k]) { Set-Content -Path $p -Value $saved[$k] -NoNewline } else { Remove-Item $p -ErrorAction SilentlyContinue }
  }
  'settings restored'
}
