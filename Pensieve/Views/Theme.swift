import SwiftUI

extension Color {
    init(hex: UInt32, alpha: Double = 1) {
        let r = Double((hex >> 16) & 0xFF) / 255
        let g = Double((hex >> 8) & 0xFF) / 255
        let b = Double(hex & 0xFF) / 255
        self.init(.sRGB, red: r, green: g, blue: b, opacity: alpha)
    }

    static let brandOrange = Color(hex: 0xF2A24C)
    static let brandOrangeDark = Color(hex: 0xE99138)
    static let brandOrangeLight = Color(hex: 0xF6B367)
    static let recordRed = Color(hex: 0xFF3B30)
    static let aiPurple = Color(hex: 0x8B5CF6)
    static let cloudBlue = Color(hex: 0x3B82F6)
    static let langGreen = Color(hex: 0x34A853)
    static let cardBG = Color(hex: 0xF2F2F7)
    static let tintOrange = Color(hex: 0xFDF0E4)
}
