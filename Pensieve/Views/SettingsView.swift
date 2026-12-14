import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var store: NoteStore

    private let recognitionLanguages = ["跟随系统", "简体中文", "英语（美国）", "日语"]
    private let appLanguages = ["跟随系统", "简体中文", "英语"]
    private let appearances = ["跟随系统", "浅色", "深色"]
    private let themes = ["清透蓝", "鼠尾草绿", "暖砂色", "石墨灰"]

    private var engineValue: String {
        store.recognitionEngine == "sensevoice" ? "SenseVoice Small" : "苹果本地识别"
    }

    var body: some View {
        List {
            // 转写
            Section(header: Text("转写")) {
                // 识别语言：真实可选择
                HStack(spacing: 12) {
                    Image(systemName: "character.bubble")
                        .font(.system(size: 19))
                        .foregroundStyle(Color.iconBlue)
                        .frame(width: 26)
                    Text("识别语言")
                        .font(.system(size: 16))
                        .foregroundStyle(Color.titleInk)
                    Spacer()
                    Menu {
                        ForEach(recognitionLanguages, id: \.self) { lang in
                            Button {
                                store.setRecognitionLanguage(lang)
                            } label: {
                                HStack {
                                    Text(lang)
                                    if store.recognitionLanguage == lang {
                                        Image(systemName: "checkmark")
                                    }
                                }
                            }
                        }
                    } label: {
                        HStack(spacing: 4) {
                            Text(store.recognitionLanguage)
                            Image(systemName: "chevron.up.chevron.down")
                                .font(.system(size: 11, weight: .semibold))
                        }
                        .font(.system(size: 15))
                        .foregroundStyle(Color.subtitleGray)
                    }
                }
                .padding(.vertical, 4)

                // 转写模型：跳转模型页（去掉多余箭头，用 NavigationLink 自带）
                NavigationLink {
                    ModelSelectionView()
                } label: {
                    SettingRow(icon: "waveform.path.ecg", title: "转写模型", value: engineValue, showChevron: false)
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

                SettingRow(icon: "arrow.triangle.2.circlepath", title: "立即同步", value: "已同步", showChevron: false)
            }

            // 通用：App 语言、主题与外观
            Section {
                Picker(selection: Binding(
                    get: { store.appLanguage },
                    set: { store.setAppLanguage($0) }
                )) {
                    ForEach(appLanguages, id: \.self) { lang in
                        Text(lang).tag(lang)
                    }
                } label: {
                    SettingRow(icon: "globe", title: "App 语言", showChevron: false)
                }
                .pickerStyle(.menu)

                Picker(selection: Binding(
                    get: { store.appearance },
                    set: { store.setAppearance($0) }
                )) {
                    ForEach(appearances, id: \.self) { item in
                        Text(item).tag(item)
                    }
                } label: {
                    SettingRow(icon: "paintbrush", title: "主题与外观", showChevron: false)
                }
                .pickerStyle(.menu)

                Picker(selection: Binding(
                    get: { store.themeColor },
                    set: { store.setThemeColor($0) }
                )) {
                    ForEach(themes, id: \.self) { item in
                        Text(item).tag(item)
                    }
                } label: {
                    SettingRow(icon: "circle.lefthalf.filled", title: "主题色", showChevron: false)
                }
                .pickerStyle(.menu)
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
    var showChevron: Bool = true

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
            if showChevron {
                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Color(hex: 0xC2CAD2))
            }
        }
        .padding(.vertical, 4)
    }
}
