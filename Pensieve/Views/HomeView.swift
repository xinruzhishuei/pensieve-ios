import SwiftUI

struct HomeView: View {
    @EnvironmentObject var store: NoteStore
    @StateObject private var recorder = AudioRecorder()
    @State private var isTranscribing = false

    var body: some View {
        NavigationStack {
            ZStack {
                Color.cardBG.ignoresSafeArea()

                // 用 List 才能使用原生 swipeActions 左滑删除
                List {
                    Text(dateLabel)
                        .font(.system(size: 13))
                        .foregroundStyle(.secondary)
                        .listRowInsets(EdgeInsets(top: 8, leading: 20, bottom: 4, trailing: 0))
                        .listRowSeparator(.hidden)
                        .listRowBackground(Color.clear)

                    ForEach(store.notes) { note in
                        NoteCard(note: note)
                            .listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 6, trailing: 16))
                            .listRowSeparator(.hidden)
                            .listRowBackground(Color.clear)
                            .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                Button(role: .destructive) {
                                    withAnimation { store.delete(note) }
                                } label: {
                                    Label("删除", systemImage: "trash")
                                }
                                .tint(.red)
                            }
                    }

                    // 底部留白，避免被话筒遮挡
                    Color.clear.frame(height: 150)
                        .listRowSeparator(.hidden)
                        .listRowBackground(Color.clear)
                }
                .listStyle(.plain)
                .scrollContentBackground(.hidden)

                // 底部录音区：按住录音，松开停止
                VStack {
                    Spacer()
                    if recorder.isRecording {
                        recordingIndicator
                            .padding(.bottom, 16)
                            .transition(.move(edge: .bottom).combined(with: .opacity))
                    }
                    if isTranscribing {
                        HStack(spacing: 6) {
                            ProgressView().scaleEffect(0.8)
                            Text("正在转文字…").font(.system(size: 13)).foregroundStyle(.secondary)
                        }
                        .padding(.bottom, 16)
                    }
                    micButton
                        .padding(.bottom, 44)
                }
            }
            .navigationTitle("闪念")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    HStack(spacing: 16) {
                        Button { } label: {
                            Image(systemName: "magnifyingglass").font(.system(size: 20))
                        }
                        Button { } label: {
                            Image(systemName: "tag").font(.system(size: 20))
                        }
                    }
                    .foregroundStyle(Color.brandOrange)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    NavigationLink {
                        SettingsView()
                    } label: {
                        Image(systemName: "gearshape").font(.system(size: 21))
                    }
                    .foregroundStyle(Color.brandOrange)
                }
            }
        }
    }

    // MARK: 话筒按钮（长按手势）
    private var micButton: some View {
        ZStack {
            Circle()
                .fill(LinearGradient(
                    colors: recorder.isRecording
                        ? [Color.recordRed, Color.recordRed]
                        : [Color.brandOrangeLight, Color.brandOrangeDark],
                    startPoint: .topLeading, endPoint: .bottomTrailing))
                .frame(width: 68, height: 68)
                .scaleEffect(recorder.isRecording ? 1.12 : 1)
            Image(systemName: "mic.fill")
                .font(.system(size: 26, weight: .semibold))
                .foregroundStyle(.white)
        }
        .shadow(color: recorder.isRecording
                ? Color.recordRed.opacity(0.5) : Color.brandOrangeDark.opacity(0.4),
                radius: 12, y: 6)
        .animation(.easeInOut(duration: 0.15), value: recorder.isRecording)
        .gesture(
            LongPressGesture(minimumDuration: 0.15, maximumDistance: .infinity)
                .onEnded { _ in
                    Task { await beginRecording() }
                }
        )
        .simultaneousGesture(
            DragGesture(minimumDistance: 0)
                .onEnded { _ in
                    Task { await endRecording() }
                }
        )
    }

    // MARK: 录音中指示器（计时 + 波形）
    private var recordingIndicator: some View {
        VStack(spacing: 10) {
            Text(recorder.elapsedText)
                .font(.system(size: 30, weight: .light))
                .monospacedDigit()
                .foregroundStyle(Color.recordRed)
            HStack(spacing: 3) {
                ForEach(recorder.levels.indices, id: \.self) { i in
                    RoundedRectangle(cornerRadius: 1.5)
                        .fill(Color.recordRed.opacity(0.85))
                        .frame(width: 3, height: recorder.levels[i])
                }
            }
            .frame(height: 24)
            Text("松开结束录音").font(.system(size: 12)).foregroundStyle(.secondary)
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 14)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
        .padding(.horizontal, 40)
    }

    // MARK: 录音控制
    private func beginRecording() async {
        if recorder.permissionDenied { return }
        _ = await recorder.start()
    }

    private func endRecording() async {
        guard let result = recorder.stop() else { return }
        isTranscribing = true
        defer { isTranscribing = false }

        var text = "语音闪念（录音 \(result.seconds) 秒）"
        if store.recognitionEngine == "apple" {
            if let transcript = await SpeechTranscriber.transcribe(url: result.audioURL),
               !transcript.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                text = transcript
            }
        } else {
            // SenseVoice 引擎：模型已下载时用系统 Speech 框架完成转文字
            if UserDefaults.standard.bool(forKey: "pensensevoice.model.downloaded.v1"),
               let transcript = await SpeechTranscriber.transcribe(url: result.audioURL),
               !transcript.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                text = transcript
            }
        }

        let note = Note(text: text, duration: result.seconds, time: result.time)
        withAnimation { store.add(note) }
    }

    private var dateLabel: String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "zh_CN")
        f.dateFormat = "M月d日 EEEE"
        return f.string(from: Date())
    }
}

private struct NoteCard: View {
    let note: Note

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(note.text)
                .font(.system(size: 17))
                .foregroundStyle(.primary)
            HStack(spacing: 6) {
                Image(systemName: "waveform")
                    .font(.system(size: 12))
                    .foregroundStyle(Color.brandOrange)
                Text(note.durationText)
                Text(note.time)
            }
            .font(.system(size: 13))
            .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .background(.white, in: RoundedRectangle(cornerRadius: 16))
    }
}
