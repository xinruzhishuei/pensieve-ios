import SwiftUI

@main
struct PensieveApp: App {
    @StateObject private var store = NoteStore()

    private var preferredScheme: ColorScheme? {
        switch store.appearance {
        case "浅色": return .light
        case "深色": return .dark
        default: return nil
        }
    }

    private var themeTint: Color {
        switch store.themeColor {
        case "鼠尾草绿": return Color(hex: 0x5E8067)
        case "暖砂色": return Color(hex: 0xB07A4B)
        case "石墨灰": return Color(hex: 0x55606B)
        default: return Color.iconBlue
        }
    }

    var body: some Scene {
        WindowGroup {
            HomeView()
                .environmentObject(store)
                .preferredColorScheme(preferredScheme)
                .tint(themeTint)
        }
    }
}
