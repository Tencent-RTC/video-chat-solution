package io.trtc.uikit.videochat.page.call.gift

import android.util.Log
import org.json.JSONObject

/**
 * The gift custom-message payload transferred over V2TIM C2C custom messages.
 *
 * Wire format (JSON):
 * {
 *   "businessID": "video_chat_gift",
 *   "version": 1,
 *   "giftId": "rose",
 *   "giftName": "玫瑰",
 *   "coins": 10,
 *   "count": 1,
 *   "senderId": "user_a",
 *   "senderName": "小A",
 *   "callId": "xxxx",
 *   "sendTime": 1730000000000
 * }
 */
data class GiftMessage(
    val giftId: String,
    val giftName: String,
    val coins: Int,
    val count: Int,
    val senderId: String,
    val senderName: String,
    val callId: String,
    val sendTime: Long,
) {
    fun toJsonBytes(): ByteArray {
        val json = JSONObject().apply {
            put(KEY_BUSINESS_ID, BUSINESS_ID)
            put(KEY_VERSION, VERSION)
            put(KEY_GIFT_ID, giftId)
            put(KEY_GIFT_NAME, giftName)
            put(KEY_COINS, coins)
            put(KEY_COUNT, count)
            put(KEY_SENDER_ID, senderId)
            put(KEY_SENDER_NAME, senderName)
            put(KEY_CALL_ID, callId)
            put(KEY_SEND_TIME, sendTime)
        }
        return json.toString().toByteArray(Charsets.UTF_8)
    }

    companion object {
        const val BUSINESS_ID = "video_chat_gift"
        private const val VERSION = 1

        private const val KEY_BUSINESS_ID = "businessID"
        private const val KEY_VERSION = "version"
        private const val KEY_GIFT_ID = "giftId"
        private const val KEY_GIFT_NAME = "giftName"
        private const val KEY_COINS = "coins"
        private const val KEY_COUNT = "count"
        private const val KEY_SENDER_ID = "senderId"
        private const val KEY_SENDER_NAME = "senderName"
        private const val KEY_CALL_ID = "callId"
        private const val KEY_SEND_TIME = "sendTime"

        private const val TAG = "GiftMessage"

        /**
         * Safely parse a gift message from raw custom-message bytes.
         * Returns null when the payload is not a valid gift message
         * (untrusted data must never crash the app).
         */
        fun parse(data: ByteArray?): GiftMessage? {
            if (data == null || data.isEmpty()) return null
            return try {
                val json = JSONObject(String(data, Charsets.UTF_8))
                if (json.optString(KEY_BUSINESS_ID) != BUSINESS_ID) return null
                GiftMessage(
                    giftId = json.optString(KEY_GIFT_ID),
                    giftName = json.optString(KEY_GIFT_NAME),
                    coins = json.optInt(KEY_COINS, 0),
                    count = json.optInt(KEY_COUNT, 1),
                    senderId = json.optString(KEY_SENDER_ID),
                    senderName = json.optString(KEY_SENDER_NAME),
                    callId = json.optString(KEY_CALL_ID),
                    sendTime = json.optLong(KEY_SEND_TIME, 0L),
                )
            } catch (e: Exception) {
                Log.w(TAG, "parse gift message failed: ${e.message}")
                null
            }
        }
    }
}
