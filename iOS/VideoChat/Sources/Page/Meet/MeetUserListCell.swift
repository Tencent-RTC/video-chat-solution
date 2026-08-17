//
//  MeetUserListCell.swift
//  VideoChat
//
//  Copyright © 2026 Tencent. All rights reserved.
//

import ImSDK_Plus
import SnapKit
import UIKit

/// Single-column row of the meet page.
class MeetUserListCell: UICollectionViewCell {

    static let reuseIdentifier = "MeetUserListCell"

    /// Reused by ``MeetView`` when sizing items, since `UICollectionViewFlowLayout` needs a
    /// concrete value.
    static let kItemHeight: CGFloat = kCardPadding * 2 + kAvatarSize + kContentBottomReserve

    private static let kCardPadding: CGFloat = 10
    private static let kAvatarSize: CGFloat = 56

    /// Extra room below the bio label so it does not touch the card's rounded corner.
    private static let kContentBottomReserve: CGFloat = 4

    /// Carries the row's user ID.
    var onChatTapped: ((String) -> Void)?

    private let cardView = UIView()
    private let avatarView = AvatarView()
    private let nameLabel = UILabel()
    private let bioLabel = UILabel()
    private let tagsStack = UIStackView()
    private let infoStack = UIStackView()
    private let chatButton = GradientButton()
    private var userID = ""

    override init(frame: CGRect) {
        super.init(frame: frame)
        setupViews()
        setupStyles()
        setupConstraints()
        setupBindings()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func bind(_ userInfo: V2TIMUserFullInfo) {
        userID = userInfo.userID ?? ""
        avatarView.loadAvatar(userInfo.faceURL)
        avatarView.showBorder = true
        avatarView.showBadge = true
        nameLabel.text = userInfo.nickName ?? userInfo.userID
        bioLabel.text = userInfo.selfSignature
        bindTags(userInfo)
    }

    private func bindTags(_ userInfo: V2TIMUserFullInfo) {
        tagsStack.arrangedSubviews.forEach {
            tagsStack.removeArrangedSubview($0)
            $0.removeFromSuperview()
        }
        for label in UserInfoStore.shared.userLabels(for: userInfo) {
            tagsStack.addArrangedSubview(TagView(text: label, style: .smallOutlined))
        }
    }

    // MARK: - Setup

    private func setupViews() {
        contentView.addSubview(cardView)
        cardView.addSubview(avatarView)
        cardView.addSubview(infoStack)
        infoStack.addArrangedSubview(nameLabel)
        infoStack.addArrangedSubview(tagsStack)
        infoStack.addArrangedSubview(bioLabel)
        cardView.addSubview(chatButton)
    }

    private func setupStyles() {
        backgroundColor = .clear
        contentView.backgroundColor = .clear

        cardView.backgroundColor = Theme.bgCardWhite
        cardView.layer.cornerRadius = 12

        nameLabel.font = .systemFont(ofSize: 14, weight: .bold)
        nameLabel.textColor = Theme.textPrimary
        nameLabel.lineBreakMode = .byTruncatingTail

        bioLabel.font = .systemFont(ofSize: 10)
        bioLabel.textColor = Theme.textHint
        bioLabel.numberOfLines = 1
        bioLabel.lineBreakMode = .byTruncatingTail

        tagsStack.axis = .horizontal
        tagsStack.spacing = 6
        tagsStack.alignment = .center

        infoStack.axis = .vertical
        infoStack.alignment = .leading
        infoStack.spacing = 4

        chatButton.setTitle(VideoChatLocalized("videochat_btn_chat"), for: .normal)
        chatButton.titleLabel?.font = .systemFont(ofSize: 11, weight: .bold)
        chatButton.contentEdgeInsets = UIEdgeInsets(top: 6, left: 12, bottom: 6, right: 12)
    }

    private func setupConstraints() {
        cardView.snp.makeConstraints { make in
            make.edges.equalToSuperview()
        }
        avatarView.snp.makeConstraints { make in
            make.leading.equalToSuperview().offset(Self.kCardPadding)
            make.centerY.equalToSuperview()
            make.width.height.equalTo(Self.kAvatarSize)
        }
        infoStack.snp.makeConstraints { make in
            make.leading.equalTo(avatarView.snp.trailing).offset(10)
            make.trailing.equalTo(chatButton.snp.leading).offset(-10)
            make.centerY.equalToSuperview()
        }
        chatButton.snp.makeConstraints { make in
            make.trailing.equalToSuperview().offset(-Self.kCardPadding)
            make.centerY.equalToSuperview()
        }

        // Without this a long signature squeezes the chat button down to zero width.
        nameLabel.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        bioLabel.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        chatButton.setContentCompressionResistancePriority(.required, for: .horizontal)
    }

    private func setupBindings() {
        chatButton.addTarget(self, action: #selector(onChatButtonTapped), for: .touchUpInside)
    }

    @objc
    private func onChatButtonTapped() {
        onChatTapped?(userID)
    }
}
