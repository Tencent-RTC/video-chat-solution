//
//  VideoChatToast.swift
//  VideoChat
//
//  Copyright © 2026 Tencent. All rights reserved.
//

import SnapKit
import UIKit

public enum VideoChatToast {

    private static let kDisplayDuration: TimeInterval = 2.0
    private static let kFadeDuration: TimeInterval = 0.25

    private static let kCornerRadius: CGFloat = 20
    private static let kMaxWidth: CGFloat = 260
    private static let kPadding = UIEdgeInsets(top: 12, left: 24, bottom: 12, right: 24)
    private static let kEdgeInset: CGFloat = 32

    public static func show(_ text: String) {
        guard !text.isEmpty else { return }
        DispatchQueue.main.async {
            guard let window = keyWindow() else { return }
            let toastView = makeToastView(text: text)
            window.addSubview(toastView)
            toastView.snp.makeConstraints { make in
                make.centerX.centerY.equalToSuperview()
                make.width.lessThanOrEqualTo(kMaxWidth)
                make.leading.greaterThanOrEqualToSuperview().offset(kEdgeInset)
                make.trailing.lessThanOrEqualToSuperview().offset(-kEdgeInset)
            }

            toastView.alpha = 0
            UIView.animate(withDuration: kFadeDuration) {
                toastView.alpha = 1
            } completion: { _ in
                UIView.animate(withDuration: kFadeDuration, delay: kDisplayDuration) {
                    toastView.alpha = 0
                } completion: { _ in
                    toastView.removeFromSuperview()
                }
            }
        }
    }

    private static func makeToastView(text: String) -> UIView {
        let container = GradientToastView()
        container.layer.cornerRadius = kCornerRadius
        container.clipsToBounds = true

        let label = UILabel()
        label.text = text
        label.textColor = Theme.textWhite
        label.font = .systemFont(ofSize: 14)
        label.numberOfLines = 0
        label.textAlignment = .center

        container.addSubview(label)
        label.snp.makeConstraints { make in
            make.edges.equalToSuperview().inset(kPadding)
        }
        return container
    }

    private static func keyWindow() -> UIWindow? {
        return UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap { $0.windows }
            .first { $0.isKeyWindow }
    }
}

/// Fills itself with the brand gradient, resized in `layoutSubviews` so the layer always matches
/// the label-driven bounds.
private final class GradientToastView: UIView {

    private let gradientLayer = CAGradientLayer()

    override init(frame: CGRect) {
        super.init(frame: frame)
        gradientLayer.colors = Theme.gradientColors.map { $0.cgColor }
        gradientLayer.startPoint = CGPoint(x: 0, y: 0.5)
        gradientLayer.endPoint = CGPoint(x: 1, y: 0.5)
        layer.addSublayer(gradientLayer)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        gradientLayer.frame = bounds
        gradientLayer.cornerRadius = layer.cornerRadius
    }
}
