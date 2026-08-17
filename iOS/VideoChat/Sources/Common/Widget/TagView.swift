//
//  TagView.swift
//  VideoChat
//
//  Copyright © 2026 Tencent. All rights reserved.
//

import SnapKit
import UIKit

public class TagView: UIView {

    public enum Style {
        case outlined
        case frosted
        case smallOutlined
        case purpleFilled
    }

    public static let kDefaultSpacing: CGFloat = 6

    private let titleLabel = UILabel()
    private let style: Style

    public init(text: String, style: Style) {
        self.style = style
        super.init(frame: .zero)
        titleLabel.text = text
        setupViews()
        setupStyles()
        setupConstraints()
    }

    required public init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override public func layoutSubviews() {
        super.layoutSubviews()
        layer.cornerRadius = bounds.height / 2
    }

    private func setupViews() {
        addSubview(titleLabel)
    }

    private func setupStyles() {
        clipsToBounds = true
        titleLabel.lineBreakMode = .byTruncatingTail
        switch style {
        case .outlined:
            backgroundColor = Theme.bgTagPurple
            layer.borderWidth = 1
            layer.borderColor = Theme.primaryColor.cgColor
            titleLabel.textColor = Theme.primaryColor.darkened(by: 0.15)
            titleLabel.font = .systemFont(ofSize: 11)
        case .frosted:
            backgroundColor = Theme.bgTagFrosted
            titleLabel.textColor = Theme.textWhite
            titleLabel.font = .systemFont(ofSize: 11, weight: .medium)
        case .smallOutlined:
            backgroundColor = Theme.bgTagPurpleLight
            layer.borderWidth = 1
            layer.borderColor = Theme.strokeTagLight.cgColor
            titleLabel.textColor = Theme.textTagLight
            titleLabel.font = .systemFont(ofSize: 11)
        case .purpleFilled:
            backgroundColor = Theme.bgTagPurple
            titleLabel.textColor = Theme.textTagLight
            titleLabel.font = .systemFont(ofSize: 12, weight: .medium)
        }
    }

    private func setupConstraints() {
        let inset: UIEdgeInsets
        switch style {
        case .outlined:
            inset = UIEdgeInsets(top: 4, left: 10, bottom: 4, right: 10)
        default:
            inset = UIEdgeInsets(top: 3, left: 8, bottom: 3, right: 8)
        }
        titleLabel.snp.makeConstraints { make in
            make.edges.equalToSuperview().inset(inset)
        }
    }
}
