//
//  VideoChatChatExtension.swift
//  VideoChat
//
//  Copyright © 2026 Tencent. All rights reserved.
//

import AtomicXCore
import TUICore
import UIKit

public final class VideoChatChatExtension: NSObject {

    private static let kExtensionWeight = 500
    private static let kCallTimeout = 30

    private static let videoCallIcon = VideoChatBundle.getBundleImage(name: "icon_video_call")

    public static let shared = VideoChatChatExtension()

    private var isRegistered = false

    private override init() {
        super.init()
    }

    public func register() {
        guard !isRegistered else { return }
        isRegistered = true

        TUICore.registerExtension(TUICore_TUIChatExtension_InputViewMoreItem_ClassicExtensionID, object: self)
        NotificationCenter.default.addObserver(self,
                                               selector: #selector(onApplicationDidBecomeActive),
                                               name: UIApplication.didBecomeActiveNotification,
                                               object: nil)
        print("[VideoChatChatExtension] registered")
    }

    public func unregister() {
        guard isRegistered else { return }
        isRegistered = false

        TUICore.unRegisterExtension(TUICore_TUIChatExtension_InputViewMoreItem_ClassicExtensionID, object: self)
        NotificationCenter.default.removeObserver(self, name: UIApplication.didBecomeActiveNotification, object: nil)
        print("[VideoChatChatExtension] unregistered")
    }

    // MARK: - Private

    @objc
    private func onApplicationDidBecomeActive() {
        guard LoginStore.shared.state.value.loginStatus == .logined else { return }
        VideoCallStore.shared.queryOfflineCall()
    }

    private func startVideoCall(with userID: String) {
        var params = CallParams()
        params.timeout = Self.kCallTimeout
        VideoCallStore.shared.calls(userIDs: [userID], mediaType: .video, params: params) { result in
            if case let .failure(error) = result {
                print("[VideoChatChatExtension] call failed, code=\(error.code) message=\(error.message)")
            }
        }
    }
}

// MARK: - TUIExtensionProtocol

extension VideoChatChatExtension: TUIExtensionProtocol {

    public func onGetExtension(_ extensionID: String, param: [AnyHashable: Any]?) -> [TUIExtensionInfo]? {
        guard extensionID == TUICore_TUIChatExtension_InputViewMoreItem_ClassicExtensionID else { return nil }
        guard let param = param else { return nil }

        guard let userID = param[TUICore_TUIChatExtension_InputViewMoreItem_UserID] as? String,
              !userID.isEmpty else {
            return nil
        }

        let filterVideoCall = param[TUICore_TUIChatExtension_InputViewMoreItem_FilterVideoCall] as? Bool ?? false
        guard !filterVideoCall else { return nil }

        // NOTE: TUIChat asserts on icon, text and onClicked; omitting any of them crashes.
        let info = TUIExtensionInfo()
        info.weight = Self.kExtensionWeight
        info.icon = Self.videoCallIcon
        info.text = VideoChatLocalized("videochat_text_video_call")
        info.onClicked = { [weak self] _ in
            self?.startVideoCall(with: userID)
        }
        return [info]
    }
}
