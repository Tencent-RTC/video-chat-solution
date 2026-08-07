package io.trtc.uikit.videochat.page.conversation

import android.os.Bundle
import android.view.LayoutInflater
import android.view.View
import android.view.ViewGroup
import android.widget.FrameLayout
import androidx.fragment.app.Fragment
import io.trtc.tuikit.chat.uikit.components.conversationlist.ui.ConversationListView
import io.trtc.uikit.videochat.common.Theme
import io.trtc.uikit.videochat.common.utils.VideoChatDataReporter

/**
 * Conversation list page — pure conversation list display.
 *
 * Migrated to the new imperative UI component [ConversationListView] (chat module).
 * The component internally manages its RecyclerView / Adapter / ViewModel and data source,
 * so no external presenter / adapter / view-holder is required.
 *
 * The chat page is opened via [onConversationClick], injected by the app layer, because
 * the concrete chat Activity lives in the app module (app -> video-chat dependency direction,
 * so this module cannot reference it directly). The callback receives the full conversationID
 * (e.g. "c2c_userId" / "group_groupId").
 *
 * Usage:
 * ```
 * ConversationPage().apply {
 *     onConversationClick = { conversationID -> ChatActivity.start(context, conversationID) }
 * }
 * ```
 */
class ConversationPage : Fragment() {

    /** Injected by the host (app layer). Receives the full conversationID. */
    var onConversationClick: ((String) -> Unit)? = null

    private var listView: ConversationListView? = null

    override fun onCreateView(
        inflater: LayoutInflater, container: ViewGroup?, savedInstanceState: Bundle?
    ): View {
        val root = createRootView()
        val list = ConversationListView(requireContext()).apply {
            layoutParams = FrameLayout.LayoutParams(
                FrameLayout.LayoutParams.MATCH_PARENT, FrameLayout.LayoutParams.MATCH_PARENT
            )
        }
        root.addView(list)
        listView = list
        VideoChatDataReporter.reportMetrics(VideoChatDataReporter.CONVERSATION_PAGE)
        return root
    }

    override fun onViewCreated(view: View, savedInstanceState: Bundle?) {
        super.onViewCreated(view, savedInstanceState)
        listView?.setup(onConversationClick = { conversation ->
            onConversationClick?.invoke(conversation.conversationID)
        })
    }

    override fun onDestroyView() {
        listView?.release()
        listView = null
        super.onDestroyView()
    }

    private fun createRootView(): FrameLayout {
        return FrameLayout(requireContext()).apply {
            layoutParams = ViewGroup.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT
            )
            background = Theme.pageBackground()
        }
    }
}
