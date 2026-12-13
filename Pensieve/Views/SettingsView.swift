import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var store: NoteStore

    private var engineLabel: String {
        store.recognitionEngine == "apple" ? "苹果本地识别" : "SenseVoice 离线模型"
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                profileCard
                icloudCard
                recognitionCard
                aiCard
                languageCard
            }
            .padding(.horizontal, 16)
            .padding(.top, 6)
            .padding(.bottom, 40)
        }
        .background(Color.cardBG)
        .navigationTitle("设置")
        .navigationBarTitleDisplayMode(.inline)
    }

    // MARK: - 应用信息卡
    private var profileCard: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 14)
                        .fill(Color.white.opacity(0.22))
                        .frame(width: 54, height: 54)
                    Image(systemName: "waveform.path.ecg")
                        .font(.system(size: 26))
                        .foregroundStyle(.white)
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text("闪念 Pensieve")
                        .font(.system(size: 20, weight: .semibold))
                    Text("v1.0.0 Build 23")
                        .font(.system(size: 13))
                        .opacity(0.85)
                }
                .foregroundStyle(.white)
            }

            HStack(spacing: 0) {
                statView(value: "\(max(3, store.notes.count))", label: "条闪念")
                statDivider
                statView(value: store.recognitionMode, label: "识别模式")
                statDivider
                statView(value: store.iCloudEnabled ? "已开启" : "未开启", label: "iCloud")
            }
            .padding(.top, 22)
        }
        .padding(20)
        .background(
            LinearGradient(
                colors: [Color(hex: 0xF7B26A), Color(hex: 0xEF9B47), Color(hex: 0xE99138)],
                startPoint: .topLeading, endPoint: .bottomTrailing)
        )
        .clipShape(RoundedRectangle(cornerRadius: 18))
    }

    private func statView(value: String, label: String) -> some View {
        VStack(spacing: 5) {
            Text(value)
                .font(.system(size: 22, weight: .semibold))
                .foregroundStyle(.white)
            Text(label)
                .font(.system(size: 12))
                .foregroundStyle(.white.opacity(0.9))
        }
        .frame(maxWidth: .infinity)
    }

    private var statDivider: some View {
        Rectangle()
            .fill(Color.white.opacity(0.3))
            .frame(width: 1, height: 30)
    }

    // MARK: - iCloud 备份
    private var icloudCard: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 10) {
                iconBadge(system: "icloud.fill", color: Color.cloudBlue)
                VStack(alignment: .leading, spacing: 2) {
                    Text("iCloud 备份")
                        .font(.system(size: 16, weight: .semibold))
                    Text(store.iCloudEnabled ? "已开启,数据将同步至 iCloud" : "关闭中,数据仅保存在本机")
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Toggle("", isOn: Binding(
                    get: { store.iCloudEnabled },
                    set: { store.setCloud($0) }
                ))
                .labelsHidden()
                .tint(.green)
            }
            .padding(.horizontal, 16)
            .padding(.top, 16)
            .padding(.bottom, 14)

            HStack(spacing: 10) {
                Button("iCloud 诊断") { }
                    .frame(maxWidth: .infinity)
                    .buttonStyle(SecondaryButton())
                Button("从 iCloud 恢复笔记") { }
                    .frame(maxWidth: .infinity)
                    .buttonStyle(TintButton())
            }
            .padding(.horizontal, 16)

            Button("复制日志到剪贴板") { }
                .frame(maxWidth: .infinity)
                .buttonStyle(SecondaryButton())
                .padding(.horizontal, 16)
                .padding(.top, 10)
                .padding(.bottom, 16)
        }
        .background(.white, in: RoundedRectangle(cornerRadius: 16))
    }

    // MARK: - 语音识别
    private var recognitionCard: some View {
        VStack(spacing: 0) {
            HStack(spacing: 10) {
                iconBadge(system: "waveform.path.ecg", color: Color.brandOrange)
                Text("语音识别")
                    .font(.system(size: 16, weight: .semibold))
                Spacer()
            }
            .padding(.horizontal, 16)
            .padding(.top, 16)
            .padding(.bottom, 12)

            Picker("识别模式", selection: Binding(
                get: { store.recognitionMode },
                set: { store.setMode($0) }
            )) {
                Text("离线").tag("离线")
                Text("在线").tag("在线")
                Text("自动").tag("自动")
            }
            .pickerStyle(.segmented)
            .padding(.horizontal, 16)
            .padding(.bottom, 14)

            Divider().padding(.leading, 16)
            SettingRow(icon: "icloud", title: "在线服务", value: "未配置")
            Divider().padding(.leading, 16)
            NavigationLink {
                ModelSelectionView()
            } label: {
                SettingRow(icon: "rectangle.inset.filled",
                           title: "离线模型",
                           value: engineLabel)
            }
            .buttonStyle(.plain)
        }
        .background(.white, in: RoundedRectangle(cornerRadius: 16))
    }

    // MARK: - AI 整理
    private var aiCard: some View {
        VStack(spacing: 0) {
            HStack(spacing: 10) {
                iconBadge(system: "sparkles", color: Color.aiPurple)
                VStack(alignment: .leading, spacing: 2) {
                    Text("AI 整理")
                        .font(.system(size: 16, weight: .semibold))
                    Text("配置后自动生成标签和摘要")
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.system(size: 15))
                    .foregroundStyle(Color.brandOrange)
            }
            .padding(16)

            Divider().padding(.leading, 16)
            SettingRow(icon: "doc.text", title: "整理提示词", value: "自定义")
        }
        .background(.white, in: RoundedRectangle(cornerRadius: 16))
    }

    // MARK: - App 语言
    private var languageCard: some View {
        VStack(spacing: 0) {
            HStack(spacing: 10) {
                iconBadge(system: "globe", color: Color.langGreen)
                Text("App 语言")
                    .font(.system(size: 16, weight: .semibold))
                Spacer()
                HStack(spacing: 4) {
                    Text("简体中文").foregroundStyle(.secondary)
                    Image(systemName: "chevron.right").font(.system(size: 15))
                        .foregroundStyle(Color(.tertiaryLabel))
                }
                .font(.system(size: 14))
            }
            .padding(16)
        }
        .background(.white, in: RoundedRectangle(cornerRadius: 16))
    }

    private func iconBadge(system: String, color: Color) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 9)
                .fill(color.opacity(0.15))
                .frame(width: 32, height: 32)
            Image(systemName: system)
                .font(.system(size: 17))
                .foregroundStyle(color)
        }
    }
}

private struct SettingRow: View {
    let icon: String
    let title: String
    let value: String

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 18))
                .foregroundStyle(.secondary)
                .frame(width: 22)
            Text(title).font(.system(size: 15))
            Spacer()
            HStack(spacing: 4) {
                Text(value).foregroundStyle(.secondary)
                Image(systemName: "chevron.right").font(.system(size: 13))
                    .foregroundStyle(Color(.tertiaryLabel))
            }
            .font(.system(size: 14))
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
    }
}

private struct SecondaryButton: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 14))
            .foregroundStyle(.primary)
            .frame(height: 42)
            .background(Color(hex: 0xF2F2F7), in: RoundedRectangle(cornerRadius: 10))
            .opacity(configuration.isPressed ? 0.6 : 1)
    }
}

private struct TintButton: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 14, weight: .medium))
            .foregroundStyle(Color.brandOrangeDark)
            .frame(height: 42)
            .background(Color.tintOrange, in: RoundedRectangle(cornerRadius: 10))
            .opacity(configuration.isPressed ? 0.6 : 1)
    }
}
