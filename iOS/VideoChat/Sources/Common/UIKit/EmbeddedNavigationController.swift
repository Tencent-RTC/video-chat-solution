//
//  EmbeddedNavigationController.swift
//  VideoChat
//
//  Copyright © 2026 Tencent. All rights reserved.
//

import UIKit

/// Navigation container for embedded TUIKit controllers that rewrites their internal pushes into
/// modal presentations.
///
/// TUIKit list pages such as `TUIContactController` push child pages straight onto
/// `navigationController` and every interception hook is internal in the Swift components. With
/// the bar hidden those pages would have no back button, so pushes are redirected through
/// `ModalNavigationPresenter` while the container itself stays bar-less.
public final class EmbeddedNavigationController: UINavigationController {

    override public func viewDidLoad() {
        super.viewDidLoad()
        setNavigationBarHidden(true, animated: false)
    }

    override public func pushViewController(_ viewController: UIViewController, animated: Bool) {
        // The root page, including the one from `init(rootViewController:)`, keeps the default
        // behaviour; every later page is presented modally instead.
        guard let rootViewController = viewControllers.first else {
            super.pushViewController(viewController, animated: animated)
            return
        }
        ModalNavigationPresenter.present(viewController, from: rootViewController)
    }
}
