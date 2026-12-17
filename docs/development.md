# 构建、签名与测试

## 构建

运行 `./build.sh` 编译当前 Mac 架构的 `build/KKMenuFold.app`。项目使用 Swift 6、AppKit、SwiftUI 和系统框架，无需下载第三方依赖。图标由 `Tools/Icon.swift` 生成。

## 固定签名 / Stable signing

A fresh clone builds ad hoc. To reuse your Apple Development identity, create the ignored file `.signing.local.plist` **before** installing your first build. Set `signer` to the complete name between quotes in the output below and set `team` to your ten-character Apple Developer Team ID. The private key stays in Keychain.

频繁更新时建议固定签名。先运行以下命令，找出钥匙串中有效的 Apple Development 身份。

```sh
security find-identity -v -p codesigning
```

将下面的 `signer` 换成输出中双引号内的完整证书名称，`team` 换成对应的十位团队 ID。证书名称末尾括号中的字符可能和团队 ID 不同。仅在首次配置时运行，已有本地配置请保留原应用标识。

```sh
signer='Apple Development: Your Name (XXXXXXXXXX)'
team='XXXXXXXXXX'
config=.signing.local.plist
if [ ! -e "$config" ]; then
  plutil -create xml1 "$config"
  plutil -insert bundleID -string io.github.xinkyy.KKMenuFold "$config"
  plutil -insert teamID -string "$team" "$config"
  plutil -insert nameSHA256 -string "$(printf '%s\n' "$signer" | shasum -a 256 | awk '{print $1}')" "$config"
fi
./build.sh
```

配置文件保存在本机。脚本会核对证书、团队和应用标识。若个人「应用程序」目录已有使用证书签名的 KKMenuFold，新构建还要通过双方的签名要求校验。找不到已配置的身份时构建会停止。更换签名身份后可能需要在「隐私与安全性 → 辅助功能」重新添加应用。

## 验证

先退出运行中的 KKMenuFold，鼠标移出菜单栏。界面测试需要已登录的 macOS 桌面会话。

| 命令 | 验证内容 |
| --- | --- |
| `./build.sh test` | 折叠和展开、连续十次重置后的占位数量、定时收起、间距备份和恢复、分页 |
| `Tests/pager.sh` | 创建临时菜单栏项目，检查它能否收到辅助功能点击。测试进程需具备辅助功能权限 |
| `Tests/signing.sh old.app new.app` | 两个不同构建能否通过对方的签名要求 |
| `./build.sh screenshots` | 使用示例数据从应用视图生成浅色和深色截图，输出到 `docs/images/` |

普通测试在 `build/` 里生成的图片可能包含本机应用名称，不要将它们提交到仓库。文档截图命令使用独立应用标识，只渲染示例项目和设置界面。
