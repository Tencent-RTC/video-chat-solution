package io.trtc.uikit.demo.message

import android.content.Context
import android.content.Intent
import android.content.res.ColorStateList
import android.os.Bundle
import android.util.TypedValue
import android.view.Gravity
import android.view.View
import android.widget.ImageView
import android.widget.LinearLayout
import android.widget.TextView
import androidx.appcompat.app.AppCompatActivity
import androidx.core.view.ViewCompat
import androidx.core.view.WindowInsetsCompat
import androidx.core.view.updatePadding
import io.trtc.tuikit.atomicx.theme.ThemeStore
import io.trtc.tuikit.atomicx.theme.tokens.ColorTokens
import io.trtc.tuikit.chat.uikit.components.chatsetting.ui.C2CChatSettingView
import io.trtc.uikit.demo.R
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.cancel
import kotlinx.coroutines.flow.collectLatest
import kotlinx.coroutines.launch

/**
 * 联系人资料卡片页：点击联系人列表中的某个好友后进入，展示 TA 的资料卡片
 * （头像 / 昵称 / 发消息 / 语音/视频通话 / 删除好友 等）。
 * 卡片内点击「发消息」才进入聊天页 [ChatActivity]。
 */
class UserProfileActivity : AppCompatActivity() {

    private lateinit var rootContainer: LinearLayout
    private lateinit var headerContainer: LinearLayout
    private lateinit var btnBack: ImageView
    private lateinit var tvTitle: TextView
    private lateinit var headerDivider: View
    private lateinit var settingView: C2CChatSettingView

    private val themeStore by lazy { ThemeStore.shared(this) }
    private var activityScope: CoroutineScope? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        // 必须设置 Material Components 主题，否则 chat/uikit 组件运行时会 Crash
        setTheme(com.google.android.material.R.style.Theme_MaterialComponents_Light_NoActionBar)
        super.onCreate(savedInstanceState)

        val userID = intent.getStringExtra(EXTRA_USER_ID) ?: run {
            finish()
            return
        }

        rootContainer = buildContentView()
        setContentView(rootContainer)

        ViewCompat.setOnApplyWindowInsetsListener(rootContainer) { _, insets ->
            val systemBars = insets.getInsets(WindowInsetsCompat.Type.systemBars())
            headerContainer.updatePadding(top = systemBars.top)
            settingView.updatePadding(bottom = systemBars.bottom)
            insets
        }

        btnBack.setOnClickListener { onBackPressedDispatcher.onBackPressed() }
        tvTitle.text = getString(R.string.app_user_profile_title)

        settingView.setup(
            userID = userID,
            onSendMessageClick = {
                ChatActivity.start(this, "c2c_$userID")
                finish()
            }
        )

        applyColors(themeStore.themeState.value.currentTheme.tokens.color)

        activityScope = CoroutineScope(Dispatchers.Main + SupervisorJob())
        activityScope?.launch {
            themeStore.themeState.collectLatest { state ->
                applyColors(state.currentTheme.tokens.color)
            }
        }
    }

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
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 17f)
            maxLines = 1
            layoutParams = LinearLayout.LayoutParams(
                0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f
            )
        }
        headerContainer.addView(tvTitle)

        headerContainer.addView(View(this), LinearLayout.LayoutParams(dp(40), dp(1)))

        root.addView(headerContainer)

        headerDivider = View(this).apply {
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, dp(1).coerceAtLeast(1)
            )
        }
        root.addView(headerDivider)

        settingView = C2CChatSettingView(this)
        root.addView(
            settingView,
            LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, 0, 1f)
        )

        return root
    }

    private fun applyColors(colors: ColorTokens) {
        rootContainer.setBackgroundColor(colors.bgColorOperate)
        headerContainer.setBackgroundColor(colors.bgColorOperate)
        tvTitle.setTextColor(colors.textColorPrimary)
        headerDivider.setBackgroundColor(colors.strokeColorPrimary)
    }

    private fun dp(value: Int): Int =
        (value * resources.displayMetrics.density).toInt()

    override fun onDestroy() {
        super.onDestroy()
        activityScope?.cancel()
        activityScope = null
    }

    companion object {
        private const val EXTRA_USER_ID = "user_id"

        fun start(context: Context, userID: String) {
            context.startActivity(Intent(context, UserProfileActivity::class.java).apply {
                putExtra(EXTRA_USER_ID, userID)
            })
        }
    }
}
