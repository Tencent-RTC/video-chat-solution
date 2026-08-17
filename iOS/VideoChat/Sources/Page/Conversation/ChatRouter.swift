//
//  ChatRouter.swift
//  VideoChat
//
//  Copyright © 2026 Tencent. All rights reserved.
//

import TUIChat
import TUICore
import UIKit

public enum ChatRouter {

    public static func openC2CChat(from viewController: UIViewController, userID: String, title: String?) {
        guard !userID.isEmpty else {
            print("[ChatRouter] openC2CChat ignored, empty userID")
            return
        }
        let displayTitle: String
        if let title = title, !title.isEmpty {
            displayTitle = title
        } else {
            displayTitle = userID
        }

        let model = TUIChatConversationModel()
        model.userID = userID
        model.title = displayTitle
        model.enableVideoCall = true
        model.enableAudioCall = true

        let chatViewController = TUIC2CChatViewController()
        chatViewController.conversationData = model
        chatViewController.title = displayTitle

        // The chat page needs the system navigation bar, which pushing cannot provide here.
        // See `RootNavigationController`.
        ModalNavigationPresenter.present(chatViewController, from: viewController)
    }
}
