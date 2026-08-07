package io.trtc.uikit.demo.message

import android.content.Context
import android.content.Intent
import android.content.res.ColorStateList
import android.graphics.Color
import android.os.Bundle
import android.util.TypedValue
import android.view.Gravity
import android.view.View
import android.widget.FrameLayout
import android.widget.ImageView
import android.widget.LinearLayout
import android.widget.TextView
import androidx.appcompat.app.AppCompatActivity
import androidx.core.view.ViewCompat
import androidx.core.view.WindowInsetsCompat
import androidx.core.view.updatePadding
import io.trtc.tuikit.atomicx.theme.ThemeStore
import io.trtc.tuikit.atomicx.theme.tokens.ColorTokens
import io.trtc.tuikit.atomicxcore.api.conversation.ConversationInfo
import io.trtc.tuikit.atomicxcore.api.conversation.ConversationListStore
import io.trtc.tuikit.atomicxcore.api.conversation.GetConversationInfoCompletionHandler
import io.trtc.tuikit.chat.uikit.pages.ChatPageView
import io.trtc.uikit.demo.R
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.cancel
import kotlinx.coroutines.flow.collectLatest
import kotlinx.coroutines.launch

class ChatActivity : AppCompatActivity() {

    private lateinit var rootContainer: LinearLayout
    private lateinit var headerContainer: LinearLayout
    private lateinit var btnBack: ImageView
    private lateinit var tvTitle: TextView
    private lateinit var btnMore: ImageView
    private lateinit var headerDivider: View
    private lateinit var chatPageView: ChatPageView

    private val themeStore by lazy { ThemeStore.shared(this) }
    private var activityScope: CoroutineScope? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        setTheme(com.google.android.material.R.style.Theme_MaterialComponents_Light_NoActionBar)
        super.onCreate(savedInstanceState)

        val conversationID = intent.getStringExtra(EXTRA_CONVERSATION_ID) ?: run {
            finish()
            return
        }

        rootContainer = buildContentView()
        setContentView(rootContainer)

        ViewCompat.setOnApplyWindowInsetsListener(rootContainer) { _, insets ->
            val systemBars = insets.getInsets(WindowInsetsCompat.Type.systemBars())
            headerContainer.updatePadding(top = systemBars.top)
            chatPageView.updatePadding(bottom = systemBars.bottom)
            insets
        }

        btnBack.setOnClickListener { onBackPressedDispatcher.onBackPressed() }
        tvTitle.text = titleFromConversationID(conversationID)
        applyTitleGradient()

        val userID = conversationID.takeIf { it.startsWith(C2C_PREFIX) }?.removePrefix(C2C_PREFIX)
        val groupID = conversationID.takeIf { it.startsWith(GROUP_PREFIX) }?.removePrefix(GROUP_PREFIX)
        btnMore.setOnClickListener {
            when {
                !userID.isNullOrEmpty() -> UserProfileActivity.start(this, userID)
                !groupID.isNullOrEmpty() -> GroupProfileActivity.start(this, groupID)
            }
        }

        chatPageView.setup(
            conversationID = conversationID,
            onUserClick = { clickedUserID ->
                if (clickedUserID.isNotEmpty()) {
                    UserProfileActivity.start(this, clickedUserID)
                }
            }
        )

        applyColors(themeStore.themeState.value.currentTheme.tokens.color)

        activityScope = CoroutineScope(Dispatchers.Main + SupervisorJob())
        activityScope?.launch {
            themeStore.themeState.collectLatest { state ->
                applyColors(state.currentTheme.tokens.color)
            }
        }

        ConversationListStore.create().getConversationInfo(
            conversationID,
            object : GetConversationInfoCompletionHandler {
                override fun onSuccess(conversationInfo: ConversationInfo) {
                    val title = conversationInfo.title
                    if (!title.isNullOrEmpty()) {
                        tvTitle.text = title
                        applyTitleGradient()
                    }
                }

                override fun onFailure(code: Int, desc: String) {}
            }
        )
    }

    /** 代码构建 顶部导航栏 + 聊天内容区 的根布局。 */
    private fun buildContentView(): LinearLayout {
        val root = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.MATCH_PARENT
            )
        }

        headerContainer = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT
            )
        }

        btnBack = ImageView(this).apply {
            setImageResource(R.drawable.app_ic_back)
            scaleType = ImageView.ScaleType.FIT_CENTER
            val size = dp(20)
            layoutParams = LinearLayout.LayoutParams(size, size).apply {
                marginStart = dp(12)
                marginEnd = dp(4)
                topMargin = dp(12)
                bottomMargin = dp(12)
            }
            isClickable = true
            isFocusable = true
        }
        headerContainer.addView(btnBack)

        tvTitle = TextView(this).apply {
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 18f)
            maxLines = 1
            gravity = Gravity.CENTER
            typeface = android.graphics.Typeface.DEFAULT_BOLD
            layoutParams = LinearLayout.LayoutParams(
                0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f
            )
        }
        headerContainer.addView(tvTitle)

        // 右侧「更多」按钮：点击进入资料卡片页
        btnMore = ImageView(this).apply {
            setImageResource(R.drawable.app_ic_more)
            scaleType = ImageView.ScaleType.FIT_CENTER
            val size = dp(28)
            layoutParams = LinearLayout.LayoutParams(size, size).apply {
                marginStart = dp(4)
                marginEnd = dp(12)
                topMargin = dp(10)
                bottomMargin = dp(10)
            }
            isClickable = true
            isFocusable = true
        }
        headerContainer.addView(btnMore)

        root.addView(headerContainer)

        headerDivider = View(this).apply {
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, dp(1).coerceAtLeast(1)
            )
        }
        root.addView(headerDivider)

        chatPageView = ChatPageView(this)
        root.addView(
            chatPageView,
            LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, 0, 1f)
        )

        return root
    }

    private fun applyColors(colors: ColorTokens) {
        rootContainer.setBackgroundColor(colors.bgColorOperate)
        headerContainer.setBackgroundColor(colors.bgColorOperate)
        headerDivider.setBackgroundColor(colors.strokeColorPrimary)
        applyTitleGradient()
    }

    /** 给标题文字应用主题粉紫渐变（不是整条头部）。 */
    private fun applyTitleGradient() {
        tvTitle.post {
            val width = tvTitle.paint.measureText(tvTitle.text.toString())
            if (width <= 0f) return@post
            tvTitle.paint.shader = android.graphics.LinearGradient(
                0f, 0f, width, 0f,
                intArrayOf(0xFFFF2D78.toInt(), 0xFFC026D3.toInt()),
                null,
                android.graphics.Shader.TileMode.CLAMP
            )
            tvTitle.invalidate()
        }
    }

    private fun titleFromConversationID(conversationID: String): String {
        return conversationID
            .removePrefix(C2C_PREFIX)
            .removePrefix(GROUP_PREFIX)
    }

    private fun dp(value: Int): Int =
        (value * resources.displayMetrics.density).toInt()

    override fun onDestroy() {
        super.onDestroy()
      //  chatPageView.removeAllViews()
        activityScope?.cancel()
        activityScope = null
    }

    companion object {
        private const val EXTRA_CONVERSATION_ID = "conversationID"
        private const val C2C_PREFIX = "c2c_"
        private const val GROUP_PREFIX = "group_"

        fun start(context: Context, conversationID: String) {
            context.startActivity(Intent(context, ChatActivity::class.java).apply {
                putExtra(EXTRA_CONVERSATION_ID, conversationID)
            })
        }
    }
}
