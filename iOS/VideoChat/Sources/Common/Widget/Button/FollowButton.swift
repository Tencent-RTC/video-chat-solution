//
//  FollowButton.swift
//  VideoChat
//
//  Copyright © 2026 Tencent. All rights reserved.
//

import UIKit

public class FollowButton: UIView {

    private static let kStrokeWidth: CGFloat = 2

    private let shapeLayer = CAShapeLayer()
    private var filled = false

    override public init(frame: CGRect) {
        super.init(frame: frame)
        setupStyles()
    }

    required public init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override public func layoutSubviews() {
        super.layoutSubviews()
        shapeLayer.frame = bounds
        updatePath()
    }

    public var isFilled: Bool {
        return filled
    }

    public func setFilled(_ filled: Bool) {
        guard self.filled != filled else { return }
        self.filled = filled
        updateStyles()
    }

    // MARK: - Private

    private func setupStyles() {
        backgroundColor = .clear
        isUserInteractionEnabled = false
        layer.addSublayer(shapeLayer)
        shapeLayer.lineCap = .round
        shapeLayer.lineJoin = .round
        shapeLayer.lineWidth = Self.kStrokeWidth
        updateStyles()
    }

    private func updateStyles() {
        if filled {
            shapeLayer.fillColor = Theme.accentColor.cgColor
            shapeLayer.strokeColor = UIColor.clear.cgColor
        } else {
            shapeLayer.fillColor = UIColor.clear.cgColor
            shapeLayer.strokeColor = Theme.primaryColor.cgColor
        }
    }

    private func updatePath() {
        let width = bounds.width
        let height = bounds.height
        guard width > 0, height > 0 else { return }

        let padding = width * 0.06
        let centerX = width / 2
        let top = padding
        let bottom = height - padding

        let path = UIBezierPath()
        path.move(to: CGPoint(x: centerX, y: bottom * 0.88))
        path.addCurve(to: CGPoint(x: centerX, y: top + height * 0.18),
                      controlPoint1: CGPoint(x: padding - width * 0.02, y: height * 0.52),
                      controlPoint2: CGPoint(x: padding + width * 0.02, y: top))
        path.addCurve(to: CGPoint(x: centerX, y: bottom * 0.88),
                      controlPoint1: CGPoint(x: width - padding - width * 0.02, y: top),
                      controlPoint2: CGPoint(x: width - padding + width * 0.02, y: height * 0.52))
        path.close()

        shapeLayer.path = path.cgPath
    }
}
