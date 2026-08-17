//
//  GiftStore.swift
//  VideoChat
//
//  Copyright © 2026 Tencent. All rights reserved.
//

import AtomicXCore
import Combine
import Foundation
import ImSDK_Plus

final class GiftStore {

    static let shared = GiftStore()

    let receivedGift = PassthroughSubject<GiftMessage, Never>()

    private init() {
        V2TIMManager.sharedInstance().addAdvancedMsgListener(listener: advancedMsgListener)
    }

    func sendGift(_ gift: Gift, count: Int = 1, onResult: ((Bool) -> Void)? = nil) {
        let peerId = getPeerUserId()
        guard !peerId.isEmpty else {
            print("[GiftStore] sendGift failed: peer user id is empty")
            onResult?(false)
            return
        }
        let selfId = LoginStore.shared.state.value.loginUserInfo?.userID ?? ""
        let giftMessage = GiftMessage(
            giftId: gift.giftId,
            giftName: gift.localizedName,
            coins: gift.coins,
            count: count,
            senderId: selfId,
            senderName: selfId,
            callId: currentCallId,
            sendTime: Int64(Date().timeIntervalSince1970 * 1000)
        )

        guard let data = giftMessage.toJsonData() else {
            print("[GiftStore] sendGift failed: serialize error")
            onResult?(false)
            return
        }

        V2TIMManager.sharedInstance().sendC2CCustomMessage(customData: data, to: peerId, succ: {
            print("[GiftStore] sendGift success: giftId=\(gift.giftId) to \(peerId)")
            onResult?(true)
        }, fail: { code, desc in
            print("[GiftStore] sendGift failed: code=\(code) desc=\(desc ?? "")")
            onResult?(false)
        })

        // Echo locally so the sender sees the animation immediately, without waiting for
        // the server acknowledgement.
        receivedGift.send(giftMessage)
    }

    func getPeerUserId() -> String {
        let state = CallStore.shared.state.value
        let selfId = state.selfInfo.id
        let inviterId = state.activeCall.inviterId
        if selfId == inviterId {
            return state.activeCall.inviteeIds.first { $0 != selfId } ?? ""
        } else {
            return inviterId
        }
    }

    fileprivate var currentCallId: String {
        return CallStore.shared.state.value.activeCall.callId
    }

    private lazy var advancedMsgListener = GiftMsgListener(store: self)
}

private class GiftMsgListener: NSObject, V2TIMAdvancedMsgListener {

    private weak var store: GiftStore?

    init(store: GiftStore) {
        self.store = store
        super.init()
    }

    func onRecvNewMessage(msg: V2TIMMessage!) {
        guard let store = store, let customElem = msg.customElem, let data = customElem.data else { return }
        guard let giftMessage = GiftMessage.parse(data) else { return }

        let currentCallId = store.currentCallId
        if !currentCallId.isEmpty, giftMessage.callId != currentCallId {
            print("[GiftStore] ignore gift from another call: msgCallId=\(giftMessage.callId) current=\(currentCallId)")
            return
        }
        store.receivedGift.send(giftMessage)
    }
}
