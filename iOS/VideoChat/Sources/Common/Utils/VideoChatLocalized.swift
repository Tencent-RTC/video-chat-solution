//
//  VideoChatLocalized.swift
//  VideoChat
//
//  Copyright © 2026 Tencent. All rights reserved.
//

import Foundation
import UIKit

// MARK: - Bundle

enum VideoChatBundle {

    static let resources: Bundle = {
        let hostBundle = Bundle(for: BundleToken.self)
        guard let url = hostBundle.url(forResource: "VideoChatBundle", withExtension: "bundle"),
              let bundle = Bundle(url: url) else {
            return hostBundle
        }
        return bundle
    }()

    static func getBundleImage(name: String) -> UIImage? {
        return UIImage(named: name, in: resources, compatibleWith: nil)
    }

    private class BundleToken {}
}

// MARK: - Localization

func VideoChatLocalized(_ key: String) -> String {
    let localized = VideoChatBundle.resources.localizedString(forKey: key, value: nil, table: "VideoChatLocalized")
    if localized != key {
        return localized
    }
    return kFallbackStrings[key] ?? key
}

// English fallback strings, used only when a key is missing from the bundle.
//
// The shipped translations live in Resources/Localized/VideoChatLocalized.xcstrings, which is
// what the podspec compiles into the bundle; the sibling .lproj directories are kept for
// compatibility with already released versions. A new key must be added to the .xcstrings file,
// otherwise lookups fall through to this dictionary and always render in English.
private let kFallbackStrings: [String: String] = [
    "videochat_gender_male": "♂ Male",
    "videochat_gender_female": "♀ Female",
    "videochat_gender_secret": "Secret",
    "videochat_toast_error_already_in_call": "You are currently on a call.",
    "videochat_toast_error_call_self": "You cannot call yourself.",
    "videochat_toast_other_party_hung_up": "The other party hung up",
    "videochat_toast_other_party_declined": "The other party declined",
    "videochat_toast_other_party_no_response": "The other party did not respond",
    "videochat_toast_other_party_busy": "The other party is busy",
    "videochat_toast_other_party_cancelled": "The other party cancelled",
    "videochat_toast_permission_denied": "Camera or microphone permission denied",
    "videochat_meet_empty": "No users yet",
    "videochat_btn_chat": "Chat",
    "videochat_btn_follow": "+ Follow",
    "videochat_btn_following": "Following",
    "videochat_online_badge": "● Online",
    "videochat_user_id_format": "ID: %@",
    "videochat_user_id_copied": "ID copied",
    "videochat_age_format": "%d years old",
    "videochat_stat_following": " Following",
    "videochat_stat_followers": " Followers",
    "videochat_stat_likes": " Likes",
    "videochat_default_signature": "This user hasn't filled out their bio yet",
    "videochat_expand": "Expand",
    "videochat_collapse": "Collapse",
    "videochat_moments": "Moments",
    "videochat_follow_failed": "Failed to follow. Please try again later.",
    "videochat_unfollow_failed": "Failed to unfollow. Please try again later.",
    "videochat_follow": "+ Follow",
    "videochat_followed": "Following",
    "videochat_text_speaker": "Speaker",
    "videochat_text_mic": "Mic",
    "videochat_text_enable_mute": "Mic off",
    "videochat_text_disable_mute": "Mic on",
    "videochat_text_enable_camera": "Camera on",
    "videochat_text_disable_camera": "Camera off",
    "videochat_text_gift": "Gift",
    "videochat_text_hangup": "Hang up",
    "videochat_text_decline": "Decline",
    "videochat_text_dialing": "Accept",
    "videochat_text_video_call": "Video Call",
    "videochat_online_status": "Online Status",
    "videochat_voice_changer": "Voice Changer",
    "videochat_beauty": "Beauty",
    "videochat_my_gifts": "My Gifts",
    "videochat_logout_title": "Log out",
    "videochat_wip_toast": "Coming soon, stay tuned",
    "videochat_beauty_unavailable": "Beauty is not available in this build",
    "videochat_conversation_empty": "No conversations yet",
    "videochat_back": "Back",
    "videochat_confirm": "OK",
    "videochat_logout_failed": "Log out failed",
    "videochat_accept_failed": "Accept failed",
    "videochat_gift_balance": "Balance %@",
    "videochat_gift_recharge": "Recharge",
    "videochat_gift_send": "Send",
    "videochat_gift_banner_title": "Sent %@",
    "videochat_gift_banner_subtitle": "Light up the moment for TA 💗",
    "videochat_gift_recharge_wip": "Recharge coming soon",
    "videochat_text_voice_changer": "Voice",
    "videochat_call_started_cost_hint": "10 coins per minute after connected",
    "videochat_gift_name_crown": "Only You",
    "videochat_gift_name_castle": "Romantic Sail",
    "videochat_gift_name_rose": "Rose",
    "videochat_gift_name_kiss": "Kiss",
    "videochat_gift_name_bouquet": "Bouquet",
    "videochat_gift_name_car": "Sports Car",
]
