import Foundation
import AVFoundation

/// 从音频文件提取波形振幅包络（用于详情图波形显示）
enum WaveformLoader {
    static func amplitudes(for url: URL, buckets: Int = 64) -> [CGFloat] {
        guard let file = try? AVAudioFile(forReading: url) else {
            return Array(repeating: 0.18, count: buckets)
        }
        let format = file.processingFormat
        let frameCount = AVAudioFrameCount(file.length)
        guard frameCount > 0,
              let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount),
              (try? file.read(into: buffer)) != nil,
              let channel = buffer.floatChannelData else {
            return Array(repeating: 0.18, count: buckets)
        }
        let n = Int(buffer.frameLength)
        guard n > 0 else { return Array(repeating: 0.18, count: buckets) }
        let samples = channel[0]
        let per = max(1, n / buckets)
        var result: [CGFloat] = []
        result.reserveCapacity(buckets)
        for b in 0..<buckets {
            let start = b * per
            let end = min(start + per, n)
            var peak: Float = 0
            if start < end {
                for i in start..<end {
                    peak = max(peak, abs(samples[i]))
                }
            }
            // 抬高底噪，避免全是直线
            result.append(CGFloat(min(1, max(0.10, peak * 3.2))))
        }
        return result
    }
}

/// 播放器模型
@MainActor
final class AudioPlayerModel: NSObject, ObservableObject {
    @Published var isPlaying = false
    @Published var currentTime: TimeInterval = 0
    @Published var duration: TimeInterval = 0
    @Published var rate: Float = 1.0
    @Published var amplitudes: [CGFloat] = []

    private var player: AVAudioPlayer?
    private var timer: Timer?

    func load(url: URL) {
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .default)
            try session.setActive(true)
            let p = try AVAudioPlayer(contentsOf: url)
            p.delegate = self
            p.enableRate = true
            p.rate = rate
            p.prepareToPlay()
            player = p
            duration = p.duration
            currentTime = 0
            isPlaying = false
            amplitudes = WaveformLoader.amplitudes(for: url)
        } catch {
            player = nil
            duration = 0
            amplitudes = Array(repeating: 0.18, count: 64)
        }
    }

    func togglePlay() {
        guard let player else { return }
        if player.isPlaying {
            player.pause()
            isPlaying = false
            stopTimer()
        } else {
            player.play()
            isPlaying = true
            startTimer()
        }
    }

    func skip(_ delta: TimeInterval) {
        guard let player else { return }
        let target = min(max(0, player.currentTime + delta), player.duration)
        player.currentTime = target
        currentTime = target
    }

    /// 按进度比例跳转 0...1
    func seek(fraction: CGFloat) {
        guard let player else { return }
        let f = min(max(0, fraction), 1)
        let target = f * player.duration
        player.currentTime = target
        currentTime = target
    }

    func cycleRate() {
        let rates: [Float] = [1.0, 1.5, 2.0, 0.75]
        if let idx = rates.firstIndex(of: rate) {
            rate = rates[(idx + 1) % rates.count]
        } else {
            rate = 1.0
        }
        player?.rate = rate
    }

    var currentText: String { Self.timeText(currentTime) }
    var durationText: String { Self.timeText(duration) }

    static func timeText(_ t: TimeInterval) -> String {
        let total = max(0, Int(t))
        return String(format: "%02d:%02d", total / 60, total % 60)
    }

    private func startTimer() {
        stopTimer()
        timer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
            Task { @MainActor in
                guard let self, let p = self.player else { return }
                self.currentTime = p.currentTime
            }
        }
    }

    private func stopTimer() {
        timer?.invalidate(); timer = nil
    }

    deinit { timer?.invalidate() }
}

extension AudioPlayerModel: AVAudioPlayerDelegate {
    nonisolated func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        Task { @MainActor in
            self.isPlaying = false
            self.currentTime = 0
            self.stopTimer()
        }
    }
}
