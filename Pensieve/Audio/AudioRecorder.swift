import Foundation
import AVFoundation

@MainActor
final class AudioRecorder: ObservableObject {
    @Published var isRecording = false
    @Published var elapsed: TimeInterval = 0
    @Published var levels: [CGFloat] = Array(repeating: 4, count: 30)
    @Published var permissionDenied = false

    private var recorder: AVAudioRecorder?
    private var timer: Timer?
    private var startDate: Date?
    private var audioURL: URL?

    struct Result {
        let seconds: Int
        let time: String
    }

    private func ensurePermission() async -> Bool {
        switch AVAudioSession.sharedInstance().recordPermission {
        case .granted:
            return true
        case .denied:
            permissionDenied = true
            return false
        case .undetermined:
            return await withCheckedContinuation { cont in
                AVAudioSession.sharedInstance().requestRecordPermission { granted in
                    cont.resume(returning: granted)
                }
            }
        }
    }

    func start() async -> Bool {
        guard await ensurePermission() else { return false }

        let session = AVAudioSession.sharedInstance()
        do {
            try session.setCategory(.record, mode: .default)
            try session.setActive(true)
        } catch {
            return false
        }

        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("flash-\(Int(Date().timeIntervalSince1970)).m4a")
        let settings: [String: Any] = [
            AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
            AVSampleRateKey: 12_000,
            AVNumberOfChannelsKey: 1,
            AVEncoderAudioQualityKey: AVAudioQuality.medium.rawValue
        ]
        do {
            recorder = try AVAudioRecorder(url: url, settings: settings)
            recorder?.isMeteringEnabled = true
            recorder?.record()
        } catch {
            return false
        }

        audioURL = url
        isRecording = true
        elapsed = 0
        startDate = Date()
        timer = Timer.scheduledTimer(withTimeInterval: 0.08, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.tick() }
        }
        return true
    }

    private func tick() {
        guard let start = startDate else { return }
        elapsed = Date().timeIntervalSince(start)
        recorder?.updateMeters()
        let power = recorder?.averagePower(forChannel: 0) ?? -60
        let norm = max(0, min(1, (power + 60) / 45))
        levels.append(CGFloat(norm) * 24 + 3)
        if levels.count > 30 { levels.removeFirst() }
    }

    @discardableResult
    func stop() -> Result? {
        timer?.invalidate()
        timer = nil
        recorder?.stop()
        recorder = nil
        try? AVAudioSession.sharedInstance().setActive(false)
        isRecording = false
        guard let start = startDate else { return nil }
        let seconds = max(1, Int(round(Date().timeIntervalSince(start))))
        startDate = nil
        let fmt = DateFormatter()
        fmt.dateFormat = "HH:mm"
        return Result(seconds: seconds, time: fmt.string(from: Date()))
    }

    var elapsedText: String {
        let total = Int(elapsed)
        return String(format: "%02d:%02d", total / 60, total % 60)
    }
}
