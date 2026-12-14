import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var store: NoteStore

    private var engineValue: String {
        store.recognitionEngine == "sensevoice" ? "SenseVoice Small" : "苹果本地识别"
    }

    var body: some View {
        List {
            // 语音识别
            Section {
                SettingRow(icon: "character.bubble", title: "识别语言", value: "跟随系统", trailingIcon: "chevron.up.chevron.down")
                    .contentShape(Rectangle())
                    .onTapGesture { }

                NavigationLink {
                    ModelSelectionView()
                } label: {
                    SettingRow(icon: "waveform.path.ecg", title: "转写模型", value: engineValue)
                }
                .buttonStyle(.plain)
            }

            // 在其他设备上使用
            Section(header: Text("在其他设备上使用")) {
                SettingRow(icon: "applewatch", title: "在 Apple Watch 上使用")
                SettingRow(icon: "desktopcomputer", title: "在 Mac 上使用")
            }

            // iCloud 同步
            Section {
                HStack(spacing: 12) {
                    Image(systemName: "icloud")
                        .font(.system(size: 19))
                        .foregroundStyle(Color.iconBlue)
                        .frame(width: 26)
                    Text("iCloud 同步")
                        .font(.system(size: 16))
                        .foregroundStyle(Color.titleInk)
                    Spacer()
                    Toggle("", isOn: Binding(
                        get: { store.iCloudEnabled },
                        set: { store.setCloud($0) }
                    ))
                    .labelsHidden()
                    .tint(Color.iconBlue)
                }
                .padding(.vertical, 4)

                SettingRow(icon: "arrow.triangle.2.circlepath", title: "立即同步", value: "已同步", trailingChevron: false)
            }

            // 通用
            Section {
                SettingRow(icon: "globe", title: "App 语言", value: "跟随系统")
                SettingRow(icon: "paintbrush", title: "主题与外观")
            }

            // 其他
            Section {
                SettingRow(icon: "hand.raised", title: "数据与隐私")
                SettingRow(icon: "envelope", title: "反馈")
                SettingRow(icon: "info.circle", title: "关于 留声笔记")
                SettingRow(icon: "questionmark.circle", title: "再次查看新手引导")
                SettingRow(icon: "square.grid.2x2", title: "更多 App")
            } footer: {
                Text("版本 1.10.7 (202612041205)")
                    .font(.system(size: 12))
                    .foregroundStyle(Color.subtitleGray)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.top, 6)
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(Color.cardBG)
        .navigationTitle("设置")
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct SettingRow: View {
    let icon: String
    let title: String
    var value: String? = nil
    var trailingChevron: Bool = true
    var trailingIcon: String? = nil

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 19))
                .foregroundStyle(Color.iconBlue)
                .frame(width: 26)
            Text(title)
                .font(.system(size: 16))
                .foregroundStyle(Color.titleInk)
            Spacer()
            if let value {
                Text(value)
                    .font(.system(size: 15))
                    .foregroundStyle(Color.subtitleGray)
            }
            if let trailingIcon {
                Image(systemName: trailingIcon)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Color(hex: 0x9AA5B1))
            } else if trailingChevron {
                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Color(hex: 0xC2CAD2))
            }
        }
        .padding(.vertical, 4)
    }
}
