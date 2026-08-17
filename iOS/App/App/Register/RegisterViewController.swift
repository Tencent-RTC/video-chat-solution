//
//  RegisterViewController.swift
//  App
//
//  Copyright © 2026 Tencent. All rights reserved.
//

import ImSDK_Plus
import SnapKit
import UIKit
import VideoChat

/// Prompts a brand-new account to set a nickname and a random avatar before entering
/// the main interface.
class RegisterViewController: UIViewController {

    private let rootView = RegisterView()

    override func viewDidLoad() {
        super.viewDidLoad()
        navigationController?.setNavigationBarHidden(false, animated: false)
        title = AppLocalized("app_register_title")
        view.backgroundColor = .white
        constructViewHierarchy()
        activateConstraints()
        rootView.delegate = self
    }

    // MARK: - Setup

    private func constructViewHierarchy() {
        view.addSubview(rootView)
    }

    private func activateConstraints() {
        rootView.snp.makeConstraints { make in
            make.edges.equalToSuperview()
        }
    }

    // MARK: - Register

    private func register(nickName: String, avatarURL: String) {
        rootView.setLoading(true)
        let userFullInfo = V2TIMUserFullInfo()
        userFullInfo.nickName = nickName
        userFullInfo.faceURL = avatarURL
        V2TIMManager.sharedInstance().setSelfInfo(info: userFullInfo) { [weak self] in
            DispatchQueue.main.async {
                self?.registerSuccess()
            }
        } fail: { [weak self] code, message in
            DispatchQueue.main.async {
                self?.rootView.setLoading(false)
                VideoChatToast.show(AppLocalized("app_register_failed") + ": \(code) \(message ?? "")")
            }
        }
    }

    private func registerSuccess() {
        rootView.setLoading(false)
        VideoChatKit.shared.setup()
        navigationController?.setNavigationBarHidden(true, animated: false)
        let mainViewController = SocialMainViewController()
        navigationController?.setViewControllers([mainViewController], animated: true)
    }
}

// MARK: - RegisterViewDelegate

extension RegisterViewController: RegisterViewDelegate {

    func registerView(_ registerView: RegisterView, didTapRegisterWith nickName: String, avatarURL: String) {
        register(nickName: nickName, avatarURL: avatarURL)
    }
}
