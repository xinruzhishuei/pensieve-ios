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

    static let samples: [Note] = [
        Note(text: "你好，你在干什么？", duration: 3, time: "20:08"),
        Note(text: "今天忘带饭，明天记得要带饭。", duration: 3, time: "20:08")
    ]
}

@MainActor
final class NoteStore: ObservableObject {
    @Published var notes: [Note] = Note.samples
    @Published var recognitionMode: String = "自动"
    @Published var iCloudEnabled: Bool = false
    // 语音转文字引擎："apple" = 苹果本地识别；"sensevoice" = 下载的离线模型
    @Published var recognitionEngine: String = "apple"

    private let defaults = UserDefaults.standard
    private let notesKey = "pensieve.notes.v1"
    private let modeKey = "pensieve.mode.v1"
    private let cloudKey = "pensieve.cloud.v1"
    private let engineKey = "pensieve.engine.v1"

    init() {
        if let data = defaults.data(forKey: notesKey),
           let decoded = try? JSONDecoder().decode([Note].self, from: data) {
            notes = decoded
        }
        recognitionMode = defaults.string(forKey: modeKey) ?? "自动"
        iCloudEnabled = defaults.bool(forKey: cloudKey)
        recognitionEngine = defaults.string(forKey: engineKey) ?? "apple"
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

    private func persist() {
        if let data = try? JSONEncoder().encode(notes) {
            defaults.set(data, forKey: notesKey)
        }
        defaults.set(recognitionMode, forKey: modeKey)
        defaults.set(iCloudEnabled, forKey: cloudKey)
        defaults.set(recognitionEngine, forKey: engineKey)
    }
}
