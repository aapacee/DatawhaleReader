import SwiftUI
import UIKit

/// Datawhale 品牌色
enum Brand {
    /// 鲸鱼蓝（图标与主按钮）
    static let blue = Color(red: 0.184, green: 0.537, blue: 0.875)
    static let deepBlue = Color(red: 0.118, green: 0.365, blue: 0.667)
    /// 头像底色（深海军蓝）
    static let navy = Color(red: 0.094, green: 0.145, blue: 0.208)
    /// 鲸尾的珊瑚橙
    static let coral = Color(red: 0.949, green: 0.478, blue: 0.176)
}

extension Color {
    /// 兼容浅色 / 深色模式的页面与卡片底色
    static let pageBackground = Color(UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.055, green: 0.059, blue: 0.071, alpha: 1)
            : UIColor(red: 0.953, green: 0.961, blue: 0.980, alpha: 1)
    })

    static let cardBackground = Color(UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.098, green: 0.106, blue: 0.125, alpha: 1)
            : UIColor.white
    })

    static let cardStroke = Color(UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(white: 1, alpha: 0.07)
            : UIColor(white: 0, alpha: 0.05)
    })
}

/// 苹方（PingFang SC）字体辅助方法
extension Font {
    /// 返回苹方字体；weight 会映射到苹方自带的字重（Regular / Medium / Semibold）
    static func pingFang(_ size: CGFloat, weight: UIFont.Weight = .regular) -> Font {
        Font.custom(pingFangName(for: weight), size: size)
    }

    static func pingFangName(for weight: UIFont.Weight) -> String {
        switch weight {
        case .semibold, .bold, .heavy, .black:
            return "PingFangSC-Semibold"
        case .medium:
            return "PingFangSC-Medium"
        case .light, .ultralight, .thin:
            return "PingFangSC-Light"
        default:
            return "PingFangSC-Regular"
        }
    }
}
