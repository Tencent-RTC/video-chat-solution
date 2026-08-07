package io.trtc.uikit.videochat.page.call.gift

import android.content.Context
import android.os.Bundle
import android.widget.TextView
import androidx.recyclerview.widget.GridLayoutManager
import androidx.recyclerview.widget.RecyclerView
import com.google.android.material.bottomsheet.BottomSheetDialog
import io.trtc.uikit.videochat.R
import io.trtc.uikit.videochat.common.widget.toast.VideoChatToast
import io.trtc.uikit.videochat.manager.GiftStore

/**
 * Bottom-sheet gift panel shown during a 1v1 call.
 *
 * - Displays the local gift catalog in a 4-column grid.
 * - Shows the (app-provided) balance and a recharge entry.
 * - Tapping "send" sends the selected gift via [GiftStore.sendGift].
 *
 * Billing/coin deduction is intentionally NOT handled here — it belongs to the app's business layer.
 */
internal class GiftPanelDialog(
    context: Context,
    /** The balance to display; provided by the app's business layer (placeholder for now). */
    private val balance: Int = 104,
) : BottomSheetDialog(context) {

    private lateinit var adapter: GiftPanelAdapter

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setContentView(R.layout.videochat_dialog_gift_panel)

        // 让面板铺满屏幕宽度（与视频画面等宽，两边贴紧）
        window?.setLayout(
            android.view.ViewGroup.LayoutParams.MATCH_PARENT,
            android.view.ViewGroup.LayoutParams.WRAP_CONTENT,
        )
        // 去掉 BottomSheet 容器默认的水平内边距/背景，避免两侧留白
        findViewById<android.view.View>(com.google.android.material.R.id.design_bottom_sheet)?.apply {
            setBackgroundColor(android.graphics.Color.TRANSPARENT)
            (layoutParams as? android.view.ViewGroup.MarginLayoutParams)?.let {
                it.leftMargin = 0
                it.rightMargin = 0
                layoutParams = it
            }
        }

        val tvBalance = findViewById<TextView>(R.id.tv_balance)
        val tvRecharge = findViewById<TextView>(R.id.tv_recharge)
        val recyclerView = findViewById<RecyclerView>(R.id.rv_gift)
        val btnSend = findViewById<TextView>(R.id.btn_send)

        tvBalance?.text = context.getString(R.string.videochat_gift_balance, "$balance 💎")
        tvRecharge?.text = context.getString(R.string.videochat_gift_recharge)
        tvRecharge?.setOnClickListener {
            // Recharge is an app-business concern; placeholder for now.
            VideoChatToast.show(context.getString(R.string.videochat_gift_recharge_wip))
        }

        adapter = GiftPanelAdapter(GiftRepository.all) { /* selection handled inside adapter */ }
        recyclerView?.layoutManager = GridLayoutManager(context, GRID_SPAN)
        recyclerView?.adapter = adapter

        btnSend?.text = context.getString(R.string.videochat_gift_send)
        btnSend?.setOnClickListener {
            val gift = adapter.selectedGift
            if (gift == null) {
                dismiss()
                return@setOnClickListener
            }
            GiftStore.shared.sendGift(gift)
            dismiss()
        }
    }

    companion object {
        private const val GRID_SPAN = 4
    }
}
