import SwiftUI

struct ModelSelectionView: View {
    @EnvironmentObject var store: NoteStore
    @StateObject private var downloader = ModelDownloader()
    @State private var showAppleAlert = false

    var body: some View {
        List {
            Section {
                // 选项一：下载离线模型
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 10) {
                        iconBadge(system: "arrow.down.to.line", color: Color.brandOrange)
                        VStack(alignment: .leading, spacing: 3) {
                            Text("下载离线模型")
                                .font(.system(size: 16, weight: .semibold))
                            Text("SenseVoice · 端侧离线识别 · 约 239 MB")
                                .font(.system(size: 12))
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        if store.recognitionEngine == "sensevoice" {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundStyle(Color.brandOrange)
                        }
                    }
                    .contentShape(Rectangle())
                    .onTapGesture { selectSenseVoice() }

                    if downloader.isDownloading {
                        ProgressView(value: downloader.progress)
                            .tint(Color.brandOrange)
                        HStack {
                            Text("下载中 \(Int(downloader.progress * 100))%")
                                .font(.system(size: 12))
                                .foregroundStyle(.secondary)
                            Spacer()
                            Button("暂停") { downloader.pause() }
                                .font(.system(size: 13))
                        }
                        HStack(spacing: 6) {
                            Image(systemName: "arrow.down.circle")
                            Text(downloader.speedText.isEmpty ? "连接中…" : downloader.speedText)
                            if !downloader.remainingText.isEmpty {
                                Text("·")
                                Text(downloader.remainingText)
                            }
                            Spacer()
                            Text("\(ByteCountFormatter.string(fromByteCount: downloader.downloadedBytes, countStyle: .file)) / 239 MB")
                        }
                        .font(.system(size: 11))
                        .foregroundStyle(.tertiary)
                    } else if downloader.isDownloaded {
                        HStack {
                            Label("已下载 · \(downloader.modelSizeText)", systemImage: "checkmark.seal.fill")
                                .font(.system(size: 12))
                                .foregroundStyle(Color.langGreen)
                            Spacer()
                            Button("删除") { downloader.delete() }
                                .font(.system(size: 13))
                                .foregroundStyle(.red)
                        }
                    } else if let err = downloader.errorMessage {
                        Text(err).font(.system(size: 12)).foregroundStyle(.red)
                        Button("重试下载") { downloader.start() }
                            .font(.system(size: 13))
                    } else {
                        Button("开始下载模型") { downloader.start() }
                            .font(.system(size: 14, weight: .medium))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                            .background(Color.brandOrange, in: RoundedRectangle(cornerRadius: 8))
                            .foregroundStyle(.white)
                    }
                }
                .padding(.vertical, 6)

                // 选项二：苹果本地识别
                HStack(spacing: 10) {
                    iconBadge(system: "waveform", color: Color.cloudBlue)
                    VStack(alignment: .leading, spacing: 3) {
                        Text("苹果本地语音识别")
                            .font(.system(size: 16, weight: .semibold))
                        Text("使用系统 Speech 框架，设备本地转文字")
                            .font(.system(size: 12))
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    if store.recognitionEngine == "apple" {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundStyle(Color.cloudBlue)
                    }
                }
                .contentShape(Rectangle())
                .onTapGesture {
                    store.setEngine("apple")
                    showAppleAlert = true
                }
                .padding(.vertical, 6)
            } header: {
                Text("录音转文字引擎")
            } footer: {
                Text("下载模型后，录音将用 SenseVoice 在本机离线转文字（含 tokens 文件，共约 239 MB）。苹果本地识别使用系统 Speech 框架，需在系统设置中允许语音识别权限。")
            }
        }
        .navigationTitle("离线模型")
        .navigationBarTitleDisplayMode(.inline)
        .alert("已切换到苹果本地识别", isPresented: $showAppleAlert) {
            Button("好", role: .cancel) { }
        } message: {
            Text("录音松开后将使用系统 Speech 框架在设备本地转为文字。")
        }
    }

    private func selectSenseVoice() {
        if downloader.isDownloaded {
            store.setEngine("sensevoice")
        } else if !downloader.isDownloading {
            downloader.start()
            store.setEngine("sensevoice")
        }
    }

    private func iconBadge(system: String, color: Color) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 9)
                .fill(color.opacity(0.15))
                .frame(width: 32, height: 32)
            Image(systemName: system)
                .font(.system(size: 16))
                .foregroundStyle(color)
        }
    }
}
