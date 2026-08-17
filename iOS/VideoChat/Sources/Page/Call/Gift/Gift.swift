//
//  Gift.swift
//  VideoChat
//
//  Copyright © 2026 Tencent. All rights reserved.
//

import Foundation

struct Gift {
    let giftId: String
    /// Localization key; read ``localizedName`` for display.
    let nameKey: String
    let coins: Int
    let iconName: String?
    let iconEmoji: String
    let animationUrl: String

    /// Resolved at call time so it follows the current language.
    var localizedName: String {
        return VideoChatLocalized(nameKey)
    }
}

enum GiftRepository {

    static let all: [Gift] = [
        Gift(
            giftId: "crown", nameKey: "videochat_gift_name_crown", coins: 99,
            iconName: "icon_gift_onlyyou", iconEmoji: "👑",
            animationUrl: "https://dldir1.qq.com/hudongzhibo/TRTC/TUIKit/Gift/mp4/OnlyYou.mp4"
        ),
        Gift(
            giftId: "castle", nameKey: "videochat_gift_name_castle", coins: 1314,
            iconName: "icon_gift_romanticsail", iconEmoji: "🏰",
            animationUrl: "https://dldir1.qq.com/hudongzhibo/TRTC/TUIKit/Gift/mp4/RomanticSail.mp4"
        ),
        Gift(giftId: "rose", nameKey: "videochat_gift_name_rose", coins: 10,
             iconName: nil, iconEmoji: "🌹", animationUrl: ""),
        Gift(giftId: "kiss", nameKey: "videochat_gift_name_kiss", coins: 52,
             iconName: nil, iconEmoji: "💋", animationUrl: ""),
        Gift(giftId: "bouquet", nameKey: "videochat_gift_name_bouquet", coins: 188,
             iconName: nil, iconEmoji: "💐", animationUrl: ""),
        Gift(giftId: "car", nameKey: "videochat_gift_name_car", coins: 520,
             iconName: nil, iconEmoji: "🏎️", animationUrl: ""),
    ]

    static func findById(_ giftId: String) -> Gift? {
        return all.first { $0.giftId == giftId }
    }
}
