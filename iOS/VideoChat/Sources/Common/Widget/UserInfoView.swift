//
//  UserInfoView.swift
//  VideoChat
//
//  Copyright © 2026 Tencent. All rights reserved.
//

import AtomicXCore
import SnapKit
import UIKit

public class UserInfoView: UIView {

    private static let kAvatarSize: CGFloat = 72
    private static let kAvatarOverhang: CGFloat = 36
    private static let kCardPadding: CGFloat = 14
    private static let kSignatureCollapsedLines = 2
    private static let kUserIDColor = UIColor(hex: 0x999999)
    private static let kStatsColor = UIColor(hex: 0x999999)
    private static let kSignatureColor = UIColor(hex: 0x666666)

    private let cardView = UIView()
    private let avatarView = AvatarView()
    private let headerStack = UIStackView()
    private let nameRowStack = UIStackView()
    private let nameLabel = GradientLabel()
    private let userIDLabel = UILabel()
    private let statsLabel = UILabel()
    private let tagsView = FlowLayoutView()
    private let dividerView = UIView()
    private let signatureLabel = UILabel()
    private let toggleLabel = UILabel()
    private let bottomStack = UIStackView()

    private var isExpanded = false
    private var displayUserID = ""

    override public init(frame: CGRect) {
        super.init(frame: frame)
        constructViewHierarchy()
        setupStyles()
        activateConstraints()
        setupBindings()
    }

    required public init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override public func layoutSubviews() {
        super.layoutSubviews()
        updateToggleVisibility()
    }

    public func bind(_ userProfile: UserProfile, showSignature: Bool = false) {
        displayUserID = userProfile.userID
        let displayName = userProfile.nickname?.isEmpty == false ? userProfile.nickname : userProfile.userID
        nameLabel.text = displayName
        userIDLabel.text = String(format: VideoChatLocalized("videochat_user_id_format"), userProfile.userID)
        avatarView.loadAvatar(userProfile.avatarURL)
        updateTags(gender: userProfile.gender, birthday: userProfile.birthday)

        if showSignature {
            let signature = userProfile.selfSignature?.trimmingCharacters(in: .whitespacesAndNewlines)
            signatureLabel.text = signature?.isEmpty == false
            ? signature
            : VideoChatLocalized("videochat_default_signature")
            applyCollapsedSignature()
            dividerView.isHidden = false
            signatureLabel.isHidden = false
        } else {
            dividerView.isHidden = true
            signatureLabel.isHidden = true
            toggleLabel.isHidden = true
        }
        setNeedsLayout()
    }

    public func setStats(following: Int, followers: Int, likes: Int) {
        let text = "\(Self.formatCount(following))\(VideoChatLocalized("videochat_stat_following"))"
        + "·\(Self.formatCount(followers))\(VideoChatLocalized("videochat_stat_followers"))"
        + "·\(Self.formatCount(likes))\(VideoChatLocalized("videochat_stat_likes"))"
        statsLabel.text = text
    }

    static func formatCount(_ count: Int) -> String {
        if count >= 10_000 {
            let value = String(format: "%.1f", Double(count) / 10_000.0)
            let trimmed = value.hasSuffix(".0") ? String(value.dropLast(2)) : value
            return "\(trimmed)w"
        }
        if count >= 1_000 {
            let formatter = NumberFormatter()
            formatter.numberStyle = .decimal
            return formatter.string(from: NSNumber(value: count)) ?? "\(count)"
        }
        return count < 0 ? "0" : "\(count)"
    }

    // MARK: - Setup

    private func constructViewHierarchy() {
        addSubview(cardView)
        addSubview(avatarView)
        addSubview(headerStack)
        headerStack.addArrangedSubview(nameRowStack)
        headerStack.addArrangedSubview(statsLabel)
        nameRowStack.addArrangedSubview(nameLabel)
        nameRowStack.addArrangedSubview(userIDLabel)
        cardView.addSubview(bottomStack)
        bottomStack.addArrangedSubview(tagsView)
        bottomStack.addArrangedSubview(dividerView)
        bottomStack.addArrangedSubview(signatureLabel)
        bottomStack.addArrangedSubview(toggleLabel)
    }

    private func setupStyles() {
        backgroundColor = .clear
        clipsToBounds = false

        cardView.backgroundColor = Theme.bgCardWhite
        cardView.layer.cornerRadius = 20

        avatarView.showBorder = true

        nameLabel.font = .systemFont(ofSize: 17, weight: .bold)
        nameLabel.textColor = Theme.textPrimary
        nameLabel.lineBreakMode = .byTruncatingTail

        userIDLabel.font = .systemFont(ofSize: 12)
        userIDLabel.textColor = Self.kUserIDColor
        userIDLabel.lineBreakMode = .byTruncatingTail
        userIDLabel.isUserInteractionEnabled = true

        applyLegibilityShadow(to: nameLabel)
        applyLegibilityShadow(to: userIDLabel)
        applyLegibilityShadow(to: statsLabel)

        statsLabel.font = .systemFont(ofSize: 12)
        statsLabel.textColor = Self.kStatsColor

        dividerView.backgroundColor = Theme.strokeDividerLight
        dividerView.isHidden = true

        signatureLabel.font = .systemFont(ofSize: 13)
        signatureLabel.textColor = Self.kSignatureColor
        signatureLabel.numberOfLines = Self.kSignatureCollapsedLines
        signatureLabel.lineBreakMode = .byTruncatingTail
        signatureLabel.isHidden = true

        toggleLabel.font = .systemFont(ofSize: 12, weight: .bold)
        toggleLabel.textColor = Theme.primaryColor
        toggleLabel.text = VideoChatLocalized("videochat_expand")
        toggleLabel.isHidden = true
        toggleLabel.isUserInteractionEnabled = true

        bottomStack.axis = .vertical
        bottomStack.alignment = .fill
        bottomStack.spacing = 0

        headerStack.axis = .vertical
        headerStack.alignment = .leading
        headerStack.spacing = 4

        nameRowStack.axis = .horizontal
        nameRowStack.alignment = .lastBaseline
        nameRowStack.spacing = 6
    }

    private func activateConstraints() {
        cardView.snp.makeConstraints { make in
            make.top.equalToSuperview().offset(Self.kAvatarOverhang)
            make.leading.trailing.bottom.equalToSuperview()
        }
        avatarView.snp.makeConstraints { make in
            make.top.equalToSuperview()
            make.leading.equalTo(cardView).offset(Self.kCardPadding)
            make.width.height.equalTo(Self.kAvatarSize)
        }
        headerStack.snp.makeConstraints { make in
            make.leading.equalTo(avatarView.snp.trailing).offset(10)
            make.trailing.lessThanOrEqualTo(cardView).offset(-Self.kCardPadding)
            make.top.equalTo(avatarView.snp.centerY).offset(5)
        }
        dividerView.snp.makeConstraints { make in
            make.height.equalTo(1)
        }
        bottomStack.snp.makeConstraints { make in
            make.top.equalTo(avatarView.snp.bottom).offset(16)
            make.leading.trailing.equalToSuperview().inset(Self.kCardPadding)
            make.bottom.equalToSuperview().offset(-Self.kCardPadding)
        }

        nameLabel.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        userIDLabel.setContentCompressionResistancePriority(.defaultHigh, for: .horizontal)

        bottomStack.setCustomSpacing(10, after: tagsView)
        bottomStack.setCustomSpacing(8, after: dividerView)
        bottomStack.setCustomSpacing(4, after: signatureLabel)
    }

    private func setupBindings() {
        userIDLabel.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(onUserIDTapped)))
        toggleLabel.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(onToggleTapped)))
    }

    // MARK: - Private

    private func applyLegibilityShadow(to label: UILabel) {
        label.layer.shadowColor = UIColor.white.cgColor
        label.layer.shadowOpacity = 0.85
        label.layer.shadowRadius = 3
        label.layer.shadowOffset = .zero
    }

    private func updateTags(gender: Gender?, birthday: UInt32?) {
        let genderText: String
        switch gender {
        case .male:
            genderText = VideoChatLocalized("videochat_gender_male")
        case .female:
            genderText = VideoChatLocalized("videochat_gender_female")
        default:
            genderText = VideoChatLocalized("videochat_gender_secret")
        }
        let ageText = String(format: VideoChatLocalized("videochat_age_format"), Int(birthday ?? 0))
        tagsView.setItems([
            TagView(text: genderText, style: .outlined),
            TagView(text: ageText, style: .outlined),
        ])
    }

    private func applyCollapsedSignature() {
        isExpanded = false
        signatureLabel.numberOfLines = Self.kSignatureCollapsedLines
        toggleLabel.text = VideoChatLocalized("videochat_expand")
        toggleLabel.isHidden = true
    }

    private func updateToggleVisibility() {
        guard !signatureLabel.isHidden, let text = signatureLabel.text, !text.isEmpty else { return }
        let width = signatureLabel.bounds.width
        guard width > 0 else { return }
        let boundingBox = (text as NSString).boundingRect(
            with: CGSize(width: width, height: .greatestFiniteMagnitude),
            options: [.usesLineFragmentOrigin, .usesFontLeading],
            attributes: [.font: signatureLabel.font ?? UIFont.systemFont(ofSize: 13)],
            context: nil)
        let lineHeight = signatureLabel.font.lineHeight
        let lineCount = Int(ceil(boundingBox.height / lineHeight))
        let shouldShowToggle = lineCount > Self.kSignatureCollapsedLines
        guard toggleLabel.isHidden == shouldShowToggle else { return }
        toggleLabel.isHidden = !shouldShowToggle
    }

    @objc
    private func onUserIDTapped() {
        guard !displayUserID.isEmpty else { return }
        UIPasteboard.general.string = displayUserID
        VideoChatToast.show(VideoChatLocalized("videochat_user_id_copied"))
    }

    @objc
    private func onToggleTapped() {
        isExpanded = !isExpanded
        signatureLabel.numberOfLines = isExpanded ? 0 : Self.kSignatureCollapsedLines
        toggleLabel.text = VideoChatLocalized(isExpanded ? "videochat_collapse" : "videochat_expand")
        UIView.animate(withDuration: 0.2) {
            self.superview?.layoutIfNeeded()
        }
    }
}
