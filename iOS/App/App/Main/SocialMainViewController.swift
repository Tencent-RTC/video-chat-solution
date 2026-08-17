//
//  SocialMainViewController.swift
//  App
//
//  Copyright © 2026 Tencent. All rights reserved.
//

import AtomicXCore
import Combine
import SnapKit
import UIKit
import VideoChat

/// Root container holding the bottom tab bar.
class SocialMainViewController: UITabBarController {

    private static let kMessageTabIndex = 1

    private let socialManager = SocialManager()
    private var cancellableSet = Set<AnyCancellable>()

    override func viewDidLoad() {
        super.viewDidLoad()
        navigationController?.setNavigationBarHidden(true, animated: false)
        setupTabBarAppearance()
        setupChildViewControllers()
        setupBindings()
        socialManager.startObservingUnreadCount()
    }

    deinit {
        socialManager.stopObservingUnreadCount()
        socialManager.reset()
    }

    // MARK: - Setup

    private func setupTabBarAppearance() {
        let appearance = UITabBarAppearance()
        appearance.configureWithOpaqueBackground()
        appearance.backgroundColor = Theme.bgCardWhite
        appearance.stackedLayoutAppearance.selected.iconColor = Theme.accentColor
        appearance.stackedLayoutAppearance.selected.titleTextAttributes = [.foregroundColor: Theme.accentColor]
        appearance.stackedLayoutAppearance.normal.iconColor = Theme.textHint
        appearance.stackedLayoutAppearance.normal.titleTextAttributes = [.foregroundColor: Theme.textHint]
        tabBar.standardAppearance = appearance
        if #available(iOS 15.0, *) {
            tabBar.scrollEdgeAppearance = appearance
        }
    }

    private func setupChildViewControllers() {
        let meetTab = MeetPageViewController(socialManager: socialManager)
        meetTab.tabBarItem = UITabBarItem(title: AppLocalized("app_nav_meet"),
                                         image: UIImage(systemName: "person.2.fill"),
                                         selectedImage: nil)

        let messageTab = MessageViewController()
        messageTab.tabBarItem = UITabBarItem(title: AppLocalized("app_nav_message"),
                                            image: UIImage(systemName: "bubble.left.fill"),
                                            selectedImage: nil)

        let settingsTab = SettingsViewController()
        settingsTab.tabBarItem = UITabBarItem(title: AppLocalized("app_nav_mine"),
                                              image: UIImage(systemName: "person.crop.circle.fill"),
                                              selectedImage: nil)
        settingsTab.onLogoutRequested = { [weak self] in
            self?.navigateToLogin()
        }

        viewControllers = [meetTab, messageTab, settingsTab].map {
            let navigation = RootNavigationController(rootViewController: $0)
            navigation.tabBarItem = $0.tabBarItem
            return navigation
        }
    }

    private func setupBindings() {
        socialManager.unreadCountDelegate = self
        socialManager.callTimerDelegate = self
    }

    // MARK: - Private

    private func navigateToLogin() {
        let loginViewController = LoginViewController()
        let navigation = UINavigationController(rootViewController: loginViewController)
        navigation.setNavigationBarHidden(true, animated: false)
        guard let window = view.window else { return }
        window.rootViewController = navigation
        UIView.transition(with: window, duration: 0.3, options: .transitionCrossDissolve, animations: nil)
    }
}

// MARK: - SocialManager.UnreadCountDelegate

extension SocialMainViewController: SocialManager.UnreadCountDelegate {

    func socialManager(_ manager: SocialManager, onTotalUnreadCountChanged count: UInt64) {
        guard let items = tabBar.items, items.indices.contains(Self.kMessageTabIndex) else { return }
        items[Self.kMessageTabIndex].badgeValue = count > 0 ? "\(count)" : nil
    }
}

// MARK: - SocialManager.CallTimerDelegate

extension SocialMainViewController: SocialManager.CallTimerDelegate {

    func socialManager(_ manager: SocialManager, onTimeoutWarning remainingSeconds: Int) {
        guard VideoCallViewController.currentInstance != nil else {
            print("[SocialMain] top-up sheet skipped, call page not presenting")
            return
        }
        TopUpSheetView.show()
    }

    func socialManagerOnCallTimeout(_ manager: SocialManager) {
        VideoCallStore.shared.hangup()
    }
}
