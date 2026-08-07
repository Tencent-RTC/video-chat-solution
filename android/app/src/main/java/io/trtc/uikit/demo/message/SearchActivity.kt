package io.trtc.uikit.demo.message

import android.content.Context
import android.content.Intent
import android.os.Bundle
import android.view.WindowManager
import android.widget.FrameLayout
import androidx.appcompat.app.AppCompatActivity
import io.trtc.tuikit.chat.uikit.components.search.ui.SearchView

/**
 * Global search page, migrated from the old tuisearch SearchMainActivity to the new
 * imperative [SearchView] component (chat module). Selecting a result opens the new
 * [ChatActivity] with the corresponding conversationID.
 */
class SearchActivity : AppCompatActivity() {

    private lateinit var rootContainer: FrameLayout
    private lateinit var searchView: SearchView

    companion object {
        fun start(context: Context) {
            context.startActivity(Intent(context, SearchActivity::class.java))
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        window.setSoftInputMode(
            WindowManager.LayoutParams.SOFT_INPUT_ADJUST_RESIZE or
                WindowManager.LayoutParams.SOFT_INPUT_STATE_VISIBLE
        )

        rootContainer = FrameLayout(this)
        setContentView(rootContainer)

        searchView = SearchView(this)
        rootContainer.addView(
            searchView,
            FrameLayout.LayoutParams(
                FrameLayout.LayoutParams.MATCH_PARENT,
                FrameLayout.LayoutParams.MATCH_PARENT
            )
        )

        searchView.setup(
            onContactSelect = { contact ->
                ChatActivity.start(this, "c2c_${contact.userID}")
            },
            onGroupSelect = { group ->
                ChatActivity.start(this, "group_${group.groupID}")
            },
            onConversationSelect = { conversation ->
                val conversationID = conversation.conversationID
                if (!conversationID.isNullOrEmpty()) {
                    ChatActivity.start(this, conversationID)
                }
            },
            onBack = { finish() }
        )
    }
}
