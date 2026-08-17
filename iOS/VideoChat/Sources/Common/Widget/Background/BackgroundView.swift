//
//  BackgroundView.swift
//  VideoChat
//
//  Copyright © 2026 Tencent. All rights reserved.
//

import UIKit

/// Shared page background.
///
/// Renders the vertical three-stop gradient from `Theme.pageBackgroundLayer()`.
public class BackgroundView: UIView {

    private let gradientLayer = Theme.pageBackgroundLayer()

    override public init(frame: CGRect) {
        super.init(frame: frame)
        setupStyles()
    }

    required public init?(coder: NSCoder) {
        super.init(coder: coder)
        setupStyles()
    }

    override public func layoutSubviews() {
        super.layoutSubviews()
        gradientLayer.frame = bounds
    }

    private func setupStyles() {
        isUserInteractionEnabled = false
        layer.insertSublayer(gradientLayer, at: 0)
    }
}
