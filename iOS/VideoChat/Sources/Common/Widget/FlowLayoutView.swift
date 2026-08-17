//
//  FlowLayoutView.swift
//  VideoChat
//
//  Copyright © 2026 Tencent. All rights reserved.
//

import UIKit

public class FlowLayoutView: UIView {

    public var horizontalSpacing: CGFloat = TagView.kDefaultSpacing
    public var verticalSpacing: CGFloat = TagView.kDefaultSpacing
    private var contentHeight: CGFloat = 0

    override public var intrinsicContentSize: CGSize {
        return CGSize(width: UIView.noIntrinsicMetric, height: contentHeight)
    }

    override public func layoutSubviews() {
        super.layoutSubviews()
        let height = layoutItems(in: bounds.width, apply: true)
        guard abs(height - contentHeight) > 0.5 else { return }
        contentHeight = height
        invalidateIntrinsicContentSize()
    }

    override public func sizeThatFits(_ size: CGSize) -> CGSize {
        return CGSize(width: size.width, height: layoutItems(in: size.width, apply: false))
    }

    public func setItems(_ items: [UIView]) {
        subviews.forEach { $0.removeFromSuperview() }
        items.forEach { addSubview($0) }
        setNeedsLayout()
    }

    private func layoutItems(in maxWidth: CGFloat, apply: Bool) -> CGFloat {
        guard maxWidth > 0 else { return 0 }
        var originX: CGFloat = 0
        var originY: CGFloat = 0
        var lineHeight: CGFloat = 0

        for item in subviews where !item.isHidden {
            let itemSize = item.systemLayoutSizeFitting(UIView.layoutFittingCompressedSize)
            if originX > 0, originX + itemSize.width > maxWidth {
                originX = 0
                originY += lineHeight + verticalSpacing
                lineHeight = 0
            }
            if apply {
                item.frame = CGRect(origin: CGPoint(x: originX, y: originY), size: itemSize)
            }
            originX += itemSize.width + horizontalSpacing
            lineHeight = max(lineHeight, itemSize.height)
        }
        return originY + lineHeight
    }
}
