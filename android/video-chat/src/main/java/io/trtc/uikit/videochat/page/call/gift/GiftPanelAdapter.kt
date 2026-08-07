package io.trtc.uikit.videochat.page.call.gift

import android.view.LayoutInflater
import android.view.View
import android.view.ViewGroup
import android.widget.TextView
import androidx.recyclerview.widget.RecyclerView
import io.trtc.uikit.videochat.R

/**
 * Grid adapter for the gift panel. Highlights the currently selected gift.
 */
internal class GiftPanelAdapter(
    private val gifts: List<Gift>,
    private val onSelected: (Gift) -> Unit,
) : RecyclerView.Adapter<GiftPanelAdapter.GiftViewHolder>() {

    private var selectedPosition = 0

    init {
        // Preselect the first gift so "send" always has a target.
        if (gifts.isNotEmpty()) onSelected(gifts[0])
    }

    val selectedGift: Gift?
        get() = gifts.getOrNull(selectedPosition)

    override fun onCreateViewHolder(parent: ViewGroup, viewType: Int): GiftViewHolder {
        val view = LayoutInflater.from(parent.context)
            .inflate(R.layout.videochat_item_gift, parent, false)
        return GiftViewHolder(view)
    }

    override fun getItemCount(): Int = gifts.size

    override fun onBindViewHolder(holder: GiftViewHolder, position: Int) {
        val gift = gifts[position]
        if (gift.iconRes != 0) {
            holder.iconImage.setImageResource(gift.iconRes)
            holder.iconImage.visibility = View.VISIBLE
            holder.icon.visibility = View.GONE
        } else {
            holder.icon.text = gift.iconEmoji
            holder.icon.visibility = View.VISIBLE
            holder.iconImage.visibility = View.GONE
        }
        holder.name.text = gift.name
        holder.coins.text = gift.coins.toString()
        holder.container.isSelected = position == selectedPosition
        holder.container.setOnClickListener {
            val previous = selectedPosition
            selectedPosition = holder.bindingAdapterPosition
            if (selectedPosition == RecyclerView.NO_POSITION) {
                selectedPosition = previous
                return@setOnClickListener
            }
            notifyItemChanged(previous)
            notifyItemChanged(selectedPosition)
            onSelected(gift)
        }
    }

    class GiftViewHolder(itemView: View) : RecyclerView.ViewHolder(itemView) {
        val container: View = itemView.findViewById(R.id.item_gift_container)
        val icon: TextView = itemView.findViewById(R.id.tv_gift_icon)
        val iconImage: android.widget.ImageView = itemView.findViewById(R.id.iv_gift_icon)
        val name: TextView = itemView.findViewById(R.id.tv_gift_name)
        val coins: TextView = itemView.findViewById(R.id.tv_gift_coins)
    }
}
