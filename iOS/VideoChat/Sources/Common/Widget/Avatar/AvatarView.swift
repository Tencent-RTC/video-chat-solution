//
//  AvatarView.swift
//  VideoChat
//
//  Copyright © 2026 Tencent. All rights reserved.
//

import Kingfisher
import SnapKit
import UIKit

public class AvatarView: UIView {

    private static let kBorderWidth: CGFloat = 2
    private static let kBadgeSize: CGFloat = 8

    public var showBorder: Bool = false {
        didSet { borderLayer.isHidden = !showBorder }
    }

    public var showBadge: Bool = false {
        didSet { badgeView.isHidden = !showBadge; badgeStrokeView.isHidden = !showBadge }
    }

    private static let kBadgeStrokeSize: CGFloat = 11

    private let imageView = UIImageView()
    private let borderLayer = Theme.horizontalGradientLayer()
    private let badgeStrokeView = UIView()
    private let badgeView = UIView()

    override public init(frame: CGRect) {
        super.init(frame: frame)
        setupViews()
        setupStyles()
        setupConstraints()
    }

    required public init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override public func layoutSubviews() {
        super.layoutSubviews()
        borderLayer.frame = bounds
        borderLayer.cornerRadius = bounds.width / 2
        imageView.layer.cornerRadius = imageView.bounds.width / 2
        badgeView.layer.cornerRadius = Self.kBadgeSize / 2
        badgeStrokeView.layer.cornerRadius = Self.kBadgeStrokeSize / 2
    }

    public func loadAvatar(_ urlString: String?) {
        let placeholder = Self.defaultAvatarImage
        guard let urlString = urlString, !urlString.isEmpty, let url = URL(string: urlString) else {
            imageView.image = placeholder
            return
        }
        imageView.kf.setImage(with: url, placeholder: placeholder)
    }

    public static let defaultAvatarImage: UIImage? = {
        let size = CGSize(width: 120, height: 120)
        let renderer = UIGraphicsImageRenderer(size: size)
        return renderer.image { context in
            Theme.bgTagPurple.setFill()
            context.cgContext.fillEllipse(in: CGRect(origin: .zero, size: size))
            let symbolConfig = UIImage.SymbolConfiguration(pointSize: 56, weight: .regular)
            let symbol = UIImage(systemName: "person.fill", withConfiguration: symbolConfig)?
                .withTintColor(Theme.textTagLight, renderingMode: .alwaysOriginal)
            let symbolRect = CGRect(x: (size.width - 56) / 2, y: (size.height - 56) / 2, width: 56, height: 56)
            symbol?.draw(in: symbolRect)
        }
    }()

    // MARK: - Setup

    private func setupViews() {
        layer.addSublayer(borderLayer)
        addSubview(imageView)
        addSubview(badgeStrokeView)
        addSubview(badgeView)
    }

    private func setupStyles() {
        imageView.contentMode = .scaleAspectFill
        imageView.clipsToBounds = true
        imageView.backgroundColor = Theme.bgTagPurple
        imageView.image = Self.defaultAvatarImage

        // The online badge is a green circle over a slightly larger white one. Both views must
        // stay in the hierarchy, otherwise `showBadge = true` silently does nothing.
        badgeStrokeView.backgroundColor = Theme.textWhite
        badgeStrokeView.isHidden = true

        badgeView.backgroundColor = Theme.bgOnlineGreen
        badgeView.isHidden = true

        borderLayer.isHidden = true
    }

    private func setupConstraints() {
        imageView.snp.makeConstraints { make in
            make.edges.equalToSuperview().inset(Self.kBorderWidth)
        }
        badgeStrokeView.snp.makeConstraints { make in
            make.width.height.equalTo(Self.kBadgeStrokeSize)
            make.trailing.bottom.equalToSuperview()
        }
        badgeView.snp.makeConstraints { make in
            make.width.height.equalTo(Self.kBadgeSize)
            make.center.equalTo(badgeStrokeView)
        }
    }
}
