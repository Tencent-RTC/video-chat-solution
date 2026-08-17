//
//  MeetUserCardCell.swift
//  VideoChat
//
//  Copyright © 2026 Tencent. All rights reserved.
//

import Combine
import ImSDK_Plus
import Kingfisher
import SnapKit
import UIKit

/// Two-column card of the meet page: full-bleed cover with a bottom gradient scrim, an online
/// badge, frosted tags and a follow / chat button pair.
class MeetUserCardCell: UICollectionViewCell {

    static let reuseIdentifier = "MeetUserCardCell"

    private static let kActionButtonHeight: CGFloat = 32
    private static let kActionButtonRadius: CGFloat = 8
    private static let kContentPadding: CGFloat = 8

    /// Carries the card's user ID.
    var onChatTapped: ((String) -> Void)?

    private let coverImageView = UIImageView()
    private let overlayLayer = CAGradientLayer()
    private let onlineBadgeLabel = PaddingLabel()
    private let nameLabel = UILabel()
    private let tagsStack = UIStackView()
    private let followButton = UIButton(type: .custom)
    private let chatButton = GradientButton()
    private let actionsStack = UIStackView()
    private let infoStack = UIStackView()

    private var userID = ""
    private var followStateCancellable: AnyCancellable?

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

    override func layoutSubviews() {
        super.layoutSubviews()
        overlayLayer.frame = coverImageView.bounds
    }

    override func prepareForReuse() {
        super.prepareForReuse()
        followStateCancellable?.cancel()
        followStateCancellable = nil
    }

    func bind(_ userInfo: V2TIMUserFullInfo) {
        userID = userInfo.userID ?? ""
        nameLabel.text = userInfo.nickName ?? userInfo.userID
        loadCover(userInfo.faceURL)
        bindTags(userInfo)
        observeFollowState()
    }

    // MARK: - Data

    private func loadCover(_ urlString: String?) {
        let placeholder = AvatarView.defaultAvatarImage
        guard let urlString = urlString, !urlString.isEmpty, let url = URL(string: urlString) else {
            coverImageView.image = placeholder
            return
        }
        coverImageView.kf.setImage(with: url, placeholder: placeholder)
    }

    private func bindTags(_ userInfo: V2TIMUserFullInfo) {
        tagsStack.arrangedSubviews.forEach {
            tagsStack.removeArrangedSubview($0)
            $0.removeFromSuperview()
        }
        for label in UserInfoStore.shared.userLabels(for: userInfo) {
            let tagView = TagView(text: label, style: .frosted)
            // Keep each tag at its intrinsic width instead of letting the stack stretch it.
            tagView.setContentHuggingPriority(.required, for: .horizontal)
            tagsStack.addArrangedSubview(tagView)
        }
        // A trailing flexible spacer absorbs the remaining width so tags stay left-aligned.
        tagsStack.addArrangedSubview(UIView())
    }

    /// The button is never updated directly on tap; it waits for the store to publish, so every
    /// entry point stays consistent.
    private func observeFollowState() {
        followStateCancellable = UserInfoStore.shared.selfFollowingUsers
            .receive(on: RunLoop.main)
            .sink { [weak self] followingIDs in
                guard let self = self else { return }
                self.updateFollowButton(isFollowing: followingIDs.contains(self.userID))
            }
    }

    private func updateFollowButton(isFollowing: Bool) {
        let titleKey = isFollowing ? "videochat_btn_following" : "videochat_btn_follow"
        followButton.setTitle(VideoChatLocalized(titleKey), for: .normal)
        followButton.backgroundColor = isFollowing ? Theme.accentColor : UIColor(hex: 0xFFFFFF, alpha: 0.25)
    }

    // MARK: - Setup

    private func setupViews() {
        contentView.addSubview(coverImageView)
        coverImageView.layer.addSublayer(overlayLayer)
        contentView.addSubview(onlineBadgeLabel)
        contentView.addSubview(infoStack)
        infoStack.addArrangedSubview(nameLabel)
        infoStack.addArrangedSubview(tagsStack)
        infoStack.addArrangedSubview(actionsStack)
        actionsStack.addArrangedSubview(followButton)
        actionsStack.addArrangedSubview(chatButton)
    }

    private func setupStyles() {
        contentView.layer.cornerRadius = 12
        contentView.clipsToBounds = true
        contentView.backgroundColor = Theme.bgTagPurple

        coverImageView.contentMode = .scaleAspectFill
        coverImageView.clipsToBounds = true

        overlayLayer.colors = [
            UIColor(hex: 0x000000, alpha: 0.30).cgColor,
            UIColor(hex: 0x000000, alpha: 0.10).cgColor,
            UIColor(hex: 0x000000, alpha: 0.40).cgColor,
        ]
        overlayLayer.locations = [0.0, 0.5, 1.0]
        overlayLayer.startPoint = CGPoint(x: 0.5, y: 0)
        overlayLayer.endPoint = CGPoint(x: 0.5, y: 1)

        onlineBadgeLabel.text = VideoChatLocalized("videochat_online_badge")
        onlineBadgeLabel.font = .systemFont(ofSize: 9)
        onlineBadgeLabel.textColor = Theme.textWhite
        onlineBadgeLabel.backgroundColor = UIColor(hex: 0x22C55E, alpha: 0.9)
        onlineBadgeLabel.textInsets = UIEdgeInsets(top: 2, left: 6, bottom: 2, right: 6)
        onlineBadgeLabel.clipsToBounds = true

        nameLabel.font = .systemFont(ofSize: 14, weight: .bold)
        nameLabel.textColor = Theme.textWhite
        nameLabel.lineBreakMode = .byTruncatingTail

        tagsStack.axis = .horizontal
        tagsStack.spacing = TagView.kDefaultSpacing
        tagsStack.alignment = .center
        // Tags lay out at their intrinsic width, left-aligned, with a trailing spacer;
        // otherwise `infoStack`'s `.fill` alignment stretches them across the row.
        tagsStack.distribution = .fill

        actionsStack.axis = .horizontal
        actionsStack.distribution = .fillEqually
        actionsStack.spacing = 6

        infoStack.axis = .vertical
        infoStack.alignment = .fill
        infoStack.spacing = 4
        infoStack.setCustomSpacing(8, after: tagsStack)

        configureActionButton(followButton)
        configureActionButton(chatButton)
        chatButton.setTitle(VideoChatLocalized("videochat_btn_chat"), for: .normal)
        chatButton.isPillShaped = false
        chatButton.layer.cornerRadius = Self.kActionButtonRadius
        updateFollowButton(isFollowing: false)
    }

    private func configureActionButton(_ button: UIButton) {
        button.titleLabel?.font = .systemFont(ofSize: 11, weight: .bold)
        button.setTitleColor(Theme.textWhite, for: .normal)
        button.layer.cornerRadius = Self.kActionButtonRadius
        button.clipsToBounds = true
    }

    private func setupConstraints() {
        coverImageView.snp.makeConstraints { make in
            make.edges.equalToSuperview()
        }
        onlineBadgeLabel.snp.makeConstraints { make in
            make.top.leading.equalToSuperview().offset(6)
        }
        infoStack.snp.makeConstraints { make in
            make.leading.trailing.bottom.equalToSuperview().inset(Self.kContentPadding)
        }
        actionsStack.snp.makeConstraints { make in
            make.height.equalTo(Self.kActionButtonHeight)
        }
        // Truncate the tag row before letting it deform the buttons.
        tagsStack.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
    }

    private func setupBindings() {
        followButton.addTarget(self, action: #selector(onFollowButtonTapped), for: .touchUpInside)
        chatButton.addTarget(self, action: #selector(onChatButtonTapped), for: .touchUpInside)
    }

    // MARK: - Actions

    @objc
    private func onFollowButtonTapped() {
        guard !userID.isEmpty else { return }
        let userIDs = [userID]
        if UserInfoStore.shared.isFollowing(userID) {
            UserInfoStore.shared.unfollowUsers(userIDs, onError: {
                DispatchQueue.main.async {
                    VideoChatToast.show(VideoChatLocalized("videochat_unfollow_failed"))
                }
            })
        } else {
            UserInfoStore.shared.followUsers(userIDs, onError: {
                DispatchQueue.main.async {
                    VideoChatToast.show(VideoChatLocalized("videochat_follow_failed"))
                }
            })
        }
    }

    @objc
    private func onChatButtonTapped() {
        onChatTapped?(userID)
    }
}

// MARK: - PaddingLabel

/// `UILabel` has no padding of its own, so the intrinsic size and draw rect are adjusted.
private class PaddingLabel: UILabel {

    var textInsets: UIEdgeInsets = .zero {
        didSet { invalidateIntrinsicContentSize() }
    }

    override var intrinsicContentSize: CGSize {
        let size = super.intrinsicContentSize
        return CGSize(width: size.width + textInsets.left + textInsets.right,
                      height: size.height + textInsets.top + textInsets.bottom)
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        layer.cornerRadius = bounds.height / 2
    }

    override func drawText(in rect: CGRect) {
        super.drawText(in: rect.inset(by: textInsets))
    }
}
