# 빵을그리다 기기 전원 도우미 a003 (2026-12-14)
# a003: 절전·화면 잠금 명령, 관리 앱에서 「도우미 새 버전」을 누르면 스스로 업데이트(지문 확인 후 교체).
# 관리 앱(기기 전원 관리)에서 누른 명령을 15초마다 받아 실행한다: 화면 끄기/켜기, 다시 시작, 끄기, 취소, 다른 기기 깨우기(Wake-on-LAN).
# 앱에서 정한 매일 자동 켜고 끄기(루틴)도 이 기기 시계로 지킨다. 누가 쓰고 있으면(5분 안에 터치) 끄기를 미룬다.
# 윈도우 7(PowerShell 2.0)과 윈도우 10 모두 동작.
$ErrorActionPreference = 'Continue'
$AVER = 'a003'
$UPD_URL = 'https://lee1812-oss.github.io/pos/device_agent.ps1'
$script:restartSelf = 0
$dir = 'C:\drawbread\device_agent'
$cfgF = "$dir\agent_config.txt"; $logF = "$dir\agent_log.txt"; $doneF = "$dir\sched_done.txt"
function Log($m) { try { if ((Test-Path $logF) -and (Get-Item $logF).Length -gt 200KB) { $k = Get-Content $logF | Select-Object -Last 300; Set-Content $logF $k -Encoding UTF8 }; Add-Content $logF ((Get-Date -Format 'MM-dd HH:mm:ss') + ' ' + $m) -Encoding UTF8 } catch { } }

$mx = New-Object Threading.Mutex($false, 'Global\drawbread_device_agent')
if (-not $mx.WaitOne(0)) { exit }

$cfg = @{}
foreach ($ln in [IO.File]::ReadAllLines($cfgF)) { $i = $ln.IndexOf('='); if ($i -gt 0) { $cfg[$ln.Substring(0, $i).Trim()] = $ln.Substring($i + 1).Trim() } }
$api = $cfg['api']; $dev = $cfg['dev']; $key = $cfg['key']
$every = 15; if ($cfg['every']) { $every = [int]$cfg['every'] }

Add-Type @"
using System; using System.Runtime.InteropServices;
public class DA {
  [DllImport("user32.dll")] public static extern bool PostMessage(IntPtr h, uint m, IntPtr w, IntPtr l);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f, int dx, int dy, uint d, IntPtr e);
  [DllImport("kernel32.dll")] public static extern uint SetThreadExecutionState(uint f);
  [StructLayout(LayoutKind.Sequential)] public struct LII { public uint cbSize; public uint dwTime; }
  [DllImport("user32.dll")] public static extern bool GetLastInputInfo(ref LII p);
  public static uint IdleMs() { LII l = new LII(); l.cbSize = (uint)Marshal.SizeOf(l); GetLastInputInfo(ref l); return unchecked((uint)Environment.TickCount - l.dwTime); }
  public static void Off() { PostMessage(new IntPtr(0xFFFF), 0x0112, new IntPtr(0xF170), new IntPtr(2)); }
  public static void On() { PostMessage(new IntPtr(0xFFFF), 0x0112, new IntPtr(0xF170), new IntPtr(-1)); mouse_event(1, 1, 0, 0, IntPtr.Zero); System.Threading.Thread.Sleep(60); mouse_event(1, -1, 0, 0, IntPtr.Zero); SetThreadExecutionState(2); }
}
"@

function IdleSec { return [int]([DA]::IdleMs() / 1000) }
$script:net = $null; $script:netAt = [datetime]::MinValue
function NetInfo {
  if ($script:net -and ((Get-Date) - $script:netAt).TotalMinutes -lt 10) { return $script:net }
  $r = @{ ip = ''; mac = ''; mask = '' }
  try {
    $a = Get-WmiObject Win32_NetworkAdapterConfiguration -Filter 'IPEnabled=TRUE' | Where-Object { $_.DefaultIPGateway } | Select-Object -First 1
    if ($a) {
      $r.mac = [string]$a.MACAddress
      for ($i = 0; $i -lt $a.IPAddress.Count; $i++) { if ($a.IPAddress[$i] -match '^\d+\.\d+\.\d+\.\d+$') { $r.ip = $a.IPAddress[$i]; $r.mask = $a.IPSubnet[$i]; break } }
    }
  } catch { }
  $script:net = $r; $script:netAt = Get-Date; return $r
}
$osName = ''; try { $osName = [string](Get-WmiObject Win32_OperatingSystem).Caption } catch { }
function J($s) { return ([string]$s).Replace('\', '\\').Replace('"', '\"') }
function Post($json) {
  $x = New-Object -ComObject Msxml2.ServerXMLHTTP.6.0
  $x.setTimeouts(15000, 15000, 30000, 30000)
  $x.open('POST', $api, $false)
  $x.setRequestHeader('Content-Type', 'text/plain;charset=utf-8')
  $x.send($json)
  return [string]$x.responseText
}

$msgR = '빵을그리다 기기 관리 앱에서 「다시 시작」을 눌렀어요. 1분 뒤 컴퓨터가 다시 시작됩니다.'
$msgS = '빵을그리다 기기 관리 앱에서 「끄기」를 눌렀어요. 1분 뒤 컴퓨터가 꺼집니다.'
$msgT = '빵을그리다 자동 끄기 시간이에요. 1분 뒤 컴퓨터가 꺼집니다.'
function Sd($a) { Start-Process -FilePath "$env:SystemRoot\System32\shutdown.exe" -ArgumentList $a -WindowStyle Hidden }
function Wake($mac) {
  $m = $mac -replace '[:-]', ''; if ($m.Length -ne 12) { return 'badmac' }
  $mb = New-Object byte[] 6; for ($i = 0; $i -lt 6; $i++) { $mb[$i] = [Convert]::ToByte($m.Substring($i * 2, 2), 16) }
  $pk = New-Object byte[] 102; for ($i = 0; $i -lt 6; $i++) { $pk[$i] = 255 }
  for ($j = 1; $j -le 16; $j++) { [Array]::Copy($mb, 0, $pk, $j * 6, 6) }
  $targets = @('255.255.255.255')
  $n = NetInfo
  if ($n.ip -and $n.mask) {
    try { $ib = ([Net.IPAddress]::Parse($n.ip)).GetAddressBytes(); $kb = ([Net.IPAddress]::Parse($n.mask)).GetAddressBytes(); $bb = New-Object byte[] 4; for ($i = 0; $i -lt 4; $i++) { $bb[$i] = [byte](($ib[$i] -band $kb[$i]) -bor (255 -bxor $kb[$i])) }; $targets += ((New-Object Net.IPAddress(, $bb)).ToString()) } catch { }
  }
  $u = New-Object Net.Sockets.UdpClient; $u.EnableBroadcast = $true
  for ($k = 0; $k -lt 3; $k++) { foreach ($t in $targets) { foreach ($p in 9, 7) { try { [void]$u.Send($pk, $pk.Length, $t, $p) } catch { } } }; Start-Sleep -Milliseconds 300 }
  $u.Close(); return 'ok'
}

# 양수 /t 는 윈도우에서 강제 종료를 포함하므로 도우미가 60초를 직접 센다.
$script:pending = $null
function ScheduleSafe($op) {
  $script:pending = @{ op = $op; due = (Get-Date).AddSeconds(60) }
  $notice = '휴대폰 기기 관리에서 종료를 요청했습니다. 1분 뒤 실행합니다. 파일을 저장해 주세요. 휴대폰에서 취소할 수 있습니다. 저장하지 않은 앱은 종료를 막을 수 있습니다.'
  $popup = '$s=New-Object -ComObject WScript.Shell; [void]$s.Popup("' + $notice + '",60,"기기 전원 관리",48)'
  $encoded = [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($popup))
  Start-Process powershell.exe -ArgumentList @('-NoProfile','-WindowStyle','Hidden','-EncodedCommand',$encoded) -WindowStyle Hidden
  return 'pending'
}
function CheckPending {
  if ($script:pending -and (Get-Date) -ge $script:pending.due) {
    $op = $script:pending.op; $script:pending = $null
    if ($op -eq 'sleep') { DoSleep; return }
    if ($op -eq 'restart') { Sd @('/r','/t','0') } else { Sd @('/s','/t','0') }
    Log ('safe request: ' + $op + ' (no force; unsaved apps may block)')
  }
}

function DoSleep {
  Log 'sleep now'
  try { Add-Type -AssemblyName System.Windows.Forms; [void][System.Windows.Forms.Application]::SetSuspendState([System.Windows.Forms.PowerState]::Suspend, $false, $false) } catch { Log ('sleep err: ' + $_.Exception.Message) }
}
function DoLock { Start-Process -FilePath 'rundll32.exe' -ArgumentList 'user32.dll,LockWorkStation'; return 'ok' }
# 도우미 새 버전 받기: 관리 앱이 보낸 SHA-256 지문과 같을 때만 바꾼다.
function SelfUpdate($h) {
  if ($h -notmatch '^[0-9a-f]{64}$') { return 'badarg' }
  try {
    $x = New-Object -ComObject Msxml2.ServerXMLHTTP.6.0
    $x.setTimeouts(15000, 15000, 30000, 60000)
    $x.open('GET', $UPD_URL + '?t=' + [DateTime]::Now.Ticks, $false); $x.send()
    if ($x.status -ne 200) { return ('dl' + $x.status) }
    $b = [byte[]]$x.responseBody
    $sha = [Security.Cryptography.SHA256]::Create()
    $hh = (($sha.ComputeHash($b) | ForEach-Object { $_.ToString('x2') }) -join '')
    if ($hh -ne $h) { return 'hash' }
    $txt = [Text.Encoding]::UTF8.GetString($b)
    if ($txt -notmatch "AVER = 'a\d{3}'") { return 'bad' }
    [IO.File]::WriteAllBytes("$dir\device_agent.new.ps1", $b)
    Copy-Item "$dir\device_agent.ps1" "$dir\device_agent.bak.ps1" -Force
    Copy-Item "$dir\device_agent.new.ps1" "$dir\device_agent.ps1" -Force
    Remove-Item "$dir\device_agent.new.ps1" -Force
    $script:restartSelf = 1
    return 'ok'
  } catch { Log ('update err: ' + $_.Exception.Message); return 'err' }
}
function SelfRestart {
  Log 'updated -> restart agent'
  try { $mx.ReleaseMutex() } catch { }
  $ps = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
  Start-Process -FilePath $ps -ArgumentList '-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File "C:\drawbread\device_agent\device_agent.ps1"' -WindowStyle Hidden
  exit
}

function RunCmd($op, $arg) {
  switch ($op) {
    'screen_off' { [DA]::Off(); return 'ok' }
    'screen_on' { [DA]::On(); return 'ok' }
    'restart' { return (ScheduleSafe 'restart') }
    'shutdown' { return (ScheduleSafe 'shutdown') }
    'cancel' { $script:pending = $null; Sd @('/a'); return 'ok' }
    'wake' { return (Wake $arg) }
    'sleep' { $script:pending = @{ op = 'sleep'; due = (Get-Date).AddSeconds(20) }; return 'pending' }
    'lock' { return (DoLock) }
    'update' { return (SelfUpdate $arg) }
  }
  return 'unknown'
}

# ── 매일 자동 켜고 끄기 ──
$script:sched = @{ on = '-'; off = '-'; shut = '-'; days = '1234567' }
$script:done = @{}; if (Test-Path $doneF) { foreach ($l in [IO.File]::ReadAllLines($doneF)) { if ($l) { $script:done[$l] = 1 } } }
$script:lastOffFire = [datetime]::MinValue; $script:lastReoff = [datetime]::MinValue
function MarkDone($k) { $script:done[$k] = 1; try { $ks = @($script:done.Keys | Sort-Object | Select-Object -Last 40); [IO.File]::WriteAllLines($doneF, [string[]]$ks) } catch { } }
function AtToday($hm) { if ($hm -notmatch '^\d\d:\d\d$') { return $null }; return (Get-Date).Date.AddHours([int]$hm.Substring(0, 2)).AddMinutes([int]$hm.Substring(3, 2)) }
function Dow($d) { $w = [int]$d.DayOfWeek; if ($w -eq 0) { $w = 7 }; return [string]$w }
function CheckSched {
  $now = Get-Date; $idle = IdleSec; $s = $script:sched
  if (-not $s.days.Contains((Dow $now))) { $todayOk = $false } else { $todayOk = $true }
  $ev = @(@('on', 60, 0), @('off', 180, 300), @('shut', 120, 300))
  foreach ($e in $ev) {
    $t = AtToday $s[$e[0]]; if (-not $t) { continue }
    $k = $e[0] + ' ' + $now.ToString('yyyy-MM-dd') + ' ' + $s[$e[0]]
    if ($script:done.ContainsKey($k)) { continue }
    $late = ($now - $t).TotalMinutes
    if ($late -lt 0 -or $late -gt $e[1]) { continue }
    if (-not $todayOk) { MarkDone $k; continue }
    if ($idle -lt $e[2]) { continue }   # 누가 쓰는 중이면 미룸
    if ($e[0] -eq 'on') { [DA]::On(); Log 'routine: screen on' }
    elseif ($e[0] -eq 'off') { [DA]::Off(); $script:lastOffFire = $now; $script:lastReoff = $now; Log 'routine: screen off' }
    else { [void](ScheduleSafe 'shutdown'); Log 'routine: safe shutdown requested' }
    MarkDone $k
  }
  # 밤사이 누가 화면을 깨우고 15분 넘게 안 쓰면 다시 끄기 (끄기 시각 ~ 켜기 시각, 켜기 없으면 06:00까지)
  if (($now - $script:lastOffFire).TotalHours -lt 14 -and $idle -ge 900 -and ($now - $script:lastReoff).TotalMinutes -ge 15) {
    $onT = AtToday $s.on; if (-not $onT) { $onT = $now.Date.AddHours(6) }
    if ($onT -le $script:lastOffFire) { $onT = $onT.AddDays(1) }
    if ($now -lt $onT) { [DA]::Off(); $script:lastReoff = $now }
  }
}

Log ('start ' + $AVER + ' dev=' + $dev + ' ps=' + $PSVersionTable.PSVersion)
$acks = @(); $fail = 0
while ($true) {
  $wait = $every
  try {
    $n = NetInfo
    $up = [int]([Math]::Abs([Environment]::TickCount) / 60000)
    $body = '{"op":"poll","dev":"' + (J $dev) + '","key":"' + (J $key) + '","ver":"' + $AVER + '","host":"' + (J $env:COMPUTERNAME) + '","ip":"' + $n.ip + '","mac":"' + $n.mac + '","idle":' + (IdleSec) + ',"up":' + $up + ',"os":"' + (J $osName) + '","ack":"' + (J ($acks -join ',')) + '"}'
    $r = Post $body
    $acks = @()
    if ($script:restartSelf -eq 2) { SelfRestart }
    if ($fail -gt 0) { Log ('ok again after ' + $fail) }; $fail = 0
    $lines = $r -split "`n"
    if ($lines[0].Trim() -eq 'GONE') {
      Log 'removed in app -> stop and remove startup'
      try { Remove-Item (Join-Path ([Environment]::GetFolderPath('Startup')) 'drawbread_device_agent.vbs') -Force } catch { }
      exit
    }
    if ($lines[0].Trim() -ne 'OK') { Log ('server: ' + $r.Substring(0, [Math]::Min(80, $r.Length))); $wait = 120 }
    else {
      $did = $false
      foreach ($l in $lines) {
        $p = $l.TrimEnd("`r").Split("`t")
        if ($p[0] -eq 'CMD' -and $p.Count -ge 3) {
          $res = 'err'; try { $res = RunCmd $p[2] $p[3] } catch { $res = 'err' }
          Log ('cmd ' + $p[2] + ' ' + $p[3] + ' -> ' + $res)
          $tgt = ''; if ($p.Count -ge 5) { $tgt = $p[4] }
          $acks += ($p[1] + '|' + $res + '|' + $tgt); $did = $true
        } elseif ($p[0] -eq 'SCHED' -and $p.Count -ge 5) {
          $script:sched = @{ on = $p[1]; off = $p[2]; shut = $p[3]; days = $p[4] }
        }
      }
      if ($did) { $wait = 2 }
      if ($script:restartSelf -eq 1) { $script:restartSelf = 2; $wait = 1 }
    }
  } catch {
    $fail++
    if ($fail -le 3 -or ($fail % 40) -eq 0) { Log ('err: ' + $_.Exception.Message) }
    if ($fail -gt 5) { $wait = 60 }
  }
  try { CheckSched; CheckPending } catch { Log ('sched err: ' + $_.Exception.Message) }
  if ($script:pending) { $wait = 2 }
  Start-Sleep -Seconds $wait
}
