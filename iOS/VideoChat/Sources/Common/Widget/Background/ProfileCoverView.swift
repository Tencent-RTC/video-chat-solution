//
//  ProfileCoverView.swift
//  VideoChat
//
//  Copyright © 2026 Tencent. All rights reserved.
//

import Kingfisher
import SnapKit
import UIKit
import VideoChat

public class ProfileCoverView: UIView {

    public static let kDefaultHeight: CGFloat = 360

    private static let kTopMaskHeight: CGFloat = 100
    private static let kBottomMaskHeight: CGFloat = 140

    private let imageView = UIImageView()
    private let topMaskView = UIView()
    private let bottomMaskView = UIView()

    private let topGradientLayer = CAGradientLayer()
    private let bottomGradientLayer = CAGradientLayer()

    override public init(frame: CGRect) {
        super.init(frame: frame)
        constructViewHierarchy()
        setupStyles()
        activateConstraints()
    }

    required public init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override public func layoutSubviews() {
        super.layoutSubviews()
        topGradientLayer.frame = topMaskView.bounds
        bottomGradientLayer.frame = bottomMaskView.bounds
    }

    public func setCoverURL(_ urlString: String?) {
        let placeholder = AvatarView.defaultAvatarImage
        guard let urlString = urlString, !urlString.isEmpty, let url = URL(string: urlString) else {
            imageView.kf.cancelDownloadTask()
            imageView.image = placeholder
            return
        }
        imageView.kf.setImage(with: url, placeholder: placeholder)
    }

    // MARK: - Setup

    private func constructViewHierarchy() {
        addSubview(imageView)
        addSubview(topMaskView)
        addSubview(bottomMaskView)
    }

    private func setupStyles() {
        isUserInteractionEnabled = false
        clipsToBounds = true
        backgroundColor = Theme.bgTagPurpleLight

        imageView.contentMode = .scaleAspectFill
        imageView.clipsToBounds = true

        topGradientLayer.colors = [Theme.bgOverlayDark.cgColor, UIColor.clear.cgColor]
        topGradientLayer.startPoint = CGPoint(x: 0.5, y: 0)
        topGradientLayer.endPoint = CGPoint(x: 0.5, y: 1)
        topMaskView.layer.addSublayer(topGradientLayer)

        bottomGradientLayer.colors = [
            UIColor(hex: 0xFFFFFF, alpha: 0).cgColor,
            UIColor(hex: 0xFFFFFF, alpha: 0.4).cgColor,
            UIColor(hex: 0xFFFFFF, alpha: 0.8).cgColor,
            Theme.bgPageLight.cgColor,
        ]
        bottomGradientLayer.locations = [0.0, 0.4, 0.7, 1.0]
        bottomGradientLayer.startPoint = CGPoint(x: 0.5, y: 0)
        bottomGradientLayer.endPoint = CGPoint(x: 0.5, y: 1)
        bottomMaskView.layer.addSublayer(bottomGradientLayer)
    }

    private func activateConstraints() {
        imageView.snp.makeConstraints { make in
            make.edges.equalToSuperview()
        }
        topMaskView.snp.makeConstraints { make in
            make.top.leading.trailing.equalToSuperview()
            make.height.equalTo(Self.kTopMaskHeight)
        }
        bottomMaskView.snp.makeConstraints { make in
            make.leading.trailing.bottom.equalToSuperview()
            make.height.equalTo(Self.kBottomMaskHeight)
        }
    }
}
