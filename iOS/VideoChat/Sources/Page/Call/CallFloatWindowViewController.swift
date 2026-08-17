//
//  CallFloatWindowViewController.swift
//  VideoChat
//
//  Copyright © 2026 Tencent. All rights reserved.
//

import AtomicXCore
import SnapKit
import UIKit

class CallFloatWindowViewController: UIViewController {

    var onTapped: ((UITapGestureRecognizer) -> Void)?

    var onPanned: ((UIPanGestureRecognizer) -> Void)?

    private let coreView = CallCoreView(frame: .zero)

    private let gestureView = UIView()

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .clear
        view.clipsToBounds = true
        view.layer.cornerRadius = 12

        view.addSubview(coreView)
        view.addSubview(gestureView)

        coreView.snp.makeConstraints { make in
            make.edges.equalToSuperview()
        }
        gestureView.snp.makeConstraints { make in
            make.edges.equalToSuperview()
        }

        coreView.setLayoutTemplate(.pip)

        gestureView.backgroundColor = .clear
        gestureView.addGestureRecognizer(UITapGestureRecognizer(target: self,
                                                                action: #selector(handleTap(_:))))
        gestureView.addGestureRecognizer(UIPanGestureRecognizer(target: self,
                                                                action: #selector(handlePan(_:))))
    }

    // MARK: - Gesture

    @objc
    private func handleTap(_ gesture: UITapGestureRecognizer) {
        onTapped?(gesture)
    }

    @objc
    private func handlePan(_ gesture: UIPanGestureRecognizer) {
        onPanned?(gesture)
    }
}
