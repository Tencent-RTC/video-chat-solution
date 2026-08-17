//
//  AppDelegate.swift
//  App
//
//  Copyright © 2026 Tencent. All rights reserved.
//

import AtomicXCore
import TCMediaX
import TEBeautyKitWrapper
import TUICore
import UIKit
import VideoChat

@main
class AppDelegate: UIResponder, UIApplicationDelegate {

    var window: UIWindow?

    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        setupChatTheme()
        setupBeauty()
        setupEffectPlayer()

        let window = UIWindow(frame: UIScreen.main.bounds)
        window.rootViewController = UINavigationController(rootViewController: makeRootViewController())
        window.makeKeyAndVisible()
        self.window = window
        return true
    }

    // MARK: - Private

    private func setupChatTheme() {
        TUIThemeManager.share().applyTheme("light", for: TUIThemeModule.all)
    }

    private func setupBeauty() {
        let licenseURL = TENCENT_EFFECT_LICENSE_URL
        let licenseKey = TENCENT_EFFECT_LICENSE_KEY
        guard !licenseURL.isEmpty, !licenseKey.isEmpty else {
            print("[AppDelegate] beauty license not configured, skip beauty setup")
            return
        }
        TUIBeautyKit.initialize(licenseUrl: licenseURL,
                                licenseKey: licenseKey,
                                beautyLevel: .S1_07) { code, message in
            guard code == 0 else {
                print("[AppDelegate]", "beauty license failed, code=\(code) message=\(message ?? "")")
                return
            }
            print("[AppDelegate] beauty license verified")
        }
    }

    private func setupEffectPlayer() {
        let licenseURL = TENCENT_EFFECT_LICENSE_URL
        let licenseKey = TENCENT_EFFECT_LICENSE_KEY
        guard !licenseURL.isEmpty, !licenseKey.isEmpty else {
            print("[AppDelegate] effect player license not configured, skip")
            return
        }
        TCMediaXBase.getInstance().setLicenceURL(licenseURL, key: licenseKey)
        // Verbose logging keeps writing to disk and can leak internal details.
        TCMediaXBase.getInstance().setDelegate(self)
        print("[AppDelegate] effect player license setup done")
    }

    private func makeRootViewController() -> UIViewController {
        guard LoginStore.shared.state.value.loginStatus == .logined else {
            return LoginViewController()
        }
        VideoChatKit.shared.setup()
        return SocialMainViewController()
    }
}

// MARK: - TCMediaXBaseDelegate

extension AppDelegate: TCMediaXBaseDelegate {

    // TODO: Surface a user-visible fallback; a failed license silently disables gift effects.
    func onLicenseCheckCallback(_ errcode: Int32, withParam param: [AnyHashable: Any]) {
        guard errcode == 0 else {
            print("[AppDelegate]", "effect player license check failed, code=\(errcode) param=\(param)")
            return
        }
        print("[AppDelegate] effect player license verified")
    }
}
