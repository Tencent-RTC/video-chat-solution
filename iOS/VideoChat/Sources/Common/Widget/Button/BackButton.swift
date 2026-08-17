//
//  BackButton.swift
//  VideoChat
//
//  Copyright © 2026 Tencent. All rights reserved.
//

import SnapKit
import UIKit

/// Circular back button: a white chevron on a translucent dark fill. It has no behavior of its
/// own; assign ``onTapped``.
public class BackButton: UIControl {

    public static let kSize: CGFloat = 44

    public var onTapped: (() -> Void)?

    private let arrowView = UIImageView()

    override public init(frame: CGRect) {
        super.init(frame: frame)
        constructViewHierarchy()
        setupStyles()
        activateConstraints()
        addTarget(self, action: #selector(onTouchUp), for: .touchUpInside)
    }

    required public init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override public func layoutSubviews() {
        super.layoutSubviews()
        layer.cornerRadius = bounds.width / 2
    }

    // MARK: - Setup

    private func constructViewHierarchy() {
        addSubview(arrowView)
    }

    private func setupStyles() {
        clipsToBounds = true
        backgroundColor = Theme.bgOverlayDark

        let config = UIImage.SymbolConfiguration(pointSize: 17, weight: .semibold)
        arrowView.image = UIImage(systemName: "chevron.left", withConfiguration: config)
        arrowView.tintColor = Theme.textWhite
        arrowView.contentMode = .center
        arrowView.isUserInteractionEnabled = false
    }

    private func activateConstraints() {
        snp.makeConstraints { make in
            make.width.height.equalTo(Self.kSize)
        }
        arrowView.snp.makeConstraints { make in
            make.center.equalToSuperview()
        }
    }

    @objc
    private func onTouchUp() {
        onTapped?()
    }
}
