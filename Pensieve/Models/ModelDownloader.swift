import Foundation

/// 真实的 SenseVoice 离线模型下载管理器。
/// 下载 sherpa-onnx SenseVoice ONNX 模型 + tokens.txt 到 App 沙盒，支持进度/暂停/删除/状态持久化。
@MainActor
final class ModelDownloader: ObservableObject {

    @Published var isDownloading = false
    @Published var progress: Double = 0
    @Published var downloadedBytes: Int64 = 0
    @Published var totalBytes: Int64 = 0
    @Published var isDownloaded = false
    @Published var errorMessage: String?
    @Published var speedText: String = ""
    @Published var remainingText: String = ""

    // 模型固定大小（字节），当服务器不返回 Content-Length 时用于计算进度
    static let modelBytes: Int64 = 239_233_841

    // 国内镜像优先（hf-mirror），失败自动回退到 HuggingFace 官方源
    private static let baseMirror = "https://hf-mirror.com/csukuangfj/sherpa-onnx-sense-voice-zh-en-ja-ko-yue-2024-07-17/resolve/main"
    private static let baseOfficial = "https://huggingface.co/csukuangfj/sherpa-onnx-sense-voice-zh-en-ja-ko-yue-2024-07-17/resolve/main"

    static let modelURL = URL(string: "\(baseMirror)/model.int8.onnx?download=true")!
    static let fallbackURL = URL(string: "\(baseOfficial)/model.int8.onnx?download=true")!
    static let tokensURL = URL(string: "\(baseMirror)/tokens.txt")!
    static let tokensFallbackURL = URL(string: "\(baseOfficial)/tokens.txt")!

    private var useFallback = false
    private var lastBytes: Int64 = 0
    private var lastUpdate = Date()
    private var downloadingTokens = false

    private var session: URLSession?
    private var downloadTask: URLSessionDownloadTask?
    private var resumeData: Data?

    private let defaults = UserDefaults.standard
    private let doneKey = "pensensevoice.model.downloaded.v2"
    private let sizeKey = "pensensevoice.model.size.v2"

    var folderURL: URL {
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        let folder = dir.appendingPathComponent("SenseVoice", isDirectory: true)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder
    }

    var localModelURL: URL { folderURL.appendingPathComponent("model.int8.onnx") }
    var localTokensURL: URL { folderURL.appendingPathComponent("tokens.txt") }

    /// 模型 + tokens 两个文件都在才算真正可用
    var isModelReady: Bool {
        let fm = FileManager.default
        return fm.fileExists(atPath: localModelURL.path) && fm.fileExists(atPath: localTokensURL.path)
    }

    var modelSizeText: String {
        guard isDownloaded else { return "" }
        let b = defaults.object(forKey: sizeKey) as? Int64 ?? Int64(localFileSize)
        return ByteCountFormatter.string(fromByteCount: b, countStyle: .file)
    }

    private var localFileSize: UInt64 {
        guard let attrs = try? FileManager.default.attributesOfItem(atPath: localModelURL.path),
              let size = attrs[.size] as? NSNumber else { return 0 }
        return size.uint64Value
    }

    init() {
        isDownloaded = defaults.bool(forKey: doneKey) && isModelReady
        // 兼容旧版：标记过下载但缺 tokens 时，重置状态
        if defaults.bool(forKey: doneKey) && !isModelReady {
            defaults.set(false, forKey: doneKey)
        }
    }

    func start() {
        guard !isDownloading else { return }
        errorMessage = nil
        isDownloading = true
        isDownloaded = false
        progress = 0
        downloadedBytes = 0
        downloadingTokens = false
        speedText = ""
        remainingText = ""
        lastBytes = 0
        lastUpdate = Date()

        let cfg = URLSessionConfiguration.default
        let delegate = DownloadProgressDelegate(parent: self)
        session = URLSession(configuration: cfg, delegate: delegate, delegateQueue: nil)

        if let resumeData {
            downloadTask = session?.downloadTask(withResumeData: resumeData)
        } else {
            downloadTask = session?.downloadTask(with: useFallback ? Self.fallbackURL : Self.modelURL)
        }
        downloadTask?.resume()
    }

    func pause() {
        downloadTask?.cancel { [weak self] data in
            Task { @MainActor in
                self?.resumeData = data
                self?.isDownloading = false
                self?.speedText = ""
            }
        }
    }

    func cancel() {
        downloadTask?.cancel()
        downloadTask = nil
        resumeData = nil
        session?.invalidateAndCancel()
        session = nil
        isDownloading = false
        isDownloaded = false
        downloadingTokens = false
        progress = 0
        errorMessage = nil
        speedText = ""
        remainingText = ""
    }

    func delete() {
        cancel()
        try? FileManager.default.removeItem(at: localModelURL)
        try? FileManager.default.removeItem(at: localTokensURL)
        defaults.set(false, forKey: doneKey)
        defaults.removeObject(forKey: sizeKey)
    }

    // MARK: 由下载代理回调（主线程）
    func received(bytes: Int64, total: Int64) {
        guard !downloadingTokens else { return }
        downloadedBytes = bytes
        // 服务器未返回有效 Content-Length 时用已知大小兜底
        let effectiveTotal = total > 0 ? total : Self.modelBytes
        totalBytes = effectiveTotal
        progress = min(1, Double(bytes) / Double(effectiveTotal))

        // 计算实时速度（每 0.5 秒刷新一次）
        let now = Date()
        let dt = now.timeIntervalSince(lastUpdate)
        if dt >= 0.5 {
            let delta = bytes - lastBytes
            if delta > 0 {
                let bps = Double(delta) / dt
                speedText = ByteCountFormatter.string(fromByteCount: Int64(bps), countStyle: .file) + "/s"
                let remain = Double(max(0, effectiveTotal - bytes)) / bps
                remainingText = Self.format(seconds: remain)
            }
            lastBytes = bytes
            lastUpdate = now
        }
    }

    private static func format(seconds: Double) -> String {
        guard seconds.isFinite, seconds > 0 else { return "" }
        let s = Int(seconds)
        if s < 60 { return "约 \(s) 秒" }
        if s < 3600 { return "约 \(s / 60) 分 \(s % 60) 秒" }
        return "约 \(s / 3600) 小时 \(s % 3600 / 60) 分"
    }

    func finished(location: URL) {
        do {
            if FileManager.default.fileExists(atPath: localModelURL.path) {
                try FileManager.default.removeItem(at: localModelURL)
            }
            try FileManager.default.moveItem(at: location, to: localModelURL)
            session?.invalidateAndCancel()
            session = nil
            // 模型保存成功，接着下载 tokens.txt
            Task { @MainActor in
                await self.downloadTokens()
            }
        } catch {
            errorMessage = "保存模型失败：\(error.localizedDescription)"
            isDownloading = false
        }
    }

    /// 下载小的 tokens 文件（几 KB），两个文件齐了才算完成
    private func downloadTokens() async {
        downloadingTokens = true
        progress = 1
        speedText = ""
        remainingText = ""

        func fetch(_ url: URL) async -> Data? {
            do {
                let (data, response) = try await URLSession.shared.data(from: url)
                if let http = response as? HTTPURLResponse, http.statusCode == 200 {
                    return data
                }
                return nil
            } catch {
                return nil
            }
        }

        var data = await fetch(Self.tokensURL)
        if data == nil { data = await fetch(Self.tokensFallbackURL) }

        guard let tokens = data, tokens.count > 100 else {
            errorMessage = "模型已下载，但 tokens 文件获取失败，请重试"
            isDownloading = false
            downloadingTokens = false
            return
        }

        do {
            try tokens.write(to: localTokensURL, options: .atomic)
            let size = localFileSize
            isDownloaded = true
            isDownloading = false
            downloadingTokens = false
            progress = 1
            resumeData = nil
            defaults.set(true, forKey: doneKey)
            defaults.set(Int64(size), forKey: sizeKey)
        } catch {
            errorMessage = "保存 tokens 失败：\(error.localizedDescription)"
            isDownloading = false
            downloadingTokens = false
        }
    }

    func failed(_ message: String) {
        // 镜像源失败且尚未回退过 → 自动切换官方源重试
        if !useFallback && progress < 1 {
            useFallback = true
            resumeData = nil
            errorMessage = nil
            DispatchQueue.main.async { [weak self] in
                self?.start()
            }
            return
        }
        errorMessage = message
        isDownloading = false
        speedText = ""
        remainingText = ""
    }
}

private final class DownloadProgressDelegate: NSObject, URLSessionDownloadDelegate {
    weak var parent: ModelDownloader?
    init(parent: ModelDownloader) { self.parent = parent }

    func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask,
                    didWriteData bytesWritten: Int64, totalBytesWritten: Int64,
                    totalBytesExpectedToWrite: Int64) {
        let parent = self.parent
        Task { @MainActor in
            parent?.received(bytes: totalBytesWritten, total: totalBytesExpectedToWrite)
        }
    }

    func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask,
                    didFinishDownloadingTo location: URL) {
        let parent = self.parent
        Task { @MainActor in
            parent?.finished(location: location)
        }
    }

    func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
        guard let error else { return }
        let parent = self.parent
        let msg = error.localizedDescription
        Task { @MainActor in
            parent?.failed(msg)
        }
    }
}
