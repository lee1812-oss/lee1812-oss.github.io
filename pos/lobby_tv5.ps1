# 빵을그리다 신발장 포스기 영상 대기화면 + 생산실 방송 맨 앞으로 v005b (2026-12-13)
# v005 (2026-12-13, 이혜영 상무님 요청): 방송 창은 실시간 방송 중에만 화면에 나오고, 방송이 끝나면 자동으로 내려감(최소화, 받기는 계속).
#       방송 중이 아닐 때 방송 창이 떠 있으면 1분 뒤 자동으로 내림(직원이 보고 있으면 손 뗀 뒤 1분).
#       토·일요일은 10분 동안 손을 안 대면 모니터를 끔(10분마다 다시 확인). 주말에 방송이 오면 모니터를 켜서 보여 줌.
# v004b (2026-11-18): 영상 창이 하얗게만 나오던 문제 → 영상 크롬에 --disable-gpu 추가(포스기에서 직접 고침).
# v004: 방송이 끝나면(3번 방송 뒤 자동 닫힘 또는 확인) 방송 창을 맨 뒤로 보내고, 방송 전에 보던 창(건강일지 등)을 다시 앞으로.
# v003: 생산실 방송이 오면(창 제목 「방송중」) 최소화·가려진 방송 창을 펼쳐 맨 앞에 띄움. 「확인」으로 방송이 끝나면 원래대로(최소화였으면 다시 최소화).
#       방송 받는 창이 2분 넘게 안 보이면 다시 띄움(15분에 한 번까지). 파일은 UTF-8(BOM)로 저장해야 한글 비교가 됨.
# v002 (2026-11-07): 바탕화면 「영상 바로 켜기」 추가
# 윈도우 7(PowerShell 2.0)용. 2분 동안 아무도 화면을 안 만지면
# 회사 홍보 영상 + 이번 달 위생교육 영상을 전체 화면으로 번갈아 반복한다.
# 화면을 터치하면 영상 창을 닫고 원래 화면(건강일지 등)으로 돌아간다. 생산실 방송이 오면 바로 닫는다.
# 켜지는 시간: 09:00~19:00 (07:00~09:00 건강일지 체크 시간에는 켜지지 않음).
# 잠시 끄기: C:\drawbread\lobby_tv\off.txt 파일을 만들면 멈춤(지우면 다시 동작).
# 바로 켜기: 바탕화면 「영상 바로 켜기」 = now.txt를 만들면 2분 안 기다리고 바로 켬(09~19시, 방송 중 아닐 때).
$ErrorActionPreference = 'SilentlyContinue'
$mx = New-Object System.Threading.Mutex($false, 'Global\DrawbreadLobbyTv')
if (-not $mx.WaitOne(0)) { exit }

$IDLE_SEC = 120
$ON_FROM = 9 * 60; $ON_TO = 19 * 60
$URL = 'https://lee1812-oss.github.io/pos/lobby_tv.html'
$dir = 'C:\drawbread\lobby_tv'
$prof = "$dir\profile"
$offFile = "$dir\off.txt"
$nowFile = "$dir\now.txt"
$logf = "$dir\lobby_tv.log"
$BANG_ARGS = '--profile-directory="Profile 1" --autoplay-policy=no-user-gesture-required --new-window https://lee1812-oss.github.io/pos/bang.html'
$chrome = 'C:\Program Files\Google\Chrome\Application\chrome.exe'
if (-not (Test-Path $chrome)) { $chrome = 'C:\Program Files (x86)\Google\Chrome\Application\chrome.exe' }

Add-Type @"
using System; using System.Text; using System.Runtime.InteropServices; using System.Collections.Generic;
public class LT {
  public delegate bool EP(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EP f, IntPtr l);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetClassName(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr h, IntPtr a, int x, int y, int w, int hh, uint f);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int c);
  [DllImport("user32.dll")] public static extern bool PostMessage(IntPtr h, uint m, IntPtr w, IntPtr l);
  [DllImport("user32.dll")] public static extern bool IsIconic(IntPtr h);
  [DllImport("user32.dll")] public static extern bool IsZoomed(IntPtr h);
  [DllImport("user32.dll")] public static extern bool IsWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f, int x, int y, uint d, IntPtr e);
  public static void MonOff() { PostMessage(new IntPtr(0xFFFF), 0x0112, new IntPtr(0xF170), new IntPtr(2)); }
  public static void MonOn() { mouse_event(1, 1, 0, 0, IntPtr.Zero); System.Threading.Thread.Sleep(60); mouse_event(1, -1, 0, 0, IntPtr.Zero); }
  public static void Activate(IntPtr h) {
    IntPtr fg = GetForegroundWindow(); if (fg == h) return;
    uint ft = GetWindowThreadProcessId(fg, IntPtr.Zero); uint me = GetCurrentThreadId();
    bool at = (ft != 0 && ft != me) && AttachThreadInput(me, ft, true);
    BringWindowToTop(h); SetForegroundWindow(h);
    if (at) AttachThreadInput(me, ft, false);
  }
  [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
  [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, IntPtr p);
  [DllImport("kernel32.dll")] public static extern uint GetCurrentThreadId();
  [DllImport("user32.dll")] public static extern bool AttachThreadInput(uint a, uint b, bool f);
  [DllImport("user32.dll")] public static extern bool BringWindowToTop(IntPtr h);
  public static bool Front(IntPtr h) {
    IntPtr fg = GetForegroundWindow(); if (fg == h) return true;
    uint ft = GetWindowThreadProcessId(fg, IntPtr.Zero); uint me = GetCurrentThreadId();
    bool at = (ft != 0 && ft != me) && AttachThreadInput(me, ft, true);
    SetWindowPos(h, new IntPtr(-1), 0, 0, 0, 0, 0x13); BringWindowToTop(h); SetForegroundWindow(h);
    if (at) AttachThreadInput(me, ft, false);
    return GetForegroundWindow() == h;
  }
  [StructLayout(LayoutKind.Sequential)] public struct LII { public uint cbSize; public uint dwTime; }
  [DllImport("user32.dll")] public static extern bool GetLastInputInfo(ref LII p);
  public static uint IdleMs() { LII l = new LII(); l.cbSize = (uint)Marshal.SizeOf(l); GetLastInputInfo(ref l); return unchecked((uint)Environment.TickCount - l.dwTime); }
  static List<KeyValuePair<IntPtr,string>> found;
  static bool Cb(IntPtr h, IntPtr l) {
    if (IsWindowVisible(h)) {
      StringBuilder c = new StringBuilder(64); GetClassName(h, c, 64);
      if (c.ToString().StartsWith("Chrome_WidgetWin")) {
        StringBuilder s = new StringBuilder(512); GetWindowText(h, s, 512);
        if (s.Length > 0) found.Add(new KeyValuePair<IntPtr,string>(h, s.ToString()));
      }
    }
    return true;
  }
  public static List<KeyValuePair<IntPtr,string>> Chrome() {
    found = new List<KeyValuePair<IntPtr,string>>();
    EnumWindows(new EP(Cb), IntPtr.Zero);
    return found;
  }
}
"@
Add-Type -AssemblyName System.Windows.Forms
function Log($t) { try { if ((Test-Path $logf) -and (Get-Item $logf).Length -gt 200KB) { Remove-Item $logf }; Add-Content $logf ((Get-Date -Format 'MM-dd HH:mm:ss') + ' ' + $t) -Encoding UTF8 } catch {} }

function VideoWin { [LT]::Chrome() | Where-Object { $_.Value -like '*빵을그리다 영상*' } | Select-Object -First 1 }
function KillVideo($why) {
  $w = VideoWin
  if ($w) { [LT]::PostMessage($w.Key, 0x10, [IntPtr]::Zero, [IntPtr]::Zero) | Out-Null; Start-Sleep -Milliseconds 800 }
  Get-WmiObject Win32_Process -Filter "Name='chrome.exe'" | Where-Object { $_.CommandLine -like '*lobby_tv\profile*' } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force }
  Log ('영상 닫음: ' + $why)
}
function Allowed {
  if (Test-Path $offFile) { return '꺼 둠' }
  $wd = [int](Get-Date).DayOfWeek; if ($wd -eq 0 -or $wd -eq 6) { return '주말' }   # v005b: 토·일은 영상 안 켬
  $n = Get-Date; $nm = $n.Hour * 60 + $n.Minute
  if ($nm -lt $ON_FROM -or $nm -ge $ON_TO) { return '시간 밖' }
  return ''
}

Log 'start v005b'
KillVideo '시작 정리'
$launched = [datetime]::MinValue; $running = $false; $lastFront = $null; $dbg = $false
$bIdleSince = $null; $wkOff = [datetime]::MinValue; $monOff = $false
$bOn = $false; $bH = [IntPtr]::Zero; $bWasMin = $false; $bPrev = [IntPtr]::Zero; $rxSeen = Get-Date; $rxLaunch = [datetime]::MinValue
while ($true) {
  try {
    $idle = [LT]::IdleMs() / 1000.0
    $wins = [LT]::Chrome()
    $bang = $wins | Where-Object { $_.Value -match '방송중' } | Select-Object -First 1
    $vw = $wins | Where-Object { $_.Value -like '*빵을그리다 영상*' } | Select-Object -First 1
    $since = ((Get-Date) - $launched).TotalSeconds
    # v003: 생산실 방송 창을 맨 앞으로
    if ($bang) {
      if ($monOff) { [LT]::MonOn(); $monOff = $false; Log '주말 모니터 켬: 방송 옴' }
      if (-not $bOn) { $bOn = $true; $bWasMin = [LT]::IsIconic($bang.Key); $bPrev = [LT]::GetForegroundWindow(); if ($bPrev -eq $bang.Key) { $bPrev = [IntPtr]::Zero }; Log ('방송 옴 → 방송 창 맨 앞 (최소화였음: ' + $bWasMin + ')') }
      $bH = $bang.Key
      if ([LT]::IsIconic($bH)) { [LT]::ShowWindow($bH, 9) | Out-Null; Start-Sleep -Milliseconds 150 }
      if (-not [LT]::IsZoomed($bH)) { [LT]::ShowWindow($bH, 3) | Out-Null }
      if ([LT]::GetForegroundWindow() -ne $bH) { [void][LT]::Front($bH) }
    } elseif ($bOn) {
      $bOn = $false
      if ($bH -ne [IntPtr]::Zero -and [LT]::IsWindow($bH)) {
        [LT]::SetWindowPos($bH, [IntPtr](-2), 0, 0, 0, 0, 0x13) | Out-Null
        [LT]::ShowWindow($bH, 6) | Out-Null   # v005: 방송이 끝나면 항상 내림
        if ($bPrev -ne [IntPtr]::Zero -and [LT]::IsWindow($bPrev)) { [LT]::Activate($bPrev) }
      }
      Log '방송 끝 → 방송 창 내림, 원래 화면으로'; $bH = [IntPtr]::Zero; $bPrev = [IntPtr]::Zero
    }
    # v005: 방송 중이 아닌데 방송 창이 떠 있으면 1분 뒤 내림(직원이 그 창을 만지는 중이면 손 뗀 뒤 1분)
    if (-not $bang) {
      $bw = $wins | Where-Object { $_.Value -match '생산실 방송|전달 \d+건' } | Select-Object -First 1
      if ($bw -and -not [LT]::IsIconic($bw.Key)) {
        $useNow = ([LT]::GetForegroundWindow() -eq $bw.Key) -and ($idle -lt 60)
        if ($useNow -or $bIdleSince -eq $null) { $bIdleSince = Get-Date }
        elseif (((Get-Date) - $bIdleSince).TotalSeconds -ge 60) { [LT]::ShowWindow($bw.Key, 6) | Out-Null; $bIdleSince = $null; Log '방송 없음 → 방송 창 내림' }
      } else { $bIdleSince = $null }
    }
    # v005: 토·일요일은 10분 손 안 대면 모니터 끄기(10분마다 다시)
    $dw = [int](Get-Date).DayOfWeek
    if (($dw -eq 0 -or $dw -eq 6) -and -not $bang -and $idle -ge 600 -and ((Get-Date) - $wkOff).TotalSeconds -ge 600) { if ($running) { KillVideo '주말 화면 끄기'; $running = $false }; [LT]::MonOff(); $monOff = $true; $wkOff = Get-Date; Log '주말 → 모니터 끔' }
    if ($monOff -and $idle -lt 5) { $monOff = $false }
    # v003: 방송 받는 창이 없으면 다시 띄우기
    $rx = $wins | Where-Object { $_.Value -match '생산실 방송|방송중|전달 \d+건' } | Select-Object -First 1
    if ($rx) { $rxSeen = Get-Date }
    elseif (((Get-Date) - $rxSeen).TotalSeconds -gt 120 -and ((Get-Date) - $rxLaunch).TotalMinutes -gt 15) {
      Start-Process -FilePath $chrome -ArgumentList $BANG_ARGS
      $rxLaunch = Get-Date; Log ('방송 받는 창이 안 보여 다시 띄움. 창 목록: ' + (($wins | ForEach-Object { $_.Value }) -join ' / '))
    }
    if ($running -and (Test-Path $nowFile)) { Remove-Item $nowFile -Force }
    if ($running) {
      if (-not $vw -and $since -gt 25 -and -not $dbg) { Log ('영상 창 못 찾음, 창 목록: ' + (($wins | ForEach-Object { $_.Value }) -join ' / ')); $dbg = $true }
      $why = Allowed
      if ($bang) { KillVideo '방송 옴'; $running = $false }
      elseif ($idle -lt 2 -and $since -gt 8) { KillVideo '화면 터치'; $running = $false }
      elseif ($why -ne '') { KillVideo ('시간: ' + $why); $running = $false }
      elseif (-not $vw -and $since -gt 60) { Log '영상 창이 없어짐'; $running = $false }
      elseif ($vw) {
        if ([LT]::IsIconic($vw.Key)) { [LT]::ShowWindow($vw.Key, 9) | Out-Null }
        if ([LT]::GetForegroundWindow() -ne $vw.Key) { $ok = [LT]::Front($vw.Key); if ($ok -ne $lastFront) { Log ('영상 창 맨 앞: ' + $ok + ' (' + [int]$since + '초)'); $lastFront = $ok } }
      }
    } elseif (((Test-Path $nowFile) -or ($idle -ge $IDLE_SEC -and $since -gt 30)) -and -not $bang) {
      $askNow = Test-Path $nowFile; if ($askNow) { Remove-Item $nowFile -Force; Log '바로 켜기 요청' }
      $why = Allowed
      if ($why -eq '') {
        $b = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds
        $a2 = '--user-data-dir="' + $prof + '" --no-first-run --no-default-browser-check --autoplay-policy=no-user-gesture-required --disable-session-crashed-bubble --noerrdialogs --disable-gpu --disable-features=Translate --window-position=' + $b.X + ',' + $b.Y + ' --kiosk "' + $URL + '"'
        Start-Process -FilePath $chrome -ArgumentList $a2
        $launched = Get-Date; $running = $true; $dbg = $false; $lastFront = $null
        Log ('영상 켬 (손 안 댄 지 ' + [int]$idle + '초)')
      }
      elseif ($askNow) { try { $null = (New-Object -ComObject WScript.Shell).Popup(('지금은 영상을 켤 수 없어요 (' + $why + ').' + "`n" + '영상은 09:00~19:00에만 나와요.'), 6, '빵을그리다 영상', 64) } catch {} }
    }
  } catch { Log ('오류 ' + $_.Exception.Message) }
  Start-Sleep -Milliseconds 700
}
