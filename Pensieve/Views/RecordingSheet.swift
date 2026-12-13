import SwiftUI

struct RecordingSheet: View {
    @ObservedObject var recorder: AudioRecorder
    let onSave: (AudioRecorder.Result) -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 0) {
            Capsule()
                .fill(Color.secondary.opacity(0.35))
                .frame(width: 38, height: 5)
                .padding(.top, 10)

            if recorder.permissionDenied {
                Text("请在设置中开启麦克风权限")
                    .font(.system(size: 15))
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, minHeight: 60)
            } else {
                Text(recorder.elapsedText)
                    .font(.system(size: 52, weight: .light, design: .default))
                    .foregroundStyle(Color.recordRed)
                    .monospacedDigit()
                    .padding(.top, 26)

                HStack(spacing: 3) {
                    ForEach(recorder.levels.indices, id: \.self) { i in
                        RoundedRectangle(cornerRadius: 1.5)
                            .fill(Color.recordRed.opacity(0.85))
                            .frame(width: 3, height: recorder.levels[i])
                    }
                }
                .frame(height: 32)
                .padding(.horizontal, 40)
                .padding(.top, 18)
            }

            HStack {
                Button("取消") {
                    recorder.stop()
                    dismiss()
                }
                .foregroundStyle(.secondary)
                .frame(width: 80)

                Spacer()

                Button {
                    if let result = recorder.stop() { onSave(result) }
                    dismiss()
                } label: {
                    ZStack {
                        Circle().stroke(Color.recordRed, lineWidth: 3)
                            .frame(width: 68, height: 68)
                        RoundedRectangle(cornerRadius: 6)
                            .fill(Color.recordRed)
                            .frame(width: 26, height: 26)
                    }
                }

                Spacer()
                Color.clear.frame(width: 80)
            }
            .padding(.horizontal, 36)
            .padding(.top, 38)

            Spacer()
        }
        .frame(maxHeight: .infinity)
        .presentationDetents([.height(320)])
        .presentationDragIndicator(.hidden)
        .interactiveDismissDisabled()
        .onAppear {
            Task { await recorder.start() }
        }
    }
}
