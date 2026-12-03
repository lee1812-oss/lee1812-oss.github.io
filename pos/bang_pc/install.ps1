$ErrorActionPreference = 'Continue'
$dir = 'C:\drawbread\bang_pc'
New-Item -ItemType Directory -Force $dir | Out-Null
$res = "$dir\install_result.txt"; $log = @()
$log += 'install ' + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss') + ' PS ' + $PSVersionTable.PSVersion.ToString() + ' PC ' + $env:COMPUTERNAME
Get-WmiObject Win32_Process -Filter "Name='powershell.exe'" | Where-Object { $_.CommandLine -like '*bang_pc.ps1*' } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force; $log += 'old helper stopped' }
$wc = New-Object Net.WebClient; [Net.ServicePointManager]::SecurityProtocol = 3072 -bor 768 -bor 192
[IO.File]::WriteAllBytes("$dir\bang_pc.ps1", $wc.DownloadData('https://lee1812-oss.github.io/pos/bang_pc/bang_pc.ps1?'+(Get-Date).Ticks))
$log += 'ps1 bytes ' + (Get-Item "$dir\bang_pc.ps1").Length
[IO.File]::WriteAllBytes("$dir\bang_recv.ico", $wc.DownloadData('https://lee1812-oss.github.io/pos/bang_pc/bang_recv.ico?'+(Get-Date).Ticks))
$log += 'ico bytes ' + (Get-Item "$dir\bang_recv.ico").Length
Add-Type @"
using System; using System.Text; using System.Runtime.InteropServices; using System.Runtime.InteropServices.ComTypes;
[StructLayout(LayoutKind.Sequential, Pack=4)] public struct IPK { public Guid f; public uint p; public IPK(Guid g, uint i) { f = g; p = i; } }
[StructLayout(LayoutKind.Explicit)] public struct IPV { [FieldOffset(0)] public ushort vt; [FieldOffset(8)] public IntPtr p; [FieldOffset(8)] public long pad; }
[ComImport, Guid("886D8EEB-8CF2-4446-8D02-CDBA1DBDCF99"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
public interface IIPS { int GetCount(out uint c); int GetAt(uint i, out IPK k); int GetValue(ref IPK k, out IPV v); int SetValue(ref IPK k, ref IPV v); int Commit(); }
public static class InstHelp {
  public static string LnkId(string path, string id) {
    try { Type t = Type.GetTypeFromCLSID(new Guid("00021401-0000-0000-C000-000000000046")); object o = Activator.CreateInstance(t);
      IPersistFile pf = (IPersistFile)o; pf.Load(path, 2); IIPS ps = (IIPS)o; IPK k = new IPK(new Guid("9F4C2855-9F79-4B39-A8D0-E1D42DE1D5F3"), 5);
      IPV v = new IPV(); v.vt = 31; v.p = Marshal.StringToCoTaskMemUni(id); int hr = ps.SetValue(ref k, ref v); ps.Commit(); Marshal.FreeCoTaskMem(v.p); pf.Save(path, true); Marshal.ReleaseComObject(o); return "ok " + hr; }
    catch (Exception e) { return "err " + e.Message; } }
  delegate bool EP(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] static extern bool EnumWindows(EP f, IntPtr l);
  [DllImport("user32.dll")] static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern int GetClassName(IntPtr h, StringBuilder s, int n);
  static int cnt;
  public static int BangWindows() { cnt = 0; EnumWindows(delegate (IntPtr h, IntPtr l) { if (!IsWindowVisible(h)) return true; StringBuilder c = new StringBuilder(64); GetClassName(h, c, 64); if (c.ToString() != "Chrome_WidgetWin_1") return true; StringBuilder s = new StringBuilder(256); GetWindowText(h, s, 256); string x = s.ToString(); if (x.Contains("생산실 방송") || x.Contains("방송중") || x.Contains("빵을그리다 방송실") || System.Text.RegularExpressions.Regex.IsMatch(x, "전달 \\d+건")) cnt++; return true; }, IntPtr.Zero); return cnt; }
}
"@
$APPID = 'Drawbread.BangRecv'
$chrome = ''
foreach ($c in @("$env:ProgramFiles\Google\Chrome\Application\chrome.exe", "${env:ProgramFiles(x86)}\Google\Chrome\Application\chrome.exe", "$env:LOCALAPPDATA\Google\Chrome\Application\chrome.exe")) { if ($c -and (Test-Path $c)) { $chrome = $c; break } }
$log += 'chrome ' + $chrome
$APPARGS = '--autoplay-policy=no-user-gesture-required --app=https://lee1812-oss.github.io/pos/bang.html?pc=1'
$q = [char]34
$startup = [Environment]::GetFolderPath('Startup'); $desk = [Environment]::GetFolderPath('Desktop')
$vbsPath = Join-Path $startup 'drawbread_bang_pc.vbs'
$vbs = 'Set s = CreateObject(' + $q + 'WScript.Shell' + $q + ')' + "`r`n" + 's.Run ' + $q + 'powershell.exe -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File ' + $q + $q + 'C:\drawbread\bang_pc\bang_pc.ps1' + $q + $q + $q + ', 0, False' + "`r`n"
[IO.File]::WriteAllText($vbsPath, $vbs, [Text.Encoding]::ASCII)
$log += 'startup ' + $vbsPath
$ws = New-Object -ComObject WScript.Shell
if ($chrome) {
  foreach ($p in @((Join-Path $startup '빵을그리다 방송실 받기.lnk'), (Join-Path $desk '빵을그리다 방송실 받기.lnk'))) {
    try { $l = $ws.CreateShortcut($p); $l.TargetPath = $chrome; $l.Arguments = $APPARGS; $l.Description = '빵을그리다 방송실 받기 (사무실 PC, 보기 전용)'; $l.IconLocation = "$dir\bang_recv.ico,0"; if ($p -like ($startup + '*')) { $l.WindowStyle = 7 }; $l.Save(); $log += 'shortcut ' + $p + ' id ' + [InstHelp]::LnkId($p, $APPID) } catch { $log += 'shortcut err ' + $_.Exception.Message }
  }
}
$pin = Join-Path $env:APPDATA 'Microsoft\Internet Explorer\Quick Launch\User Pinned\TaskBar'
if (Test-Path $pin) { Get-ChildItem $pin -Filter *.lnk | ForEach-Object { try { $pl = $ws.CreateShortcut($_.FullName); if ($pl.Arguments -like '*bang.html*') { $pl.IconLocation = "$dir\bang_recv.ico,0"; $pl.Save(); $log += 'pinned ' + $_.Name + ' id ' + [InstHelp]::LnkId($_.FullName, $APPID) } } catch { $log += 'pin err ' + $_.Exception.Message } } }
try { Start-Process -FilePath "$env:SystemRoot\System32\ie4uinit.exe" -ArgumentList '-show' -WindowStyle Hidden } catch {}Start-Process -FilePath 'wscript.exe' -ArgumentList ($q + $vbsPath + $q)
$bw = [InstHelp]::BangWindows(); $log += 'bang windows ' + $bw
if ($chrome -and $bw -eq 0) { $dl = Join-Path $desk '빵을그리다 방송실 받기.lnk'; if (Test-Path $dl) { Start-Process -FilePath $dl } else { Start-Process -FilePath $chrome -ArgumentList $APPARGS } }
Start-Sleep -Seconds 6
$run = @(Get-WmiObject Win32_Process -Filter "Name='powershell.exe'" | Where-Object { $_.CommandLine -like '*bang_pc.ps1*' }).Count
$log += 'helper running ' + $run
$log | Out-File $res -Encoding UTF8
if (-not $chrome) { $null = $ws.Popup("크롬을 찾지 못했어요. 크롬을 먼저 설치한 뒤 다시 실행해 주세요.", 30, '빵을그리다 방송실', 48) }
elseif ($run -ge 1) { $null = $ws.Popup("빵을그리다 방송실 받기 설치 완료! (v005 · 평소엔 작업표시줄에 조용히, 방송 올 때만 맨 앞)`n`n1. 방금 뜬 방송 창에 받는 번호를 한 번만 넣어 주세요.`n2. 그다음 창을 아래로 내려 두면 됩니다(닫지 마세요).`n3. 방송이 오면 맨 앞에 크게 뜨고, 3번 읽은 뒤 저절로 닫혀요(「닫기」는 이 PC에서만).", 30, '빵을그리다 방송실', 64) }
else { $null = $ws.Popup("설치는 했지만 도우미가 아직 안 보입니다. 상무님께 알려 주세요.`n기록: $res", 30, '빵을그리다 방송실', 48) }
