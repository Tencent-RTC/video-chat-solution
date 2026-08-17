//
//  VideoCallStore.swift
//  VideoChat
//
//  Copyright © 2026 Tencent. All rights reserved.
//

import AtomicXCore
import Combine
import UIKit

public final class VideoCallStore {

    public static let shared = VideoCallStore()

    private static let kErrorParamInvalid = -1001
    private static let kErrorPermissionDenied = -1002

    private var cancellableSet = Set<AnyCancellable>()
    private var isObserverRegistered = false

    private init() {}

    deinit {
        cancellableSet.removeAll()
        print("[VideoCallStore] deinit")
    }

    /// Repeat calls are ignored.
    public func registerCallObserver() {
        guard !isObserverRegistered else { return }
        isObserverRegistered = true
        observeIncomingCall()
        print("[VideoCallStore] call observer registered")
    }

    public func unregisterCallObserver() {
        guard isObserverRegistered else { return }
        isObserverRegistered = false
        cancellableSet.removeAll()
        print("[VideoCallStore] call observer unregistered")
    }

    public func calls(userIDs: [String],
                      mediaType: CallMediaType,
                      params: CallParams?,
                      completion: CompletionClosure?) {
        let selfStatus = CallStore.shared.state.value.selfInfo.status
        guard selfStatus == .none else {
            print("[VideoCallStore] calls rejected: already in call, selfStatus=\(selfStatus.rawValue)")
            VideoChatToast.show(VideoChatLocalized("videochat_toast_error_already_in_call"))
            completion?(.failure(makeError(code: Self.kErrorParamInvalid, message: "You are currently on a call.")))
            return
        }

        let targets = Array(NSOrderedSet(array: userIDs)) as? [String] ?? []
        guard !targets.isEmpty else {
            print("[VideoCallStore] calls rejected: userIDs is empty")
            completion?(.failure(makeError(code: Self.kErrorParamInvalid, message: "calls failed, userIDs is empty")))
            return
        }

        let selfUserID = LoginStore.shared.state.value.loginUserInfo?.userID
        if targets.count == 1, targets.first == selfUserID {
            print("[VideoCallStore] calls rejected: cannot call self")
            VideoChatToast.show(VideoChatLocalized("videochat_toast_error_call_self"))
            completion?(.failure(makeError(code: Self.kErrorParamInvalid, message: "you cannot call yourself")))
            return
        }

        print("[VideoCallStore] requesting permissions, targets=\(targets) mediaType=\(mediaType.rawValue)")
        PermissionRequest.requestPermissions(mediaType: mediaType) { [weak self] in
            print("[VideoCallStore] permissions granted, calling CallStore.calls")
            CallStore.shared.calls(participantIds: targets, mediaType: mediaType, params: params) { result in
                DispatchQueue.main.async {
                    switch result {
                    case .success:
                        print("[VideoCallStore] CallStore.calls success")
                        completion?(.success(()))
                        self?.presentCallPage()
                    case let .failure(error):
                        print("[VideoCallStore] CallStore.calls failed: \(error.code) \(error.message)")
                        completion?(.failure(error))
                    }
                }
            }
        } onDenied: { [weak self] in
            guard let self = self else { return }
            print("[VideoCallStore] permissions denied")
            VideoChatToast.show(VideoChatLocalized("videochat_toast_permission_denied"))
            completion?(.failure(self.makeError(code: Self.kErrorPermissionDenied,
                                                message: "request permissions failed")))
        }
    }

    public func hangup(completion: CompletionClosure? = nil) {
        CallStore.shared.hangup(completion: completion)
    }

    public func reject(completion: CompletionClosure? = nil) {
        CallStore.shared.reject(completion: completion)
    }

    public func accept(completion: CompletionClosure? = nil) {
        CallStore.shared.accept(completion: completion)
    }

    public func selfIsCaller() -> Bool {
        let selfID = CallStore.shared.state.value.selfInfo.id
        let callerID = CallStore.shared.state.value.activeCall.inviterId
        return selfID == callerID
    }

    public func queryOfflineCall() {
        let selfStatus = CallStore.shared.state.value.selfInfo.status
        guard selfStatus != .none, CallStore.shared.state.value.activeCall.mediaType != nil else { return }
        presentCallPage()
    }

    public func enterFloatWindow() {
        CallFloatWindow.shared.onRestoreRequested = { [weak self] in
            self?.presentCallPage()
        }
        CallFloatWindow.shared.show()
        VideoCallViewController.currentInstance?.dismiss(animated: true)
    }

    // MARK: - Private

    private func observeIncomingCall() {
        CallStore.shared.callEventPublisher
            .receive(on: RunLoop.main)
            .sink { [weak self] event in
                print("[VideoCallStore] call event: \(event)")
                if case .onCallReceived = event {
                    self?.presentCallPage()
                }
            }
            .store(in: &cancellableSet)
    }

    private func presentCallPage() {
        CallFloatWindow.shared.hide()
        guard let topViewController = UIViewController.topMost else { return }
        if topViewController is VideoCallViewController { return }
        let callViewController = VideoCallViewController()
        callViewController.modalPresentationStyle = .fullScreen
        topViewController.present(callViewController, animated: true)
    }

    private func makeError(code: Int, message: String) -> ErrorInfo {
        return ErrorInfo(code: code, message: message)
    }
}

// MARK: - Top Most ViewController

extension UIViewController {

    static var topMost: UIViewController? {
        let keyWindow = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap { $0.windows }
            .first { $0.isKeyWindow }
        var top = keyWindow?.rootViewController
        while true {
            if let presented = top?.presentedViewController {
                top = presented
            } else if let navigation = top as? UINavigationController {
                top = navigation.visibleViewController
            } else if let tab = top as? UITabBarController {
                top = tab.selectedViewController
            } else {
                break
            }
        }
        return top
    }
}
