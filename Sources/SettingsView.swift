import SwiftUI

struct SettingsView: View {
    @ObservedObject var model: Controller
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private let accent = Color(red: 0.13, green: 0.39, blue: 0.89)

    var body: some View {
        VStack(spacing: 18) {
            HStack(spacing: 10) {
                Image(nsImage: NSApp.applicationIconImage).resizable().frame(width: 50, height: 50)
                VStack(alignment: .leading, spacing: 3) {
                    Text("KKMenuFold").font(.system(size: 21, weight: .bold, design: .rounded))
                    Text(model.folded ? "左侧图标已收起" : "菜单栏已展开").foregroundStyle(.secondary)
                }
                Spacer()
                Button(action: model.togglePager) {
                    Label("浏览图标", systemImage: "rectangle.split.3x1")
                        .fontWeight(.medium).padding(.horizontal, 4)
                }
                .keyboardShortcut("m", modifiers: [.control, .option])
                .controlSize(.large).buttonStyle(.borderedProminent).tint(accent)
            }
            VStack(alignment: .leading, spacing: 12) {
                diagram
                VStack(alignment: .leading, spacing: 5) {
                    Text("点菜单栏的 ⌄ 打开图标分页").fontWeight(.semibold)
                    Text("滚动鼠标、轻扫触控板或点左右箭头翻页。点图标打开菜单。\n按住 ⌥ 点菜单栏的 ⌄ 切换折叠，右键点它打开设置。")
                        .foregroundStyle(.secondary).lineSpacing(3).fixedSize(horizontal: false, vertical: true)
                }.padding(.horizontal, 3)
            }
            VStack(spacing: 0) {
                row("menubar.rectangle", "原菜单栏") {
                    Button(model.folded ? "展开并整理" : "收起左侧图标", action: model.toggleFold)
                        .help("展开后按住 ⌘ 拖动竖线，竖线左边的图标会一起收起")
                }
                Divider()
                row("timer", "展开后自动收起") {
                    Picker("自动收起", selection: $model.delay) {
                        Text("从不").tag(0)
                        ForEach([5, 10, 30, 60], id: \.self) { seconds in
                            Text("\(seconds) 秒").tag(seconds)
                        }
                    }.labelsHidden().frame(width: 104)
                }
                Divider()
                row("keyboard", "全局快捷键") {
                    if model.shortcutReady {
                        HStack(spacing: 4) {
                            ForEach(["⌃", "⌥", "M"], id: \.self) { key in
                                Text(key).font(.system(size: 13, weight: .medium))
                                    .frame(width: 25, height: 22)
                                    .background(.quaternary, in: RoundedRectangle(cornerRadius: 5))
                            }
                        }.accessibilityElement(children: .ignore).accessibilityLabel("Control Option M")
                    } else {
                        Text("快捷键不可用").foregroundStyle(.secondary)
                    }
                }
                Divider()
                row("arrow.left.and.right", "菜单栏图标间距") {
                    Button(model.compact ? "恢复原间距…" : "使用紧凑间距…", action: model.changeSpacing)
                }
                Divider()
                row("power", "登录时启动") {
                    Toggle("登录时启动", isOn: Binding(get: { model.loginEnabled }, set: { model.toggleLogin($0) }))
                        .labelsHidden().toggleStyle(.switch).controlSize(.small)
                }
            }
            .padding(.horizontal, 14).padding(.vertical, 2)
            .background(.background, in: RoundedRectangle(cornerRadius: 15))
            .overlay(RoundedRectangle(cornerRadius: 15).stroke(.quaternary, lineWidth: 1))
            HStack {
                Button("重置位置", action: model.resetPositions)
                    .help("把 KKMenuFold 的箭头和竖线放回初始位置")
                Button("系统菜单栏设置…") {
                    if let url = URL(string: "x-apple.systempreferences:com.apple.ControlCenter-Settings.extension") {
                        NSWorkspace.shared.open(url)
                    }
                }
                Spacer()
                Button("退出 KKMenuFold") { NSApp.terminate(nil) }.keyboardShortcut("q")
            }.controlSize(.small)
        }
        .padding(.horizontal, 24).padding(.bottom, 22).padding(.top, 12)
        .frame(width: 448).fixedSize(horizontal: true, vertical: true)
        .background(Color(nsColor: .windowBackgroundColor))
    }

    private func row<Control: View>(_ symbol: String, _ title: String,
                                     @ViewBuilder control: () -> Control) -> some View {
        HStack(spacing: 10) {
            Image(systemName: symbol).foregroundStyle(.secondary).frame(width: 18)
            Text(title)
            Spacer()
            control()
        }.frame(height: 43)
    }

    private var diagram: some View {
        HStack(spacing: 14) {
            if !model.folded {
                HStack(spacing: 14) {
                    Image(systemName: "cloud.fill")
                    Image(systemName: "headphones")
                    Image(systemName: "bell.fill")
                }
                .foregroundStyle(Color(red: 0.51, green: 0.98, blue: 0.86))
                .padding(.horizontal, 13).frame(height: 32)
                .background(.white.opacity(0.12), in: Capsule())
                .transition(.opacity.combined(with: .offset(x: 16)))
                Capsule().fill(.white).frame(width: 2, height: 21)
            } else {
                Text("已收起").font(.system(size: 12, weight: .medium)).foregroundStyle(.white.opacity(0.8))
                Spacer()
            }
            Image(systemName: "wifi")
            Image(systemName: "battery.75percent")
            Image(systemName: "chevron.down")
                .fontWeight(.bold).frame(width: 26, height: 26)
                .background(.white.opacity(0.2), in: Circle())
            Image(systemName: "switch.2")
            Text("9:41").font(.system(size: 14, weight: .semibold, design: .rounded))
        }
        .font(.system(size: 15, weight: .medium)).foregroundStyle(.white)
        .padding(.horizontal, 20).frame(maxWidth: .infinity).frame(height: 70)
        .background(LinearGradient(colors: [Color(red: 0.09, green: 0.18, blue: 0.38), accent],
                                   startPoint: .topLeading, endPoint: .bottomTrailing),
                    in: RoundedRectangle(cornerRadius: 16))
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.23), value: model.folded)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("菜单栏示意图")
    }
}
