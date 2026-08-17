//
//  GiftMessage.swift
//  VideoChat
//
//  Copyright © 2026 Tencent. All rights reserved.
//

import Foundation

struct GiftMessage: Codable {
    let giftId: String
    let giftName: String
    let coins: Int
    let count: Int
    let senderId: String
    let senderName: String
    let callId: String
    let sendTime: Int64

    private enum CodingKeys: String, CodingKey {
        case giftId, giftName, coins, count, senderId, senderName, callId, sendTime
    }

    func toJsonData() -> Data? {
        let dict: [String: Any] = [
            "businessID": Self.businessID,
            "version": Self.version,
            "giftId": giftId,
            "giftName": giftName,
            "coins": coins,
            "count": count,
            "senderId": senderId,
            "senderName": senderName,
            "callId": callId,
            "sendTime": sendTime,
        ]
        return try? JSONSerialization.data(withJSONObject: dict)
    }

    static func parse(_ data: Data?) -> GiftMessage? {
        guard let data = data, !data.isEmpty,
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              json["businessID"] as? String == businessID else {
            return nil
        }
        return GiftMessage(
            giftId: json["giftId"] as? String ?? "",
            giftName: json["giftName"] as? String ?? "",
            coins: json["coins"] as? Int ?? 0,
            count: json["count"] as? Int ?? 1,
            senderId: json["senderId"] as? String ?? "",
            senderName: json["senderName"] as? String ?? "",
            callId: json["callId"] as? String ?? "",
            sendTime: json["sendTime"] as? Int64 ?? 0
        )
    }

    static let businessID = "video_chat_gift"
    private static let version = 1
}
