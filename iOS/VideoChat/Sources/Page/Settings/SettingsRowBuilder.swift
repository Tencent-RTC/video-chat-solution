//
//  SettingsRowBuilder.swift
//  VideoChat
//
//  Copyright © 2026 Tencent. All rights reserved.
//

import SnapKit
import UIKit

/// Factory for the settings page rows.
public enum SettingsRowBuilder {

    public static let kRowHeight: CGFloat = 52
    private static let kTrailingInset: CGFloat = 16

    // MARK: - Grouped Card Container

    /// Groups rows into a single white rounded card, separated by hairlines.
    public static func makeGroupedCard(rows: [UIView]) -> UIView {
        let card = UIView()
        card.backgroundColor = UIColor(hex: 0xFFFFFF, alpha: 0.96)
        card.layer.cornerRadius = 16

        let stack = UIStackView(arrangedSubviews: rows)
        stack.axis = .vertical
        stack.spacing = 0
        stack.alignment = .fill

        card.addSubview(stack)
        stack.snp.makeConstraints { make in
            make.edges.equalToSuperview()
        }

        // A separator below every row but the last.
        for row in rows.dropLast() {
            let divider = UIView()
            divider.backgroundColor = Theme.strokeDividerLight
            card.addSubview(divider)
            divider.snp.makeConstraints { make in
                make.leading.equalToSuperview().offset(50)
                make.trailing.equalToSuperview().offset(-kTrailingInset)
                make.top.equalTo(row.snp.bottom)
                make.height.equalTo(0.5)
            }
        }

        return card
    }

    public static func makeNavigationRow(title: String,
                                         systemImage: String,
                                         iconColor: UIColor = Theme.textTagLight,
                                         onTap: @escaping () -> Void) -> UIView {
        let row = TappableRow(onTap: onTap)
        configureBaseRow(row, title: title, systemImage: systemImage, iconColor: iconColor)

        let arrowConfig = UIImage.SymbolConfiguration(pointSize: 13, weight: .semibold)
        let arrow = UIImageView(image: UIImage(systemName: "chevron.right", withConfiguration: arrowConfig))
        arrow.tintColor = Theme.textHint
        row.addSubview(arrow)
        arrow.snp.makeConstraints { make in
            make.centerY.equalToSuperview()
            make.trailing.equalToSuperview().offset(-kTrailingInset)
        }
        return row
    }

    public static func makeSwitchRow(title: String,
                                     systemImage: String,
                                     iconColor: UIColor = Theme.bgOnlineGreen,
                                     isOn: Bool,
                                     onChanged: @escaping (Bool) -> Void) -> UIView {
        let row = UIView()
        configureBaseRow(row, title: title, systemImage: systemImage, iconColor: iconColor)

        let toggle = SwitchWithHandler(onChanged: onChanged)
        toggle.isOn = isOn
        toggle.onTintColor = Theme.accentColor
        row.addSubview(toggle)
        toggle.snp.makeConstraints { make in
            make.centerY.equalToSuperview()
            make.trailing.equalToSuperview().offset(-kTrailingInset)
        }
        return row
    }

    public static func makeDangerRow(title: String, onTap: @escaping () -> Void) -> UIView {
        let row = TappableRow(onTap: onTap)
        row.backgroundColor = UIColor(hex: 0xFEE2E2, alpha: 0.9)
        row.layer.cornerRadius = 12

        let label = UILabel()
        label.text = title
        label.textColor = Theme.textDanger
        label.font = .systemFont(ofSize: 15, weight: .medium)
        label.textAlignment = .center
        row.addSubview(label)
        label.snp.makeConstraints { make in
            make.edges.equalToSuperview()
        }
        row.snp.makeConstraints { make in
            make.height.equalTo(kRowHeight)
        }
        return row
    }

    /// Adds a leading icon and a title, with no background of its own so the row can sit
    /// inside a grouped card.
    private static func configureBaseRow(_ row: UIView,
                                         title: String,
                                         systemImage: String,
                                         iconColor: UIColor) {
        row.snp.makeConstraints { make in
            make.height.equalTo(kRowHeight)
        }

        let iconConfig = UIImage.SymbolConfiguration(pointSize: 16, weight: .regular)
        let iconView = UIImageView(image: UIImage(systemName: systemImage, withConfiguration: iconConfig))
        iconView.tintColor = iconColor
        iconView.contentMode = .center

        let titleLabel = UILabel()
        titleLabel.text = title
        titleLabel.font = .systemFont(ofSize: 15)
        titleLabel.textColor = Theme.textSecondary

        row.addSubview(iconView)
        row.addSubview(titleLabel)

        iconView.snp.makeConstraints { make in
            make.leading.equalToSuperview().offset(16)
            make.centerY.equalToSuperview()
            make.width.height.equalTo(24)
        }
        titleLabel.snp.makeConstraints { make in
            make.leading.equalTo(iconView.snp.trailing).offset(10)
            make.centerY.equalToSuperview()
        }
    }
}

// MARK: - Helpers

/// A dedicated class holds the callback, avoiding associated objects on a plain `UIView`.
private class TappableRow: UIView {

    private let onTap: () -> Void

    init(onTap: @escaping () -> Void) {
        self.onTap = onTap
        super.init(frame: .zero)
        let gesture = UITapGestureRecognizer(target: self, action: #selector(handleTap))
        addGestureRecognizer(gesture)
        isUserInteractionEnabled = true
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    @objc
    private func handleTap() {
        onTap()
    }
}

/// Switch that reports changes through a closure.
private class SwitchWithHandler: UISwitch {

    private let onChanged: (Bool) -> Void

    init(onChanged: @escaping (Bool) -> Void) {
        self.onChanged = onChanged
        super.init(frame: .zero)
        addTarget(self, action: #selector(handleValueChanged), for: .valueChanged)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    @objc
    private func handleValueChanged() {
        onChanged(isOn)
    }
}
