//
//  TopUpSheetView.swift
//  App
//
//  Copyright © 2026 Tencent. All rights reserved.
//

import SnapKit
import UIKit
import VideoChat

/// Top-up panel shown when the in-call balance runs low: a title, a three-column coin grid and a
/// gradient pay button. Hosted by `VideoChatBottomPanel` in its light style.
class TopUpSheetView: UIView {

    private static let kColumnCount = 3
    private static let kGridSpacing: CGFloat = 10
    private static let kGridItemHeight: CGFloat = 70
    private static let kHorizontalPadding: CGFloat = 20
    private static let kPayButtonHeight: CGFloat = 48

    /// Used to avoid presenting the panel twice.
    private static weak var currentPanel: VideoChatBottomPanel?

    private let titleLabel = UILabel()
    private let subtitleLabel = UILabel()
    private let collectionView: UICollectionView
    private let payButton = UIControl()
    private let payLabel = UILabel()
    private var payGradientLayer: CAGradientLayer?

    private let options = CoinOption.kDefaultOptions
    private var selectedIndex = 0

    /// Repeat calls are ignored.
    static func show() {
        guard currentPanel == nil else { return }
        let panel = VideoChatBottomPanel(style: .light)
        panel.setContent(TopUpSheetView())
        panel.onDismiss = {
            currentPanel = nil
        }
        currentPanel = panel
        panel.show()
    }

    init() {
        let layout = UICollectionViewFlowLayout()
        layout.minimumInteritemSpacing = Self.kGridSpacing
        layout.minimumLineSpacing = Self.kGridSpacing
        collectionView = UICollectionView(frame: .zero, collectionViewLayout: layout)
        super.init(frame: .zero)
        constructViewHierarchy()
        setupStyles()
        activateConstraints()
        setupBindings()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        payGradientLayer?.frame = payButton.bounds
    }

    // MARK: - Setup

    private func constructViewHierarchy() {
        addSubview(titleLabel)
        addSubview(subtitleLabel)
        addSubview(collectionView)
        addSubview(payButton)
        payButton.addSubview(payLabel)
    }

    private func setupStyles() {
        backgroundColor = .clear

        titleLabel.text = AppLocalized("app_topup_balance_low")
        titleLabel.font = .systemFont(ofSize: 18, weight: .bold)
        titleLabel.textColor = Theme.textPrimary

        subtitleLabel.text = AppLocalized("app_topup_balance_low_desc")
        subtitleLabel.font = .systemFont(ofSize: 13)
        subtitleLabel.textColor = Theme.textHint
        subtitleLabel.numberOfLines = 0

        collectionView.backgroundColor = .clear
        collectionView.isScrollEnabled = false
        collectionView.dataSource = self
        collectionView.delegate = self
        collectionView.register(CoinOptionCell.self, forCellWithReuseIdentifier: CoinOptionCell.kReuseIdentifier)

        let gradientLayer = Theme.horizontalGradientLayer(cornerRadius: Self.kPayButtonHeight / 2)
        payButton.layer.insertSublayer(gradientLayer, at: 0)
        payButton.layer.cornerRadius = Self.kPayButtonHeight / 2
        payButton.clipsToBounds = true
        payGradientLayer = gradientLayer

        payLabel.text = AppLocalized("app_topup_pay_now")
        payLabel.font = .systemFont(ofSize: 16, weight: .bold)
        payLabel.textColor = Theme.textWhite
        payLabel.isUserInteractionEnabled = false
    }

    private func activateConstraints() {
        titleLabel.snp.makeConstraints { make in
            make.top.equalToSuperview().offset(36)
            make.leading.equalToSuperview().offset(Self.kHorizontalPadding)
            make.trailing.lessThanOrEqualToSuperview().offset(-Self.kHorizontalPadding)
        }
        subtitleLabel.snp.makeConstraints { make in
            make.top.equalTo(titleLabel.snp.bottom).offset(4)
            make.leading.trailing.equalToSuperview().inset(Self.kHorizontalPadding)
        }
        collectionView.snp.makeConstraints { make in
            make.top.equalTo(subtitleLabel.snp.bottom).offset(20)
            make.leading.trailing.equalToSuperview().inset(Self.kHorizontalPadding)
            // Two rows: twice the item height plus the spacing between them.
            make.height.equalTo(Self.kGridItemHeight * 2 + Self.kGridSpacing)
        }
        payButton.snp.makeConstraints { make in
            make.top.equalTo(collectionView.snp.bottom).offset(24)
            make.leading.trailing.equalToSuperview().inset(Self.kHorizontalPadding)
            make.height.equalTo(Self.kPayButtonHeight)
            make.bottom.equalToSuperview().offset(-32)
        }
        payLabel.snp.makeConstraints { make in
            make.center.equalToSuperview()
        }
    }

    private func setupBindings() {
        payButton.addTarget(self, action: #selector(onPayTapped), for: .touchUpInside)
    }

    @objc
    private func onPayTapped() {
        VideoChatToast.show(AppLocalized("app_topup_not_ready"))
    }
}

// MARK: - UICollectionViewDataSource

extension TopUpSheetView: UICollectionViewDataSource {

    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        return options.count
    }

    func collectionView(_ collectionView: UICollectionView,
                        cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        let cell = collectionView.dequeueReusableCell(withReuseIdentifier: CoinOptionCell.kReuseIdentifier,
                                                      for: indexPath)
        guard let coinCell = cell as? CoinOptionCell, options.indices.contains(indexPath.item) else { return cell }
        coinCell.bind(options[indexPath.item], isSelected: indexPath.item == selectedIndex)
        return coinCell
    }
}

// MARK: - UICollectionViewDelegateFlowLayout

extension TopUpSheetView: UICollectionViewDelegateFlowLayout {

    func collectionView(_ collectionView: UICollectionView,
                        layout collectionViewLayout: UICollectionViewLayout,
                        sizeForItemAt indexPath: IndexPath) -> CGSize {
        let totalSpacing = Self.kGridSpacing * CGFloat(Self.kColumnCount - 1)
        let itemWidth = (collectionView.bounds.width - totalSpacing) / CGFloat(Self.kColumnCount)
        return CGSize(width: floor(itemWidth), height: Self.kGridItemHeight)
    }

    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        guard selectedIndex != indexPath.item else { return }
        let previousIndex = selectedIndex
        selectedIndex = indexPath.item
        collectionView.reloadItems(at: [IndexPath(item: previousIndex, section: 0), indexPath])
    }
}
