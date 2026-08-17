//
//  GiftAnimationView.swift
//  VideoChat
//
//  Copyright © 2026 Tencent. All rights reserved.
//

import UIKit

final class GiftAnimationView: UIView {

    private static let kEnterDuration: TimeInterval = 0.4
    private static let kHoldDuration: TimeInterval = 1.6
    private static let kExitDuration: TimeInterval = 0.5

    private var pendingGifts: [GiftMessage] = []
    private var isPlaying = false
    private lazy var effectPlayerView: GiftEffectPlayerView = {
        let player = GiftEffectPlayerView()
        addSubview(player)
        return player
    }()

    override init(frame: CGRect) {
        super.init(frame: frame)
        isUserInteractionEnabled = false
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        if effectPlayerView.superview == self {
            effectPlayerView.frame = bounds
        }
    }

    func showGift(_ giftMessage: GiftMessage) {
        pendingGifts.append(giftMessage)
        if !isPlaying {
            playNext()
        }
    }

    private func playNext() {
        guard let next = pendingGifts.first else {
            isPlaying = false
            return
        }
        pendingGifts.removeFirst()
        isPlaying = true

        let gift = GiftRepository.findById(next.giftId)
        let emoji = gift?.iconEmoji ?? "🎁"
        let animationUrl = gift?.animationUrl ?? ""
        // Prefer the local catalog so the name follows the receiver's language; the name carried
        // in the message is only a fallback for gifts this build does not know about.
        let giftName = gift?.localizedName ?? next.giftName

        playBanner(giftName: giftName, emoji: emoji)

        if !animationUrl.isEmpty {
            playMp4Effect(url: animationUrl)
        } else {
            playCenterGift(emoji: emoji)
        }
    }

    private func playMp4Effect(url: String) {
        // The player needs a concrete frame before playback starts.
        effectPlayerView.frame = bounds
        effectPlayerView.onFinished = { [weak self] code in
            print("[GiftAnimationView] mp4 effect finished, code=\(code)")
            self?.effectPlayerView.stopPlay()
            self?.playNext()
        }
        effectPlayerView.playAnimation(url)
    }

    private func playCenterGift(emoji: String) {
        let giftView = UILabel()
        giftView.text = emoji
        giftView.font = .systemFont(ofSize: 120)
        giftView.textAlignment = .center
        giftView.alpha = 0
        giftView.transform = CGAffineTransform(scaleX: 0.4, y: 0.4)
        giftView.sizeToFit()
        giftView.center = CGPoint(x: bounds.midX, y: bounds.midY)
        addSubview(giftView)

        UIView.animate(withDuration: Self.kEnterDuration,
                       delay: 0,
                       usingSpringWithDamping: 0.6,
                       initialSpringVelocity: 0,
                       options: []) {
            giftView.alpha = 1
            giftView.transform = .identity
        }

        // Fade out, then continue with the next queued gift.
        UIView.animate(withDuration: Self.kExitDuration,
                       delay: Self.kEnterDuration + Self.kHoldDuration,
                       options: .curveEaseIn) {
            giftView.alpha = 0
            giftView.transform = CGAffineTransform(scaleX: 0.6, y: 0.6)
        } completion: { [weak self] _ in
            giftView.removeFromSuperview()
            self?.playNext()
        }
    }

    private func playBanner(giftName: String, emoji: String) {
        let banner = GiftBannerView(giftName: giftName, emoji: emoji)
        let size = banner.systemLayoutSizeFitting(UIView.layoutFittingCompressedSize)
        banner.frame = CGRect(x: 12, y: 150, width: size.width, height: size.height)
        banner.alpha = 0
        banner.transform = CGAffineTransform(translationX: -60, y: 0)
        addSubview(banner)

        UIView.animate(withDuration: Self.kEnterDuration, delay: 0, options: .curveEaseOut) {
            banner.alpha = 1
            banner.transform = .identity
        }

        UIView.animate(withDuration: Self.kExitDuration,
                       delay: Self.kEnterDuration + Self.kHoldDuration,
                       options: .curveEaseIn) {
            banner.alpha = 0
        } completion: { _ in
            banner.removeFromSuperview()
        }
    }
}

// MARK: - GiftBannerView

private final class GiftBannerView: UIView {

    private let emojiLabel = UILabel()
    private let titleLabel = UILabel()
    private let subtitleLabel = UILabel()

    init(giftName: String, emoji: String) {
        super.init(frame: .zero)
        backgroundColor = UIColor.black.withAlphaComponent(0.65)
        layer.cornerRadius = 12
        layer.masksToBounds = true

        emojiLabel.text = emoji
        emojiLabel.font = .systemFont(ofSize: 20)

        titleLabel.text = String(format: VideoChatLocalized("videochat_gift_banner_title"), giftName)
        titleLabel.font = .systemFont(ofSize: 14, weight: .medium)
        titleLabel.textColor = .white

        subtitleLabel.text = VideoChatLocalized("videochat_gift_banner_subtitle")
        subtitleLabel.font = .systemFont(ofSize: 11)
        subtitleLabel.textColor = UIColor.white.withAlphaComponent(0.8)

        let stack = UIStackView(arrangedSubviews: [titleLabel, subtitleLabel])
        stack.axis = .vertical
        stack.spacing = 2

        addSubview(emojiLabel)
        addSubview(stack)

        emojiLabel.translatesAutoresizingMaskIntoConstraints = false
        stack.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            emojiLabel.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 12),
            emojiLabel.centerYAnchor.constraint(equalTo: centerYAnchor),
            emojiLabel.widthAnchor.constraint(equalToConstant: 28),

            stack.leadingAnchor.constraint(equalTo: emojiLabel.trailingAnchor, constant: 8),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -12),
            stack.topAnchor.constraint(equalTo: topAnchor, constant: 10),
            stack.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -10),
        ])
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
}
