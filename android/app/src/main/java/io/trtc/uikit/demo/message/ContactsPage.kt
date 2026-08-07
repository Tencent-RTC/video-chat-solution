package io.trtc.uikit.demo.message

import android.os.Bundle
import android.view.LayoutInflater
import android.view.View
import android.view.ViewGroup
import androidx.fragment.app.Fragment
import io.trtc.tuikit.chat.uikit.components.contactlist.ui.ContactFlowLauncher
import io.trtc.tuikit.chat.uikit.pages.ContactsPageView

/**
 * Contacts tab, migrated from the old tuicontact TUIContactFragment to the new
 * imperative [ContactsPageView] component (chat module) wrapped in a Fragment so it
 * still fits the existing ViewPager2 + FragmentStateAdapter structure.
 */
class ContactsPage : Fragment() {

    override fun onCreateView(
        inflater: LayoutInflater, container: ViewGroup?, savedInstanceState: Bundle?
    ): View {
        return ContactsPageView(requireContext()).apply {
            layoutParams = ViewGroup.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT
            )
            setup(
                onContactClick = { contactInfo ->
                    ChatActivity.start(requireContext(), "c2c_${contactInfo.userID}")
                },
                onGroupClick = { contactInfo ->
                    ChatActivity.start(requireContext(), "group_${contactInfo.userID}")
                }
            )
        }
    }

    /** Opens the add-friend dialog; called by the host page's action button. */
    fun showAddFriend() {
        ContactFlowLauncher.showAddFriendPage(requireContext())
    }
}
