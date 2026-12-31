import SwiftUI
import UIKit

/// 阅读页主题：纸感 / 白色 / 夜间
enum ReaderTheme: String, CaseIterable, Identifiable {
    case paper
    case white
    case night

    var id: String { rawValue }

    var name: String {
        switch self {
        case .paper: return "纸感"
        case .white: return "白色"
        case .night: return "夜间"
        }
    }

    var backgroundHex: String {
        switch self {
        case .paper: return "#F7F2E8"
        case .white: return "#FFFFFF"
        case .night: return "#101113"
        }
    }

    var isDark: Bool { self == .night }

    var backgroundColor: Color { Color(readerHex: backgroundHex) }

    var swatchColor: Color {
        switch self {
        case .paper: return Color(red: 0.969, green: 0.949, blue: 0.910)
        case .white: return .white
        case .night: return Color(red: 0.063, green: 0.067, blue: 0.075)
        }
    }
}

extension Color {
    /// 用 "#RRGGBB" 初始化颜色
    init(readerHex hex: String) {
        var value: UInt64 = 0
        let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        _ = Scanner(string: cleaned).scanHexInt64(&value)
        let r = Double((value & 0xFF0000) >> 16) / 255
        let g = Double((value & 0x00FF00) >> 8) / 255
        let b = Double(value & 0x0000FF) / 255
        self.init(red: r, green: g, blue: b)
    }
}

/// 阅读设置取值范围
enum ReaderDefaults {
    static let fontSize: Double = 18
    static let minFontSize: Double = 15
    static let maxFontSize: Double = 24
    static let theme: ReaderTheme = .paper
}
