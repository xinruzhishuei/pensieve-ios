import SwiftUI

struct HomeView: View {
    @EnvironmentObject var store: NoteStore
    @StateObject private var recorder = AudioRecorder()
    @State private var showRecord = false

    var body: some View {
        NavigationStack {
            ZStack {
                Color.cardBG.ignoresSafeArea()

                VStack(spacing: 0) {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 14) {
                            Text(dateLabel)
                                .font(.system(size: 13))
                                .foregroundStyle(.secondary)
                                .padding(.leading, 4)
                                .padding(.top, 4)

                            ForEach(store.notes) { note in
                                NoteCard(note: note)
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.bottom, 130)
                    }

                    Spacer(minLength: 0)

                    Button {
                        showRecord = true
                    } label: {
                        ZStack {
                            Circle()
                                .fill(LinearGradient(
                                    colors: [Color.brandOrangeLight, Color.brandOrangeDark],
                                    startPoint: .topLeading, endPoint: .bottomTrailing))
                                .frame(width: 68, height: 68)
                            Image(systemName: "mic.fill")
                                .font(.system(size: 26, weight: .semibold))
                                .foregroundStyle(.white)
                        }
                        .shadow(color: Color.brandOrangeDark.opacity(0.4), radius: 12, y: 6)
                    }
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
            .sheet(isPresented: $showRecord) {
                RecordingSheet(recorder: recorder) { result in
                    let note = Note(
                        text: "新的语音闪念（录音 \(result.seconds) 秒）",
                        duration: result.seconds,
                        time: result.time
                    )
                    store.add(note)
                }
            }
        }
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
