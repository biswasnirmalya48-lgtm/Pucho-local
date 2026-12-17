import SwiftUI

extension Color {
    init(hex: String, alpha: Double = 1) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 8:
            a = (int >> 40) & 0xFF
            r = (int >> 32) & 0xFF
            g = (int >> 24) & 0xFF
            b = (int >> 16) & 0xFF
        case 6:
            a = 255
            r = (int >> 16) & 0xFF
            g = (int >> 8) & 0xFF
            b = int & 0xFF
        case 4:
            a = ((int >> 20) & 0xF) * 17
            r = ((int >> 16) & 0xF) * 17
            g = ((int >> 12) & 0xF) * 17
            b = ((int >> 8) & 0xF) * 17
        case 3:
            a = 255
            r = ((int >> 8) & 0xF) * 17
            g = ((int >> 4) & 0xF) * 17
            b = (int & 0xF) * 17
        default:
            a = 255
            r = 0
            g = 0
            b = 0
        }
        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: Double(a) / 255 * alpha
        )
    }
}

extension Font {
    static func pucho(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font {
        let name: String
        switch weight {
        case .bold, .heavy, .black: name = "AvenirNext-Bold"
        case .semibold: name = "AvenirNext-DemiBold"
        case .medium: name = "AvenirNext-Medium"
        default: name = "AvenirNext-Regular"
        }
        return .custom(name, size: size)
    }
}

extension ShapeStyle where Self == Color {
    static var Background: Color { Color(hex: "F3EDE2") }
    static var Surface: Color { Color(hex: "FBF8F2") }
    static var TopBar: Color { Color(hex: "F3EDE2") }
    static var TopBarSecondary: Color { Color(hex: "F3EDE2") }
    static var BottomBar: Color { Color(hex: "F3EDE2") }
    static var BottomBarSecondary: Color { Color(hex: "F3EDE2") }
    static var InputField: Color { Color(hex: "FBF8F2") }
    static var UserBubble: Color { Color(hex: "2A2824") }
    static var AssistantBubble: Color { Color(hex: "FBF8F2") }
    static var Hairline: Color { Color(hex: "E2DACE") }
    static var Ink: Color { Color(hex: "1C1A16") }
    static var Muted: Color { Color(hex: "7B7466") }
    static var Accent: Color { Color(hex: "1C1A16") }
    static var Chip: Color { Color(hex: "ECE5D8") }
}
