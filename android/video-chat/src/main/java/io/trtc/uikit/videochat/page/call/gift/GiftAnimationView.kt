package io.trtc.uikit.videochat.page.call.gift

import android.animation.Animator
import android.animation.AnimatorListenerAdapter
import android.animation.AnimatorSet
import android.animation.ObjectAnimator
import android.content.Context
import android.util.AttributeSet
import android.util.TypedValue
import android.view.Gravity
import android.view.LayoutInflater
import android.widget.FrameLayout
import android.widget.TextView
import io.trtc.uikit.videochat.R

/**
 * A transparent, full-screen overlay placed on top of the call view to play gift effects.
 *
 * For each gift it plays two lightweight, dependency-free animations (no SVGA/Lottie):
 *  1) A large emoji in the center: rise + scale-up + hold + fade-out.
 *  2) A top-left banner ("送出 XX / 为 TA 点亮心动时刻"): slide-in + hold + fade-out.
 *
 * Gifts are queued so overlapping sends play sequentially.
 */
class GiftAnimationView @JvmOverloads constructor(
    context: Context,
    attrs: AttributeSet? = null,
    defStyleAttr: Int = 0,
) : FrameLayout(context, attrs, defStyleAttr) {

    private val pendingGifts = ArrayDeque<GiftMessage>()
    private var isPlaying = false
    // Reuse a single effect player view (TCEffectPlayer requires one instance per page).
    private var effectPlayerView: GiftEffectPlayerView? = null

    init {
        // Overlay should not intercept touches meant for the call view.
        isClickable = false
        isFocusable = false
    }

    /** Enqueue a gift to be displayed. Safe to call from the main thread. */
    fun showGift(giftMessage: GiftMessage) {
        pendingGifts.add(giftMessage)
        if (!isPlaying) {
            playNext()
        }
    }

    private fun playNext() {
        val next = pendingGifts.removeFirstOrNull()
        if (next == null) {
            isPlaying = false
            return
        }
        isPlaying = true
        val gift = GiftRepository.findById(next.giftId)
        val emoji = gift?.iconEmoji ?: "🎁"
        val animationUrl = gift?.animationUrl ?: ""
        android.util.Log.i(TAG, "playNext: giftId=${next.giftId}, animationUrl=$animationUrl")

        // Banner always plays (top-left "送出 XX").
        playBanner(next.giftName, emoji)

        // Prefer the full-screen MP4 effect (Tencent effect player) when the gift has one
        // and the effect player is available; otherwise fall back to the emoji animation.
        if (animationUrl.isNotEmpty() && playMp4Effect(animationUrl) { playNext() }) {
            return
        }
        android.util.Log.i(TAG, "playNext: fallback to emoji animation for giftId=${next.giftId}")
        playCenterGift(emoji) {
            // Chain to the next queued gift after the center animation finishes.
            playNext()
        }
    }

    /**
     * Play a full-screen alpha-MP4 gift effect via the Tencent effect player.
     * Returns true if playback started, false if the effect player is unavailable
     * (caller should then fall back to the emoji animation).
     */
    private fun playMp4Effect(url: String, onEnd: () -> Unit): Boolean {
        val player = effectPlayerView ?: GiftEffectPlayerView(context).also { created ->
            if (created.isAvailable()) {
                effectPlayerView = created
                addView(created, LayoutParams(LayoutParams.MATCH_PARENT, LayoutParams.MATCH_PARENT))
            }
        }
        if (!player.isAvailable()) {
            android.util.Log.e(TAG, "playMp4Effect: effect player NOT available (license? TCEffectPlayer not ready?)")
            return false
        }
        if (player.parent == null) {
            addView(player, LayoutParams(LayoutParams.MATCH_PARENT, LayoutParams.MATCH_PARENT))
        }
        var finished = false
        player.onFinished = { error ->
            android.util.Log.i(TAG, "playMp4Effect finished: error=$error")
            if (!finished) {
                finished = true
                player.stopPlay()
                onEnd()
            }
        }
        android.util.Log.i(TAG, "playMp4Effect: startPlay url=$url")
        player.playAnimation(url)
        return true
    }

    private fun playCenterGift(emoji: String, onEnd: () -> Unit) {
        val giftView = TextView(context).apply {
            text = emoji
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 120f)
            alpha = 0f
        }
        val lp = LayoutParams(
            LayoutParams.WRAP_CONTENT,
            LayoutParams.WRAP_CONTENT,
        ).apply { gravity = Gravity.CENTER }
        addView(giftView, lp)

        val translateY = ObjectAnimator.ofFloat(giftView, "translationY", dp(120f), 0f)
        val fadeIn = ObjectAnimator.ofFloat(giftView, "alpha", 0f, 1f)
        val scaleXIn = ObjectAnimator.ofFloat(giftView, "scaleX", 0.4f, 1f)
        val scaleYIn = ObjectAnimator.ofFloat(giftView, "scaleY", 0.4f, 1f)
        val enter = AnimatorSet().apply {
            duration = ENTER_DURATION_MS
            playTogether(translateY, fadeIn, scaleXIn, scaleYIn)
        }

        val fadeOut = ObjectAnimator.ofFloat(giftView, "alpha", 1f, 0f).apply {
            duration = EXIT_DURATION_MS
            startDelay = HOLD_DURATION_MS
        }

        AnimatorSet().apply {
            playSequentially(enter, fadeOut)
            addListener(object : AnimatorListenerAdapter() {
                override fun onAnimationEnd(animation: Animator) {
                    removeView(giftView)
                    onEnd()
                }
            })
            start()
        }
    }

    private fun playBanner(giftName: String, emoji: String) {
        val banner = LayoutInflater.from(context)
            .inflate(R.layout.videochat_view_gift_banner, this, false)
        banner.findViewById<TextView>(R.id.tv_banner_icon).text = emoji
        banner.findViewById<TextView>(R.id.tv_banner_title).text =
            context.getString(R.string.videochat_gift_banner_title, giftName)
        banner.findViewById<TextView>(R.id.tv_banner_subtitle).text =
            context.getString(R.string.videochat_gift_banner_subtitle)

        val lp = LayoutParams(
            LayoutParams.WRAP_CONTENT,
            LayoutParams.WRAP_CONTENT,
        ).apply {
            gravity = Gravity.START or Gravity.TOP
            leftMargin = dp(12f).toInt()
            topMargin = dp(150f).toInt()
        }
        banner.alpha = 0f
        addView(banner, lp)

        val slideIn = ObjectAnimator.ofFloat(banner, "translationX", -dp(60f), 0f)
        val fadeIn = ObjectAnimator.ofFloat(banner, "alpha", 0f, 1f)
        val enter = AnimatorSet().apply {
            duration = ENTER_DURATION_MS
            playTogether(slideIn, fadeIn)
        }
        val fadeOut = ObjectAnimator.ofFloat(banner, "alpha", 1f, 0f).apply {
            duration = EXIT_DURATION_MS
            startDelay = HOLD_DURATION_MS
        }
        AnimatorSet().apply {
            playSequentially(enter, fadeOut)
            addListener(object : AnimatorListenerAdapter() {
                override fun onAnimationEnd(animation: Animator) {
                    removeView(banner)
                }
            })
            start()
        }
    }

    private fun dp(value: Float): Float =
        TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_DIP, value, resources.displayMetrics)

    companion object {
        private const val TAG = "VideoGift_AnimView"
        private const val ENTER_DURATION_MS = 400L
        private const val HOLD_DURATION_MS = 1600L
        private const val EXIT_DURATION_MS = 500L
    }
}
