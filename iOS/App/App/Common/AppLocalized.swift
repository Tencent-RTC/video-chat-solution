//
//  AppLocalized.swift
//  App
//
//  Copyright © 2026 Tencent. All rights reserved.
//

import Foundation

/// Returns a localized string from the app layer's string tables, or the key itself when no
/// entry matches, which makes missing translations obvious during development.
func AppLocalized(_ key: String) -> String {
    return NSLocalizedString(key, comment: "")
}
