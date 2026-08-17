//
//  UserProfileBottomView.swift
//  VideoChat
//
//  Copyright © 2026 Tencent. All rights reserved.
//

import SnapKit
import UIKit

/// Action bar at the bottom of the profile page: chat, video call and follow.
public class UserProfileBottomView: UIView {

    private static let kButtonHeight: CGFloat = 50
    private static let kIconButtonWidth: CGFloat = 56
    private static let kHorizontalPadding: CGFloat = 16
    private static let kPulseInterval: TimeInterval = 1.5

    /// Horizontal shake amplitude of the chat icon.
    private static let kShakeOffset: CGFloat = 2

    public var onChatTapped: (() -> Void)?
    public var onCallTapped: (() -> Void)?
    public var onFollowTapped: (() -> Void)?

    private let backgroundGradientLayer = CAGradientLayer()
    private let chatButton = UIControl()
    private let chatContentStack = UIStackView()
    private let chatIconView = UIImageView()
    private let chatLabel = UILabel()
    private let callButton = UIControl()
    private let callIconView = UIImageView()
    private let followButton = UIControl()
    private let followIconView = FollowButton()

    private var chatButtonGradientLayer: CAGradientLayer?

    private var pulseTimer: Timer?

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

    deinit {
        pulseTimer?.invalidate()
    }

    override public func layoutSubviews() {
        super.layoutSubviews()
        backgroundGradientLayer.frame = bounds
        chatButtonGradientLayer?.frame = chatButton.bounds
    }

    override public func didMoveToWindow() {
        super.didMoveToWindow()
        if window == nil {
            stopPulse()
        } else {
            startPulse()
        }
    }

    public func setFollowed(_ followed: Bool) {
        followIconView.setFilled(followed)
    }

    // MARK: - Setup

    private func constructViewHierarchy() {
        layer.insertSublayer(backgroundGradientLayer, at: 0)
        addSubview(chatButton)
        chatButton.addSubview(chatContentStack)
        chatContentStack.addArrangedSubview(chatIconView)
        chatContentStack.addArrangedSubview(chatLabel)
        addSubview(callButton)
        callButton.addSubview(callIconView)
        addSubview(followButton)
        followButton.addSubview(followIconView)
    }

    private func setupStyles() {
        backgroundColor = .clear
        layer.cornerRadius = 24
        layer.maskedCorners = [.layerMinXMinYCorner, .layerMaxXMinYCorner]
        layer.masksToBounds = true

        backgroundGradientLayer.colors = [
            Theme.primaryColor.tinted(ratio: 0.92).cgColor,
            Theme.primaryColor.tinted(ratio: 0.95).cgColor,
            Theme.accentColor.tinted(ratio: 0.93).cgColor,
        ]
        backgroundGradientLayer.startPoint = CGPoint(x: 0, y: 0.5)
        backgroundGradientLayer.endPoint = CGPoint(x: 1, y: 0.5)

        applyChatButtonStyle()
        applyIconButtonStyle(to: callButton)
        applyIconButtonStyle(to: followButton)

        callIconView.image = VideoChatBundle.getBundleImage(name: "icon_call")
        callIconView.tintColor = Theme.primaryColor
        callIconView.contentMode = .scaleAspectFit
        callIconView.isUserInteractionEnabled = false

        followIconView.isUserInteractionEnabled = false
    }

    private func applyChatButtonStyle() {
        let gradientLayer = Theme.horizontalGradientLayer(cornerRadius: Self.kButtonHeight / 2)
        chatButton.layer.insertSublayer(gradientLayer, at: 0)
        chatButton.layer.cornerRadius = Self.kButtonHeight / 2
        chatButton.clipsToBounds = true
        chatButtonGradientLayer = gradientLayer

        chatContentStack.axis = .horizontal
        chatContentStack.alignment = .center
        chatContentStack.spacing = 6
        chatContentStack.isUserInteractionEnabled = false

        let iconConfig = UIImage.SymbolConfiguration(pointSize: 17, weight: .medium)
        chatIconView.image = UIImage(systemName: "ellipsis.bubble.fill", withConfiguration: iconConfig)
        chatIconView.tintColor = Theme.textWhite
        chatIconView.contentMode = .center
        chatIconView.isUserInteractionEnabled = false

        chatLabel.textColor = Theme.textWhite
        chatLabel.isUserInteractionEnabled = false
        chatLabel.attributedText = NSAttributedString(
            string: VideoChatLocalized("videochat_btn_chat"),
            attributes: [
                .font: UIFont.systemFont(ofSize: 16, weight: .bold),
                .kern: 1.28,
            ])
    }

    private func applyIconButtonStyle(to control: UIControl) {
        control.backgroundColor = Theme.primaryColor.withAlphaComponent(0.05)
        control.layer.cornerRadius = Self.kButtonHeight / 2
        control.layer.borderWidth = 2
        control.layer.borderColor = Theme.primaryColor.cgColor
    }

    private func activateConstraints() {
        chatButton.snp.makeConstraints { make in
            make.top.equalToSuperview().offset(Self.kHorizontalPadding)
            make.leading.equalToSuperview().offset(Self.kHorizontalPadding)
            make.height.equalTo(Self.kButtonHeight)
            make.bottom.equalTo(safeAreaLayoutGuide.snp.bottom).offset(-Self.kHorizontalPadding)
        }
        chatContentStack.snp.makeConstraints { make in
            make.center.equalToSuperview()
        }
        chatIconView.snp.makeConstraints { make in
            make.width.height.equalTo(20)
        }
        callButton.snp.makeConstraints { make in
            make.leading.equalTo(chatButton.snp.trailing).offset(10)
            make.centerY.equalTo(chatButton)
            make.width.equalTo(Self.kIconButtonWidth)
            make.height.equalTo(Self.kButtonHeight)
        }
        callIconView.snp.makeConstraints { make in
            make.center.equalToSuperview()
            make.width.height.equalTo(24)
        }
        followButton.snp.makeConstraints { make in
            make.leading.equalTo(callButton.snp.trailing).offset(10)
            make.trailing.equalToSuperview().offset(-Self.kHorizontalPadding)
            make.centerY.equalTo(chatButton)
            make.width.equalTo(Self.kIconButtonWidth)
            make.height.equalTo(Self.kButtonHeight)
        }
        followIconView.snp.makeConstraints { make in
            make.center.equalToSuperview()
            make.width.height.equalTo(32)
        }
    }

    private func setupBindings() {
        chatButton.addTarget(self, action: #selector(onChatTouchUp), for: .touchUpInside)
        callButton.addTarget(self, action: #selector(onCallTouchUp), for: .touchUpInside)
        followButton.addTarget(self, action: #selector(onFollowTouchUp), for: .touchUpInside)
    }

    // MARK: - Pulse Animation

    /// The chat button scales to 1.05 and back while its icon shakes horizontally.
    private func startPulse() {
        guard pulseTimer == nil else { return }
        let timer = Timer.scheduledTimer(withTimeInterval: Self.kPulseInterval, repeats: true) { [weak self] _ in
            self?.performPulse()
        }
        pulseTimer = timer
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
            self?.performPulse()
        }
    }

    private func stopPulse() {
        pulseTimer?.invalidate()
        pulseTimer = nil
        chatButton.transform = .identity
        chatIconView.transform = .identity
    }

    private func performPulse() {
        UIView.animate(withDuration: 0.3,
                       delay: 0,
                       usingSpringWithDamping: 0.4,
                       initialSpringVelocity: 0.6,
                       options: [.allowUserInteraction]) {
            self.chatButton.transform = CGAffineTransform(scaleX: 1.05, y: 1.05)
        } completion: { _ in
            UIView.animate(withDuration: 0.3, delay: 0, options: [.allowUserInteraction]) {
                self.chatButton.transform = .identity
            }
        }
        animateIconShake()
    }

    private func animateIconShake() {
        let animation = CAKeyframeAnimation(keyPath: "transform.translation.x")
        animation.values = [0, -Self.kShakeOffset, Self.kShakeOffset, -Self.kShakeOffset, Self.kShakeOffset, 0]
        animation.duration = 0.4
        animation.beginTime = CACurrentMediaTime() + 0.1
        animation.timingFunction = CAMediaTimingFunction(name: .easeOut)
        chatIconView.layer.add(animation, forKey: "shake")
    }

    // MARK: - Actions

    @objc
    private func onChatTouchUp() {
        onChatTapped?()
    }

    @objc
    private func onCallTouchUp() {
        onCallTapped?()
    }

    @objc
    private func onFollowTouchUp() {
        onFollowTapped?()
    }
}
