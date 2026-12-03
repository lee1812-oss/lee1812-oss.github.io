# 빵을그리다 생산실 방송 · 사무실 PC 도우미 v005 (2026-12-03 조조: 24시간 받기, 평소엔 방송 창을 내려 둠, 방송은 지정 모니터(1번)에 띄우고 끝나면 항상 내리고 쓰던 창으로 되돌림)
# v004 (2026-11-14 조조: 방송 창이 닫혀 있으면 작업표시줄에 조용히(내린 상태로) 다시 띄움. 일하는 화면을 가리지 않음)
# v003 (2026-11-13): 작업표시줄 아이콘을 방송실 아이콘으로
# 방송이 오면(창 제목 「방송중」) 내려가 있거나 가려진 방송 창을 한 번 펼쳐 맨 앞에 띄우고, 「닫기」를 누를 때까지 맨 위에 둔다.
# 방송이 끝나면 원래대로(내려가 있었으면 다시 내림). 방송 창이 없으면 07:00~20:00 사이 10분에 한 번, 내린 상태로 조용히 다시 띄운다(맨 앞에 뜨는 건 방송이 왔을 때뿐).
# 끄기: C:\drawbread\bang_pc\off.txt 파일을 만들면 멈춤. 윈도우 7(PowerShell 2.0)~11 동작. 파일은 UTF-8(BOM)이어야 한글 비교가 됨.
$ErrorActionPreference = 'SilentlyContinue'
$mx = New-Object System.Threading.Mutex($false, 'Global\DrawbreadBangPc')
if (-not $mx.WaitOne(0)) { exit }
$dir = 'C:\drawbread\bang_pc'
$logf = "$dir\bang_pc.log"; $offFile = "$dir\off.txt"
$URL = 'https://lee1812-oss.github.io/pos/bang.html?pc=1'
$chrome = ''
foreach ($c in @("$env:ProgramFiles\Google\Chrome\Application\chrome.exe", "${env:ProgramFiles(x86)}\Google\Chrome\Application\chrome.exe", "$env:LOCALAPPDATA\Google\Chrome\Application\chrome.exe")) { if ($c -and (Test-Path $c)) { $chrome = $c; break } }
Add-Type @"
using System; using System.Text; using System.Runtime.InteropServices; using System.Collections.Generic;
public class BP {
  public delegate bool EP(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EP f, IntPtr l);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetClassName(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] public static extern bool IsWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern bool IsIconic(IntPtr h);
  [DllImport("user32.dll")] public static extern bool IsZoomed(IntPtr h);
  [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int c);
  [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr h, IntPtr a, int x, int y, int w, int hh, uint f);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
  [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, IntPtr p);
  [DllImport("kernel32.dll")] public static extern uint GetCurrentThreadId();
  [DllImport("user32.dll")] public static extern bool AttachThreadInput(uint a, uint b, bool f);
  [DllImport("user32.dll")] public static extern bool BringWindowToTop(IntPtr h);
  [DllImport("user32.dll")] public static extern int GetWindowLong(IntPtr h, int i);
  public static void Activate(IntPtr h) { IntPtr fg = GetForegroundWindow(); if (fg == h) return; uint ft = GetWindowThreadProcessId(fg, IntPtr.Zero); uint me = GetCurrentThreadId(); bool at = (ft != 0 && ft != me) && AttachThreadInput(me, ft, true); BringWindowToTop(h); SetForegroundWindow(h); if (at) AttachThreadInput(me, ft, false); }
  public static bool Top(IntPtr h) { return (GetWindowLong(h, -20) & 8) != 0; }
  public static void Front(IntPtr h) {
    IntPtr fg = GetForegroundWindow(); uint ft = GetWindowThreadProcessId(fg, IntPtr.Zero); uint me = GetCurrentThreadId();
    bool at = (ft != 0 && ft != me) && AttachThreadInput(me, ft, true);
    SetWindowPos(h, new IntPtr(-1), 0, 0, 0, 0, 0x13); BringWindowToTop(h); SetForegroundWindow(h);
    if (at) AttachThreadInput(me, ft, false);
  }
  static List<KeyValuePair<IntPtr,string>> found;
  static bool Cb(IntPtr h, IntPtr l) {
    if (IsWindowVisible(h)) { StringBuilder c = new StringBuilder(64); GetClassName(h, c, 64);
      if (c.ToString().StartsWith("Chrome_WidgetWin")) { StringBuilder s = new StringBuilder(512); GetWindowText(h, s, 512); if (s.Length > 0) found.Add(new KeyValuePair<IntPtr,string>(h, s.ToString())); } }
    return true;
  }
  public static List<KeyValuePair<IntPtr,string>> Chrome() { found = new List<KeyValuePair<IntPtr,string>>(); EnumWindows(new EP(Cb), IntPtr.Zero); return found; }
}
"@
Add-Type @"
using System; using System.Runtime.InteropServices;
[StructLayout(LayoutKind.Sequential, Pack=4)] public struct BPK { public Guid f; public uint p; public BPK(Guid g, uint i) { f = g; p = i; } }
[StructLayout(LayoutKind.Explicit)] public struct BPV { [FieldOffset(0)] public ushort vt; [FieldOffset(8)] public IntPtr p; [FieldOffset(8)] public long pad; }
[ComImport, Guid("886D8EEB-8CF2-4446-8D02-CDBA1DBDCF99"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
public interface BIPS { int GetCount(out uint c); int GetAt(uint i, out BPK k); int GetValue(ref BPK k, out BPV v); int SetValue(ref BPK k, ref BPV v); int Commit(); }
public static class BPA {
  [DllImport("shell32.dll")] static extern int SHGetPropertyStoreForWindow(IntPtr h, ref Guid riid, [MarshalAs(UnmanagedType.Interface)] out BIPS ps);
  static Guid FM = new Guid("9F4C2855-9F79-4B39-A8D0-E1D42DE1D5F3");
  static void S(BIPS ps, uint pid, string s) { BPK k = new BPK(FM, pid); BPV v = new BPV(); v.vt = 31; v.p = Marshal.StringToCoTaskMemUni(s); ps.SetValue(ref k, ref v); Marshal.FreeCoTaskMem(v.p); }
  public static int SetApp(IntPtr h, string id, string icon, string cmd, string name) {
    Guid g = new Guid("886D8EEB-8CF2-4446-8D02-CDBA1DBDCF99"); BIPS ps;
    int hr = SHGetPropertyStoreForWindow(h, ref g, out ps); if (hr != 0 || ps == null) return hr;
    try { S(ps, 2, cmd); S(ps, 3, icon); S(ps, 4, name); S(ps, 5, id); ps.Commit(); } finally { Marshal.ReleaseComObject(ps); }
    return 0;
  }
}
"@
$APPID = 'Drawbread.BangRecv'; $ICO = "$dir\bang_recv.ico"; $LNK = Join-Path ([Environment]::GetFolderPath('Desktop')) '빵을그리다 방송실 받기.lnk'; $tagged = @{}
function Log($t) { try { if ((Test-Path $logf) -and (Get-Item $logf).Length -gt 200KB) { Remove-Item $logf }; Add-Content $logf ((Get-Date -Format 'MM-dd HH:mm:ss') + ' ' + $t) -Encoding UTF8 } catch {} }
Log ('start v005 chrome=' + $chrome)
# 방송을 띄울 모니터: target.txt 에 'x,y' (그 점이 들어 있는 모니터). 없으면 Y<0 이고 X=0 인 모니터(사무실 1번), 그것도 없으면 주 모니터.
try { [void][Reflection.Assembly]::LoadWithPartialName('System.Windows.Forms') } catch {}
function TargetRect() {
  $scr = [System.Windows.Forms.Screen]::AllScreens; $pick = $null
  $tf = "$dir\target.txt"
  if (Test-Path $tf) { $xy = (Get-Content $tf | Select-Object -First 1) -split ','; if ($xy.Count -ge 2) { $pt = New-Object System.Drawing.Point([int]$xy[0], [int]$xy[1]); foreach ($s in $scr) { if ($s.Bounds.Contains($pt)) { $pick = $s } } } }
  if (-not $pick) { foreach ($s in $scr) { if ($s.Bounds.Y -lt 0 -and $s.Bounds.X -eq 0) { $pick = $s } } }
  if (-not $pick) { $pick = [System.Windows.Forms.Screen]::PrimaryScreen }
  return $pick.Bounds
}
$idleSince = $null
$on = $false; $h = [IntPtr]::Zero; $wasMin = $false; $prev = [IntPtr]::Zero; $seen = Get-Date; $launch = [datetime]::MinValue
while ($true) {
  try {
    if (Test-Path $offFile) { Start-Sleep -Seconds 5; continue }
    $wins = [BP]::Chrome()
    $b = $wins | Where-Object { $_.Value -match '방송중' } | Select-Object -First 1
    if ($b) {
      if (-not $on -or $h -ne $b.Key) {
        $on = $true; $h = $b.Key; $wasMin = [BP]::IsIconic($h); $prev = [BP]::GetForegroundWindow(); if ($prev -eq $h) { $prev = [IntPtr]::Zero }
        [BP]::ShowWindow($h, 9) | Out-Null; Start-Sleep -Milliseconds 150; $rc = TargetRect; if ($rc) { [BP]::SetWindowPos($h, [IntPtr]::Zero, $rc.X + 40, $rc.Y + 40, $rc.Width - 80, $rc.Height - 80, 0x14) | Out-Null; Start-Sleep -Milliseconds 100 }
        [BP]::ShowWindow($h, 3) | Out-Null
        [BP]::Front($h); Log ('방송 옴 → 맨 앞 (내려가 있었음: ' + $wasMin + ')')
      } elseif (-not [BP]::Top($h)) { [BP]::SetWindowPos($h, [IntPtr](-1), 0, 0, 0, 0, 0x13) | Out-Null }
    } elseif ($on) {
      $on = $false
      if ([BP]::IsWindow($h)) { [BP]::SetWindowPos($h, [IntPtr](-2), 0, 0, 0, 0, 0x13) | Out-Null; [BP]::ShowWindow($h, 6) | Out-Null; if ($prev -ne [IntPtr]::Zero -and [BP]::IsWindow($prev)) { [BP]::Activate($prev) } }
      Log ('방송 끝 → 내리고 쓰던 창으로'); $h = [IntPtr]::Zero
    }
    $rx = $wins | Where-Object { $_.Value -match '생산실 방송|방송중|전달 \d+건' } | Select-Object -First 1
    if ((Test-Path $ICO) -and $chrome) { foreach ($w in ($wins | Where-Object { $_.Value -match '생산실 방송|방송중|전달 \d+건|빵을그리다 방송실' })) { $k = [string]$w.Key; if (-not $tagged.ContainsKey($k) -or ((Get-Date) - $tagged[$k]).TotalSeconds -gt 30) { $r = [BPA]::SetApp($w.Key, $APPID, ($ICO + ',0'), ('"' + $chrome + '" --autoplay-policy=no-user-gesture-required --app=' + $URL), '빵을그리다 방송실 받기'); if (-not $tagged.ContainsKey($k)) { Log ('아이콘 지정 ' + $k + ' → ' + $r) }; $tagged[$k] = Get-Date } } }
    if ($rx) { $seen = Get-Date
      # 평소(방송 아님)에는 방송 창을 내려 둔다. 사람이 보고 있으면(맨 앞) 2분 기다렸다가 내린다.
      if (-not $on) { $rh = $rx.Key; if (-not [BP]::IsIconic($rh)) { if ([BP]::GetForegroundWindow() -ne $rh) { [BP]::SetWindowPos($rh, [IntPtr](-2), 0, 0, 0, 0, 0x13) | Out-Null; [BP]::ShowWindow($rh, 7) | Out-Null; Log '평소 상태라 방송 창 내림'; $idleSince = $null } else { if (-not $idleSince) { $idleSince = Get-Date } elseif (((Get-Date) - $idleSince).TotalSeconds -gt 120) { [BP]::ShowWindow($rh, 6) | Out-Null; Log '2분 지나 방송 창 내림'; $idleSince = $null } } } else { $idleSince = $null } }
    }
    else {
      $hr = (Get-Date).Hour
      if ($chrome -and ((Get-Date) - $seen).TotalSeconds -gt 120 -and ((Get-Date) - $launch).TotalMinutes -gt 10) {
        $before = @{}; foreach ($w0 in [BP]::Chrome()) { $before[[string]$w0.Key] = 1 }
        $fg = [BP]::GetForegroundWindow()
        if (Test-Path $LNK) { Start-Process -FilePath $LNK -WindowStyle Minimized } else { Start-Process -FilePath $chrome -ArgumentList ('--autoplay-policy=no-user-gesture-required --app=' + $URL) -WindowStyle Minimized }
        $nw = [IntPtr]::Zero
        for ($i = 0; $i -lt 60 -and $nw -eq [IntPtr]::Zero; $i++) { Start-Sleep -Milliseconds 250; foreach ($w1 in [BP]::Chrome()) { if (-not $before.ContainsKey([string]$w1.Key) -and $w1.Value -match '방송실|생산실 방송|방송중|lee1812|bang\.html') { $nw = $w1.Key; break } } }
        $how = '못 찾음'
        if ($nw -ne [IntPtr]::Zero) {
          if (-not [BP]::IsIconic($nw)) { [BP]::ShowWindow($nw, 7) | Out-Null }
          if ($fg -ne [IntPtr]::Zero -and $fg -ne $nw -and [BP]::IsWindow($fg)) { [BP]::Activate($fg) }
          $how = '내림'
        }
        $launch = Get-Date; Log ('방송 창이 안 보여 조용히 다시 띄움 (' + $how + ')')
      }
    }
  } catch { Log ('오류 ' + $_.Exception.Message) }
  Start-Sleep -Milliseconds 800
}
