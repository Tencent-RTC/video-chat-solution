//
//  CallFloatWindow.swift
//  VideoChat
//
//  Copyright © 2026 Tencent. All rights reserved.
//

import AtomicXCore
import Combine
import UIKit

public final class CallFloatWindow {

    public static let shared = CallFloatWindow()

    private static let kWidth: CGFloat = 110
    private static let kHeight: CGFloat = 196
    private static let kInitialTop: CGFloat = 150
    private static let kAdsorbDuration: TimeInterval = 0.3

    public var onRestoreRequested: (() -> Void)?

    public var isVisible: Bool {
        return window != nil && window?.isHidden == false
    }

    private var window: UIWindow?
    private var panBeganOrigin: CGPoint = .zero
    private var cancellableSet = Set<AnyCancellable>()

    private init() {}

    deinit {
        cancellableSet.removeAll()
        print("[CallFloatWindow] deinit")
    }

    // MARK: - Public

    public func show() {
        guard window == nil else { return }
        guard let scene = Self.activeWindowScene() else {
            print("[CallFloatWindow] show failed: no active window scene")
            return
        }

        let floatWindow = UIWindow(windowScene: scene)
        floatWindow.windowLevel = .alert + 1
        floatWindow.backgroundColor = .clear
        floatWindow.frame = Self.initialFrame(in: scene)

        let controller = CallFloatWindowViewController()
        controller.onTapped = { [weak self] _ in
            self?.handleTap()
        }
        controller.onPanned = { [weak self] gesture in
            self?.handlePan(gesture)
        }
        floatWindow.rootViewController = controller

        floatWindow.isHidden = false
        window = floatWindow

        observeCallEnded()
    }

    public func hide() {
        cancellableSet.removeAll()
        window?.rootViewController = nil
        window?.isHidden = true
        window = nil
    }

    // MARK: - Private

    private func observeCallEnded() {
        CallStore.shared.callEventPublisher
            .receive(on: RunLoop.main)
            .sink { [weak self] event in
                if case .onCallEnded = event {
                    self?.hide()
                }
            }
            .store(in: &cancellableSet)

        CallStore.shared.state
            .subscribe(StatePublisherSelector(keyPath: \CallState.selfInfo))
            .receive(on: RunLoop.main)
            .sink { [weak self] selfInfo in
                if selfInfo.status == .none {
                    self?.hide()
                }
            }
            .store(in: &cancellableSet)
    }

    private func handleTap() {
        hide()
        onRestoreRequested?()
    }

    private func handlePan(_ gesture: UIPanGestureRecognizer) {
        guard let window = window else { return }
        let screenSize = window.screen.bounds.size

        switch gesture.state {
        case .began:
            panBeganOrigin = window.frame.origin

        case .changed:
            let translation = gesture.translation(in: window)
            let maxX = screenSize.width - window.frame.width
            let maxY = screenSize.height - window.frame.height
            let targetX = min(max(0, panBeganOrigin.x + translation.x), maxX)
            let targetY = min(max(0, panBeganOrigin.y + translation.y), maxY)
            window.frame.origin = CGPoint(x: targetX, y: targetY)

        case .ended, .cancelled:
            let isOnLeftHalf = window.frame.midX < screenSize.width / 2
            let destinationX = isOnLeftHalf ? 0 : (screenSize.width - window.frame.width)
            UIView.animate(withDuration: Self.kAdsorbDuration) {
                window.frame.origin.x = destinationX
            }

        default:
            break
        }
    }

    private static func initialFrame(in scene: UIWindowScene) -> CGRect {
        let screenWidth = scene.screen.bounds.width
        return CGRect(x: screenWidth - kWidth, y: kInitialTop, width: kWidth, height: kHeight)
    }

    private static func activeWindowScene() -> UIWindowScene? {
        return UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .first { $0.activationState == .foregroundActive }
        ?? UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first
    }
}
