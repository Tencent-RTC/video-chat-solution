//
//  SlideModalNavigationController.swift
//  VideoChat
//
//  Copyright © 2026 Tencent. All rights reserved.
//

import UIKit

/// Full-screen modal navigation container that looks and feels like a system push:
/// horizontal slide in, left-edge swipe to go back.
///
/// A real push cannot be used here: tab root pages need the navigation bar hidden while
/// TUIKit pages need it visible, and toggling `navigationBarHidden` mid-push makes the bar
/// appear immediately without joining the horizontal animation, overlapping the outgoing page.
final class SlideModalNavigationController: UINavigationController {

    /// Drag ratio / velocity past which releasing completes the dismissal.
    private static let kDismissProgressThreshold: CGFloat = 0.35
    private static let kDismissVelocityThreshold: CGFloat = 800

    private var interactiveTransition: UIPercentDrivenInteractiveTransition?

    override init(rootViewController: UIViewController) {
        super.init(rootViewController: rootViewController)
        modalPresentationStyle = .fullScreen
        transitioningDelegate = self
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        setupEdgePanGesture()
    }

    /// Back-button action used by `ModalNavigationPresenter`.
    @objc
    func dismissAnimated() {
        dismiss(animated: true)
    }

    // MARK: - Pop Semantics

    /// TUIKit pages call this to mean "this page is stale, return to the list" (e.g.
    /// `TUIFriendProfileController` after deleting a friend). At the bottom of the stack the
    /// system implementation is a no-op, leaving the user on a stale page, so dismiss instead.
    ///
    /// - Note: `popViewController(animated:)` is deliberately *not* overridden — TUIKit relies
    ///   on its no-op behaviour to pop itself before pushing a replacement, see the
    ///   friend-request branch of `TUIContactController.addToContactsOrGroups`.
    override func popToRootViewController(animated: Bool) -> [UIViewController]? {
        guard viewControllers.count > 1 else {
            dismiss(animated: animated)
            return nil
        }
        return super.popToRootViewController(animated: animated)
    }

    /// A target outside this stack usually lives in the presenting stack, which dismissing reveals.
    override func popToViewController(_ viewController: UIViewController,
                                     animated: Bool) -> [UIViewController]? {
        guard viewControllers.contains(viewController) else {
            dismiss(animated: animated)
            return nil
        }
        return super.popToViewController(viewController, animated: animated)
    }

    // MARK: - Private

    private func setupEdgePanGesture() {
        let edgePan = UIScreenEdgePanGestureRecognizer(target: self, action: #selector(onEdgePan(_:)))
        edgePan.edges = .left
        view.addGestureRecognizer(edgePan)
    }

    @objc
    private func onEdgePan(_ gesture: UIScreenEdgePanGestureRecognizer) {
        // Only the bottom page dismisses on swipe; deeper pages use the system push gesture.
        guard viewControllers.count <= 1 else { return }
        let translationX = gesture.translation(in: view).x
        let progress = min(max(translationX / max(view.bounds.width, 1), 0), 1)

        switch gesture.state {
        case .began:
            interactiveTransition = UIPercentDrivenInteractiveTransition()
            dismiss(animated: true)
        case .changed:
            interactiveTransition?.update(progress)
        case .ended, .cancelled:
            let velocityX = gesture.velocity(in: view).x
            let shouldFinish = progress > Self.kDismissProgressThreshold
                || velocityX > Self.kDismissVelocityThreshold
            if shouldFinish {
                interactiveTransition?.finish()
            } else {
                interactiveTransition?.cancel()
            }
            interactiveTransition = nil
        default:
            break
        }
    }
}

// MARK: - UIViewControllerTransitioningDelegate

extension SlideModalNavigationController: UIViewControllerTransitioningDelegate {

    func animationController(forPresented presented: UIViewController,
                             presenting: UIViewController,
                             source: UIViewController) -> UIViewControllerAnimatedTransitioning? {
        return SlidePushTransitionAnimator(isPresenting: true)
    }

    func animationController(forDismissed dismissed: UIViewController) -> UIViewControllerAnimatedTransitioning? {
        return SlidePushTransitionAnimator(isPresenting: false)
    }

    func interactionControllerForDismissal(
        using animator: UIViewControllerAnimatedTransitioning
    ) -> UIViewControllerInteractiveTransitioning? {
        return interactiveTransition
    }
}
