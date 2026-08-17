//
//  GradientButton.swift
//  VideoChat
//
//  Copyright © 2026 Tencent. All rights reserved.
//

import UIKit

public class GradientButton: UIButton {

    private let gradientLayer = Theme.horizontalGradientLayer()

    public var isPillShaped = true

    override public init(frame: CGRect) {
        super.init(frame: frame)
        layer.insertSublayer(gradientLayer, at: 0)
        clipsToBounds = true
        setTitleColor(Theme.textWhite, for: .normal)
    }

    required public init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override public func layoutSubviews() {
        super.layoutSubviews()
        if isPillShaped {
            layer.cornerRadius = bounds.height / 2
        }
        gradientLayer.frame = bounds
        gradientLayer.cornerRadius = layer.cornerRadius
    }
}
