//
//  SocialManager.swift
//  App
//
//  Copyright © 2026 Tencent. All rights reserved.
//

import AtomicXCore
import Combine
import Foundation
import ImSDK_Plus

/// Social data source and call duration policy. All data comes from the IM SDK.
final class SocialManager {

    // MARK: - Constants

    static let kMaxCallDurationSeconds: Int = 120

    /// Elapsed call duration at which the top-up reminder fires.
    static let kTimeoutWarningThresholdSeconds: Int = 100

    /// Sample accounts backing the "nearby" list.
    /// Must stay in sync with `tools/import_users_to_video_chat.py`.
    private static let kMockRecommendedUserIDs = [
        "VideoChatlinxiaoyu", "VideoChatsu_menghan", "VideoChatchenkexin",
        "VideoChatzhaoxinyi", "VideoChatjiangsiqi", "VideoChatzhouyaqi",
    ]

    // MARK: - Types

    /// Call timing callbacks, implemented by the app layer to prompt for a top-up.
    protocol CallTimerDelegate: AnyObject {
        func socialManager(_ manager: SocialManager, onTimeoutWarning remainingSeconds: Int)
        func socialManagerOnCallTimeout(_ manager: SocialManager)
    }

    protocol UnreadCountDelegate: AnyObject {
        func socialManager(_ manager: SocialManager, onTotalUnreadCountChanged count: UInt64)
    }

    weak var callTimerDelegate: CallTimerDelegate?
    weak var unreadCountDelegate: UnreadCountDelegate?

    private var cancellableSet = Set<AnyCancellable>()
    private var hasShownWarning = false
    private lazy var conversationListener = ConversationListener(manager: self)

    init() {
        observeCallState()
    }

    deinit {
        cancellableSet.removeAll()
        print("[SocialManager] deinit")
    }

    func reset() {
        cancellableSet.forEach { $0.cancel() }
        cancellableSet.removeAll()
        callTimerDelegate = nil
        hasShownWarning = false
    }

    // MARK: - Data Fetching

    /// - Parameter completion: Receives an empty array on failure.
    func fetchNearbyUsers(completion: @escaping ([V2TIMUserFullInfo]) -> Void) {
        V2TIMManager.sharedInstance().getUsersInfo(Self.kMockRecommendedUserIDs, succ: { userInfoList in
            completion(userInfoList ?? [])
        }, fail: { code, desc in
            print("[SocialManager]", "fetchNearbyUsers failed: \(code) \(desc ?? "")")
            completion([])
        })
    }

    /// Resolves the follow relationships first, then loads the profiles in bulk.
    func fetchFollowingList(completion: @escaping ([V2TIMUserFullInfo]) -> Void) {
        V2TIMManager.sharedInstance().getMyFollowingList(nextCursor: nil, succ: { _, userInfoList in
            let ids = (userInfoList ?? []).compactMap { $0.userID }
            guard !ids.isEmpty else {
                completion([])
                return
            }
            V2TIMManager.sharedInstance().getUsersInfo(ids, succ: { fullInfoList in
                completion(fullInfoList ?? [])
            }, fail: { code, desc in
                print("[SocialManager]", "fetchFollowingList getUsersInfo failed: \(code) \(desc ?? "")")
                completion([])
            })
        }, fail: { code, desc in
            print("[SocialManager]", "fetchFollowingList failed: \(code) \(desc ?? "")")
            completion([])
        })
    }

    // MARK: - Unread Count

    func startObservingUnreadCount() {
        V2TIMManager.sharedInstance().addConversationListener(listener: conversationListener)
        V2TIMManager.sharedInstance().getTotalUnreadMessageCount { [weak self] count in
            guard let self = self else { return }
            self.unreadCountDelegate?.socialManager(self, onTotalUnreadCountChanged: count)
        } fail: { code, desc in
            print("[SocialManager]", "getTotalUnreadMessageCount failed: \(code) \(desc ?? "")")
        }
    }

    func stopObservingUnreadCount() {
        V2TIMManager.sharedInstance().removeConversationListener(listener: conversationListener)
    }

    fileprivate func notifyUnreadCountChanged(_ count: UInt64) {
        unreadCountDelegate?.socialManager(self, onTotalUnreadCountChanged: count)
    }

    // MARK: - Call Timer

    private func observeCallState() {
        CallStore.shared.callEventPublisher
            .receive(on: RunLoop.main)
            .sink { [weak self] event in
                guard let self = self else { return }
                if case .onCallEnded = event {
                    self.resetTimerState()
                }
            }
            .store(in: &cancellableSet)

        CallStore.shared.state
            .subscribe(StatePublisherSelector(keyPath: \CallState.activeCall))
            .receive(on: RunLoop.main)
            .sink { [weak self] activeCall in
                self?.handleActiveCallChanged(activeCall)
            }
            .store(in: &cancellableSet)
    }

    private func handleActiveCallChanged(_ activeCall: CallInfo) {
        guard !activeCall.callId.isEmpty else {
            resetTimerState()
            return
        }
        let elapsed = Int(activeCall.duration)
        guard elapsed > 0 else { return }

        if elapsed >= Self.kMaxCallDurationSeconds {
            callTimerDelegate?.socialManagerOnCallTimeout(self)
            return
        }
        if elapsed >= Self.kTimeoutWarningThresholdSeconds, !hasShownWarning {
            hasShownWarning = true
            let remaining = Self.kMaxCallDurationSeconds - elapsed
            callTimerDelegate?.socialManager(self, onTimeoutWarning: remaining)
        }
    }

    private func resetTimerState() {
        hasShownWarning = false
    }
}

// MARK: - V2TIMConversationListener

/// The ObjC-based IMSDK protocol requires the callback to live on a dedicated class.
private class ConversationListener: NSObject, V2TIMConversationListener {

    private weak var manager: SocialManager?

    init(manager: SocialManager) {
        self.manager = manager
        super.init()
    }

    func onTotalUnreadMessageCountChanged(totalUnreadCount: UInt64) {
        manager?.notifyUnreadCountChanged(totalUnreadCount)
    }
}
