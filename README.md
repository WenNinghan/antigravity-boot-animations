# Antigravity Boot Animations（4 主题合一高性能版 · Windows）

> 本仓库基于上游开源项目 [wynneceles/ai-boot-animations](https://github.com/wynneceles/ai-boot-animations)（GPL-3.0）进行深度二开与工程改造：将原本相互独立的 **Gemini / Claude / GPT / DeepSeek** 4 套动画统一整合进 **Google Antigravity** 单个 Windows 浮层程序中，支持在 Antigravity 内**免重启热切换**、**窗口遮挡/熄屏自动暂停省电**与**低开销渲染调度**。

- **零侵入 Antigravity 本体**：外置透明浮层独立进程跟踪 `Antigravity.exe`，不影响自动更新与签名。
- **4 套动画任意切换**：开屏结束后过渡为半透明、支持点击穿透的动态背景，可随时通过托盘菜单或设置窗口即时换皮。
- **合规分发**：本仓库遵循 **GPL-3.0** 仅托管源码与构建安装脚本；4 套原版动画视频素材（**CC BY-NC-ND 4.0**）在安装时直接从原作者 [wynneceles/ai-boot-animations Releases](https://github.com/wynneceles/ai-boot-animations/releases) 拉取。

---

## 一、我们做了哪些核心改动

### 1. 创新改动（功能与交互）

- **4 合 1 多主题引擎（`ThemePreset`）**：在单一程序中内置 `gemini`（✦ 双剑少女）、`claude`（✨ 月下持剑少女）、`gpt`（🌙 星空塔罗龙娘）、`deepseek`（🐟 深海弓手）4 套预设，切换主题时自动联动更新各自独立的开屏渐出时间点（`FadeStartSeconds`）、字幕开关（`ShowSubtitles`）及双语/英文时间轴字幕（`Subtitles`）。
- **双入口实时热切换**：
  - **托盘右键菜单**：顶部新增「动画主题（点击立即切换）」4 项勾选菜单，点击即在当前 Antigravity 窗口生效，无需重启 Antigravity。
  - **设置窗口 2×2 面板**：顶部新增 4 主题单选网格，左键点击托盘图标即可打开，并动态更新托盘悬停提示（`Antigravity 动画 · <主题名>`）及补全「退出程序」菜单项。
- **启动随机轮换模式（`RandomTheme`）**：支持「每次打开 Antigravity 时随机切换主题」，启动检测时扫描本地可用主题目录，多主题共存时自动避开上次已播放的主题，带来每次启动不同的开屏体验。

### 2. 深度性能优化（GPU / CPU / 磁盘 I/O）

相比原版单主题轮询实现，针对长时间作为常驻背景运行做了系统性降耗优化：

- **5 点窗口遮挡检测 + 后台自动暂停（`IsTargetCovered` / `SetAutoPaused`）**：
  - 每 500ms 对 Antigravity 主窗口中心及四个象限共 5 个采样点调用 `GetForegroundWindow` + `WindowFromPoint` + `GetAncestor(GA_ROOT)` 判断是否被其他应用完全遮挡（支持分屏/半遮挡时继续播放）。
  - 当检测到窗口**被完全遮挡**、**最小化/隐藏**或**显示器熄屏**（`GUID_CONSOLE_DISPLAY_STATE == 0`）时，立即暂停底层 `MediaElement` 视频解码并冻结接缝交接，释放 GPU 解码与磁盘 I/O；窗口回到可见或亮屏时优先直接 `Play()` 恢复，避免整套播放器重新销毁重建。
- **消除周期性重建开销与句柄泄漏**：
  - 将 `Dev.RecycleEvery` 从 `10` 调整为 `0`，取消每 10 圈强制销毁重建后台播放器的策略，避免频繁磁盘重读与内存抖动（偶发卡帧交由原有 Watchdog 自愈机制兜底）；并在 `DisposeLoop` 中显式置空 `m.Source = null`，确保媒体句柄彻底释放。
- **渲染管线降帧与降采样**：
  - 在 `App.OnStartup` 中将 WPF `Timeline.DesiredFrameRateProperty` 上限设为 `30` FPS，并在承载视频的 `Grid` 上启用 `RenderOptions.SetBitmapScalingMode(grid, BitmapScalingMode.LowQuality)`，显著降低半透明浮层叠加与窗口缩放时的 DWM/GPU 合成开销。
- **定时器与窗口枚举降频**：
  - 浮层 `Tick` 空闲间隔由 `100ms` 放宽至可见态 `200ms`、隐藏/暂停/自动暂停态 `500ms`（仅在开屏、渐变或接缝交接的 `Busy()` 窗口期内保持 `15ms` 高精度）。
  - 主监听 `App.Watch()` 轮询间隔由 `400ms` 放宽至 `1500ms`，并在 `show != null && show.Active` 时直接短路跳过，消除播放期间无意义的周期性全盘 `EnumWindows` 枚举。

### 3. 环境、架构与合规适配

- **非系统盘优先部署**：安装脚本自动选择剩余空间最大的非系统盘（如 `D:\AIBootAnimations\AntigravityBootAnimation`），下载与解压临时目录也放在目标盘而非 `C:\Temp`，支持通过 `$env:AGBA_DIR` 或 `-Dir` 自定义目录，避免占用系统盘空间。
- **分层资源目录与向后兼容**：素材按 `assets/{gemini,claude,gpt,deepseek}/*.mp4` 隔离存放，公共字体 `LibreBodoni-Italic.ttf` 仅在 `assets/` 根目录保留一份；`Show.Asset()` 优先读取当前主题子目录，若不存在则自动回退到 `assets/` 根目录，兼容用户替换自定义视频。
- **零 SDK 现场编译（严格 C# 5 语法）**：源码严格保持 C# 5 兼容性，直接调用 Windows 10/11 自带 `.NET Framework 4.x` 编译器（`csc.exe`）编译出约 79 KB 原生可执行文件，无需安装 .NET SDK 或 Visual Studio。
- **开源协议合规拆分**：遵循代码 GPL-3.0、素材 CC BY-NC-ND 4.0 的双许可边界——仓库内只包含源码与脚本，不重新分发原视频素材，安装时直接从上游官方 Release 拉取。

---

## 二、快速安装（Windows 10 / 11）

打开 **PowerShell**，运行以下命令（自动拉取源码、从上游下载 4 套动画包并本地编译）：

```powershell
[Net.ServicePointManager]::SecurityProtocol='Tls12'; irm https://raw.githubusercontent.com/WenNinghan/antigravity-boot-animations/main/web-install.ps1 | iex
```

如果想指定安装目录（例如 `E:\Apps`），先设置环境变量再运行：

```powershell
$env:AGBA_DIR = 'E:\Apps'
[Net.ServicePointManager]::SecurityProtocol='Tls12'; irm https://raw.githubusercontent.com/WenNinghan/antigravity-boot-animations/main/web-install.ps1 | iex
```

### 从本地仓库安装或二次编译

```powershell
git clone https://github.com/WenNinghan/antigravity-boot-animations.git
cd antigravity-boot-animations
powershell -ExecutionPolicy Bypass -File .\install.ps1
```

仅编译源码（例如修改 `src\AntigravityBootAnimation.cs` 后）：

```powershell
powershell -ExecutionPolicy Bypass -File .\build.ps1 -Out .\build -SkipAssets
```

---

## 三、使用与配置说明

- **切换主题**：右键右下角托盘图标 → **「动画主题（点击立即切换）」**，或左键点托盘图标打开设置窗口，在顶部 4 个单选按钮间切换。
- **随机主题**：勾选「每次启动随机切换」，每次新启动 Antigravity 都会随机轮换一套动画。
- **即时预览**：Antigravity 已打开时，托盘右键点 **「播放一次开屏动画」** 或 **「开启循环背景」** 即可马上查看效果。
- **配置文件**：`%APPDATA%\AntigravityBootAnimation\config.json`（新增 `"theme"` 与 `"randomTheme"` 字段）。
- **运行日志**：`%LOCALAPPDATA%\AntigravityBootAnimation\log.txt`（可观察自动暂停/恢复与显卡渲染状态）。
- **开机自启提示**：安装脚本会尝试写入 `HKCU:\Software\Microsoft\Windows\CurrentVersion\Run`；若被安全软件拦截，可按 `Win + R` 输入 `shell:startup`，将 `AntigravityBootAnimation.exe` 的快捷方式放入其中。
- **卸载**：托盘右键 → **「卸载 Antigravity 开机动画…」**，或运行安装目录下的 `uninstall.ps1`。

---

## 四、致谢与开源协议

- 原项目与动画设计：[wynneceles/ai-boot-animations](https://github.com/wynneceles/ai-boot-animations)
- 音效与配音来源清单见 [CREDITS.md](CREDITS.md)
- 代码协议：[GNU General Public License v3.0 (GPL-3.0)](LICENSE)，`Copyright (C) 2026 wynneceles`（衍生修改版同样以 GPL-3.0 开源）。
- 动画视频素材版权归原仓库说明及原角色权利人所有（CC BY-NC-ND 4.0，仅供个人非商业学习使用）。

---

**English Summary:** A GPL-3.0 fork of `wynneceles/ai-boot-animations` for Windows 10/11 that unifies all four animations (**Gemini**, **Claude**, **GPT**, **DeepSeek**) into a single `AntigravityBootAnimation.exe` helper for Google Antigravity (`Antigravity.exe`). Features live 4-theme hot-switching (tray menu & 2×2 settings UI), startup random theme rotation, 5-point window occlusion & display-off auto-pause, 30 FPS WPF timeline throttling, `LowQuality` bitmap scaling, and `RecycleEvery = 0` to cut idle GPU/CPU/I/O usage. Video assets are fetched directly from upstream official releases during installation.
