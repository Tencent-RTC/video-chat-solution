//
//  VideoChatDialog.swift
//  VideoChat
//
//  Copyright © 2026 Tencent. All rights reserved.
//

import SnapKit
import UIKit

class VideoChatDialog: UIView {

    private static let kCornerRadius: CGFloat = 16
    private static let kTitleFont: UIFont = .systemFont(ofSize: 18, weight: .bold)
    private static let kMessageFont: UIFont = .systemFont(ofSize: 14)
    private static let kConfirmFont: UIFont = .systemFont(ofSize: 15, weight: .medium)
    private static let kCancelFont: UIFont = .systemFont(ofSize: 15)
    private static let kMaxCardWidth: CGFloat = 280
    private static let kButtonHeight: CGFloat = 44
    private static let kButtonCornerRadius: CGFloat = 22
    private static let kAnimationDuration: TimeInterval = 0.25

    private static let kHorizontalPadding: CGFloat = 24
    private static let kTopPadding: CGFloat = 28
    private static let kBottomPadding: CGFloat = 24
    private static let kMessageGap: CGFloat = 12
    private static let kButtonGap: CGFloat = 24
    private static let kButtonSpacing: CGFloat = 8
    private static let kMessageColor = UIColor(hex: 0x6B7280)
    private static let kCancelBackground = UIColor(hex: 0xF3F4F6)

    // MARK: - Properties

    private var titleText: String = ""
    private var messageText: String = ""
    private var confirmText: String = VideoChatLocalized("videochat_confirm")
    private var cancelText: String?
    private var onConfirm: (() -> Void)?
    private var onCancel: (() -> Void)?

    // MARK: - Subviews

    private let dimmingView = UIView()
    private let cardView = UIView()
    private let titleLabel = UILabel()
    private let messageLabel = UILabel()
    private let confirmButton = UIButton(type: .custom)
    private let cancelButton = UIButton(type: .system)
    private let confirmGradientLayer = CAGradientLayer()

    // MARK: - Chainable API

    @discardableResult
    func setTitle(_ title: String) -> Self {
        self.titleText = title
        return self
    }

    @discardableResult
    func setMessage(_ message: String) -> Self {
        self.messageText = message
        return self
    }

    @discardableResult
    func setConfirmText(_ text: String) -> Self {
        self.confirmText = text
        return self
    }

    @discardableResult
    func setCancelText(_ text: String?) -> Self {
        self.cancelText = text
        return self
    }

    @discardableResult
    func setOnConfirm(_ listener: (() -> Void)?) -> Self {
        self.onConfirm = listener
        return self
    }

    @discardableResult
    func setOnCancel(_ listener: (() -> Void)?) -> Self {
        self.onCancel = listener
        return self
    }

    // MARK: - Show / Dismiss

    func show(in container: UIView? = nil) {
        guard let host = container ?? activeWindow() else {
            print("[VideoChatDialog] show failed: no host view")
            return
        }
        frame = host.bounds
        constructViewHierarchy(in: host)
        activateConstraints()
        bindData()
        animateIn()
    }

    func dismiss(animated: Bool = true) {
        guard animated else {
            removeFromSuperview()
            return
        }
        UIView.animate(withDuration: Self.kAnimationDuration, delay: 0, options: .curveEaseIn) {
            self.dimmingView.alpha = 0
            self.cardView.transform = CGAffineTransform(scaleX: 0.8, y: 0.8)
            self.cardView.alpha = 0
        } completion: { _ in
            self.removeFromSuperview()
        }
    }

    // MARK: - Setup

    private func constructViewHierarchy(in host: UIView) {
        host.addSubview(self)

        addSubview(dimmingView)
        addSubview(cardView)
        cardView.addSubview(titleLabel)
        cardView.addSubview(messageLabel)
        cardView.addSubview(confirmButton)
        cardView.addSubview(cancelButton)

        confirmButton.layer.insertSublayer(confirmGradientLayer, at: 0)
    }

    private func activateConstraints() {
        dimmingView.snp.makeConstraints { make in
            make.edges.equalToSuperview()
        }
        cardView.snp.makeConstraints { make in
            make.centerX.equalToSuperview()
            make.centerY.equalToSuperview()
            make.width.lessThanOrEqualTo(Self.kMaxCardWidth)
            make.leading.greaterThanOrEqualToSuperview().offset(40)
            make.trailing.lessThanOrEqualToSuperview().offset(-40)
        }
        titleLabel.snp.makeConstraints { make in
            make.top.equalToSuperview().offset(Self.kTopPadding)
            make.leading.trailing.equalToSuperview().inset(Self.kHorizontalPadding)
        }
        messageLabel.snp.makeConstraints { make in
            make.top.equalTo(titleLabel.snp.bottom).offset(Self.kMessageGap)
            make.leading.trailing.equalToSuperview().inset(Self.kHorizontalPadding)
        }
        cancelButton.snp.makeConstraints { make in
            make.top.equalTo(messageLabel.snp.bottom).offset(Self.kButtonGap)
            make.leading.equalToSuperview().inset(Self.kHorizontalPadding)
            make.height.equalTo(Self.kButtonHeight)
            make.bottom.equalToSuperview().offset(-Self.kBottomPadding)
        }
        confirmButton.snp.makeConstraints { make in
            make.top.equalTo(cancelButton)
            make.leading.equalTo(cancelButton.snp.trailing).offset(Self.kButtonSpacing)
            make.trailing.equalToSuperview().inset(Self.kHorizontalPadding)
            make.width.equalTo(cancelButton)
            make.height.equalTo(Self.kButtonHeight)
        }
    }

    private func bindData() {
        dimmingView.backgroundColor = UIColor.black.withAlphaComponent(0.4)
        dimmingView.addGestureRecognizer(UITapGestureRecognizer(target: self,
                                                                action: #selector(onDimmingTapped)))

        cardView.backgroundColor = Theme.bgCardSolidWhite
        cardView.layer.cornerRadius = Self.kCornerRadius
        cardView.layer.masksToBounds = true

        titleLabel.text = titleText
        titleLabel.font = Self.kTitleFont
        titleLabel.textColor = Theme.textPrimary
        titleLabel.textAlignment = .center
        titleLabel.numberOfLines = 0

        let paragraphStyle = NSMutableParagraphStyle()
        paragraphStyle.lineHeightMultiple = 1.3
        paragraphStyle.alignment = .center
        messageLabel.attributedText = NSAttributedString(
            string: messageText,
            attributes: [
                .font: Self.kMessageFont,
                .foregroundColor: Self.kMessageColor,
                .paragraphStyle: paragraphStyle,
            ]
        )
        messageLabel.numberOfLines = 0

        confirmButton.setTitle(confirmText, for: .normal)
        confirmButton.setTitleColor(.white, for: .normal)
        confirmButton.titleLabel?.font = Self.kConfirmFont
        confirmButton.layer.cornerRadius = Self.kButtonCornerRadius
        confirmButton.layer.masksToBounds = true
        confirmButton.addTarget(self, action: #selector(onConfirmTapped), for: .touchUpInside)

        confirmGradientLayer.colors = Theme.gradientColors.map { $0.cgColor }
        confirmGradientLayer.startPoint = CGPoint(x: 0, y: 0.5)
        confirmGradientLayer.endPoint = CGPoint(x: 1, y: 0.5)
        confirmGradientLayer.cornerRadius = Self.kButtonCornerRadius

        if let cancelText = cancelText {
            cancelButton.setTitle(cancelText, for: .normal)
            cancelButton.setTitleColor(Theme.textSecondary, for: .normal)
            cancelButton.titleLabel?.font = Self.kCancelFont
            cancelButton.backgroundColor = Self.kCancelBackground
            cancelButton.layer.cornerRadius = Self.kButtonCornerRadius
            cancelButton.layer.masksToBounds = true
            cancelButton.isHidden = false
            cancelButton.addTarget(self, action: #selector(onCancelTapped), for: .touchUpInside)
        } else {
            cancelButton.isHidden = true
            cancelButton.snp.removeConstraints()
            confirmButton.snp.remakeConstraints { make in
                make.top.equalTo(messageLabel.snp.bottom).offset(Self.kButtonGap)
                make.leading.trailing.equalToSuperview().inset(Self.kHorizontalPadding)
                make.height.equalTo(Self.kButtonHeight)
                make.bottom.equalToSuperview().offset(-Self.kBottomPadding)
            }
        }
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        let buttonWidth = confirmButton.bounds.width > 0 ? confirmButton.bounds.width : Self.kMaxCardWidth - 40
        confirmGradientLayer.frame = CGRect(x: 0, y: 0, width: buttonWidth, height: Self.kButtonHeight)
    }

    // MARK: - Animation

    private func animateIn() {
        dimmingView.alpha = 0
        cardView.transform = CGAffineTransform(scaleX: 0.8, y: 0.8)
        cardView.alpha = 0
        UIView.animate(withDuration: Self.kAnimationDuration, delay: 0, options: .curveEaseOut) {
            self.dimmingView.alpha = 1
            self.cardView.transform = .identity
            self.cardView.alpha = 1
        }
    }

    // MARK: - Actions

    @objc
    private func onDimmingTapped() {
        dismiss()
    }

    @objc
    private func onConfirmTapped() {
        onConfirm?()
        dismiss()
    }

    @objc
    private func onCancelTapped() {
        onCancel?()
        dismiss()
    }

    // MARK: - Helpers

    private func activeWindow() -> UIWindow? {
        return UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .filter { $0.activationState == .foregroundActive }
            .flatMap { $0.windows }
            .first { $0.isKeyWindow }
    }
}
