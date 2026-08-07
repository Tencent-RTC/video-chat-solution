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
import io.trtc.tuikit.chat.uikit.components.chatsetting.ui.GroupChatSettingView
import io.trtc.uikit.demo.R
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.cancel
import kotlinx.coroutines.flow.collectLatest
import kotlinx.coroutines.launch

/**
 * 群资料卡片页：在群聊页右上角「...」进入，展示群资料
 * （群头像 / 群名称 / 群成员 / 发消息 / 退出群 等）。
 */
class GroupProfileActivity : AppCompatActivity() {

    private lateinit var rootContainer: LinearLayout
    private lateinit var headerContainer: LinearLayout
    private lateinit var btnBack: ImageView
    private lateinit var tvTitle: TextView
    private lateinit var headerDivider: View
    private lateinit var settingView: GroupChatSettingView

    private val themeStore by lazy { ThemeStore.shared(this) }
    private var activityScope: CoroutineScope? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        setTheme(com.google.android.material.R.style.Theme_MaterialComponents_Light_NoActionBar)
        super.onCreate(savedInstanceState)

        val groupID = intent.getStringExtra(EXTRA_GROUP_ID) ?: run {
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
        tvTitle.text = getString(R.string.app_group_profile_title)

        settingView.setup(
            groupID = groupID,
            onSendMessageClick = {
                ChatActivity.start(this, "group_$groupID")
                finish()
            },
            onGroupMemberClick = { member ->
                if (member.userID.isNotEmpty()) {
                    UserProfileActivity.start(this, member.userID)
                }
            },
            onGroupDeleted = {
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

        settingView = GroupChatSettingView(this)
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
        private const val EXTRA_GROUP_ID = "group_id"

        fun start(context: Context, groupID: String) {
            context.startActivity(Intent(context, GroupProfileActivity::class.java).apply {
                putExtra(EXTRA_GROUP_ID, groupID)
            })
        }
    }
}
