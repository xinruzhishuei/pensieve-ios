import Foundation

struct Note: Identifiable, Codable, Equatable {
    let id: UUID
    var text: String
    var duration: Int      // 秒
    var time: String       // "20:08"

    init(id: UUID = UUID(), text: String, duration: Int, time: String) {
        self.id = id
        self.text = text
        self.duration = duration
        self.time = time
    }

    var durationText: String {
        let m = duration / 60
        let s = duration % 60
        return "\(m):\(String(format: "%02d", s))"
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
    private let notesKey = "pensieve.notes.v1"
    private let modeKey = "pensieve.mode.v1"
    private let cloudKey = "pensieve.cloud.v1"
    private let engineKey = "pensieve.engine.v1"
    private let recognitionLangKey = "pensieve.recognition.lang.v1"
    private let appLangKey = "pensieve.app.lang.v1"
    private let appearanceKey = "pensieve.appearance.v1"
    private let themeKey = "pensieve.theme.v1"

    init() {
        if let data = defaults.data(forKey: notesKey),
           let decoded = try? JSONDecoder().decode([Note].self, from: data) {
            notes = decoded
        }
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

    func add(_ note: Note) {
        notes.insert(note, at: 0)
        persist()
    }

    func delete(_ note: Note) {
        notes.removeAll { $0.id == note.id }
        persist()
    }

    func delete(at offsets: IndexSet) {
        notes.remove(atOffsets: offsets)
        persist()
    }

    func setMode(_ mode: String) {
        recognitionMode = mode
        persist()
    }

    func setEngine(_ engine: String) {
        recognitionEngine = engine
        persist()
    }

    func setCloud(_ on: Bool) {
        iCloudEnabled = on
        persist()
    }

    func setRecognitionLanguage(_ value: String) {
        recognitionLanguage = value
        persist()
    }

    func setAppLanguage(_ value: String) {
        appLanguage = value
        persist()
    }

    func setAppearance(_ value: String) {
        appearance = value
        persist()
    }

    func setThemeColor(_ value: String) {
        themeColor = value
        persist()
    }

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
