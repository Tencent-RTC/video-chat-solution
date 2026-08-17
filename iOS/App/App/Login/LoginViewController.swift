//
//  LoginViewController.swift
//  App
//
//  Copyright © 2026 Tencent. All rights reserved.
//

import AtomicXCore
import Combine
import SnapKit
import TUICore
import UIKit
import VideoChat

class LoginViewController: UIViewController {

    private let rootView = LoginView()
    private var cancellableSet = Set<AnyCancellable>()

    override func viewDidLoad() {
        super.viewDidLoad()
        navigationController?.setNavigationBarHidden(true, animated: false)
        constructViewHierarchy()
        activateConstraints()
        rootView.delegate = self
    }

    deinit {
        cancellableSet.removeAll()
        print("[LoginViewController] deinit")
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

    private func login(userID: String) {
        guard !userID.isEmpty else {
            VideoChatToast.show(AppLocalized("app_userid_empty"))
            return
        }
        let userSig = GenerateTestUserSig.genTestUserSig(identifier: userID)
        guard !userSig.isEmpty else {
            VideoChatToast.show(AppLocalized("app_usersig_failed"))
            return
        }

        rootView.setLoading(true)
        // Primary login goes through AtomicXCore's LoginStore, which performs the IM login,
        // call-engine init and observer registration in one shot (matches atomic-x's flow).
        LoginStore.shared.login(sdkAppID: Int32(SDKAPPID),
                                userID: userID,
                                userSig: userSig) { [weak self] result in
            guard let self = self else { return }
            switch result {
            case .success:
                print("[Login] LoginStore success, userID=\(userID)")
                self.observeLoginUserInfo(userID: userID, userSig: userSig)
            case let .failure(error):
                print("[Login] LoginStore failed: \(error.code) \(error.message)")
                DispatchQueue.main.async {
                    self.rootView.setLoading(false)
                    VideoChatToast.show(AppLocalized("app_login_failed") + ": \(error.code) \(error.message)")
                }
            }
        }
    }

    /// The login user info is updated asynchronously after `LoginStore.login` succeeds, so we
    /// wait for the first emission to read the nickname (matches atomic-x).
    private func observeLoginUserInfo(userID: String, userSig: String) {
        LoginStore.shared.state
            .subscribe(StatePublisherSelector(keyPath: \LoginState.loginUserInfo))
            .receive(on: RunLoop.main)
            .dropFirst()
            .first()
            .sink { [weak self] user in
                guard let self = self else { return }
                let nickName = user?.nickname ?? ""
                self.loginTUICore(userID: userID, userSig: userSig, nickName: nickName)
            }
            .store(in: &cancellableSet)
    }

    private func loginTUICore(userID: String, userSig: String, nickName: String) {
        // Secondary login: TUICore still needs TUILogin to fire its InitSdkSuccess
        // notification, on which TUIChat depends (matches atomic-x's loginTUICore).
        TUILogin.login(Int32(SDKAPPID), userID: userID, userSig: userSig) { [weak self] in
            print("[Login] TUILogin success, userID=\(userID)")
            self?.loginSuccess(nickName: nickName)
        } fail: { [weak self] code, message in
            print("[Login]", "TUILogin failed: \(code) \(message ?? "")")
            DispatchQueue.main.async {
                self?.rootView.setLoading(false)
                VideoChatToast.show(AppLocalized("app_login_failed") + ": \(code) \(message ?? "")")
            }
        }
    }

    private func loginSuccess(nickName: String) {
        rootView.setLoading(false)
        if nickName.isEmpty {
            // Brand-new account: set a nickname and a random avatar before entering.
            let registerViewController = RegisterViewController()
            navigationController?.pushViewController(registerViewController, animated: true)
        } else {
            VideoChatKit.shared.setup()
            navigateToMain()
        }
    }

    // MARK: - Private

    private func navigateToMain() {
        let mainViewController = SocialMainViewController()
        // Replace the stack so going back cannot land on the login page while signed in.
        navigationController?.setViewControllers([mainViewController], animated: true)
    }
}

// MARK: - LoginViewDelegate

extension LoginViewController: LoginViewDelegate {

    func loginView(_ loginView: LoginView, didTapLoginWith userID: String) {
        login(userID: userID)
    }
}
