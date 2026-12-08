# 一键部署 4 主题合一版 AntigravityBootAnimation（Windows 10/11）
# 默认安装到剩余空间最大的非系统盘（如 D:\AIBootAnimations\AntigravityBootAnimation），也可传入 -Dir 或设置 $env:AGBA_DIR。
# 4 套动画素材包均在安装时直接从原作者 wynneceles/ai-boot-animations 的官方 Release 下载，不修改 Antigravity 本体文件。
param(
  [string]$Dir,
  [switch]$SkipDownload
)
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

$name = 'AntigravityBootAnimation'
function Test-Writable([string]$p) {
  try {
    New-Item -ItemType Directory -Force -Path $p | Out-Null
    $f = Join-Path $p ('.w' + [guid]::NewGuid().ToString('N'))
    [IO.File]::WriteAllText($f, '')
    Remove-Item $f -Force
    return $true
  } catch { return $false }
}

if (-not $Dir) { $Dir = $env:AGBA_DIR }
if (-not $Dir) {
  $disks = @(Get-CimInstance Win32_LogicalDisk -Filter 'DriveType=3' -ErrorAction SilentlyContinue |
    Where-Object { $_.DeviceID -ne $env:SystemDrive -and $_.FreeSpace -gt 1GB } |
    Sort-Object FreeSpace -Descending)
  foreach ($d in $disks) {
    $p = "$($d.DeviceID)\AIBootAnimations"
    if (Test-Writable $p) { $Dir = $p; break }
  }
  if (-not $Dir) { $Dir = "$env:LOCALAPPDATA\Programs" }
}
if (-not (Test-Writable $Dir)) { throw "装不进 $Dir（没有写入权限）" }

$dest = Join-Path $Dir $name
$tmp = Join-Path $Dir ('.agba-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Force -Path $tmp | Out-Null

try {
  Get-Process $name -ErrorAction SilentlyContinue | Stop-Process -Force
  Get-Process $name -ErrorAction SilentlyContinue | Wait-Process -Timeout 10 -ErrorAction SilentlyContinue
  Start-Sleep -Milliseconds 500

  New-Item -ItemType Directory -Force -Path "$dest\assets", "$dest\src" | Out-Null

  if (-not $SkipDownload) {
    $packs = @(
      @{ Key = 'gemini';   Url = 'https://github.com/wynneceles/ai-boot-animations/releases/download/gemini-v1.1.0/AntigravityBootAnimation-Windows.zip'; CopyFonts = $true },
      @{ Key = 'claude';   Url = 'https://github.com/wynneceles/ai-boot-animations/releases/download/v1.2.6/ClaudeBootAnimation-Windows.zip'; CopyFonts = $false },
      @{ Key = 'gpt';      Url = 'https://github.com/wynneceles/ai-boot-animations/releases/download/gpt-v1.2.5/GPTBootAnimation-Windows.zip'; CopyFonts = $false },
      @{ Key = 'deepseek'; Url = 'https://github.com/wynneceles/ai-boot-animations/releases/download/deepseek-v1.0.1/DeepSeekBootAnimation-Windows.zip'; CopyFonts = $false }
    )
    foreach ($p in $packs) {
      $zip = Join-Path $tmp "$($p.Key).zip"
      $ext = Join-Path $tmp $p.Key
      Write-Host "正在下载 $($p.Key) 动画包..."
      Invoke-WebRequest -UseBasicParsing -Uri $p.Url -OutFile $zip
      Expand-Archive -Path $zip -DestinationPath $ext -Force
      $assetsSrc = Get-ChildItem $ext -Directory -Recurse -Filter 'assets' | Select-Object -First 1
      if (-not $assetsSrc) { throw "在 $($p.Key) 压缩包中未找到 assets 目录" }
      $themeDest = Join-Path "$dest\assets" $p.Key
      New-Item -ItemType Directory -Force -Path $themeDest | Out-Null
      Copy-Item (Join-Path $assetsSrc.FullName '*.mp4') $themeDest -Force
      if ($p.CopyFonts) {
        Get-ChildItem $assetsSrc.FullName -File | Where-Object { $_.Extension -ne '.mp4' } | Copy-Item -Destination "$dest\assets\" -Force
      }
    }
  }

  & "$PSScriptRoot\build.ps1" -Out $dest -SkipAssets
  Copy-Item "$PSScriptRoot\src\AntigravityBootAnimation.cs" "$dest\src\" -Force
  Copy-Item "$PSScriptRoot\build.ps1" "$dest\src\" -Force

  try {
    $run = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run'
    if (-not (Test-Path $run)) { New-Item -Path $run -Force | Out-Null }
    Set-ItemProperty -Path $run -Name $name -Value "`"$dest\$name.exe`""
  } catch {
    Write-Warning "写入开机自启注册表失败（可能被安全软件拦截），可按 Win+R 输入 shell:startup 并放入快捷方式。"
  }

  Start-Process "$dest\$name.exe" -ArgumentList '--settings'
  Write-Host ''
  Write-Host "✦ 已完成 4 主题合一版安装：$dest"
  Write-Host '   托盘右键或设置窗口顶部均可一键切换 Gemini / Claude / GPT / DeepSeek 主题。'
} finally {
  Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue
}
