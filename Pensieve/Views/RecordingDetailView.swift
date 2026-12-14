import SwiftUI
import UIKit
import UniformTypeIdentifiers

struct RecordingDetailView: View {
    @EnvironmentObject var store: NoteStore
    @Environment(\.dismiss) private var dismiss
    @State var note: Note
    @StateObject private var player = AudioPlayerModel()

    @State private var showRename = false
    @State private var renameText = ""
    @State private var showEditTranscript = false
    @State private var editText = ""
    @State private var showInfo = false
    @State private var showDeleteConfirm = false
    @State private var showExport = false
    @State private var exportText = ""
    @State private var shareItems: [Any] = []
    @State private var toast: String?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                titleSection
                metaSection
                    .padding(.top, 14)
                waveformSection
                    .padding(.top, 34)
                playerControls
                    .padding(.top, 24)
                transcriptSection
                    .padding(.top, 44)
            }
            .padding(.horizontal, 22)
            .padding(.top, 10)
        }
        .background(Color.white)
        .navigationTitle("录音")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                HStack(spacing: 18) {
                    Button { copyText(note.text) } label: {
                        Image(systemName: "doc.on.doc")
                            .font(.system(size: 19))
                    }
                    moreMenu
                }
                .foregroundStyle(Color.iconBlue)
            }
        }
        .onAppear {
            if let url = note.audioURL { player.load(url: url) }
        }
        .onDisappear { }
        .alert("重命名录音", isPresented: $showRename) {
            TextField("标题", text: $renameText)
            Button("取消", role: .cancel) { }
            Button("保存") {
                let t = renameText.trimmingCharacters(in: .whitespacesAndNewlines)
                if !t.isEmpty { note.title = t; store.update(note) }
            }
        }
        .alert("录音信息", isPresented: $showInfo) {
            Button("好的", role: .cancel) { }
        } message: {
            Text(infoText)
        }
        .alert("删除这条录音？", isPresented: $showDeleteConfirm) {
            Button("取消", role: .cancel) { }
            Button("删除", role: .destructive) {
                store.delete(note)
                dismiss()
            }
        } message: {
            Text("删除后无法恢复。")
        }
        .sheet(isPresented: $showEditTranscript) {
            transcriptEditor
        }
        .sheet(isPresented: $showExport) {
            TextFileExportView(text: exportText, fileName: "转写-\(note.time).txt")
        }
        .sheet(isPresented: Binding(
            get: { !shareItems.isEmpty },
            set: { _ in shareItems = [] }
        )) {
            ShareSheet(items: shareItems)
        }
        .overlay(alignment: .bottom) {
            if let toast {
                Text(toast)
                    .font(.system(size: 14))
                    .padding(.horizontal, 18).padding(.vertical, 10)
                    .background(.black.opacity(0.78), in: Capsule())
                    .foregroundStyle(.white)
                    .padding(.bottom, 40)
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut, value: toast)
    }

    // MARK: - 标题
    private var titleSection: some View {
        Text(note.displayTitle)
            .font(.system(size: 30, weight: .bold))
            .foregroundStyle(Color.titleInk)
            .fixedSize(horizontal: false, vertical: true)
    }

    // MARK: - 元信息
    private var metaSection: some View {
        VStack(alignment: .leading, spacing: 9) {
            metaLine(icon: "calendar", text: note.fullDateText)
            metaLine(icon: "mic", text: "iPhone、iPad 与 Mac")
            if let loc = note.location, !loc.isEmpty {
                metaLine(icon: "location", text: loc)
            }
        }
    }

    private func metaLine(icon: String, text: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 14))
                .foregroundStyle(Color.subtitleGray)
                .frame(width: 16)
            Text(text)
                .font(.system(size: 14))
                .foregroundStyle(Color.subtitleGray)
        }
    }

    // MARK: - 波形 + 进度
    private var waveformSection: some View {
        VStack(spacing: 8) {
            GeometryReader { geo in
                let w = geo.size.width
                ZStack(alignment: .leading) {
                    HStack(spacing: 2) {
                        ForEach(player.amplitudes.indices, id: \.self) { i in
                            let amp = player.amplitudes[i]
                            let fraction = player.amplitudes.isEmpty ? 0 : CGFloat(i) / CGFloat(player.amplitudes.count)
                            let played = fraction <= (player.duration > 0 ? CGFloat(player.currentTime / player.duration) : 0)
                            RoundedRectangle(cornerRadius: 1)
                                .fill(played ? Color.iconBlueDeep : Color(hex: 0xBFC7CF))
                                .frame(width: max(1.5, (w - 2) / CGFloat(player.amplitudes.count) - 2),
                                       height: max(4, amp * 46))
                        }
                    }
                    .frame(height: 50)
                    // 拖动进度
                    Slider(value: Binding(
                        get: { player.duration > 0 ? Float(player.currentTime / player.duration) : 0 },
                        set: { player.seek(fraction: CGFloat($0)) }
                    ), in: 0...1)
                    .opacity(0.0)
                    .frame(height: 50)
                }
                .contentShape(Rectangle())
            }
            .frame(height: 50)

            // 进度条（设计图下方的细线）
            ZStack(alignment: .leading) {
                Capsule().fill(Color(hex: 0xE4E8EC)).frame(height: 4)
                Capsule().fill(Color.iconBlueDeep)
                    .frame(width: (player.duration > 0 ? CGFloat(player.currentTime / player.duration) : 0) * (UIScreen.main.bounds.width - 44), height: 4)
            }

            HStack {
                Text(player.currentText)
                Spacer()
                Text(player.durationText)
            }
            .font(.system(size: 13))
            .foregroundStyle(Color.subtitleGray)
            .monospacedDigit()
        }
    }

    // MARK: - 播放控制
    private var playerControls: some View {
        HStack {
            Button { player.cycleRate() } label: {
                Text(String(format: "%g×", player.rate))
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(Color.iconBlueDeep)
                    .frame(width: 44)
            }
            Spacer()
            Button { player.skip(-15) } label: {
                skipIcon(back: true)
            }
            .frame(width: 44, height: 44)

            Button { player.togglePlay() } label: {
                ZStack {
                    Circle().fill(Color.iconBlueDeep).frame(width: 62, height: 62)
                    Image(systemName: player.isPlaying ? "pause.fill" : "play.fill")
                        .font(.system(size: 24))
                        .foregroundStyle(.white)
                        .offset(x: player.isPlaying ? 0 : 2)
                }
            }
            .padding(.horizontal, 16)

            Button { player.skip(15) } label: {
                skipIcon(back: false)
            }
            .frame(width: 44, height: 44)
            Spacer()
            // 占位保持右对齐平衡
            Text("").frame(width: 44)
        }
    }

    private func skipIcon(back: Bool) -> some View {
        ZStack {
            Circle().stroke(Color.iconBlueDeep, lineWidth: 1.6).frame(width: 40, height: 40)
            Image(systemName: back ? "arrow.counterclockwise" : "arrow.clockwise")
                .font(.system(size: 17))
                .foregroundStyle(Color.iconBlueDeep)
            Text("15").font(.system(size: 9, weight: .semibold))
                .foregroundStyle(Color.iconBlueDeep)
                .offset(y: 11)
        }
    }

    // MARK: - 转写区
    private var transcriptSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                HStack(spacing: 6) {
                    Image(systemName: "line.3.horizontal.decrease")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(Color.titleInk)
                    Text("转写")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(Color.titleInk)
                }
                Spacer()
                Button { copyText(note.text) } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "doc.on.doc").font(.system(size: 15))
                        Text("复制").font(.system(size: 15))
                    }
                    .foregroundStyle(Color.iconBlue)
                }
            }
            Text(note.text)
                .font(.system(size: 16))
                .foregroundStyle(Color.subtitleGray)
                .fixedSize(horizontal: false, vertical: true)
            // 转写进度条（已完成）
            Capsule().fill(Color.iconBlueDeep).frame(height: 4)
        }
    }

    // MARK: - 更多菜单
    private var moreMenu: some View {
        Menu {
            Button { togglePin() } label: {
                Label(note.isPinned ? "取消置顶" : "置顶录音", systemImage: "pin")
            }
            Button { toggleMark() } label: {
                Label(note.isMarked ? "取消标记" : "重点标记", systemImage: "bookmark")
            }
            Button { showToast("暂无文件夹") } label: {
                Label("移动到文件夹", systemImage: "folder")
            }
            Button { showInfo = true } label: {
                Label("录音信息", systemImage: "info.circle")
            }
            Button {
                renameText = note.title ?? note.displayTitle
                showRename = true
            } label: {
                Label("重命名录音", systemImage: "pencil")
            }
            Button {
                editText = note.text
                showEditTranscript = true
            } label: {
                Label("编辑转写", systemImage: "square.and.pencil")
            }
            Button { shareAudio() } label: {
                Label("分享音频", systemImage: "square.and.arrow.up")
            }
            Button { shareItems = [note.text] } label: {
                Label("分享文字", systemImage: "doc.text")
            }
            Button { exportText = note.text; showExport = true } label: {
                Label("导出转写", systemImage: "square.and.arrow.up.on.square")
            }
            Divider()
            Button(role: .destructive) { showDeleteConfirm = true } label: {
                Label("删除", systemImage: "trash")
            }
        } label: {
            Image(systemName: "ellipsis")
                .font(.system(size: 20))
        }
    }

    // MARK: - 编辑转写
    private var transcriptEditor: some View {
        NavigationStack {
            TextEditor(text: $editText)
                .font(.system(size: 16))
                .padding(12)
                .navigationTitle("编辑转写")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) {
                        Button("取消") { showEditTranscript = false }
                    }
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("保存") {
                            note.text = editText
                            store.update(note)
                            showEditTranscript = false
                        }
                    }
                }
        }
    }

    // MARK: - 动作
    private func togglePin() {
        note.isPinned.toggle()
        store.update(note)
        showToast(note.isPinned ? "已置顶" : "已取消置顶")
    }

    private func toggleMark() {
        note.isMarked.toggle()
        store.update(note)
        showToast(note.isMarked ? "已重点标记" : "已取消标记")
    }

    private func copyText(_ text: String) {
        UIPasteboard.general.string = text
        showToast("已复制")
    }

    private func shareAudio() {
        guard let url = note.audioURL, FileManager.default.fileExists(atPath: url.path) else {
            showToast("音频文件不存在"); return
        }
        shareItems = [url]
    }

    private func showToast(_ msg: String) {
        toast = msg
        Task {
            try? await Task.sleep(nanoseconds: 1_400_000_000)
            await MainActor.run { self.toast = nil }
        }
    }

    private var infoText: String {
        var lines: [String] = []
        lines.append("时长：\(note.durationText)")
        lines.append("创建时间：\(note.fullDateText)")
        if let loc = note.location { lines.append("位置：\(loc)") }
        if let url = note.audioURL,
           let attrs = try? FileManager.default.attributesOfItem(atPath: url.path),
           let size = attrs[.size] as? Int {
            lines.append(String(format: "文件大小：%.1f MB", Double(size) / 1024 / 1024))
        }
        lines.append("格式：M4A · AAC · 16kHz")
        return lines.joined(separator: "\n")
    }
}

// MARK: - 系统分享面板
private struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }
    func updateUIViewController(_ vc: UIActivityViewController, context: Context) { }
}

// MARK: - 导出文本文件
private struct TextFileExportView: View {
    let text: String
    let fileName: String
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                Image(systemName: "doc.text")
                    .font(.system(size: 48))
                    .foregroundStyle(Color.iconBlue)
                Text("转写文本已准备好").font(.system(size: 17, weight: .semibold))
                Text(text).font(.system(size: 14)).foregroundStyle(Color.subtitleGray)
                    .lineLimit(4)
                Button { export() } label: {
                    HStack {
                        Image(systemName: "square.and.arrow.up")
                        Text("导出 / 分享")
                    }
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 28).padding(.vertical, 12)
                    .background(Color.iconBlueDeep, in: Capsule())
                }
            }
            .padding(32)
            .navigationTitle("导出转写")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("完成") { dismiss() }
                }
            }
        }
    }

    private func export() {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(fileName)
        try? text.write(to: url, atomically: true, encoding: .utf8)
        let vc = UIActivityViewController(activityItems: [url], applicationActivities: nil)
        if let window = UIApplication.shared.connectedScenes
            .compactMap({ $0 as? UIWindowScene })?.first?.windows.first {
            var top = window.rootViewController
            while let p = top?.presentedViewController { top = p }
            top?.present(vc, animated: true)
        }
    }
}
