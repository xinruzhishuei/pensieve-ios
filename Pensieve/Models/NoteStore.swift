import Foundation

struct Note: Identifiable, Codable, Equatable {
    let id: UUID
    var text: String                 // 转写全文
    var duration: Int                // 秒
    var time: String                 // "18:40"
    var audioFileName: String?       // Documents/Recordings 下的文件名
    var createdAt: Date?             // 完整创建时间
    var location: String?            // "娄底市 · 娄星区"
    var title: String?               // 自定义标题
    var isPinned: Bool               // 置顶
    var isMarked: Bool               // 重点标记

    init(
        id: UUID = UUID(),
        text: String,
        duration: Int,
        time: String,
        audioFileName: String? = nil,
        createdAt: Date? = nil,
        location: String? = nil,
        title: String? = nil,
        isPinned: Bool = false,
        isMarked: Bool = false
    ) {
        self.id = id
        self.text = text
        self.duration = duration
        self.time = time
        self.audioFileName = audioFileName
        self.createdAt = createdAt
        self.location = location
        self.title = title
        self.isPinned = isPinned
        self.isMarked = isMarked
    }

    var durationText: String {
        let m = duration / 60
        let s = duration % 60
        return "\(m):\(String(format: "%02d", s))"
    }

    /// 详情页显示标题：自定义标题 > 转写首行 > 默认
    var displayTitle: String {
        if let t = title, !t.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { return t }
        let firstLine = text.split(separator: "\n").first.map(String.init) ?? ""
        return firstLine.isEmpty ? "语音笔记" : String(firstLine.prefix(24))
    }

    /// 完整日期文字
    var fullDateText: String {
        guard let d = createdAt else { return time }
        let f = DateFormatter()
        f.locale = Locale(identifier: "zh_CN")
        f.dateFormat = "yyyy年M月d日 HH:mm"
        return f.string(from: d)
    }

    /// 首页卡片的简短日期文字
    var shortDateText: String {
        guard let d = createdAt else { return time }
        let f = DateFormatter()
        f.locale = Locale(identifier: "zh_CN")
        f.dateFormat = "M月d日 HH:mm"
        return f.string(from: d)
    }

    /// 音频文件 URL
    var audioURL: URL? {
        guard let name = audioFileName else { return nil }
        return NoteStore.recordingsDir.appendingPathComponent(name)
    }
}

@MainActor
final class NoteStore: ObservableObject {
    @Published var notes: [Note] = []
    @Published var recognitionMode: String = "自动"
    @Published var iCloudEnabled: Bool = false
    // 语音转文字引擎："apple" = 苹果本地识别；"sensevoice" = 下载的离线模型
    @Published var recognitionEngine: String = "apple"
    // 识别语言（影响语音转文字的 locale）
    @Published var recognitionLanguage: String = "跟随系统"
    // App 界面语言
    @Published var appLanguage: String = "跟随系统"
    // 外观 / 主题
    @Published var appearance: String = "跟随系统"
    @Published var themeColor: String = "清透蓝"

    private let defaults = UserDefaults.standard
    private let notesKey = "pensieve.notes.v2"
    private let modeKey = "pensieve.mode.v1"
    private let cloudKey = "pensieve.cloud.v1"
    private let engineKey = "pensieve.engine.v1"
    private let recognitionLangKey = "pensieve.recognition.lang.v1"
    private let appLangKey = "pensieve.app.lang.v1"
    private let appearanceKey = "pensieve.appearance.v1"
    private let themeKey = "pensieve.theme.v1"

    /// 录音永久存储目录
    nonisolated static let recordingsDir: URL = {
        let dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Recordings", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }()

    init() {
        // 优先读 v2，兼容旧 v1
        var loaded: [Note]? = nil
        if let data = defaults.data(forKey: notesKey),
           let decoded = try? JSONDecoder().decode([Note].self, from: data) {
            loaded = decoded
        } else if let data = defaults.data(forKey: "pensieve.notes.v1"),
                  let decoded = try? JSONDecoder().decode([Note].self, from: data) {
            loaded = decoded
        }
        notes = loaded ?? []
        recognitionMode = defaults.string(forKey: modeKey) ?? "自动"
        iCloudEnabled = defaults.bool(forKey: cloudKey)
        recognitionEngine = defaults.string(forKey: engineKey) ?? "apple"
        recognitionLanguage = defaults.string(forKey: recognitionLangKey) ?? "跟随系统"
        appLanguage = defaults.string(forKey: appLangKey) ?? "跟随系统"
        appearance = defaults.string(forKey: appearanceKey) ?? "跟随系统"
        themeColor = defaults.string(forKey: themeKey) ?? "清透蓝"
    }

    /// 识别语言对应的 locale 标识；跟随系统返回 nil
    var recognitionLocaleID: String? {
        switch recognitionLanguage {
        case "简体中文": return "zh-CN"
        case "英语（美国）": return "en-US"
        case "日语": return "ja-JP"
        default: return nil
        }
    }

    /// 首页展示顺序：置顶优先
    var sortedNotes: [Note] {
        notes.sorted { a, b in
            if a.isPinned != b.isPinned { return a.isPinned }
            let da = a.createdAt ?? .distantPast
            let db = b.createdAt ?? .distantPast
            return da > db
        }
    }

    func add(_ note: Note) {
        notes.insert(note, at: 0)
        persist()
    }

    func update(_ note: Note) {
        guard let idx = notes.firstIndex(where: { $0.id == note.id }) else { return }
        notes[idx] = note
        persist()
    }

    func delete(_ note: Note) {
        notes.removeAll { $0.id == note.id }
        if let name = note.audioFileName {
            try? FileManager.default.removeItem(at: NoteStore.recordingsDir.appendingPathComponent(name))
        }
        persist()
    }

    func delete(at offsets: IndexSet) {
        let targets = offsets.map { notes[$0] }
        targets.forEach { n in
            if let name = n.audioFileName {
                try? FileManager.default.removeItem(at: NoteStore.recordingsDir.appendingPathComponent(name))
            }
        }
        notes.remove(atOffsets: offsets)
        persist()
    }

    func setMode(_ mode: String) { recognitionMode = mode; persist() }
    func setEngine(_ engine: String) { recognitionEngine = engine; persist() }
    func setCloud(_ on: Bool) { iCloudEnabled = on; persist() }
    func setRecognitionLanguage(_ value: String) { recognitionLanguage = value; persist() }
    func setAppLanguage(_ value: String) { appLanguage = value; persist() }
    func setAppearance(_ value: String) { appearance = value; persist() }
    func setThemeColor(_ value: String) { themeColor = value; persist() }

    private func persist() {
        if let data = try? JSONEncoder().encode(notes) {
            defaults.set(data, forKey: notesKey)
        }
        defaults.set(recognitionMode, forKey: modeKey)
        defaults.set(iCloudEnabled, forKey: cloudKey)
        defaults.set(recognitionEngine, forKey: engineKey)
        defaults.set(recognitionLanguage, forKey: recognitionLangKey)
        defaults.set(appLanguage, forKey: appLangKey)
        defaults.set(appearance, forKey: appearanceKey)
        defaults.set(themeColor, forKey: themeKey)
    }
}
