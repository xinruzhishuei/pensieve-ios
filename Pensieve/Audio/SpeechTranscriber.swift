import Foundation
import Speech

/// 语音转文字：使用苹果 Speech 框架，优先设备本地识别（on-device）。
enum SpeechTranscriber {

    @MainActor
    static func ensureAuthorization() async -> Bool {
        switch SFSpeechRecognizer.authorizationStatus() {
        case .authorized:
            return true
        case .denied, .restricted:
            return false
        case .notDetermined:
            return await withCheckedContinuation { cont in
                SFSpeechRecognizer.requestAuthorization { status in
                    cont.resume(returning: status == .authorized)
                }
            }
        @unknown default:
            return false
        }
    }

    /// 转录本地音频文件。优先 on-device，失败则回退到系统识别。
    @MainActor
    static func transcribe(url: URL) async -> String? {
        guard await ensureAuthorization() else { return nil }
        guard let recognizer = SFSpeechRecognizer(locale: Locale(identifier: "zh-CN")) else {
            return nil
        }

        let request = SFSpeechURLRecognitionRequest(url: url)
        request.shouldReportPartialResults = false
        // 优先纯本地识别；部分系统/地区不支持时回退到系统识别
        request.requiresOnDeviceRecognition = recognizer.supportsOnDeviceRecognition

        return await withCheckedContinuation { cont in
            var answered = false
            let task = recognizer.recognitionTask(with: request) { result, error in
                guard !answered else { return }
                if let result, result.isFinal {
                    answered = true
                    cont.resume(returning: result.bestTranscription.formattedString)
                } else if error != nil {
                    answered = true
                    cont.resume(returning: nil)
                }
            }
            _ = task
        }
    }
}
