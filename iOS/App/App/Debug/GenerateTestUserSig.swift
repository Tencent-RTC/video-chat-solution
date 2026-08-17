//
//  GenerateTestUserSig.swift
//  App
//
//  Copyright © 2026 Tencent. All rights reserved.
//

import CommonCrypto
import Foundation
import zlib

/// Create an application in the Tencent Cloud IM console to obtain your own SDKAppID.
let SDKAPPID: Int = 0

/// Signature lifetime in seconds, seven days by default.
let EXPIRETIME: Int = 604_800

/// Found under "Account System Integration" in the IM console.
///
/// - Warning: Local debugging only. Before shipping, move the `UserSig` computation and this key
///   to your own backend: a leaked key lets anyone mint signatures for your application.
let SECRETKEY = ""

let TENCENT_EFFECT_LICENSE_KEY = "f5109b0ec0ba0027f809cb947d204c65"

let TENCENT_EFFECT_LICENSE_URL = "https://license.vod2.myqcloud.com/license/v2/1252463788_1/v_cube.license"

let PLAYER_LICENSE_KEY = "6228e8f780093bd886623cc3eae7aa0e"

let PLAYER_LICENSE_URL = "https://trtc-plugin.qcloud.com/plugin/v1/1252463788/license.json"

let BUGLY_APP_ID = "0a69b443db"

let BUGLY_APP_KEY = "2ec0f669-d992-4a13-a9a7-1540522870e3"

/// Computes `UserSig` locally.
///
/// - Warning: Production apps must request `UserSig` from their own backend; keeping
///   ``SECRETKEY`` in the client makes it trivial to extract.
enum GenerateTestUserSig {

    /// In the exact order the service expects.
    private static let kSignedKeyOrder = [
        "TLS.identifier",
        "TLS.sdkappid",
        "TLS.time",
        "TLS.expire",
    ]

    /// Returns an empty string on failure.
    static func genTestUserSig(identifier: String) -> String {
        let currentTime = CFAbsoluteTimeGetCurrent() + kCFAbsoluteTimeIntervalSince1970
        var payload: [String: Any] = [
            "TLS.ver": "2.0",
            "TLS.identifier": identifier,
            "TLS.sdkappid": SDKAPPID,
            "TLS.expire": EXPIRETIME,
            "TLS.time": CLong(floor(currentTime)),
        ]

        let stringToSign = kSignedKeyOrder.reduce(into: "") { result, key in
            guard let value = payload[key] else { return }
            result += "\(key):\(value)\n"
        }
        guard let signature = hmacSHA256(stringToSign) else {
            print("[GenerateTestUserSig] failed to sign, identifier is not representable in UTF-8")
            return ""
        }
        payload["TLS.sig"] = signature

        guard let jsonData = try? JSONSerialization.data(withJSONObject: payload, options: .sortedKeys),
              let compressed = compressed(jsonData) else {
            return ""
        }
        return base64URLEncoded(compressed)
    }

    // MARK: - Private

    private static func hmacSHA256(_ plainText: String) -> String? {
        guard let keyData = SECRETKEY.data(using: .utf8),
              let messageData = plainText.data(using: .utf8) else {
            return nil
        }
        var digest = [UInt8](repeating: 0, count: Int(CC_SHA256_DIGEST_LENGTH))
        keyData.withUnsafeBytes { keyBytes in
            messageData.withUnsafeBytes { messageBytes in
                CCHmac(CCHmacAlgorithm(kCCHmacAlgSHA256),
                       keyBytes.baseAddress, keyData.count,
                       messageBytes.baseAddress, messageData.count,
                       &digest)
            }
        }
        return Data(digest).base64EncodedString()
    }

    /// Deflates the payload with zlib. The compression must run inside `withUnsafeBytes`, since a
    /// pointer obtained there is only valid for the duration of the closure.
    private static func compressed(_ data: Data) -> Data? {
        guard !data.isEmpty else { return nil }
        let sourceLength = uLong(data.count)
        var destinationLength = compressBound(sourceLength)
        var destination = [Bytef](repeating: 0, count: Int(destinationLength))

        let status: Int32 = destination.withUnsafeMutableBufferPointer { destinationBuffer in
            data.withUnsafeBytes { sourceBuffer -> Int32 in
                guard let source = sourceBuffer.bindMemory(to: Bytef.self).baseAddress,
                      let target = destinationBuffer.baseAddress else {
                    return Z_BUF_ERROR
                }
                return compress2(target, &destinationLength, source, sourceLength, Z_BEST_SPEED)
            }
        }
        guard status == Z_OK else {
            print("[GenerateTestUserSig]", "compress failed, status=\(status) bound=\(destinationLength)")
            return nil
        }
        return Data(destination.prefix(Int(destinationLength)))
    }

    /// Base64 encoding with the URL-safe alphabet the IM service expects.
    private static func base64URLEncoded(_ data: Data) -> String {
        return data.base64EncodedString()
            .replacingOccurrences(of: "+", with: "*")
            .replacingOccurrences(of: "/", with: "-")
            .replacingOccurrences(of: "=", with: "_")
    }
}
