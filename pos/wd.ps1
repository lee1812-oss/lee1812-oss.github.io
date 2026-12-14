# drawbread watchdog v001 (2026-12-14) - 키오스크 창 지키기
# 1분마다 확인: 생산실 앱 / 냉동고 지킴이 / 생산실 방송 받는 창이 2분 넘게 없고, 화면을 1분 이상 안 만졌을 때만 Draw Bread(Profile 1)로 다시 엶.
# 끄기: C:\drawbread_print\watchdog_off.txt 만들기. 기록: C:\drawbread_print\watchdog.log
$ErrorActionPreference = 'SilentlyContinue'
$mx = New-Object System.Threading.Mutex($false, 'Global\DrawbreadWatchdog'); if (-not $mx.WaitOne(0)) { exit }
$D = 'C:\drawbread_print'; $logf = "$D\watchdog.log"
function Log($t) { try { Add-Content $logf ((Get-Date -Format 'MM-dd HH:mm:ss') + ' ' + $t) -Encoding UTF8 } catch {} }
$chrome = 'C:\Program Files\Google\Chrome\Application\chrome.exe'; if (-not (Test-Path $chrome)) { $chrome = 'C:\Program Files (x86)\Google\Chrome\Application\chrome.exe' }
$P = '--profile-directory="Profile 1"'
$CAM = 'https://lee1812-oss.github.io/drawbread/freezer/cam.html'
$BANG = 'https://lee1812-oss.github.io/pos/bang.html'
Add-Type -AssemblyName System.Windows.Forms
Add-Type @"
using System; using System.Text; using System.Runtime.InteropServices; using System.Collections.Generic;
public class WDG {
  public delegate bool EP(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] static extern bool EnumWindows(EP f, IntPtr l);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] static extern int GetClassName(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] static extern bool IsWindowVisible(IntPtr h);
  [StructLayout(LayoutKind.Sequential)] struct LII { public uint cb; public uint t; }
  [DllImport("user32.dll")] static extern bool GetLastInputInfo(ref LII p);
  public static uint Idle() { LII l = new LII(); l.cb = 8; GetLastInputInfo(ref l); return ((uint)Environment.TickCount - l.t) / 1000; }
  public static List<string> Titles() { var r = new List<string>(); EnumWindows(delegate(IntPtr h, IntPtr l) { if (!IsWindowVisible(h)) return true; var c = new StringBuilder(256); GetClassName(h, c, 256); if (c.ToString() != "Chrome_WidgetWin_1") return true; var t = new StringBuilder(512); GetWindowText(h, t, 512); if (t.Length > 0) r.Add(t.ToString()); return true; }, IntPtr.Zero); return r; }
}
"@
function Port { $p = [System.Windows.Forms.Screen]::AllScreens | Where-Object { $_.Bounds.Height -gt $_.Bounds.Width } | Select-Object -First 1; if (-not $p) { $p = [System.Windows.Forms.Screen]::PrimaryScreen }; return $p }
function FieldFront($delay) { Start-Process powershell.exe -WindowStyle Hidden -ArgumentList ('-NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File "' + $D + '\field_app_start.ps1" -Delay ' + $delay) }
$miss = @{ field = 0; cam = 0; bang = 0 }; $last = @{ field = [datetime]::MinValue; cam = [datetime]::MinValue; bang = [datetime]::MinValue }
Log 'start v001'
Start-Sleep -Seconds 240   # 켜진 직후는 원래 시작 프로그램이 엶
$alive = Get-Date
while ($true) {
  try {
    if (-not (Test-Path "$D\watchdog_off.txt")) {
      $n = Get-Date; $dw = [int]$n.DayOfWeek; $m = $n.Hour * 60 + $n.Minute
      $restartWin = ($dw -ge 2 -and $dw -le 5 -and $m -ge 320 -and $m -le 355)
      $ts = [WDG]::Titles()
      $has = @{
        field = [bool]($ts | Where-Object { $_ -like '빵을그리다 생산실*' })
        cam   = [bool]($ts | Where-Object { $_ -like '*냉동고 지킴이*' })
        bang  = [bool]($ts | Where-Object { $_ -match '방송실|생산실 방송|방송중|전달 \d+건' -and $_ -notlike '*TV 표시*' })
      }
      foreach ($k in 'cam', 'bang', 'field') { if ($has[$k]) { $miss[$k] = 0 } else { $miss[$k]++ } }
      $idle = [WDG]::Idle()
      if (-not $restartWin -and $idle -ge 60) {
        $b = (Port).Bounds; $opened = $false
        if ($miss.cam -ge 2 -and ($n - $last.cam).TotalMinutes -gt 5) {
          Start-Process -FilePath $chrome -ArgumentList ($P + ' --app=' + $CAM + ' --window-position=' + $b.X + ',' + $b.Y + ' --window-size=900,1400')
          $last.cam = $n; $opened = $true; Log ('냉동고 지킴이 다시 열기 (없어진 지 ' + $miss.cam + '분, 안 만진 지 ' + $idle + '초)'); Start-Sleep -Seconds 8
        }
        if ($miss.bang -ge 2 -and ($n - $last.bang).TotalMinutes -gt 5) {
          Start-Process -FilePath $chrome -ArgumentList ($P + ' --autoplay-policy=no-user-gesture-required --new-window ' + $BANG)
          $last.bang = $n; $opened = $true; Log ('방송 받는 창 다시 열기 (없어진 지 ' + $miss.bang + '분)'); Start-Sleep -Seconds 8
        }
        if ($miss.field -ge 2 -and ($n - $last.field).TotalMinutes -gt 5) {
          $last.field = $n; $opened = $false; Log ('생산실 앱 다시 열기 (없어진 지 ' + $miss.field + '분)'); FieldFront 0
        } elseif ($opened) { FieldFront 3 }
      }
      if (($n - $alive).TotalMinutes -ge 60) { $alive = $n; Log ('살아 있음 field=' + $has.field + ' cam=' + $has.cam + ' bang=' + $has.bang) }
    }
  } catch { Log ('오류: ' + $_.Exception.Message) }
  Start-Sleep -Seconds 60
}
