//
//  VideoChatBottomPanel.swift
//  VideoChat
//
//  Copyright © 2026 Tencent. All rights reserved.
//

import SnapKit
import UIKit

public class VideoChatBottomPanel: UIView {

    public enum Style {
        case dark
        case light
    }

    private static let kCornerRadius: CGFloat = 16
    private static let kLightCornerRadius: CGFloat = 24
    private static let kHandleAreaHeight: CGFloat = 16
    private static let kHandleSize = CGSize(width: 36, height: 4)
    private static let kShowDuration: TimeInterval = 0.2
    private static let kDismissDuration: TimeInterval = 0.15
    private static let kDismissDragThreshold: CGFloat = 60

    public var onDismiss: (() -> Void)?

    private let dimmingView = UIView()
    private let panelView = UIView()
    private let handleView = HandleContainerView()

    private let style: Style
    private var contentView: UIView?
    private var isDismissing = false

    public init(style: Style = .dark) {
        self.style = style
        super.init(frame: .zero)
        constructViewHierarchy()
        setupStyles()
        activateConstraints()
        setupBindings()
    }

    required public init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    @discardableResult
    public func setContent(_ view: UIView) -> Self {
        contentView?.removeFromSuperview()
        contentView = view
        panelView.addSubview(view)
        view.snp.makeConstraints { make in
            make.top.equalTo(handleView.snp.bottom)
            make.leading.trailing.equalToSuperview()
            make.bottom.equalTo(panelView.safeAreaLayoutGuide.snp.bottom)
        }
        return self
    }

    public func show(in window: UIWindow? = nil) {
        guard let hostWindow = window ?? Self.activeWindow() else {
            print("[VideoChatBottomPanel] show failed, no available window")
            return
        }
        hostWindow.addSubview(self)
        snp.makeConstraints { make in
            make.edges.equalToSuperview()
        }
        hostWindow.layoutIfNeeded()

        dimmingView.alpha = 0
        panelView.transform = CGAffineTransform(translationX: 0, y: panelView.bounds.height)
        UIView.animate(withDuration: Self.kShowDuration,
                       delay: 0,
                       options: [.curveEaseOut]) {
            self.dimmingView.alpha = 1
            self.panelView.transform = .identity
        }
    }

    public func dismiss() {
        guard !isDismissing else { return }
        isDismissing = true
        UIView.animate(withDuration: Self.kDismissDuration,
                       delay: 0,
                       options: [.curveEaseOut]) {
            self.dimmingView.alpha = 0
            self.panelView.transform = CGAffineTransform(translationX: 0, y: self.panelView.bounds.height)
        } completion: { _ in
            self.removeFromSuperview()
            self.onDismiss?()
        }
    }

    // MARK: - Setup

    private func constructViewHierarchy() {
        addSubview(dimmingView)
        addSubview(panelView)
        panelView.addSubview(handleView)
    }

    private func setupStyles() {
        // Fully transparent: these sheets overlay a live call or preview, which must stay visible.
        dimmingView.backgroundColor = .clear

        panelView.backgroundColor = style == .light ? Theme.bgCardSolidWhite : Theme.bgPanelDark
        panelView.layer.cornerRadius = style == .light ? Self.kLightCornerRadius : Self.kCornerRadius
        panelView.layer.maskedCorners = [.layerMinXMinYCorner, .layerMaxXMinYCorner]
        panelView.layer.masksToBounds = true

        handleView.gradientLayer.colors = Theme.gradientColors.map { $0.cgColor }
        handleView.gradientLayer.startPoint = CGPoint(x: 0, y: 0.5)
        handleView.gradientLayer.endPoint = CGPoint(x: 1, y: 0.5)
        handleView.gradientLayer.cornerRadius = Self.kHandleSize.height / 2
    }

    private func activateConstraints() {
        dimmingView.snp.makeConstraints { make in
            make.edges.equalToSuperview()
        }
        panelView.snp.makeConstraints { make in
            make.leading.trailing.bottom.equalToSuperview()
        }
        handleView.snp.makeConstraints { make in
            make.top.leading.trailing.equalToSuperview()
            make.height.equalTo(Self.kHandleAreaHeight)
        }
    }

    private func setupBindings() {
        dimmingView.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(onDimmingTapped)))
        panelView.addGestureRecognizer(UIPanGestureRecognizer(target: self, action: #selector(onPanelPanned(_:))))
    }

    // MARK: - Actions

    @objc
    private func onDimmingTapped() {
        dismiss()
    }

    @objc
    private func onPanelPanned(_ gesture: UIPanGestureRecognizer) {
        let translationY = gesture.translation(in: panelView).y
        switch gesture.state {
        case .changed:
            panelView.transform = CGAffineTransform(translationX: 0, y: max(translationY, 0))
        case .ended, .cancelled:
            let velocityY = gesture.velocity(in: panelView).y
            if translationY > Self.kDismissDragThreshold || velocityY > 800 {
                dismiss()
            } else {
                UIView.animate(withDuration: 0.2) {
                    self.panelView.transform = .identity
                }
            }
        default:
            break
        }
    }

    private static func activeWindow() -> UIWindow? {
        return UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .filter { $0.activationState == .foregroundActive }
            .flatMap { $0.windows }
            .first { $0.isKeyWindow }
    }
}

// MARK: - HandleContainerView

private final class HandleContainerView: UIView {

    let gradientLayer = CAGradientLayer()

    override init(frame: CGRect) {
        super.init(frame: frame)
        layer.addSublayer(gradientLayer)
        gradientLayer.masksToBounds = true
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        let handleSize = CGSize(width: 36, height: 4)
        let originX = (bounds.width - handleSize.width) / 2
        let originY = (bounds.height - handleSize.height) / 2
        gradientLayer.frame = CGRect(origin: CGPoint(x: originX, y: originY), size: handleSize)
    }
}
