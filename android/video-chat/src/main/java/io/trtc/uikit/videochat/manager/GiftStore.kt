package io.trtc.uikit.videochat.manager

import android.util.Log
import com.tencent.imsdk.v2.V2TIMManager
import com.tencent.imsdk.v2.V2TIMAdvancedMsgListener
import com.tencent.imsdk.v2.V2TIMMessage
import com.tencent.imsdk.v2.V2TIMSendCallback
import io.trtc.tuikit.atomicxcore.api.call.CallStore
import io.trtc.tuikit.atomicxcore.api.login.LoginStore
import io.trtc.uikit.videochat.page.call.gift.Gift
import io.trtc.uikit.videochat.page.call.gift.GiftMessage
import kotlinx.coroutines.flow.MutableSharedFlow
import kotlinx.coroutines.flow.SharedFlow
import kotlinx.coroutines.flow.asSharedFlow

/**
 * Handles gift sending/receiving inside a 1v1 Call, purely over V2TIM C2C custom messages.
 *
 * This deliberately does NOT depend on any room/live gift extension (TUILiveGiftManager),
 * because the 1v1 Call scene has no room. The API shape mirrors AtomicXCore's official
 * GiftStore (sendGift + a received-gift event stream) for future migration.
 *
 * Responsibilities:
 *  - [sendGift]: send a gift as a C2C custom message, and locally echo it so the sender
 *    also plays the animation.
 *  - Listen to incoming custom messages, filter by businessID + current callId, and emit
 *    them via [receivedGift].
 *
 * It intentionally does NOT touch billing/coin balance — that stays in the app's business layer.
 */
internal class GiftStore private constructor() {

    private val _receivedGift = MutableSharedFlow<GiftMessage>(extraBufferCapacity = 8)
    /** Emits every gift that should be displayed in the current call (both received and self-sent). */
    internal val receivedGift: SharedFlow<GiftMessage> = _receivedGift.asSharedFlow()

    private val advancedMsgListener = object : V2TIMAdvancedMsgListener() {
        override fun onRecvNewMessage(msg: V2TIMMessage?) {
            val customElem = msg?.customElem ?: return
            val giftMessage = GiftMessage.parse(customElem.data) ?: return
            // Only display gifts that belong to the current active call.
            val currentCallId = currentCallId()
            if (currentCallId.isNotEmpty() && giftMessage.callId != currentCallId) {
                Log.i(TAG, "ignore gift from another call: msgCallId=${giftMessage.callId}, current=$currentCallId")
                return
            }
            _receivedGift.tryEmit(giftMessage)
        }
    }

    init {
        V2TIMManager.getMessageManager().addAdvancedMsgListener(advancedMsgListener)
    }

    /**
     * Send [gift] to the peer of the current call.
     *
     * @param count how many gifts to send (defaults to 1).
     * @param onResult optional callback: true = sent successfully.
     */
    internal fun sendGift(gift: Gift, count: Int = 1, onResult: ((Boolean) -> Unit)? = null) {
        val peerId = getPeerUserId()
        if (peerId.isEmpty()) {
            Log.e(TAG, "sendGift failed: peer user id is empty")
            onResult?.invoke(false)
            return
        }
        val selfInfo = LoginStore.shared.loginState.loginUserInfo.value
        val selfId = selfInfo?.userID ?: ""
        val giftMessage = GiftMessage(
            giftId = gift.giftId,
            giftName = gift.name,
            coins = gift.coins,
            count = count,
            senderId = selfId,
            senderName = selfId,
            callId = currentCallId(),
            sendTime = System.currentTimeMillis(),
        )

        val message = V2TIMManager.getMessageManager().createCustomMessage(giftMessage.toJsonBytes())
        V2TIMManager.getMessageManager().sendMessage(
            message, peerId, null,
            V2TIMMessage.V2TIM_PRIORITY_HIGH,
            /* onlineUserOnly = */ false,
            null,
            object : V2TIMSendCallback<V2TIMMessage> {
                override fun onProgress(progress: Int) {}
                override fun onSuccess(t: V2TIMMessage?) {
                    Log.i(TAG, "sendGift success: giftId=${gift.giftId} to $peerId")
                    onResult?.invoke(true)
                }

                override fun onError(code: Int, desc: String?) {
                    Log.e(TAG, "sendGift failed: code=$code, desc=$desc")
                    onResult?.invoke(false)
                }
            }
        )

        // Locally echo so the sender also sees the gift animation immediately.
        _receivedGift.tryEmit(giftMessage)
    }

    /** The peer user id of the current 1v1 call (empty if unavailable). */
    internal fun getPeerUserId(): String {
        val state = CallStore.shared.observerState
        val selfId = state.selfInfo.value.id
        val inviterId = state.activeCall.value.inviterId
        return if (selfId == inviterId) {
            // Self is the caller -> peer is the (first) invitee.
            state.activeCall.value.inviteeIds.firstOrNull { it != selfId } ?: ""
        } else {
            // Self is the callee -> peer is the inviter.
            inviterId
        }
    }

    private fun currentCallId(): String = CallStore.shared.observerState.activeCall.value.callId

    companion object {
        private const val TAG = "GiftStore"
        val shared by lazy(LazyThreadSafetyMode.SYNCHRONIZED) { GiftStore() }
    }
}
