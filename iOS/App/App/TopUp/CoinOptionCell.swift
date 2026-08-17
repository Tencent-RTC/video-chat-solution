//
//  CoinOptionCell.swift
//  App
//
//  Copyright © 2026 Tencent. All rights reserved.
//

import SnapKit
import UIKit
import VideoChat

/// Coin package grid cell: a pink border and gradient digits when selected, with a
/// continuously twinkling star.
class CoinOptionCell: UICollectionViewCell {

    static let kReuseIdentifier = "CoinOptionCell"

    // MARK: - Star Animation Tuning

    private static let kSparkleSelectedFontSize: CGFloat = 14
    private static let kSparkleUnselectedFontSize: CGFloat = 12
    private static let kSparkleColor = UIColor(red: 1.0, green: 0xB8 / 255.0, blue: 0, alpha: 1)
    private static let kSparkleSelectedScaleMin: CGFloat = 0.8
    private static let kSparkleSelectedScaleMax: CGFloat = 1.6
    private static let kSparkleUnselectedScaleMin: CGFloat = 0.7
    private static let kSparkleUnselectedScaleMax: CGFloat = 1.3
    private static let kSparkleSelectedAlphaMin: CGFloat = 0.6
    private static let kSparkleSelectedAlphaMax: CGFloat = 1.0
    private static let kSparkleUnselectedAlphaMin: CGFloat = 0.4
    private static let kSparkleUnselectedAlphaMax: CGFloat = 0.9
    private static let kSparkleSelectedDuration: TimeInterval = 1.2
    private static let kSparkleUnselectedDuration: TimeInterval = 1.8
    private static let kSparkleSelectedRotationEnabled = true
    private static let kSparkleSelectedRotationDegrees: CGFloat = 360

    private static let kSelectedBorderWidth: CGFloat = 2
    private static let kNormalBorderWidth: CGFloat = 1

    private let amountLabel = GradientLabel()
    private let sparkleLabel = UILabel()
    private let descriptionLabel = UILabel()
    private let amountRowStack = UIStackView()
    private let contentStack = UIStackView()

    override init(frame: CGRect) {
        super.init(frame: frame)
        constructViewHierarchy()
        setupStyles()
        activateConstraints()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func prepareForReuse() {
        super.prepareForReuse()
        stopSparkleAnimation()
    }

    func bind(_ option: CoinOption, isSelected: Bool) {
        descriptionLabel.text = option.description

        amountLabel.isGradientEnabled = isSelected
        amountLabel.textColor = isSelected ? Theme.accentColor : Theme.textPrimary
        amountLabel.text = "\(option.amount)"

        if isSelected {
            contentView.backgroundColor = Theme.bgPageTop
            contentView.layer.borderWidth = Self.kSelectedBorderWidth
            contentView.layer.borderColor = Theme.accentColor.cgColor
        } else {
            contentView.backgroundColor = Theme.bgCardSolidWhite
            contentView.layer.borderWidth = Self.kNormalBorderWidth
            contentView.layer.borderColor = Theme.strokeCardBorder.cgColor
        }
        startSparkleAnimation(isSelected: isSelected)
    }

    // MARK: - Setup

    private func constructViewHierarchy() {
        contentView.addSubview(contentStack)
        contentStack.addArrangedSubview(amountRowStack)
        contentStack.addArrangedSubview(descriptionLabel)
        amountRowStack.addArrangedSubview(amountLabel)
        amountRowStack.addArrangedSubview(sparkleLabel)
    }

    private func setupStyles() {
        contentView.layer.cornerRadius = 12
        contentView.clipsToBounds = true

        amountLabel.font = .systemFont(ofSize: 18, weight: .bold)

        sparkleLabel.text = "✦"
        sparkleLabel.textColor = Self.kSparkleColor
        sparkleLabel.font = .systemFont(ofSize: Self.kSparkleUnselectedFontSize)

        descriptionLabel.font = .systemFont(ofSize: 11)
        descriptionLabel.textColor = Theme.textHint

        amountRowStack.axis = .horizontal
        amountRowStack.alignment = .center
        amountRowStack.spacing = 3

        contentStack.axis = .vertical
        contentStack.alignment = .center
        contentStack.spacing = 4
    }

    private func activateConstraints() {
        contentStack.snp.makeConstraints { make in
            make.center.equalToSuperview()
            make.leading.trailing.equalToSuperview().inset(4)
            make.top.bottom.equalToSuperview().inset(14).priority(.high)
        }
    }

    // MARK: - Sparkle Animation

    /// A scale and opacity loop, plus rotation when selected.
    private func startSparkleAnimation(isSelected: Bool) {
        stopSparkleAnimation()

        let scaleMin = isSelected ? Self.kSparkleSelectedScaleMin : Self.kSparkleUnselectedScaleMin
        let scaleMax = isSelected ? Self.kSparkleSelectedScaleMax : Self.kSparkleUnselectedScaleMax
        let alphaMin = isSelected ? Self.kSparkleSelectedAlphaMin : Self.kSparkleUnselectedAlphaMin
        let alphaMax = isSelected ? Self.kSparkleSelectedAlphaMax : Self.kSparkleUnselectedAlphaMax
        let duration = isSelected ? Self.kSparkleSelectedDuration : Self.kSparkleUnselectedDuration

        sparkleLabel.font = .systemFont(ofSize: isSelected ? Self.kSparkleSelectedFontSize
            : Self.kSparkleUnselectedFontSize)

        let scaleAnimation = CAKeyframeAnimation(keyPath: "transform.scale")
        scaleAnimation.values = [scaleMin, scaleMax, scaleMin]
        scaleAnimation.duration = duration
        scaleAnimation.repeatCount = .infinity
        scaleAnimation.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
        sparkleLabel.layer.add(scaleAnimation, forKey: "sparkleScale")

        let alphaAnimation = CAKeyframeAnimation(keyPath: "opacity")
        alphaAnimation.values = [alphaMin, alphaMax, alphaMin]
        alphaAnimation.duration = duration
        alphaAnimation.repeatCount = .infinity
        alphaAnimation.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
        sparkleLabel.layer.add(alphaAnimation, forKey: "sparkleAlpha")

        guard isSelected, Self.kSparkleSelectedRotationEnabled else { return }
        let rotationAnimation = CABasicAnimation(keyPath: "transform.rotation.z")
        rotationAnimation.fromValue = 0
        rotationAnimation.toValue = Self.kSparkleSelectedRotationDegrees * .pi / 180
        rotationAnimation.duration = duration
        rotationAnimation.repeatCount = .infinity
        sparkleLabel.layer.add(rotationAnimation, forKey: "sparkleRotation")
    }

    private func stopSparkleAnimation() {
        sparkleLabel.layer.removeAllAnimations()
    }
}
