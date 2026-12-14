import SwiftUI

struct HomeView: View {
    @EnvironmentObject var store: NoteStore
    @StateObject private var recorder = AudioRecorder()
    @State private var isTranscribing = false
    @State private var showMenu = false
    @State private var onlyPinned = false

    var body: some View {
        NavigationStack {
            ZStack {
                Color.white.ignoresSafeArea()

                // 主内容：文件夹入口 + 列表/空状态
                VStack(spacing: 0) {
                    folderRow
                    if store.notes.isEmpty {
                        emptyState
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                            .padding(.bottom, 90)
                    } else {
                        noteList
                    }
                }

                // 底部录音区：长按录音，松开停止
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
                            Text("正在转文字…").font(.system(size: 13)).foregroundStyle(Color.subtitleGray)
                        }
                        .padding(.bottom, 16)
                    }
                    micButton
                        .padding(.bottom, 44)
                }

                // 左上角汉堡菜单下拉
                if showMenu {
                    ZStack(alignment: .topLeading) {
                        Color.clear
                            .contentShape(Rectangle())
                            .onTapGesture { showMenu = false }
                        dropdownMenu
                            .padding(.leading, 16)
                            .padding(.top, 2)
                    }
                }
            }
            .navigationTitle("录音库")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button { showMenu.toggle() } label: {
                        Image(systemName: "line.horizontal.3")
                            .font(.system(size: 21, weight: .medium))
                    }
                    .foregroundStyle(Color.iconBlue)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    HStack(spacing: 20) {
                        Button { } label: {
                            Image(systemName: "trash").font(.system(size: 19))
                        }
                        Button { } label: {
                            Image(systemName: "folder.badge.plus").font(.system(size: 19))
                        }
                        NavigationLink {
                            SettingsView()
                        } label: {
                            Image(systemName: "gearshape").font(.system(size: 20))
                        }
                    }
                    .foregroundStyle(Color.iconBlue)
                }
            }
        }
    }

    // MARK: - 汉堡下拉菜单
    private var dropdownMenu: some View {
        VStack(alignment: .leading, spacing: 0) {
            Button {
                onlyPinned.toggle()
                showMenu = false
            } label: {
                HStack(spacing: 12) {
                    Image(systemName: "pin").font(.system(size: 16))
                    Text("仅看置顶").font(.system(size: 15))
                    Spacer()
                    if onlyPinned {
                        Image(systemName: "checkmark").font(.system(size: 14, weight: .semibold))
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 13)
                .foregroundStyle(Color.titleInk)
            }
            Divider().padding(.leading, 44)
            Button { showMenu = false } label: {
                HStack(spacing: 12) {
                    Image(systemName: "line.horizontal.3.decrease.circle").font(.system(size: 16))
                    Text("录音来源").font(.system(size: 15))
                    Spacer()
                    Image(systemName: "chevron.right").font(.system(size: 13))
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 13)
                .foregroundStyle(Color.titleInk)
            }
        }
        .frame(width: 220)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 13))
        .shadow(color: .black.opacity(0.14), radius: 12, y: 6)
    }

    // MARK: - 文件夹入口
    private var folderRow: some View {
        VStack(spacing: 0) {
            NavigationLink {
                Text("文件夹").navigationTitle("文件夹")
            } label: {
                HStack(spacing: 12) {
                    Image(systemName: "folder")
                        .font(.system(size: 20))
                        .foregroundStyle(Color.iconBlue)
                    Text("文件夹")
                        .font(.system(size: 16))
                        .foregroundStyle(Color.titleInk)
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(Color.subtitleGray)
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 14)
            }
            Divider().padding(.leading, 20)
        }
    }

    // MARK: - 空状态
    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "waveform")
                .font(.system(size: 52, weight: .light))
                .foregroundStyle(Color(hex: 0xB8C0C9))
            Text("还没有录音")
                .font(.system(size: 24, weight: .semibold))
                .foregroundStyle(Color.titleInk)
            Text("点「录音」创建第一条语音笔记。")
                .font(.system(size: 14))
                .foregroundStyle(Color.subtitleGray)
        }
    }

    // MARK: - 笔记列表（保留左滑删除）
    private var noteList: some View {
        List {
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
            Color.clear.frame(height: 150)
                .listRowSeparator(.hidden)
                .listRowBackground(Color.clear)
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
    }

    // MARK: 录音按钮（长按手势；图标按设计图用波形）
    private var micButton: some View {
        ZStack {
            Circle()
                .fill(Color.recordRed)
                .frame(width: 64, height: 64)
                .scaleEffect(recorder.isRecording ? 1.12 : 1)
            Image(systemName: "waveform")
                .font(.system(size: 26, weight: .semibold))
                .foregroundStyle(.white)
        }
        .shadow(color: Color.recordRed.opacity(0.45), radius: 12, y: 6)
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
            Text("松开结束录音").font(.system(size: 12)).foregroundStyle(Color.subtitleGray)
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

        let audioURL = result.audioURL
        let engine = store.recognitionEngine
        let localeID = store.recognitionLocaleID

        let transcript: String? = await Task.detached(priority: .userInitiated) {
            if engine == "sensevoice" {
                return SenseVoiceEngine.transcribe(url: audioURL)
            } else {
                return await SpeechTranscriber.transcribe(url: audioURL, localeID: localeID)
            }
        }.value

        var text = "语音闪念（录音 \(result.seconds) 秒）"
        if let transcript, !transcript.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            text = transcript
        }

        let note = Note(text: text, duration: result.seconds, time: result.time)
        withAnimation { store.add(note) }
    }
}

private struct NoteCard: View {
    let note: Note

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(note.text)
                .font(.system(size: 17))
                .foregroundStyle(Color.titleInk)
            HStack(spacing: 6) {
                Image(systemName: "waveform")
                    .font(.system(size: 12))
                    .foregroundStyle(Color.iconBlue)
                Text(note.durationText)
                Text(note.time)
            }
            .font(.system(size: 13))
            .foregroundStyle(Color.subtitleGray)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .background(.white, in: RoundedRectangle(cornerRadius: 16))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color(hex: 0xECEEF0), lineWidth: 1)
        )
    }
}
