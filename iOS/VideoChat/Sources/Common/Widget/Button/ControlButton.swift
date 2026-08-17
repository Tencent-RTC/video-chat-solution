//
//  ControlButton.swift
//  VideoChat
//
//  Copyright © 2026 Tencent. All rights reserved.
//

import SnapKit
import UIKit

public class ControlButton: UIControl {

    public enum Style {
        case normal
        case danger
        case accept
        case gradient
    }

    private static let kButtonSize: CGFloat = 56

    private let iconContainer = UIView()
    private let iconView = UIImageView()
    private let titleLabel = UILabel()
    private let style: Style
    private var gradientLayer: CAGradientLayer?

    public var isSelectedState: Bool = false {
        didSet { updateSelectionAppearance() }
    }

    public init(imageName: String, title: String, style: Style = .normal) {
        self.style = style
        super.init(frame: .zero)
        titleLabel.text = title
        let image = VideoChatBundle.getBundleImage(name: imageName)
        if let image = image {
            iconView.image = image
            iconView.contentMode = .center
        } else {
            let config = UIImage.SymbolConfiguration(pointSize: 22, weight: .medium)
            iconView.image = UIImage(systemName: imageName, withConfiguration: config)
            iconView.tintColor = Theme.textWhite
            iconView.contentMode = .center
        }
        setupViews()
        setupStyles()
        setupConstraints()
    }

    required public init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override public func layoutSubviews() {
        super.layoutSubviews()
        iconContainer.layer.cornerRadius = Self.kButtonSize / 2
        gradientLayer?.frame = CGRect(x: 0, y: 0, width: Self.kButtonSize, height: Self.kButtonSize)
        gradientLayer?.cornerRadius = Self.kButtonSize / 2
    }

    public func updateIcon(imageName: String) {
        if let image = VideoChatBundle.getBundleImage(name: imageName) {
            iconView.image = image
        } else {
            let config = UIImage.SymbolConfiguration(pointSize: 22, weight: .medium)
            iconView.image = UIImage(systemName: imageName, withConfiguration: config)
        }
    }

    public func updateTitle(_ title: String) {
        titleLabel.text = title
    }

    private func setupViews() {
        addSubview(iconContainer)
        iconContainer.addSubview(iconView)
        addSubview(titleLabel)
    }

    private func setupStyles() {
        iconContainer.isUserInteractionEnabled = false
        iconContainer.clipsToBounds = true
        iconView.contentMode = .center
        iconView.tintColor = Theme.textWhite

        switch style {
        case .normal:
            iconContainer.backgroundColor = Theme.bgTagFrosted
        case .danger:
            iconContainer.backgroundColor = Theme.textDanger
        case .accept:
            iconContainer.backgroundColor = Theme.bgOnlineGreen
        case .gradient:
            let layer = Theme.horizontalGradientLayer(cornerRadius: Self.kButtonSize / 2)
            iconContainer.layer.insertSublayer(layer, at: 0)
            gradientLayer = layer
        }

        titleLabel.font = .systemFont(ofSize: 12)
        titleLabel.textColor = Theme.textWhite80
        titleLabel.textAlignment = .center
        titleLabel.isUserInteractionEnabled = false
    }

    private func setupConstraints() {
        iconContainer.snp.makeConstraints { make in
            make.top.centerX.equalToSuperview()
            make.width.height.equalTo(Self.kButtonSize)
        }
        iconView.snp.makeConstraints { make in
            make.edges.equalToSuperview()
        }
        titleLabel.snp.makeConstraints { make in
            make.top.equalTo(iconContainer.snp.bottom).offset(6)
            make.leading.trailing.bottom.equalToSuperview()
        }
    }

    private func updateSelectionAppearance() {
        guard style == .normal else { return }
        iconContainer.backgroundColor = isSelectedState ? Theme.textWhite : Theme.bgTagFrosted
        iconView.tintColor = isSelectedState ? Theme.textPrimary : Theme.textWhite
    }
}
