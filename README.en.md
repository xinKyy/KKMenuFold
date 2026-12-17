<div align="center">
  <img src="docs/images/icon.png" width="88" alt="">
  <h1>KKMenuFold</h1>
  <p><strong>Press ⌃ ⌥ M to reach menu bar icons hidden behind the notch.</strong></p>
  <p>macOS 14+ · SwiftUI + AppKit · No screen recording · <a href="README.md">简体中文</a></p>
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/images/pager-dark.png">
    <img src="docs/images/pager-light.png" width="760" alt="The first page of a floating strip with seven labeled menu bar items">
  </picture>
</div>

KKMenuFold puts a second row of icons below the macOS menu bar. Page through the list to open a menu, even when its icon no longer fits on screen. Use the divider to fold a group of less frequently used icons. The app interface is in Simplified Chinese.

## Build and run

Use a Mac with macOS 14 or later and a Swift 6 toolchain with the macOS SDK. Tested on macOS 26.4.1 on Apple silicon with a notched display and an external monitor.

```sh
git clone https://github.com/xinKyy/KKMenuFold.git
cd KKMenuFold
./build.sh
open build
```

Drag `KKMenuFold.app` into Applications and open it. To use the paged strip, enable **KKMenuFold** in **System Settings → Privacy & Security → Accessibility**, then click the down arrow again. Folding alone works without this permission.

## Controls

| Action | Control |
| --- | --- |
| Browse icons | Click **⌄** in the menu bar or press <kbd>Control</kbd> <kbd>Option</kbd> <kbd>M</kbd> |
| Change pages | Scroll, swipe, click the arrows, or press <kbd>←</kbd> or <kbd>→</kbd>. Each page holds up to seven items |
| Open a menu | Click its icon. Option-click to try switching to the app |
| Fold or expand | Option-click **⌄** |
| Choose which icons fold | Expand first, then Command-drag the divider. Icons on its left fold together. Keep **⌄** on its right |
| Settings | Right-click **⌄**. If the arrow is missing, reopen the app in Finder and click 重置位置 to reset its position |
| Dismiss the strip | Press <kbd>Esc</kbd> |

## Expanded and folded

<p align="center">
  <img src="docs/images/settings-light.png" width="47%" alt="Expanded menu bar in light mode">
  <img src="docs/images/settings-dark.png" width="47%" alt="Folded menu bar in dark mode">
</p>

The strip screenshots use sample entries. The diagram in Settings follows the current fold state. Optional auto-fold delays range from 5 to 60 seconds. The timer pauses while the strip is open.

## Privacy and compatibility

- Accessibility lets the app list and press menu bar items. KKMenuFold uses app icons and system symbols. It does not capture the desktop, connect to a server, or store browsing history.
- Some apps do not expose accessible items or support a press action. Menus may appear on another display. Use the refresh button to discover newly launched apps.
- Compact spacing changes the current user’s menu bar settings on this Mac after confirmation. Some changes require logging out and back in. Before uninstalling, restore spacing with 恢复原间距 and turn off 登录时启动 if enabled.
- A default local build uses an ad hoc signature. Rebuilding may require fresh approval. See [development notes](docs/development.md) for persistent signing and tests. Folding and spacing depend on macOS layout behavior. macOS 27 is untested.

[Report an issue](https://github.com/xinKyy/KKMenuFold/issues)
