//
//  GiftPanelView.swift
//  VideoChat
//
//  Copyright © 2026 Tencent. All rights reserved.
//

import SnapKit
import UIKit

/// Gift catalog shown during a 1v1 call: a balance row with a recharge entry, a four-column grid
/// and a gradient send button.
///
/// Hosted by `VideoChatBottomPanel` in its dark style, which supplies the sheet chrome, the
/// drag handle and both dismiss gestures.
final class GiftPanelView: UIView {

    private static let kGridSpan: Int = 4
    private static let kBalance: Int = 104

    private static let kHorizontalInset: CGFloat = 20

    /// Tall enough for a 44pt icon plus the name and coins rows; a shorter cell clips the coins
    /// label on the last row.
    private static let kCellHeight: CGFloat = 104
    private static let kCellLineSpacing: CGFloat = 12
    private static let kSendButtonHeight: CGFloat = 52

    /// Used to avoid presenting the panel twice.
    private static weak var currentPanel: VideoChatBottomPanel?

    private let balanceLabel = UILabel()
    private let rechargeButton = UIButton(type: .system)
    private let collectionView: UICollectionView
    private let sendButton = GradientButton()

    private let gifts = GiftRepository.all
    private var selectedIndex = 0

    private var onSend: ((Gift) -> Void)?
    private var onRequestDismiss: (() -> Void)?

    /// Repeat calls are ignored.
    static func show(onSend: @escaping (Gift) -> Void) {
        guard currentPanel == nil else { return }

        let panel = VideoChatBottomPanel(style: .dark)
        let content = GiftPanelView()
        content.onSend = onSend
        content.onRequestDismiss = { [weak panel] in
            panel?.dismiss()
        }
        panel.setContent(content)
        panel.onDismiss = {
            currentPanel = nil
        }
        currentPanel = panel
        panel.show()
    }

    /// Dismisses the panel if one is on screen. The panel lives on the key window, so it would
    /// otherwise outlive the call page that presented it.
    static func dismissCurrent() {
        let panel = currentPanel
        currentPanel = nil
        panel?.dismiss()
    }

    init() {
        let layout = UICollectionViewFlowLayout()
        layout.minimumInteritemSpacing = 0
        layout.minimumLineSpacing = Self.kCellLineSpacing
        let itemWidth = (UIScreen.main.bounds.width - 2 * Self.kHorizontalInset) / CGFloat(Self.kGridSpan)
        layout.itemSize = CGSize(width: itemWidth, height: Self.kCellHeight)
        layout.sectionInset = .zero
        collectionView = UICollectionView(frame: .zero, collectionViewLayout: layout)

        super.init(frame: .zero)
        constructViewHierarchy()
        setupStyles()
        activateConstraints()
        bindData()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: - Setup

    private func constructViewHierarchy() {
        addSubview(balanceLabel)
        addSubview(rechargeButton)
        addSubview(collectionView)
        addSubview(sendButton)
    }

    private func setupStyles() {
        backgroundColor = .clear

        balanceLabel.font = .systemFont(ofSize: 15)
        balanceLabel.textColor = Theme.textWhite.withAlphaComponent(0.6)

        rechargeButton.setTitle(VideoChatLocalized("videochat_gift_recharge"), for: .normal)
        rechargeButton.setTitleColor(Theme.accentColor, for: .normal)
        rechargeButton.titleLabel?.font = .systemFont(ofSize: 15, weight: .bold)
        rechargeButton.addTarget(self, action: #selector(onRechargeTapped), for: .touchUpInside)

        collectionView.backgroundColor = .clear
        collectionView.delegate = self
        collectionView.dataSource = self
        collectionView.isScrollEnabled = false
        collectionView.register(GiftCell.self, forCellWithReuseIdentifier: "GiftCell")

        sendButton.setTitle(VideoChatLocalized("videochat_gift_send"), for: .normal)
        sendButton.titleLabel?.font = .systemFont(ofSize: 17, weight: .bold)
        sendButton.addTarget(self, action: #selector(onSendTapped), for: .touchUpInside)
    }

    private func activateConstraints() {
        balanceLabel.snp.makeConstraints { make in
            make.top.equalToSuperview().offset(12)
            make.leading.equalToSuperview().offset(Self.kHorizontalInset)
        }
        rechargeButton.snp.makeConstraints { make in
            make.centerY.equalTo(balanceLabel)
            make.trailing.equalToSuperview().offset(-Self.kHorizontalInset)
        }
        collectionView.snp.makeConstraints { make in
            make.top.equalTo(balanceLabel.snp.bottom).offset(16)
            make.leading.trailing.equalToSuperview().inset(Self.kHorizontalInset)
            make.height.equalTo(gridHeight())
        }
        sendButton.snp.makeConstraints { make in
            make.top.equalTo(collectionView.snp.bottom).offset(16)
            make.leading.trailing.equalToSuperview().inset(Self.kHorizontalInset)
            // The host pins this view to its safe area, which already clears the home indicator,
            // so only a small inset is needed here.
            make.bottom.equalToSuperview().offset(-4)
            make.height.equalTo(Self.kSendButtonHeight)
        }
    }

    private func gridHeight() -> CGFloat {
        let rowCount = ceil(Double(gifts.count) / Double(Self.kGridSpan))
        guard rowCount > 0 else { return 0 }
        return CGFloat(rowCount) * Self.kCellHeight + CGFloat(rowCount - 1) * Self.kCellLineSpacing
    }

    private func bindData() {
        balanceLabel.text = String(format: VideoChatLocalized("videochat_gift_balance"), "\(Self.kBalance) 💎")
    }

    // MARK: - Actions

    @objc
    private func onRechargeTapped() {
        VideoChatToast.show(VideoChatLocalized("videochat_gift_recharge_wip"))
    }

    @objc
    private func onSendTapped() {
        guard selectedIndex < gifts.count else { return }
        onSend?(gifts[selectedIndex])
        onRequestDismiss?()
    }
}

// MARK: - UICollectionView

extension GiftPanelView: UICollectionViewDelegate, UICollectionViewDataSource {

    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        return gifts.count
    }

    func collectionView(_ collectionView: UICollectionView,
                        cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        guard let cell = collectionView.dequeueReusableCell(
            withReuseIdentifier: "GiftCell", for: indexPath
        ) as? GiftCell else {
            return UICollectionViewCell()
        }
        cell.configure(gift: gifts[indexPath.item], isSelected: indexPath.item == selectedIndex)
        return cell
    }

    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        let previous = selectedIndex
        selectedIndex = indexPath.item
        collectionView.reloadItems(at: [IndexPath(item: previous, section: 0), indexPath])
    }
}

// MARK: - GiftCell

private final class GiftCell: UICollectionViewCell {

    private static let kIconSize: CGFloat = 44

    private let container = UIView()
    private let iconImageView = UIImageView()
    private let iconLabel = UILabel()
    private let nameLabel = UILabel()
    private let coinsLabel = UILabel()

    override init(frame: CGRect) {
        super.init(frame: frame)
        constructViewHierarchy()
        setupStyles()
        activateConstraints()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func configure(gift: Gift, isSelected: Bool) {
        if let iconName = gift.iconName,
           let image = VideoChatBundle.getBundleImage(name: iconName) {
            iconImageView.image = image
            iconImageView.isHidden = false
            iconLabel.isHidden = true
        } else {
            iconImageView.image = nil
            iconImageView.isHidden = true
            iconLabel.isHidden = false
            iconLabel.text = gift.iconEmoji
        }
        nameLabel.text = gift.localizedName
        coinsLabel.text = "\(gift.coins) 💎"

        container.backgroundColor = isSelected ? Theme.primaryColor.withAlphaComponent(0.20) : .clear
        container.layer.borderWidth = isSelected ? 1 : 0
        container.layer.borderColor = isSelected ? Theme.primaryColor.withAlphaComponent(0.80).cgColor : UIColor.clear.cgColor
    }

    private func constructViewHierarchy() {
        contentView.addSubview(container)
        container.addSubview(iconImageView)
        container.addSubview(iconLabel)
        container.addSubview(nameLabel)
        container.addSubview(coinsLabel)
    }

    private func setupStyles() {
        container.layer.cornerRadius = 12

        iconImageView.contentMode = .scaleAspectFit

        iconLabel.textAlignment = .center
        iconLabel.font = .systemFont(ofSize: 34)

        nameLabel.textAlignment = .center
        nameLabel.font = .systemFont(ofSize: 13)
        nameLabel.textColor = Theme.textWhite.withAlphaComponent(0.9)

        coinsLabel.textAlignment = .center
        coinsLabel.font = .systemFont(ofSize: 12)
        coinsLabel.textColor = UIColor(hex: 0xFF9800)
    }

    private func activateConstraints() {
        container.snp.makeConstraints { make in
            make.centerX.equalToSuperview()
            make.top.bottom.equalToSuperview()
            make.width.equalTo(74)
        }
        iconImageView.snp.makeConstraints { make in
            make.top.equalToSuperview().offset(8)
            make.centerX.equalToSuperview()
            make.width.height.equalTo(Self.kIconSize)
        }
        iconLabel.snp.makeConstraints { make in
            make.edges.equalTo(iconImageView)
        }
        nameLabel.snp.makeConstraints { make in
            make.top.equalTo(iconImageView.snp.bottom).offset(6)
            make.centerX.equalToSuperview()
        }
        coinsLabel.snp.makeConstraints { make in
            make.top.equalTo(nameLabel.snp.bottom).offset(4)
            make.centerX.equalToSuperview()
        }
    }
}
