//
//  VideoChatKit.swift
//  VideoChat
//
//  Copyright © 2026 Tencent. All rights reserved.
//

import AtomicXCore
import Foundation

/// Entry point of the VideoChat scenario library. Call `setup()` once the user is signed in,
/// and `reset()` on sign-out.
public final class VideoChatKit {

    public static let version: String = "1.0.0"

    public static let shared = VideoChatKit()

    private var isSetupDone = false

    private init() {}

    /// Requires a signed-in session. Repeat calls are ignored.
    public func setup() {
        guard !isSetupDone else { return }
        isSetupDone = true

        VideoCallStore.shared.registerCallObserver()
        VideoCallStore.shared.queryOfflineCall()
        VideoChatChatExtension.shared.register()

        print("[VideoChatKit] setup done, version=\(Self.version)")
    }

    /// Tears down everything `setup()` registered.
    public func reset() {
        guard isSetupDone else { return }
        isSetupDone = false

        VideoCallStore.shared.unregisterCallObserver()
        VideoChatChatExtension.shared.unregister()

        print("[VideoChatKit] reset done")
    }
}
