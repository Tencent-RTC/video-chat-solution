//
//  ModalNavigationPresenter.swift
//  VideoChat
//
//  Copyright © 2026 Tencent. All rights reserved.
//

import UIKit

/// Presents a view controller full screen inside its own navigation container, for pages that
/// need a system navigation bar. See `RootNavigationController`.
public enum ModalNavigationPresenter {

    public static func present(_ viewController: UIViewController,
                               from presenting: UIViewController,
                               closeButtonTitle: String? = nil) {
        let navigationController = SlideModalNavigationController(rootViewController: viewController)
        applyOpaqueAppearance(to: navigationController.navigationBar)

        let closeItem = UIBarButtonItem(image: UIImage(systemName: "chevron.backward"),
                                        style: .plain,
                                        target: navigationController,
                                        action: #selector(SlideModalNavigationController.dismissAnimated))
        closeItem.title = closeButtonTitle ?? VideoChatLocalized("videochat_back")
        viewController.navigationItem.leftBarButtonItem = closeItem

        resolvePresentingHost(from: presenting).present(navigationController, animated: true)
    }

    /// Prefers the tab bar or navigation container so the modal covers the whole tab frame, then
    /// walks down the `presentedViewController` chain: without that step UIKit silently drops the
    /// presentation whenever a modal is already on screen.
    private static func resolvePresentingHost(from viewController: UIViewController) -> UIViewController {
        var host = viewController.tabBarController
            ?? viewController.navigationController
            ?? outermostParent(of: viewController)
        while let presented = host.presentedViewController, !presented.isBeingDismissed {
            host = presented
        }
        return host
    }

    private static func outermostParent(of viewController: UIViewController) -> UIViewController {
        var candidate = viewController
        while let parent = candidate.parent {
            candidate = parent
        }
        return candidate
    }

    private static func applyOpaqueAppearance(to navigationBar: UINavigationBar) {
        let appearance = UINavigationBarAppearance()
        appearance.configureWithOpaqueBackground()
        appearance.backgroundColor = Theme.bgCardSolidWhite
        appearance.titleTextAttributes = [.foregroundColor: Theme.textPrimary]
        appearance.shadowColor = Theme.strokeCardBorder

        navigationBar.standardAppearance = appearance
        navigationBar.scrollEdgeAppearance = appearance
        navigationBar.compactAppearance = appearance
        navigationBar.tintColor = Theme.accentColor
    }
}
