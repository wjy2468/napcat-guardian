<#
  restart_napcat.ps1 —— 强制"完整重启" NapCat（杀 QQ 进程 + 重新注入 DLL）。

  为什么不再用 taskkill /f /im QQ.exe：
    那条命令会把你在桌面上登录的个人 QQ 一起杀掉（还得重新扫码登录），
    而 guardian.ps1 的 Launch-NapCat 知道该结束哪一棵进程树、该用哪个 UIN 重新登录。
    所以这里改成"投递一个 flag 文件"，让看护自己去做完整重启 —— 单一实现，不会跑偏。

  用法：
    powershell -ExecutionPolicy Bypass -File D:\napcat\restart_napcat.ps1

  退出码：0 = 重启完成且已在线；1 = 超时；2 = 看护没在跑（flag 没人消费）。
#>
param(
    [int]$TimeoutSec = 420
)

$ErrorActionPreference = 'Stop'

$NAPCAT_HOME   = 'D:\napcat'
$forceFlag     = Join-Path $NAPCAT_HOME 'force-relaunch.flag'
$heartbeatFile = Join-Path $NAPCAT_HOME 'guardian.heartbeat'
$guardianLog   = Join-Path $NAPCAT_HOME 'guardian.log'
$ownLog        = Join-Path $NAPCAT_HOME 'restart.log'

function Log([string]$msg, [string]$color = 'Gray') {
    $line = '[{0}] {1}' -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'), $msg
    try { Add-Content -Path $ownLog -Value $line -Encoding UTF8 } catch { }
    Write-Host $line -ForegroundColor $color
}

# ---- 1) 确认看护还在（flag 只在它扫描时才有效） ----
$alive = $false
if (Test-Path $heartbeatFile) {
    try {
        $raw = (Get-Content $heartbeatFile -Raw -ErrorAction Stop).Trim()
        $ts = [DateTime]::Parse(($raw -split '\|')[-1])
        $ageSec = [int]((Get-Date) - $ts).TotalSeconds
        $alive = $ageSec -lt 180
        Log "看护心跳：${ageSec}s 前（$raw）" $(if ($alive) { 'DarkGray' } else { 'Yellow' })
    } catch { Log "心跳文件读不出来：$($_.Exception.Message)" 'Yellow' }
}
if (-not $alive) {
    Log '看护似乎没在运行，没人会消费 force-relaunch.flag。' 'Red'
    Log '先确认计划任务 NapCatGuardian 在跑：Get-ScheduledTask NapCatGuardian' 'Red'
    exit 2
}

# ---- 2) 记录日志位置，然后投递 flag ----
$startAt = 0
if (Test-Path $guardianLog) { $startAt = (Get-Item $guardianLog).Length }
Remove-Item $forceFlag -Force -ErrorAction SilentlyContinue
New-Item -ItemType File -Path $forceFlag -Force | Out-Null
Log '已投递 force-relaunch.flag，等待看护做完整重启…' 'Cyan'

# ---- 3) 等结果：从看护日志里读 "forced relaunch: xxx" ----
$deadline = (Get-Date).AddSeconds($TimeoutSec)
$result = $null
while ((Get-Date) -lt $deadline) {
    Start-Sleep -Seconds 3
    if (-not (Test-Path $guardianLog)) { continue }
    $fs = $null
    try {
        $fs = [IO.File]::Open($guardianLog, 'Open', 'Read', 'ReadWrite')
        if ((Get-Item $guardianLog).Length -le $startAt) { continue }
        [void]$fs.Seek($startAt, 'Begin')
        $sr = New-Object IO.StreamReader($fs)
        $chunk = $sr.ReadToEnd()
        $sr.Dispose()
    } catch { if ($fs) { $fs.Dispose() }; continue }
    finally { if ($fs -and -not $fs.SafeFileHandle.IsClosed) { $fs.Dispose() } }

    $m = [regex]::Matches($chunk, 'forced relaunch:\s*(.+)')
    if ($m.Count -gt 0) { $result = $m[$m.Count - 1].Groups[1].Value.Trim(); break }
    if ($chunk -match 'force relaunch requested') { Log '看护已接手，正在重启…' 'DarkGray' }
}

if (-not $result) {
    Log "等待 ${TimeoutSec}s 仍没看到结果，看护日志尾部：" 'Red'
    if (Test-Path $guardianLog) { Get-Content $guardianLog -Tail 15 | ForEach-Object { Write-Host "    $_" } }
    exit 1
}

Log "看护返回：$result" $(if ($result -match 'online') { 'Green' } else { 'Yellow' })
if ($result -match 'online') { exit 0 }
if ($result -match 'scan') { Log '需要扫码：打开 qrsync 页面（或托盘二维码）扫一下。' 'Yellow' }
exit 1
