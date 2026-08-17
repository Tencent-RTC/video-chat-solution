//
//  RootNavigationController.swift
//  App
//
//  Copyright © 2026 Tencent. All rights reserved.
//

import UIKit
import VideoChat

final class RootNavigationController: UINavigationController, UINavigationControllerDelegate {

    override func viewDidLoad() {
        super.viewDidLoad()
        delegate = self
        setNavigationBarHidden(true, animated: false)
        interactivePopGestureRecognizer?.delegate = self
    }

    // MARK: - UINavigationControllerDelegate

    func navigationController(_ navigationController: UINavigationController,
                              willShow viewController: UIViewController,
                              animated: Bool) {
        guard !navigationController.isNavigationBarHidden else { return }
        navigationController.setNavigationBarHidden(true, animated: false)
    }
}

// MARK: - UIGestureRecognizerDelegate

extension RootNavigationController: UIGestureRecognizerDelegate {
    func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
        guard gestureRecognizer === interactivePopGestureRecognizer else { return true }
        return viewControllers.count > 1
    }
}
