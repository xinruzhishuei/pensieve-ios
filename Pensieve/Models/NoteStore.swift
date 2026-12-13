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

    private let defaults = UserDefaults.standard
    private let notesKey = "pensieve.notes.v1"
    private let modeKey = "pensieve.mode.v1"
    private let cloudKey = "pensieve.cloud.v1"

    init() {
        if let data = defaults.data(forKey: notesKey),
           let decoded = try? JSONDecoder().decode([Note].self, from: data) {
            notes = decoded
        }
        recognitionMode = defaults.string(forKey: modeKey) ?? "自动"
        iCloudEnabled = defaults.bool(forKey: cloudKey)
    }

    func add(_ note: Note) {
        notes.insert(note, at: 0)
        persist()
    }

    func setMode(_ mode: String) {
        recognitionMode = mode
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
    }
}
