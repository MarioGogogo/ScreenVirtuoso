# ScreenVirtuoso

<div align="center">

![ScreenVirtuoso](./icon-1024.png)

**macOS 屏幕标注与绘图工具**

[![Swift](https://img.shields.io/badge/Swift-5.0-orange.svg)](https://swift.org)
[![macOS](https://img.shields.io/badge/macOS-15.6+-blue.svg)](https://www.apple.com/macos/)
[![License](https://img.shields.io/badge/License-MIT-green.svg)](LICENSE)

</div>

---

## 📋 目录

- [✨ 功能特性](#-功能特性)
- [🚀 快速开始](#-快速开始)
- [⌨️ 快捷键](#️-快捷键)
- [🛠️ 项目结构](#️-项目结构)
- [📦 技术栈](#-技术栈)
- [🤝 贡献指南](#-贡献指南)
- [📄 许可证](#-许可证)

---

## ✨ 功能特性

| 功能 | 描述 |
|------|------|
| 🪟 **透明悬浮窗口** | 全屏透明窗口悬浮于所有应用之上，随时随地开始标注 |
| ✏️ **六大绘图工具** | 矩形、椭圆、直线、箭头、自由画笔、文字输入 |
| 🔄 **编辑/穿透模式** | 一键切换编辑模式与鼠标穿透模式，不影响其他操作 |
| ↩️ **撤销/重做** | 支持最多 50 步历史记录，安心创作 |
| 🎨 **丰富颜色选择** | 预设多种颜色，支持自定义颜色 |
| 📏 **线条粗细调节** | 滑块控制线条粗细，满足不同标注需求 |
| ⌨️ **全局快捷键** | 快速隐藏/显示窗口、切换模式 |
| 🍱 **菜单栏集成** | 菜单栏图标和快捷操作入口 |

---

## 🚀 快速开始

### 环境要求

- macOS 15.6+
- Xcode 15.0+
- Swift 5.0+

### 安装步骤

1. **克隆项目**

```bash
git clone https://github.com/yourusername/ScreenVirtuoso.git
cd ScreenVirtuoso
```

2. **使用 Xcode 打开**

```bash
open ScreenVirtuoso.xcodeproj
```

3. **运行项目**

在 Xcode 中选择目标设备（macOS），然后按 `⌘R` 构建并运行。

---

## ⌨️ 快捷键

| 快捷键 | 功能 |
|--------|------|
| `⌘ + ⇧ + H` | 隐藏标注窗口 |
| `⌘ + ⇧ + S` | 显示标注窗口 |
| `⌘ + ⇧ + M` | 切换编辑/穿透模式 |
| `⌘ + Z` | 撤销 |
| `⌘ + ⇧ + Z` | 重做 |
| `⌘ + ⌫` | 清除所有标注 |

---

## 🛠️ 项目结构

```
ScreenVirtuoso/
├── ScreenVirtuoso/
│   ├── Assets.xcassets/          # 资源文件（图标、颜色）
│   ├── Models/                   # 数据模型层
│   │   ├── AppStateManager.swift # 全局状态管理（单例）
│   │   ├── DrawingShape.swift    # 绘图元素数据模型
│   │   └── HistoryManager.swift  # 撤销/重做历史管理
│   ├── Views/                    # 视图层
│   │   ├── DrawingBoardView.swift      # 主绘制面板
│   │   ├── DrawingCanvasView.swift     # 画布绘制视图
│   │   ├── FloatingToolbar.swift       # 悬浮工具栏
│   │   └── TransparentWindowDelegate.swift # 透明窗口管理
│   └── ScreenVirtuosoApp.swift   # 应用入口
├── ScreenVirtuoso.xcodeproj/     # Xcode 项目配置
└── README.md                     # 项目文档
```

### 核心模块

#### Models（模型层）

- **AppStateManager**: 单例模式管理应用全局状态，包括编辑模式切换
- **DrawingShape**: 定义所有绘图元素的结构体（矩形、椭圆、直线、箭头、画笔、文字）
- **HistoryManager**: 基于 `@MainActor` 的撤销/重做管理器，支持 50 步历史记录

#### Views（视图层）

- **DrawingBoardView**: 主绘制面板，整合工具栏和画布
- **DrawingCanvasView**: 实际渲染绘图元素，支持选中调整大小
- **FloatingToolbar**: 毛玻璃效果的悬浮工具栏，包含所有绘图工具
- **TransparentWindowDelegate**: 透明窗口管理器，支持局部鼠标穿透

---

## 📦 技术栈

| 技术 | 用途 |
|------|------|
| **SwiftUI** | 现代声明式 UI 框架 |
| **Combine** | 响应式编程框架 |
| **CoreGraphics** | 2D 图形绘制 |
| **AppKit** | macOS 原生应用框架 |
| **XcodeGen** | 项目配置管理 |

---

## 🤝 贡献指南

欢迎提交 Issue 和 Pull Request！

1. Fork 本项目
2. 创建特性分支 (`git checkout -b feature/AmazingFeature`)
3. 提交更改 (`git commit -m 'Add some AmazingFeature'`)
4. 推送到分支 (`git push origin feature/AmazingFeature`)
5. 开启 Pull Request

---

## 📄 许可证

本项目采用 MIT License 开源，详情请参阅 [LICENSE](LICENSE) 文件。

---

<div align="center">

**用 ❤️ 制作**

</div>
