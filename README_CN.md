<div align="center">

<img src="Assets/AppIcon-1024.png" width="128" height="128" alt="TouchBar Studio 应用图标" />

# TouchBar Studio

**高密度 macOS Touch Bar 状态栏与所见即所得可视化布局编辑器**

把 MacBook Pro 的 OLED Touch Bar 改造成一块极致紧凑、零黑边割裂的副屏状态仪表盘、媒体控制台与硬件快捷条 —— 纯 Swift 原生编写，配备桌面端拖拽编辑器，关闭窗口即刻释放内存常驻后台。

[![Platform](https://img.shields.io/badge/platform-macOS%2014%2B-000000?style=flat-square&logo=apple&logoColor=white)](https://github.com/383766159/TouchBarStudio)
[![Swift](https://img.shields.io/badge/Swift-5.9%20%2F%206-F05138?style=flat-square&logo=swift&logoColor=white)](https://swift.org)
[![License](https://img.shields.io/badge/license-MIT-3B82F6?style=flat-square)](LICENSE)
[![Build](https://github.com/383766159/TouchBarStudio/actions/workflows/build.yml/badge.svg)](https://github.com/383766159/TouchBarStudio/actions/workflows/build.yml)
[![Release](https://img.shields.io/github/v/release/383766159/TouchBarStudio?style=flat-square&color=22C55E)](https://github.com/383766159/TouchBarStudio/releases)

[English](README.md) · [简体中文](README_CN.md)

</div>

---

## 界面预览

### 所见即所得（WYSIWYG）可视化布局编辑器

顶部 1:1 拟真硬件框实时还原物理 Touch Bar，支持点击选中、左右拖拽排序、复制/微移/删除、空间密度条、一键切换预设、保存自定义预设以及 JSON 配置导入导出 —— 每一次改动都会毫秒级同步到物理 Touch Bar，无需重启。

<p align="center">
  <img src="Assets/screenshots/studio-editor.png" width="900" alt="TouchBar Studio 可视化编辑器实机截图" />
</p>

### 三套内置 OLED 视觉风格

<p align="center">
  <img src="Assets/screenshots/touchbar-styles.jpg" width="900" alt="TouchBar Studio 视觉风格对比" />
</p>

| 视觉风格 | 设计特点 | 适用场景 |
| :--- | :--- | :--- |
| **Bento 胶囊** *(默认)* | 深灰微描边独立模块（`#1D1E22` + 发丝高光边框），紧凑 `5 pt` 间距 | 层次清晰、信息密度最高、日常全能 |
| **无缝 HUD** | 整条暗色玻璃带，`0 pt` 间距 + `1 px` 发丝竖线分隔 | 极简强迫症，宛如原厂硬件仪表 |
| **极简纯黑** | 纯黑 `#000000` 融合 OLED 玻璃底座，克制语义高光 | 极简低干扰、夜间舒适观感 |

---

## 为什么选择 TouchBar Studio？

市面上不少 Touch Bar 工具要么基于 Electron/WebView 占用数百 MB 内存，要么被系统 `NSTouchBar` 默认间距塞满大段死黑空隙，要么连调整组件顺序都要手改 JSON。

**TouchBar Studio** 从底层架构彻底解决这些痛点：

1. **单全宽自定义渲染引擎（`1004–1085 × 30 pt`）**
   实体 Touch Bar 只挂载 1 个全宽 AppKit 画布宿主（`TouchBarCanvasView`），内部由自研弹性布局引擎精确求解每个组件宽度，实现 **97%–100% 空间填满率** 与可控的 `0–10 pt` 间距，彻底消除死黑断层。
2. **CoreGraphics 零子进程微数据可视化**
   充分榨干 `30 pt` 垂直高度：CPU 带 24 点实时滚动折线图、内存带细进度条、双行实时网速（`↓ / ↑`）、通过 `IOKit` 直接读取电池实时充放电功率（`W`）—— **全程不拉起任何外部子进程**。
3. **双层零泄漏低内存架构**
   桌面端可视化编辑器采用 **SwiftUI** 构建，物理 Touch Bar 渲染完全基于 **纯 AppKit**。关闭编辑器窗口后，`AppDelegate` 会主动销毁 SwiftUI 视图树并切回 `.accessory` 菜单栏常驻模式，且只轮询当前画布上实际启用的模块（稳态 CPU 占用约 **0.6%**）。

---

## 内置组件库（10 大模块）

| 分类 | 组件名称 | 功能亮点与交互 |
| :--- | :--- | :--- |
| **系统遥测** | **系统监控** | CPU 占用 + 实时滚动折线图、内存占用 + 进度条、双行实时网速（`↓ / ↑`）；点击直达活动监视器 |
| **系统遥测** | **电池与功率** | 电量百分比、动态充电/低电语义图标、实时充放电功率（`W`，直读 `AppleSmartBattery`） |
| **媒体与硬件** | **正在播放** | 支持 Apple Music、Spotify、网易云音乐、QQ 音乐、汽水音乐、YesPlayMusic、LX Music；右侧全局控制上一曲/播放暂停/下一曲，点歌名切回播放器 |
| **媒体与硬件** | **音量滑块** | 原生 `CoreAudio`，在 Touch Bar 上直接手指左右滑动无级调音量，点喇叭一键静音 |
| **媒体与硬件** | **亮度滑块** | 原生 `DisplayServices`，手指左右滑动实时调屏幕亮度，点太阳图标快速切换高亮/柔和 |
| **效率与快捷** | **快捷按钮组** | 自由勾选组合：截图（剪贴板/桌面/系统截屏工具）、静音、勿扰、一键锁屏（`SACLockScreenImmediate`）、深浅色切换、息屏 |
| **效率与快捷** | **常用 App Dock** | 固定常用 macOS 应用图标，自带运行状态指示点，一点直达或切换 |
| **效率与快捷** | **日期与时间** | 可选日期（`MM/dd`）、星期、秒数（`:ss`）；轻点 Touch Bar 时钟可随时切换是否显示秒数 |
| **效率与快捷** | **自定义脚本** | 按设定间隔（`2–120 秒`）定时执行任意 `zsh` 命令并把首行结果渲染到 Touch Bar（天气、股价、构建状态、番茄钟等），轻点强制刷新 |
| **布局辅助** | **弹性留白** | 关闭「自动铺满」时用于精细划分视觉分组 |

---

## 安装与使用

### 方式一：下载预编译 DMG 安装包（推荐）

1. 前往 [Releases](https://github.com/383766159/TouchBarStudio/releases) 下载最新版 `TouchBarStudio-v2.0.0-arm64.dmg`。
2. 双击打开 DMG，将 **TouchBar Studio.app** 拖入 `/Applications` 文件夹。
3. 由于采用本地自签名（未购买 Apple 开发者公证），首次运行前在终端执行一次解除隔离标记即可：
   ```bash
   xattr -cr /Applications/TouchBarStudio.app
   ```
4. 在应用程序中打开 **TouchBar Studio**。

### 方式二：源码一键编译

环境要求：**macOS 14.0+** 与 **Xcode 命令行工具**（`xcode-select --install`），无任何第三方依赖。

```bash
git clone https://github.com/383766159/TouchBarStudio.git
cd TouchBarStudio

# 编译并直接打开可视化编辑器
make run

# 或编译并直接安装到 /Applications
make install

# 打包可分发的 .dmg 安装镜像
make dmg
```

---

## 配置管理与命令行参数

- **配置文件位置**：`~/Library/Application Support/TouchBarStudio/config.json`
- **开机静默自启动**：通过 `~/Library/LaunchAgents/com.serein.touchbarstudio.plist` 实现，默认附带 `--background` 参数，开机后直接接管 Touch Bar 且不弹出编辑窗口。
- **预设与导入导出**：在编辑器右侧「全局与预设」标签页中，可保存自己的多套命名预设，或一键导出/导入 `.json` 布局分享给朋友。
- **启动参数**：
  - `--background`：静默后台启动（不打开编辑器窗口）。
  - `--snapshot <path.png>`：离屏导出 2× Retina 编辑器实机截图后退出。

---

## 工程结构

```text
TouchBarStudio/
├── Assets/
│   ├── AppIcon-1024.png          # 1024×1024 Apple HIG 圆角矩形矢量主图标
│   ├── AppIcon.icns              # macOS 多分辨率应用图标包
│   └── screenshots/              # 编辑器实机 Retina 截图与视觉风格对比图
├── Sources/
│   ├── TouchBarPrivate.h         # NSTouchBar 系统级 Modal 与 Control Strip 私有声明
│   ├── NativeBridges.swift       # DFRFoundation / DisplayServices / IOKit / CoreAudio 原生桥接
│   ├── LayoutConfig.swift        # 配置模型、自适应铺满算法、预设与持久化
│   ├── MediaController.swift     # MediaRemote + AppleScript + 窗口标题多级媒体探测
│   ├── TouchBarCanvas.swift      # 单全宽画布引擎、CoreGraphics 微图表与 10 个组件实现
│   ├── TouchBarManager.swift     # 全局接管生命周期、休眠/解锁恢复与按需轮询定时器
│   ├── StudioEditorView.swift    # SwiftUI 所见即所得可视化编辑器与检查器
│   ├── AppDelegate.swift         # 菜单栏图标、原生主菜单与零泄漏窗口回收
│   └── main.swift                # 应用入口
├── scripts/
│   ├── generate_icon.swift       # CoreGraphics 可复现矢量图标生成脚本
│   ├── make_icns.sh              # 多分辨率 sips + iconutil 图标打包脚本
│   ├── build.sh                  # 零警告 swiftc 编译 + Info.plist + 签名脚本
│   └── package_dmg.sh            # UDZO DMG 安装包生成脚本
└── Makefile
```

### 实测资源占用（Apple M1 MacBook Pro）

| 指标 | 打开编辑器窗口 | 关闭窗口后台常驻 |
| :--- | :---: | :---: |
| **稳态 CPU 占用** | ~0.6% | < 0.5% |
| **物理内存占用** | ~50 MB | 释放 SwiftUI 视图树，纯 AppKit 极轻常驻 |
| **系统监控子进程数** | 0 | 0 |
| **修改同步延迟** | 毫秒级实时同步 | 毫秒级实时同步 |

---

## 常见问题

- **输入密码、Touch ID 验证或锁屏时 Touch Bar 恢复系统默认了？**
  这是 macOS 的安全保护机制，所有第三方软件都无法在安全输入场景覆盖 Touch Bar。TouchBar Studio 已监听唤醒与解锁通知会自动拉回，也可以在顶部菜单栏点 **「重新拉起 Touch Bar」（`⌘R`）** 立即恢复。
- **如何实现「勿扰模式」按钮一键静默切换？**
  新版 macOS 限制第三方应用直接写入 `DoNotDisturb` 状态。你只需在系统「快捷指令」App 中新建一条名为 **`切换勿扰`**（或 `Toggle DND`）的一步指令（设定专注模式 → 切换），点击 Touch Bar 上的月亮图标时即可自动静默切换；未创建时则会快捷打开专注模式设置页。
- **系统兼容性**：已在 Apple M1 13" MacBook Pro（macOS 27.0.1）实机完整验证，支持 macOS 14.0 及以上带物理 Touch Bar 的 MacBook Pro。

---

## 参与贡献与开源协议

欢迎提交 Issue、建议新组件或直接发起 Pull Request！开发指南与新增组件教程请参阅 [CONTRIBUTING.md](CONTRIBUTING.md)。

本项目基于 [MIT License](LICENSE) 开源。
