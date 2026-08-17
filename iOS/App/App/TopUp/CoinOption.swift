//
//  CoinOption.swift
//  App
//
//  Copyright © 2026 Tencent. All rights reserved.
//

import Foundation

/// A coin package offered in the top-up panel.
struct CoinOption {

    let amount: Int

    /// Caption, for example "≈5 min call".
    let description: String

    static let kDefaultOptions: [CoinOption] = [
        CoinOption(amount: 50, description: AppLocalized("app_topup_coin_50")),
        CoinOption(amount: 100, description: AppLocalized("app_topup_coin_100")),
        CoinOption(amount: 150, description: AppLocalized("app_topup_coin_150")),
        CoinOption(amount: 300, description: AppLocalized("app_topup_coin_300")),
        CoinOption(amount: 400, description: AppLocalized("app_topup_coin_400")),
        CoinOption(amount: 600, description: AppLocalized("app_topup_coin_600")),
    ]
}
