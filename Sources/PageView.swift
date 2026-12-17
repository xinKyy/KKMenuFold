import SwiftUI

struct PageView: View {
    @ObservedObject var model: Pager
    @State private var hover: String?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(spacing: 6) {
            HStack(spacing: 10) {
                Text("菜单栏图标").fontWeight(.semibold)
                if model.authorized && !model.loading && !model.items.isEmpty {
                    Text("\(model.page + 1) / \(model.count) 页  ·  共 \(model.items.count) 项")
                        .monospacedDigit().foregroundStyle(.secondary)
                }
                Spacer()
                Button("刷新", systemImage: "arrow.clockwise", action: model.reload)
                    .disabled(model.loading).help("重新读取菜单栏图标")
                Button("设置", systemImage: "gearshape") {
                    model.hide()
                    model.onSettings?()
                }
                Button("关闭", systemImage: "xmark", action: model.hide)
            }
            .font(.system(size: 12)).buttonStyle(.borderless).labelStyle(.iconOnly)
            .padding(.horizontal, 7)
            if let failed = model.failure {
                HStack {
                    Text("无法打开「\(failed.name)」的菜单。")
                    Button("打开应用") { model.openApp(failed) }
                    Button("返回", action: model.reload)
                }.frame(maxHeight: .infinity)
            } else if !model.authorized {
                HStack(spacing: 14) {
                    Image(systemName: "hand.raised.fill").font(.title2).foregroundStyle(.blue)
                    VStack(alignment: .leading, spacing: 4) {
                        Text("请在「辅助功能」中允许 KKMenuFold").fontWeight(.semibold)
                        Text("用于列出和点按被挡住的图标。授权后再点菜单栏箭头。")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                    Button("打开系统设置…", action: model.requestPermission).buttonStyle(.borderedProminent)
                }.frame(maxHeight: .infinity)
            } else if model.loading {
                HStack { ProgressView().controlSize(.small); Text("正在读取菜单栏…") }
                    .frame(maxHeight: .infinity)
            } else if model.items.isEmpty {
                HStack {
                    Text("没有读取到菜单栏图标")
                    Button("重新读取", action: model.reload)
                }.frame(maxHeight: .infinity)
            } else {
                HStack(spacing: 4) {
                    navigation("上一页", "chevron.left", -1, model.page == 0)
                    HStack(spacing: 2) {
                        ForEach(model.visible) { item in
                            Button {
                                model.activate(item)
                            } label: {
                                VStack(spacing: 4) {
                                    icon(item).frame(width: 32, height: 32)
                                    Text(item.name).font(.system(size: 11)).lineLimit(1).truncationMode(.middle)
                                }
                                .frame(width: 64, height: 62)
                                .background(hover == item.id ? Color.accentColor.opacity(0.17) : .clear,
                                            in: RoundedRectangle(cornerRadius: 10))
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain).accessibilityLabel(item.name)
                            .help(item.detail + "\n点按打开菜单，⌥ 点按切换到应用")
                            .onHover { inside in
                                if inside { hover = item.id } else if hover == item.id { hover = nil }
                            }
                        }
                    }
                    .frame(width: 460, alignment: .leading)
                    .id(model.page)
                    .transition(.opacity)
                    .animation(reduceMotion ? nil : .easeOut(duration: 0.12), value: model.page)
                    navigation("下一页", "chevron.right", 1, model.page == model.count - 1)
                }.frame(maxHeight: .infinity)
            }
        }
        .padding(.horizontal, 12).padding(.vertical, 11)
        .frame(width: 552, height: 112)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 18).stroke(.quaternary))
    }

    private func navigation(_ title: String, _ image: String, _ delta: Int, _ disabled: Bool) -> some View {
        Button { model.move(delta) } label: {
            Image(systemName: image).font(.system(size: 15, weight: .semibold))
                .frame(width: 28, height: 48).contentShape(Rectangle())
        }
        .buttonStyle(.plain).disabled(disabled).opacity(disabled ? 0.25 : 1)
        .help(title).accessibilityLabel(title)
    }

    @ViewBuilder private func icon(_ item: Extra) -> some View {
        if let name = item.symbol {
            Image(systemName: name).font(.system(size: 21))
        } else if let icon = NSRunningApplication(processIdentifier: item.pid)?.icon {
            Image(nsImage: icon).resizable().scaledToFit()
        } else {
            Image(systemName: "app").font(.title2)
        }
    }
}
