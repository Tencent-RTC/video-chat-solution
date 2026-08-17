//
//  SlidePushTransition.swift
//  VideoChat
//
//  Copyright © 2026 Tencent. All rights reserved.
//

import UIKit

/// Transition that mimics a system `push` with a horizontal slide, for pages presented full
/// screen. The incoming page slides in from the right while the outgoing page shifts left by
/// about 30%, matching UIKit's native parallax and duration.
final class SlidePushTransitionAnimator: NSObject, UIViewControllerAnimatedTransitioning {

    /// In debug builds `SIMCTL_CHILD_VIDEOCHAT_TRANSITION_DURATION=<seconds>` slows the
    /// transition down, which makes it possible to capture intermediate frames.
    private static var kDuration: TimeInterval {
        #if DEBUG
            if let raw = ProcessInfo.processInfo.environment["VIDEOCHAT_TRANSITION_DURATION"],
               let value = TimeInterval(raw), value > 0 {
                return value
            }
        #endif
        return 0.35
    }

    private static let kParallaxRatio: CGFloat = 0.3
    private static let kShadowOpacity: Float = 0.15

    private let isPresenting: Bool

    init(isPresenting: Bool) {
        self.isPresenting = isPresenting
        super.init()
    }

    func transitionDuration(using transitionContext: UIViewControllerContextTransitioning?) -> TimeInterval {
        return Self.kDuration
    }

    func animateTransition(using transitionContext: UIViewControllerContextTransitioning) {
        if isPresenting {
            animatePresent(using: transitionContext)
        } else {
            animateDismiss(using: transitionContext)
        }
    }

    // MARK: - Private

    private func animatePresent(using context: UIViewControllerContextTransitioning) {
        guard let fromView = context.view(forKey: .from),
              let toView = context.view(forKey: .to) else {
            context.completeTransition(false)
            return
        }
        let containerView = context.containerView
        let width = containerView.bounds.width

        containerView.addSubview(toView)
        toView.frame = containerView.bounds
        toView.transform = CGAffineTransform(translationX: width, y: 0)
        applyLeadingShadow(to: toView)

        UIView.animate(withDuration: Self.kDuration,
                       delay: 0,
                       options: [.curveEaseInOut]) {
            toView.transform = .identity
            fromView.transform = CGAffineTransform(translationX: -width * Self.kParallaxRatio, y: 0)
        } completion: { _ in
            // Without the reset the outgoing view stays where it was pushed to and shows up
            // misplaced on the next presentation or dismissal.
            fromView.transform = .identity
            self.removeLeadingShadow(from: toView)
            context.completeTransition(!context.transitionWasCancelled)
        }
    }

    private func animateDismiss(using context: UIViewControllerContextTransitioning) {
        guard let fromView = context.view(forKey: .from),
              let toView = context.view(forKey: .to) else {
            context.completeTransition(false)
            return
        }
        let containerView = context.containerView
        let width = containerView.bounds.width

        containerView.insertSubview(toView, belowSubview: fromView)
        toView.frame = containerView.bounds
        toView.transform = CGAffineTransform(translationX: -width * Self.kParallaxRatio, y: 0)
        applyLeadingShadow(to: fromView)

        UIView.animate(withDuration: Self.kDuration,
                       delay: 0,
                       options: [.curveEaseInOut]) {
            fromView.transform = CGAffineTransform(translationX: width, y: 0)
            toView.transform = .identity
        } completion: { _ in
            toView.transform = .identity
            self.removeLeadingShadow(from: fromView)
            context.completeTransition(!context.transitionWasCancelled)
        }
    }

    private func applyLeadingShadow(to view: UIView) {
        view.layer.shadowColor = UIColor.black.cgColor
        view.layer.shadowOpacity = Self.kShadowOpacity
        view.layer.shadowRadius = 6
        view.layer.shadowOffset = CGSize(width: -3, height: 0)
    }

    private func removeLeadingShadow(from view: UIView) {
        view.layer.shadowOpacity = 0
    }
}
