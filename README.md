<p align="center">
  <img src="assets/AppIcon.png" width="112" height="112" alt="双城时钟 DualClock 图标" />
</p>

<h1 align="center">双城时钟 (DualClock)</h1>

<p align="center">
  一款极简、原生的 macOS 桌面双城时钟与实时时差换算小组件。<br/>
  纯 Swift + SwiftUI + AppKit 构建，零第三方依赖，编译后仅 ~700 KB。
</p>

---

## 为什么做这个小工具？

macOS 自带的时钟和世界时钟小组件通常只显示单一时间或简单的 `+16HRS` 时差偏移，身处跨时区城市（例如洛杉矶 ↔ 上海）时，每次约会议或联系国内同事都要心算跨天和夏令时。

**双城时钟**让你在桌面和顶部菜单栏一眼同时看到两地精确时间，还能通过时间滑块或日期选择器直接「选当地时间，看目标城市对应时间」。

## 核心功能

- **两地实时对照**：并排显示「当地」与「目标」城市的精确时间、星期、日期、时区缩写和昼夜状态（清晨 / 上午 / 下午 / 傍晚 / 深夜），自动处理夏令时 / 冬令时（如 PST / PDT）。
- **直观跨天标注**：用彩色标签直接标出 `同一天` / `明天 +1天` / `昨天 -1天`，跨日期变更线不再算错。
- **交互式时间换算**：
  - 拖动 24 小时滑块、点击 `前一天 / -1h / +1h / 后一天` 或「精确选时间」，自由指定当地任意时刻，目标城市同步换算；
  - 一键「回到现在」恢复实时走时。
- **20+ 全球常用城市**：内置洛杉矶、上海、北京、香港、台北、纽约、伦敦、东京、新加坡、悉尼等城市，支持中英文搜索与一键互换两地。
- **顶栏 + Dock + 桌面无缝协作**：
  - 顶部菜单栏常驻实时双城时间（`LA 01:40 · SH 17:40`），**左键单击**一键展开/收起桌面卡片，**右键单击**打开设置菜单；
  - 支持 **中 / 英（中文 / English）界面一键实时切换**，方便海内外用户使用；
  - 支持 **悬浮置顶** 与 **贴在桌面（不遮挡工作窗口）** 一键切换；
  - 支持 **35% ~ 100% 窗口透明度** 无级调节与快捷档位，自动记忆位置和偏好设置。

## 系统要求

- macOS 13.0 (Ventura) 及以上
- 已安装 Xcode Command Line Tools（`xcode-select --install`）

## 快速编译与安装

```bash
git clone https://github.com/bozman321/dual-clock-macos.git
cd dual-clock-macos

# 1. 编译原生 .app 并生成图标
./build.sh

# 2. 安装到 /Applications、固定到 Dock 栏并启动
./install_and_pin.sh
```

如果只想本地试运行而不安装到 `/Applications`：

```bash
./build.sh
open dist/双城时钟.app
```

## 项目结构

```text
.
├── Sources/
│   ├── CityModel.swift        # 城市预设、时区与跨天/时差计算
│   ├── ClockStore.swift       # 状态管理、实时定时器与 UserDefaults 持久化
│   ├── FloatingPanel.swift    # 无边框毛玻璃悬浮窗与贴桌面层级控制
│   ├── ContentView.swift      # SwiftUI 主界面、时间换算滑块、城市/透明度浮层
│   ├── AppDelegate.swift      # 顶部菜单栏、Dock 交互与窗口生命周期
│   └── main.swift             # 应用入口
├── generate_icon.swift        # CoreGraphics 原生 .icns 图标生成器
├── build.sh                   # 零依赖一键编译脚本
└── install_and_pin.sh         # 安装到 /Applications 并固定到 Dock
```

## License

[MIT](LICENSE)
