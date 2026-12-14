import Foundation

/// 模型文件的路径定义（非隔离，供下载器和识别引擎共用）
enum ModelPaths {
    static var folderURL: URL {
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        let folder = dir.appendingPathComponent("SenseVoice", isDirectory: true)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder
    }

    static var modelURL: URL { folderURL.appendingPathComponent("model.int8.onnx") }
    static var tokensURL: URL { folderURL.appendingPathComponent("tokens.txt") }

    static var isReady: Bool {
        let fm = FileManager.default
        return fm.fileExists(atPath: modelURL.path) && fm.fileExists(atPath: tokensURL.path)
    }
}
