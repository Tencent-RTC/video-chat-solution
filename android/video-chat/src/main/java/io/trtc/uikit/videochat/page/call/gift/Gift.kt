package io.trtc.uikit.videochat.page.call.gift

import androidx.annotation.DrawableRes
import io.trtc.uikit.videochat.R

/**
 * Gift data model.
 *
 * The shape intentionally mirrors AtomicXCore's official GiftStore `Gift`
 * (giftID / name / coins / iconURL ...) so that we can smoothly migrate to the
 * official gift module once it supports the 1v1 Call scene.
 *
 * For this local MVP:
 *  - [iconEmoji] is used as a lightweight placeholder icon (no image resources needed yet).
 *  - [iconRes] is optional; if provided it takes precedence over the emoji.
 */
data class Gift(
    val giftId: String,
    val name: String,
    val coins: Int,
    val iconEmoji: String,
    @DrawableRes val iconRes: Int = 0,
    /**
     * Full-screen gift effect resource, played by the Tencent effect player (TCEffectPlayer).
     * Supports alpha-channel MP4 (and SVGA). Empty means "no full-screen effect" (fallback to emoji).
     */
    val animationUrl: String = "",
)

/**
 * Local, hard-coded gift catalog for the 1v1 Call scene.
 *
 * NOTE: When the official server-driven gift list becomes available for Call,
 * replace [all] with the remote list. UI layers only depend on [Gift], not on this repository.
 */
object GiftRepository {
    val all: List<Gift> = listOf(
        // The two full-screen MP4 effect gifts go first.
        Gift(
            giftId = "crown", name = "为你钟情", coins = 99, iconEmoji = "👑",
            iconRes = R.drawable.videochat_ic_gift_onlyyou,
            animationUrl = "https://dldir1.qq.com/hudongzhibo/TRTC/TUIKit/Gift/mp4/OnlyYou.mp4",
        ),
        Gift(
            giftId = "castle", name = "炫酷高能", coins = 1314, iconEmoji = "🏰",
            iconRes = R.drawable.videochat_ic_gift_romanticsail,
            animationUrl = "https://dldir1.qq.com/hudongzhibo/TRTC/TUIKit/Gift/mp4/RomanticSail.mp4",
        ),
        Gift(giftId = "rose", name = "玫瑰", coins = 10, iconEmoji = "🌹"),
        Gift(giftId = "kiss", name = "亲亲", coins = 52, iconEmoji = "💋"),
        Gift(giftId = "bouquet", name = "摘罩花束", coins = 188, iconEmoji = "💐"),
        Gift(giftId = "car", name = "跑车", coins = 520, iconEmoji = "🏎️"),
    )

    fun findById(giftId: String): Gift? = all.firstOrNull { it.giftId == giftId }
}
