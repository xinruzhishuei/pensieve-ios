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

    struct Result {
        let seconds: Int
        let time: String
        let audioURL: URL
        let createdAt: Date
        let location: String?
    }

    private var place: String?
    private var startedAt: Date?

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

        // 直接录到永久目录，避免临时文件被系统清理导致详情页无法播放
        let url = NoteStore.recordingsDir
            .appendingPathComponent("flash-\(Int(Date().timeIntervalSince1970)).m4a")
        let settings: [String: Any] = [
            AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
            AVSampleRateKey: 16_000,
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

        isRecording = true
        elapsed = 0
        let now = Date()
        startDate = now
        startedAt = now
        place = nil
        LocationHelper.shared.requestPlace { [weak self] place in
            Task { @MainActor in self?.place = place }
        }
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
        let url = recorder?.url
        recorder = nil
        try? AVAudioSession.sharedInstance().setActive(false)
        isRecording = false
        guard let start = startDate, let audioURL = url else { return nil }
        let seconds = max(1, Int(round(Date().timeIntervalSince(start))))
        startDate = nil
        let fmt = DateFormatter()
        fmt.dateFormat = "HH:mm"
        let created = startedAt ?? start
        startedAt = nil
        return Result(seconds: seconds,
                      time: fmt.string(from: created),
                      audioURL: audioURL,
                      createdAt: created,
                      location: place)
    }

    var elapsedText: String {
        let total = Int(elapsed)
        return String(format: "%02d:%02d", total / 60, total % 60)
    }
}
