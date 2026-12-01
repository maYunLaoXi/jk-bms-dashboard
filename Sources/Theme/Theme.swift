import SwiftUI

enum Theme {
    static let surface = Color(hex: 0x0F131C)
    static let surfaceLowest = Color(hex: 0x0A0E16)
    static let surfaceLow = Color(hex: 0x181C24)
    static let surfaceContainer = Color(hex: 0x1C2028)
    static let surfaceHigh = Color(hex: 0x262A33)
    static let surfaceHighest = Color(hex: 0x31353E)
    static let primary = Color(hex: 0xC3F5FF)
    static let primaryContainer = Color(hex: 0x00E5FF)
    static let onPrimaryContainer = Color(hex: 0x00626E)
    static let secondary = Color(hex: 0x4EDEA3)
    static let error = Color(hex: 0xFFB4AB)
    static let tertiaryContainer = Color(hex: 0xFFC681)
    static let onSurface = Color(hex: 0xDFE2EE)
    static let onSurfaceVariant = Color(hex: 0xBAC9CC)
    static let outlineVariant = Color(hex: 0x3B494C)
}

extension Color {
    init(hex: UInt32) {
        self.init(
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255
        )
    }
}

extension Font {
    /// 等宽字体，用于数值显示（对应设计稿的 JetBrains Mono）
    static func metric(_ size: CGFloat, weight: Font.Weight = .medium) -> Font {
        .system(size: size, weight: weight, design: .monospaced)
    }
}
