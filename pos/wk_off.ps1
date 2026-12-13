# 빵을그리다 주말 화면 끄기 (2026-12-13, 이혜영 상무님 요청: 토·일은 작업이 없으니 화면 꺼 두기, 마우스 움직이면 켜짐)
param([switch]$Now)
Add-Type @"
using System; using System.Runtime.InteropServices;
public class WKO {
  [StructLayout(LayoutKind.Sequential)] public struct L { public uint s; public uint t; }
  [DllImport("user32.dll")] static extern bool GetLastInputInfo(ref L p);
  [DllImport("user32.dll")] public static extern bool PostMessage(IntPtr h, uint m, IntPtr w, IntPtr l);
  public static uint Idle() { L x = new L(); x.s = (uint)Marshal.SizeOf(x); GetLastInputInfo(ref x); return unchecked((uint)Environment.TickCount - x.t) / 1000; }
  public static void Off() { PostMessage(new IntPtr(0xFFFF), 0x0112, new IntPtr(0xF170), new IntPtr(2)); }
}
"@
$log = 'C:\drawbread\wk_off.log'
if ($Now) { Start-Sleep 3; [WKO]::Off(); Add-Content $log ((Get-Date -Format 'MM-dd HH:mm') + ' 지금 끔'); exit }
$d = [int](Get-Date).DayOfWeek
if (($d -eq 0 -or $d -eq 6) -and [WKO]::Idle() -ge 600) { [WKO]::Off(); Add-Content $log ((Get-Date -Format 'MM-dd HH:mm') + ' 주말 끔') }
