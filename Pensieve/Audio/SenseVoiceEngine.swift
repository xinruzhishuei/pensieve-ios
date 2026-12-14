import Foundation
import AVFoundation
import SherpaOnnx

/// 用 sherpa-onnx SenseVoice 模型做真正的端侧语音识别。
/// 模型文件由 ModelDownloader 下载到沙盒，识别全程离线。
enum SenseVoiceEngine {

    /// 模型 + tokens 都就绪时才可用
    static func isReady() -> Bool {
        let d = ModelDownloader()
        return d.isModelReady
    }

    /// 识别本地录音（m4a/AAC），返回转写文本。失败返回 nil。
    static func transcribe(url: URL) -> String? {
        let d = ModelDownloader()
        guard d.isModelReady else { return nil }
        let modelPath = d.localModelURL.path
        let tokensPath = d.localTokensURL.path

        // 读取 AudioFile 并转换为 16kHz 单声道 Float 样本
        guard let samples = resampleTo16kMono(url: url) else { return nil }
        if samples.isEmpty { return nil }

        let senseVoiceConfig = sherpaOnnxOfflineSenseVoiceModelConfig(
            model: modelPath,
            useInverseTextNormalization: true
        )
        let modelConfig = sherpaOnnxOfflineModelConfig(
            tokens: tokensPath,
            debug: 0,
            senseVoice: senseVoiceConfig
        )
        let featConfig = sherpaOnnxFeatureConfig(sampleRate: 16000, featureDim: 80)
        var config = sherpaOnnxOfflineRecognizerConfig(
            featConfig: featConfig,
            modelConfig: modelConfig
        )

        let recognizer = SherpaOnnxOfflineRecognizer(config: &config)
        let result = recognizer.decode(samples: samples, sampleRate: 16000)
        let text = result.text.trimmingCharacters(in: .whitespacesAndNewlines)
        return text.isEmpty ? nil : text
    }

    /// 用 AVAudioFile 读取任意格式音频，重采样为 16kHz 单声道 PCM Float 数组
    private static func resampleTo16kMono(url: URL) -> [Float]? {
        do {
            let file = try AVAudioFile(forReading: url)
            let srcFormat = file.processingFormat
            let targetFormat = AVAudioFormat(
                commonFormat: .pcmFormatFloat32,
                sampleRate: 16000,
                channels: 1,
                interleaved: false
            )!

            // 先把文件完整读入原始格式的缓冲
            let srcFrames = AVAudioFrameCount(file.length)
            guard let srcBuffer = AVAudioPCMBuffer(pcmFormat: srcFormat, frameCapacity: srcFrames) else {
                return nil
            }
            try file.read(into: srcBuffer)

            var output: AVAudioPCMBuffer
            if srcFormat.sampleRate == 16000 && srcFormat.channelCount == 1,
               let direct = srcBuffer.floatChannelData {
                // 已是目标格式，直接取样本
                return Array(UnsafeBufferPointer(start: direct[0], count: Int(srcBuffer.frameLength)))
            } else if let converter = AVAudioConverter(from: srcFormat, to: targetFormat) {
                let ratio = 16000.0 / srcFormat.sampleRate
                let dstCapacity = AVAudioFrameCount(Double(srcBuffer.frameLength) * ratio) + 1024
                guard let converted = AVAudioPCMBuffer(pcmFormat: targetFormat, frameCapacity: dstCapacity) else {
                    return nil
                }
                var consumed = false
                var convError: NSError?
                converter.convert(to: converted, error: &convError) { _, outStatus in
                    if consumed {
                        outStatus.pointee = .noDataNow
                        return nil
                    }
                    consumed = true
                    outStatus.pointee = .haveData
                    return srcBuffer
                }
                if let convError = convError {
                    print("sherpa resample error: \(convError)")
                    return nil
                }
                output = converted
            } else {
                return nil
            }

            guard let channel = output.floatChannelData else { return nil }
            return Array(UnsafeBufferPointer(start: channel[0], count: Int(output.frameLength)))
        } catch {
            print("sherpa read audio error: \(error)")
            return nil
        }
    }
}
