# 一行命令安装 4 主题合一版 Antigravity 开机动画（Windows 10/11）：
#   [Net.ServicePointManager]::SecurityProtocol='Tls12'; irm https://raw.githubusercontent.com/WenNinghan/antigravity-boot-animations/main/web-install.ps1 | iex
# 默认安装到剩余空间最大的非系统盘（如 D:\AIBootAnimations），也可提前设置 $env:AGBA_DIR = 'E:\Apps'。
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

$rawBase = 'https://raw.githubusercontent.com/WenNinghan/antigravity-boot-animations/main'
function Test-Writable([string]$p) {
  try {
    New-Item -ItemType Directory -Force -Path $p | Out-Null
    $f = Join-Path $p ('.w' + [guid]::NewGuid().ToString('N'))
    [IO.File]::WriteAllText($f, '')
    Remove-Item $f -Force
    return $true
  } catch { return $false }
}

$dir = $env:AGBA_DIR
if (-not $dir) {
  $disks = @(Get-CimInstance Win32_LogicalDisk -Filter 'DriveType=3' -ErrorAction SilentlyContinue |
    Where-Object { $_.DeviceID -ne $env:SystemDrive -and $_.FreeSpace -gt 1GB } |
    Sort-Object FreeSpace -Descending)
  foreach ($d in $disks) {
    $p = "$($d.DeviceID)\AIBootAnimations"
    if (Test-Writable $p) { $dir = $p; break }
  }
  if (-not $dir) { $dir = "$env:LOCALAPPDATA\Programs" }
}

$tmp = Join-Path $dir ('.agba-src-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Force -Path "$tmp\src" | Out-Null

try {
  Write-Host "正在拉取安装脚本与源码 -> $dir ..."
  Invoke-WebRequest -UseBasicParsing -Uri "$rawBase/src/AntigravityBootAnimation.cs" -OutFile "$tmp\src\AntigravityBootAnimation.cs"
  Invoke-WebRequest -UseBasicParsing -Uri "$rawBase/build.ps1" -OutFile "$tmp\build.ps1"
  Invoke-WebRequest -UseBasicParsing -Uri "$rawBase/install.ps1" -OutFile "$tmp\install.ps1"
  Invoke-WebRequest -UseBasicParsing -Uri "$rawBase/uninstall.ps1" -OutFile "$tmp\uninstall.ps1"

  & powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$tmp\install.ps1" -Dir $dir
} finally {
  Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue
}
