//
//  BeautyViewController.swift
//  VideoChat
//
//  Copyright © 2026 Tencent. All rights reserved.
//

import AtomicXCore
import SnapKit
import UIKit

/// Beauty page: a full-screen local preview with a back button and a beauty entry.
public class BeautyViewController: UIViewController {

    private static let kButtonSize: CGFloat = 48
    private static let kButtonMargin: CGFloat = 20

    private let previewView = UIView()
    private let backButton = UIControl()
    private let backIconView = UIImageView()
    private let beautyButton = UIControl()
    private let beautyIconView = UIImageView()

    private var isPreviewStarted = false

    override public func viewDidLoad() {
        super.viewDidLoad()
        constructViewHierarchy()
        activateConstraints()
        setupStyles()
        setupBindings()
        VideoChatDataReporter.reportMetrics(.beautyPanel)
    }

    override public func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.setNavigationBarHidden(true, animated: animated)
    }

    override public func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        startPreviewIfNeeded()
    }

    override public func viewDidDisappear(_ animated: Bool) {
        super.viewDidDisappear(animated)
        BeautyIntegration.resetBeauty()
        TEBeautyManager.shared.stopLocalPreview()
        isPreviewStarted = false
    }

    // MARK: - Setup

    private func constructViewHierarchy() {
        view.addSubview(previewView)
        view.addSubview(backButton)
        backButton.addSubview(backIconView)
        view.addSubview(beautyButton)
        beautyButton.addSubview(beautyIconView)
    }

    private func activateConstraints() {
        previewView.snp.makeConstraints { make in
            make.edges.equalToSuperview()
        }
        backButton.snp.makeConstraints { make in
            make.top.equalTo(view.safeAreaLayoutGuide.snp.top).offset(Self.kButtonMargin)
            make.leading.equalToSuperview().offset(Self.kButtonMargin)
            make.width.height.equalTo(Self.kButtonSize)
        }
        backIconView.snp.makeConstraints { make in
            make.center.equalToSuperview()
        }
        beautyButton.snp.makeConstraints { make in
            make.top.equalTo(backButton)
            make.trailing.equalToSuperview().offset(-Self.kButtonMargin)
            make.width.height.equalTo(Self.kButtonSize)
        }
        beautyIconView.snp.makeConstraints { make in
            make.center.equalToSuperview()
        }
    }

    private func setupStyles() {
        view.backgroundColor = .black
        previewView.backgroundColor = .black

        backButton.backgroundColor = UIColor(hex: 0xFFFFFF, alpha: 0.25)
        backButton.layer.cornerRadius = Self.kButtonSize / 2
        let backConfig = UIImage.SymbolConfiguration(pointSize: 18, weight: .semibold)
        backIconView.image = UIImage(systemName: "chevron.left", withConfiguration: backConfig)
        backIconView.tintColor = Theme.textWhite
        backIconView.isUserInteractionEnabled = false

        beautyButton.backgroundColor = .clear
        beautyButton.layer.cornerRadius = Self.kButtonSize / 2
        beautyButton.layer.borderWidth = 2
        beautyButton.layer.borderColor = Theme.accentColor.cgColor
        beautyIconView.image = VideoChatBundle.getBundleImage(name: "icon_beauty")
        beautyIconView.contentMode = .center
        beautyIconView.isUserInteractionEnabled = false
    }

    private func setupBindings() {
        backButton.addTarget(self, action: #selector(onBackTapped), for: .touchUpInside)
        beautyButton.addTarget(self, action: #selector(onBeautyTapped), for: .touchUpInside)
    }

    // MARK: - Private

    /// Leaves the page when the camera permission is denied, since a preview page without a
    /// preview is useless.
    private func startPreviewIfNeeded() {
        guard !isPreviewStarted else { return }
        PermissionRequest.requestPermissions(mediaType: .video, onGranted: { [weak self] in
            guard let self = self else { return }
            self.isPreviewStarted = true
            TEBeautyManager.shared.startLocalPreview(in: self.previewView)
            BeautyIntegration.setupVideoProcessor()
            BeautyIntegration.showBeautyPanel()
        }, onDenied: { [weak self] in
            print("[BeautyPage] camera permission denied")
            self?.navigationController?.popViewController(animated: true)
        })
    }

    @objc
    private func onBackTapped() {
        navigationController?.popViewController(animated: true)
    }

    @objc
    private func onBeautyTapped() {
        BeautyIntegration.showBeautyPanel()
    }
}
