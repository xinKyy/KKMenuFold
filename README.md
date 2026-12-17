<div align="center">
  <img src="docs/images/icon.png" width="88" alt="">
  <h1>KKMenuFold</h1>
  <p><strong>菜单栏挤到刘海后面了？按 ⌃ ⌥ M，在下一行翻页找图标。</strong></p>
  <p>macOS 14+ · SwiftUI + AppKit · 无需录屏 · <a href="README.en.md">English</a></p>
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/images/pager-dark.png">
    <img src="docs/images/pager-light.png" width="760" alt="分页栏的第一页，显示七个带名称的菜单栏图标和右侧的下一页按钮">
  </picture>
</div>

KKMenuFold 在系统菜单栏下方打开一行可翻页的图标。即使原来的菜单栏放不下，你也可以按名称找到应用，直接点开它的菜单。平时，把不常用的图标放在分隔线左边，一次收起。

## 快速开始

需要 macOS 14 或更高版本，以及包含 macOS SDK 的 Swift 6 工具链。实测环境为 macOS 26.4.1、Apple 芯片 Mac、内置刘海屏和外接显示器。

```sh
git clone https://github.com/xinKyy/KKMenuFold.git
cd KKMenuFold
./build.sh
open build
```

将 `KKMenuFold.app` 拖入「应用程序」并打开。第一次使用分页栏时，在「系统设置 → 隐私与安全性 → 辅助功能」中允许 **KKMenuFold**，再点菜单栏的向下箭头。只使用分隔线折叠图标时无需这项权限。

## 常用操作

| 想做什么 | 操作 |
| --- | --- |
| 浏览图标 | 点菜单栏的 **⌄** 或按 <kbd>⌃</kbd> <kbd>⌥</kbd> <kbd>M</kbd> |
| 上一页、下一页 | 滚动鼠标、轻扫触控板、点两侧箭头，或按 <kbd>←</kbd> <kbd>→</kbd>。每页最多 7 项 |
| 打开菜单 | 点分页栏里的图标。按住 <kbd>⌥</kbd> 点按可尝试切换到对应应用 |
| 收起或展开 | 按住 <kbd>⌥</kbd> 点菜单栏的 **⌄** |
| 调整分组 | 展开后按住 <kbd>⌘</kbd> 拖动竖线或图标。把 **⌄** 留在竖线右边 |
| 打开设置 | 右键点 **⌄**。找不到箭头时，从访达再次打开应用，点「重置位置」 |
| 关闭分页栏 | 按 <kbd>Esc</kbd> |

## 展开与收起

<p align="center">
  <img src="docs/images/settings-light.png" width="47%" alt="浅色模式，图标展开，可设置自动收起、紧凑间距和登录启动">
  <img src="docs/images/settings-dark.png" width="47%" alt="深色模式，左侧图标收起，右侧常用图标保留">
</p>

分页栏截图使用示例项目。设置窗口上方的示意图会随展开和收起切换。可选 5、10、30 或 60 秒后自动收起，浏览分页栏时暂停计时。

## 权限与限制

- **辅助功能**用于读取应用公开的菜单栏项目，并在点按时触发其菜单。分页栏显示应用图标和系统符号。KKMenuFold 不录屏、不联网，不保存图标浏览历史。
- **应用兼容性**取决于各应用支持的辅助功能操作。未公开的项目无法列出，部分菜单可能在另一块屏幕上打开。新启动的应用可以用分页栏右上角的刷新按钮重新读取。
- **紧凑间距**会在确认后修改本机当前用户的菜单栏间距，部分图标需重新登录才会更新。退出应用后间距仍然生效。卸载前请点「恢复原间距」并关闭「登录时启动」。
- **签名与更新**默认本地构建使用临时签名，重新编译可能需要重新授权。频繁更新时建议先配置[固定签名](docs/development.md)。折叠和间距依赖系统菜单栏布局，尚未验证 macOS 27。

[构建、签名与测试](docs/development.md) · [反馈问题](https://github.com/xinKyy/KKMenuFold/issues)
