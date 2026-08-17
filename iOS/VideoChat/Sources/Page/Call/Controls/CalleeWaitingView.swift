//
//  CalleeWaitingView.swift
//  VideoChat
//
//  Copyright © 2026 Tencent. All rights reserved.
//

import SnapKit
import UIKit

/// Control panel shown while the callee decides: decline and answer.
class CalleeWaitingView: UIView {

    var onAcceptTapped: (() -> Void)?
    var onRejectTapped: (() -> Void)?

    private let buttonStack = UIStackView()

    private lazy var rejectButton = ControlButton(imageName: "icon_hangup",
                                                  title: VideoChatLocalized("videochat_text_decline"),
                                                  style: .danger)
    private lazy var acceptButton = ControlButton(imageName: "icon_dialing",
                                                  title: VideoChatLocalized("videochat_text_dialing"),
                                                  style: .accept)

    override init(frame: CGRect) {
        super.init(frame: frame)
        setupViews()
        setupStyles()
        setupConstraints()
        setupBindings()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: - Setup

    private func setupViews() {
        addSubview(buttonStack)
        buttonStack.addArrangedSubview(rejectButton)
        buttonStack.addArrangedSubview(acceptButton)
    }

    private func setupStyles() {
        backgroundColor = .clear
        buttonStack.axis = .horizontal
        buttonStack.distribution = .fillEqually
        buttonStack.alignment = .top
    }

    private func setupConstraints() {
        buttonStack.snp.makeConstraints { make in
            make.edges.equalToSuperview().inset(UIEdgeInsets(top: 0, left: 48, bottom: 0, right: 48))
        }
    }

    private func setupBindings() {
        acceptButton.addTarget(self, action: #selector(onAcceptButtonTapped), for: .touchUpInside)
        rejectButton.addTarget(self, action: #selector(onRejectButtonTapped), for: .touchUpInside)
    }

    // MARK: - Actions

    @objc
    private func onAcceptButtonTapped() {
        onAcceptTapped?()
    }

    @objc
    private func onRejectButtonTapped() {
        onRejectTapped?()
    }
}
