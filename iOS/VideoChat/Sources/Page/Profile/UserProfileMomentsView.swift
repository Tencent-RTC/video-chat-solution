//
//  UserProfileMomentsView.swift
//  VideoChat
//
//  Copyright © 2026 Tencent. All rights reserved.
//

import Kingfisher
import SnapKit
import UIKit

public class UserProfileMomentsView: UIView {

    private static let kPhotoCount = 6
    private static let kColumnCount = 3
    private static let kPadding: CGFloat = 14
    private static let kCellSpacing: CGFloat = 4

    private let titleLabel = UILabel()
    private let rowsStack = UIStackView()
    private var photoViews: [UIImageView] = []

    override public init(frame: CGRect) {
        super.init(frame: frame)
        constructViewHierarchy()
        setupStyles()
        activateConstraints()
    }

    required public init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    public func loadPhotos(_ urls: [String?]) {
        for (index, imageView) in photoViews.enumerated() {
            let url = index < urls.count ? urls[index] : nil
            guard let urlString = url, !urlString.isEmpty, let imageURL = URL(string: urlString) else {
                imageView.kf.cancelDownloadTask()
                imageView.image = nil
                imageView.alpha = 0
                continue
            }
            imageView.alpha = 1
            imageView.kf.setImage(with: imageURL)
        }
    }

    // MARK: - Setup

    private func constructViewHierarchy() {
        addSubview(titleLabel)
        addSubview(rowsStack)

        let rowCount = Self.kPhotoCount / Self.kColumnCount
        for _ in 0 ..< rowCount {
            let rowStack = UIStackView()
            rowStack.axis = .horizontal
            rowStack.distribution = .fillEqually
            rowStack.spacing = Self.kCellSpacing
            for _ in 0 ..< Self.kColumnCount {
                let imageView = makePhotoView()
                photoViews.append(imageView)
                rowStack.addArrangedSubview(imageView)
            }
            rowsStack.addArrangedSubview(rowStack)
        }
    }

    private func setupStyles() {
        backgroundColor = Theme.bgCardWhite
        layer.cornerRadius = 20
        layer.borderWidth = 1
        layer.borderColor = UIColor(hex: 0x000000, alpha: 0.03).cgColor

        titleLabel.text = VideoChatLocalized("videochat_moments")
        titleLabel.font = .systemFont(ofSize: 16, weight: .bold)
        titleLabel.textColor = Theme.textPrimary

        rowsStack.axis = .vertical
        rowsStack.distribution = .fillEqually
        rowsStack.spacing = Self.kCellSpacing
    }

    private func activateConstraints() {
        titleLabel.snp.makeConstraints { make in
            make.top.leading.equalToSuperview().inset(Self.kPadding)
        }
        rowsStack.snp.makeConstraints { make in
            make.top.equalTo(titleLabel.snp.bottom).offset(12)
            make.leading.trailing.bottom.equalToSuperview().inset(Self.kPadding)
        }
        guard let firstPhoto = photoViews.first else { return }
        firstPhoto.snp.makeConstraints { make in
            make.height.equalTo(firstPhoto.snp.width).multipliedBy(1.25)
        }
    }

    private func makePhotoView() -> UIImageView {
        let imageView = UIImageView()
        imageView.contentMode = .scaleAspectFill
        imageView.clipsToBounds = true
        imageView.layer.cornerRadius = 10
        imageView.backgroundColor = UIColor(hex: 0xF3F4F6)
        return imageView
    }
}
