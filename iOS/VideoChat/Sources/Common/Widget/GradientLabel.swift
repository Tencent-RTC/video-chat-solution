//
//  GradientLabel.swift
//  VideoChat
//
//  Copyright © 2026 Tencent. All rights reserved.
//

import UIKit

/// Label whose text is filled with the brand gradient. The pattern is derived from the label's
/// own `bounds`, so it is rebuilt in ``layoutSubviews()`` rather than when the text is set.
public class GradientLabel: UILabel {

    /// `false` keeps whatever `textColor` the caller assigned.
    public var isGradientEnabled = true {
        didSet {
            guard isGradientEnabled != oldValue else { return }
            appliedSize = .zero
            appliedText = nil
            setNeedsLayout()
        }
    }

    private var appliedSize: CGSize = .zero
    private var appliedText: String?

    override public func layoutSubviews() {
        super.layoutSubviews()
        applyGradientIfNeeded()
    }

    override public var text: String? {
        didSet {
            guard text != appliedText else { return }
            appliedSize = .zero
            setNeedsLayout()
        }
    }

    /// Rebuilds only when the size or text changed, so repeated layout passes do not redraw.
    private func applyGradientIfNeeded() {
        guard isGradientEnabled else { return }
        guard bounds.width > 0, bounds.height > 0, let currentText = text, !currentText.isEmpty else { return }
        guard appliedSize != bounds.size || appliedText != currentText else { return }
        appliedSize = bounds.size
        appliedText = currentText
        Theme.applyGradientText(to: self)
    }
}
