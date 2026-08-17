//
//  VideoChatDataReporter.swift
//  VideoChat
//
//  Copyright © 2026 Tencent. All rights reserved.
//

import Foundation
import ImSDK_Plus

public enum VideoChatDataReporter {

    public enum ComponentType: Int {
        case meetPage = 1601
        case conversationPage = 1602
        case callPage = 1603
        case beautyPanel = 1604
    }

    private static let kAPIName = "reportTUIFeatureUsage"

    public static func reportMetrics(_ type: ComponentType) {
        let param: [String: Any] = ["UIComponentType": type.rawValue]
        guard let jsonData = try? JSONSerialization.data(withJSONObject: param),
              let jsonString = String(data: jsonData, encoding: .utf8) else {
            return
        }
        V2TIMManager.sharedInstance().callExperimentalAPI(api: kAPIName,
                                                          param: jsonString as NSObject,
                                                          succ: { _ in },
                                                          fail: { code, desc in
            print("[VideoChatDataReporter]", "reportFeatureUsage failed: \(code) \(desc ?? "")")
        })
    }
}
