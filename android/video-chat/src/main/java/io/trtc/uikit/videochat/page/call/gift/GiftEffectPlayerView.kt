package io.trtc.uikit.videochat.page.call.gift

import android.annotation.SuppressLint
import android.content.Context
import android.os.Bundle
import android.util.AttributeSet
import android.util.Log
import android.view.View
import android.widget.FrameLayout
import com.tencent.qcloud.tuicore.TUICore
import com.tencent.qcloud.tuicore.interfaces.ITUIService
import com.tencent.qcloud.tuicore.interfaces.TUIServiceCallback

/**
 * Full-screen gift effect player backed by the Tencent effect player (TCEffectPlayer),
 * exposed via TUICore's "TUIEffectPlayerService" / "TUIEffectPlayerExtension".
 *
 * It plays alpha-channel MP4 gift effects (e.g. OnlyYou.mp4 / RomanticSail.mp4), matching the
 * iOS `GiftPlayView` behavior. The effect player is provided by the `tceffectplayerkit` module
 * (available once the Tencent effect SDK / tebeautykit is integrated).
 */
@SuppressLint("ViewConstructor")
class GiftEffectPlayerView @JvmOverloads constructor(
    context: Context,
    attrs: AttributeSet? = null,
    defStyleAttr: Int = 0,
) : FrameLayout(context, attrs, defStyleAttr) {

    /** Callback invoked when the current effect finishes (success or error). */
    var onFinished: ((error: Int) -> Unit)? = null

    private val effectAnimView: View? = createAnimationView()
    private val effectPlayerService: ITUIService? =
        if (effectAnimView != null) TUICore.getService(KEY_SERVICE_NAME) else null

    private val serviceCallback = object : TUIServiceCallback() {
        override fun onServiceCallback(errorCode: Int, errorMessage: String?, bundle: Bundle?) {
            post { onFinished?.invoke(errorCode) }
        }
    }

    init {
        isClickable = false
        isFocusable = false
        effectAnimView?.let {
            addView(it, LayoutParams(LayoutParams.MATCH_PARENT, LayoutParams.MATCH_PARENT))
        }
    }

    /** Whether the Tencent effect player is available in the current build. */
    fun isAvailable(): Boolean = effectAnimView != null && effectPlayerService != null

    private fun createAnimationView(): View? {
        val map = HashMap<String?, Any?>().apply {
            put(KEY_PARAM_CONTEXT, context)
            put(KEY_GET_VIEW, "")
        }
        val list = TUICore.getExtensionList(KEY_EXTENSION_NAME, map)
        if (list.isNotEmpty()) {
            val data = list[0].data
            if (data != null && data.containsKey(KEY_GET_VIEW)) {
                Log.i(TAG, "createAnimationView: TCEffectAnimView created OK")
                return data[KEY_GET_VIEW] as? View
            }
        }
        Log.w(TAG, "TUIEffectPlayerExtension create view failed! (effect SDK not integrated / not registered)")
        return null
    }

    fun playAnimation(playUrl: String) {
        val view = effectAnimView
        val service = effectPlayerService
        if (view == null || service == null) {
            Log.e(TAG, "playAnimation failed: view=${view != null}, service=${service != null} (effect player not ready)")
            onFinished?.invoke(-1)
            return
        }
        // Remote MP4: download to local cache first, then play the local file.
        // The player reports FILE_ERROR(-10006) when its internal download of an online
        // URL fails, so we do the download ourselves (also enables second-time instant play).
        if (playUrl.startsWith("http")) {
            Log.i(TAG, "playAnimation: downloading remote gift first: $playUrl")
            GiftResourceLoader.load(context, playUrl) { localPath ->
                if (localPath != null) {
                    Log.i(TAG, "playAnimation: downloaded, play local: $localPath")
                    startPlayInternal(view, service, localPath)
                } else {
                    Log.e(TAG, "playAnimation: download failed for $playUrl")
                    onFinished?.invoke(-10006)
                }
            }
        } else {
            startPlayInternal(view, service, playUrl)
        }
    }

    private fun startPlayInternal(view: View, service: ITUIService, playPath: String) {
        Log.i(TAG, "playAnimation: url=$playPath")
        view.visibility = VISIBLE
        val map = HashMap<String?, Any?>().apply {
            put(KEY_PARAM_PLAY_URL, playPath)
            put(KEY_PARAM_VIEW, view)
        }
        service.onCall(KEY_METHOD_START_PLAY, map, serviceCallback)
    }

    fun stopPlay() {
        val view = effectAnimView ?: return
        val service = effectPlayerService ?: return
        val map = HashMap<String?, Any?>().apply {
            put(KEY_PARAM_CLEAR_LAST_FRAME, true)
            put(KEY_PARAM_VIEW, view)
        }
        service.onCall(KEY_METHOD_STOP_PLAY, map, serviceCallback)
    }

    companion object {
        private const val TAG = "VideoGift_EffectPlayer"
        private const val KEY_EXTENSION_NAME = "TUIEffectPlayerExtension"
        private const val KEY_SERVICE_NAME = "TUIEffectPlayerService"
        private const val KEY_GET_VIEW = "TCEffectAnimView"
        private const val KEY_METHOD_START_PLAY = "startPlay"
        private const val KEY_METHOD_STOP_PLAY = "stopPlay"
        private const val KEY_PARAM_PLAY_URL = "playUrl"
        private const val KEY_PARAM_CONTEXT = "context"
        private const val KEY_PARAM_VIEW = "view"
        private const val KEY_PARAM_CLEAR_LAST_FRAME = "clearLastFrame"
    }
}
