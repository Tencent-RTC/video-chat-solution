//
//  Theme.swift
//  VideoChat
//
//  Copyright © 2026 Tencent. All rights reserved.
//

import UIKit

/// Global color palette. Assign `primaryColor` / `accentColor` at launch and the whole UI follows.
///
/// - Note: TUIKit chat components resolve colors through `TUIThemeManager` and do
///   not follow `primaryColor`. See `AppDelegate.setupChatTheme()`.
public enum Theme {

    // MARK: - Brand Colors

    public static var primaryColor = UIColor(hex: 0xC026D3)
    public static var accentColor = UIColor(hex: 0xFF2D78)

    public static var gradientColors: [UIColor] { [accentColor, primaryColor] }

    // MARK: - Text

    public static let textWhite = UIColor(hex: 0xFFFFFF)
    public static let textWhite80 = UIColor(hex: 0xFFFFFF, alpha: 0.8)
    public static let textPrimary = UIColor(hex: 0x1F2937)
    public static let textSecondary = UIColor(hex: 0x374151)
    public static let textHint = UIColor(hex: 0x9CA3AF)
    public static let textDanger = UIColor(hex: 0xEF4444)

    // MARK: - Background

    public static var bgPageTop: UIColor { primaryColor.tinted(ratio: 0.92) }
    public static var bgPageMid: UIColor { primaryColor.tinted(ratio: 0.95) }
    public static let bgPageBottom = UIColor(hex: 0xEFF6FF)

    public static let bgCardWhite = UIColor(hex: 0xFFFFFF, alpha: 0.95)
    public static let bgCardSolidWhite = UIColor(hex: 0xFFFFFF)
    public static let bgOnlineGreen = UIColor(hex: 0x22C55E)
    public static let bgOverlayDark = UIColor(hex: 0x000000, alpha: 0.33)
    public static let bgPanelDark = UIColor(hex: 0x1A1A1A)
    public static let bgPageLight = UIColor(hex: 0xFCFCFD)
    public static let strokeCardBorder = UIColor(hex: 0xE5E7EB)

    // MARK: - Tag

    public static var bgTagPurple: UIColor { primaryColor.tinted(ratio: 0.90) }
    public static var bgTagPurpleLight: UIColor { primaryColor.tinted(ratio: 0.93) }
    public static var strokeTagLight: UIColor { primaryColor.withAlphaComponent(0.4) }
    public static var textTagLight: UIColor { primaryColor.darkened(by: 0.1) }
    public static let bgTagFrosted = UIColor(hex: 0xFFFFFF, alpha: 0.25)

    // MARK: - Divider

    public static let strokeDividerLight = UIColor(hex: 0x000000, alpha: 0.08)

    // MARK: - Gradient Layers

    public static func horizontalGradientLayer(cornerRadius: CGFloat = 0) -> CAGradientLayer {
        let layer = CAGradientLayer()
        layer.colors = gradientColors.map { $0.cgColor }
        layer.startPoint = CGPoint(x: 0, y: 0.5)
        layer.endPoint = CGPoint(x: 1, y: 0.5)
        layer.cornerRadius = cornerRadius
        return layer
    }

    public static func pageBackgroundLayer() -> CAGradientLayer {
        let layer = CAGradientLayer()
        layer.colors = [bgPageTop.cgColor, bgPageMid.cgColor, bgPageBottom.cgColor]
        layer.locations = [0.0, 0.5, 1.0]
        layer.startPoint = CGPoint(x: 0.5, y: 0)
        layer.endPoint = CGPoint(x: 0.5, y: 1)
        return layer
    }

    /// Paints the brand gradient onto a label's text. The label must already be laid out.
    public static func applyGradientText(to label: UILabel) {
        guard label.bounds.width > 0, label.bounds.height > 0 else { return }
        let gradientLayer = horizontalGradientLayer()
        gradientLayer.frame = label.bounds

        let renderer = UIGraphicsImageRenderer(bounds: label.bounds)
        let gradientImage = renderer.image { context in
            gradientLayer.render(in: context.cgContext)
        }
        label.textColor = UIColor(patternImage: gradientImage)
    }

    public static func toggleTabText(_ label: UILabel, selected: Bool) {
        if selected {
            applyGradientText(to: label)
        } else {
            label.textColor = textHint
        }
    }
}

// MARK: - UIColor Convenience

public extension UIColor {

    convenience init(hex: UInt32, alpha: CGFloat = 1.0) {
        let red = CGFloat((hex & 0xFF0000) >> 16) / 255.0
        let green = CGFloat((hex & 0x00FF00) >> 8) / 255.0
        let blue = CGFloat(hex & 0x0000FF) / 255.0
        self.init(red: red, green: green, blue: blue, alpha: alpha)
    }

    /// Blends toward white: `0` keeps the color unchanged, `1` returns white.
    func tinted(ratio: CGFloat) -> UIColor {
        var red: CGFloat = 0, green: CGFloat = 0, blue: CGFloat = 0, alpha: CGFloat = 0
        getRed(&red, green: &green, blue: &blue, alpha: &alpha)
        return UIColor(red: red + (1 - red) * ratio,
                       green: green + (1 - green) * ratio,
                       blue: blue + (1 - blue) * ratio,
                       alpha: alpha)
    }

    /// Blends toward black: `0` keeps the color unchanged, `1` returns black.
    func darkened(by amount: CGFloat) -> UIColor {
        var red: CGFloat = 0, green: CGFloat = 0, blue: CGFloat = 0, alpha: CGFloat = 0
        getRed(&red, green: &green, blue: &blue, alpha: &alpha)
        return UIColor(red: max(red - amount, 0),
                       green: max(green - amount, 0),
                       blue: max(blue - amount, 0),
                       alpha: alpha)
    }
}
