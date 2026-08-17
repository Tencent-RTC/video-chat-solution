//
//  UserInfoStore.swift
//  VideoChat
//
//  Copyright © 2026 Tencent. All rights reserved.
//

import AtomicXCore
import Combine
import Foundation
import ImSDK_Plus

public final class UserInfoStore {

    public static let shared = UserInfoStore()

    private let selfFollowingUsersSubject = CurrentValueSubject<[String], Never>([])
    private let selfFollowersSubject = CurrentValueSubject<[String], Never>([])

    public var selfFollowingUsers: AnyPublisher<[String], Never> {
        return selfFollowingUsersSubject.eraseToAnyPublisher()
    }

    public var selfFollowers: AnyPublisher<[String], Never> {
        return selfFollowersSubject.eraseToAnyPublisher()
    }

    private var selfUserID = ""
    private var cancellableSet = Set<AnyCancellable>()
    private lazy var friendshipListener = FriendshipListener(store: self)

    private init() {
        observeLoginState()
    }

    deinit {
        cancellableSet.removeAll()
        V2TIMManager.sharedInstance().removeFriendListener(listener: friendshipListener)
        print("[UserInfoStore] deinit")
    }

    public func isFollowing(_ userID: String) -> Bool {
        return selfFollowingUsersSubject.value.contains(userID)
    }

    public func getUserProfile(_ userID: String,
                               onResult: @escaping (V2TIMUserFullInfo?) -> Void,
                               onError: (() -> Void)? = nil) {
        guard !userID.isEmpty else {
            onError?()
            return
        }
        V2TIMManager.sharedInstance().getUsersInfo([userID], succ: { userInfoList in
            onResult((userInfoList ?? []).first)
        }, fail: { code, message in
            print("[UserInfoStore]", "getUserProfile failed, code=\(code) message=\(message ?? "")")
            onError?()
        })
    }

    public func getUserFollowInfo(_ userID: String,
                                  onSuccess: @escaping (_ followingCount: Int, _ followersCount: Int) -> Void,
                                  onError: (() -> Void)? = nil) {
        guard !userID.isEmpty else {
            onError?()
            return
        }
        V2TIMManager.sharedInstance().getUserFollowInfo(userIDList: [userID], succ: { resultList in
            guard let info = (resultList ?? []).first(where: { $0.userID == userID }) else {
                onError?()
                return
            }
            onSuccess(Int(info.followingCount), Int(info.followersCount))
        }, fail: { code, message in
            print("[UserInfoStore]", "getUserFollowInfo failed, code=\(code) message=\(message ?? "")")
            onError?()
        })
    }

    public func followUsers(_ userIDs: [String], onSuccess: (() -> Void)? = nil, onError: (() -> Void)? = nil) {
        V2TIMManager.sharedInstance().followUser(userIDList: userIDs, succ: { _ in
            onSuccess?()
        }, fail: { code, message in
            print("[UserInfoStore]", "followUser failed, code=\(code) message=\(message ?? "")")
            onError?()
        })
    }

    public func unfollowUsers(_ userIDs: [String], onSuccess: (() -> Void)? = nil, onError: (() -> Void)? = nil) {
        V2TIMManager.sharedInstance().unfollowUser(userIDList: userIDs, succ: { _ in
            onSuccess?()
        }, fail: { code, message in
            print("[UserInfoStore]", "unfollowUser failed, code=\(code) message=\(message ?? "")")
            onError?()
        })
    }

    public func userLabels(for userInfo: V2TIMUserFullInfo) -> [String] {
        let genderLabel: String
        switch userInfo.gender {
        case .GENDER_MALE:
            genderLabel = VideoChatLocalized("videochat_gender_male")
        case .GENDER_FEMALE:
            genderLabel = VideoChatLocalized("videochat_gender_female")
        default:
            genderLabel = VideoChatLocalized("videochat_gender_secret")
        }
        return [genderLabel, "\(userInfo.birthday)"]
    }

    // MARK: - Private

    private func observeLoginState() {
        LoginStore.shared.state
            .subscribe(StatePublisherSelector(keyPath: \LoginState.loginUserInfo))
            .receive(on: RunLoop.main)
            .sink { [weak self] userProfile in
                guard let self = self, let userID = userProfile?.userID, !userID.isEmpty else { return }
                guard userID != self.selfUserID else { return }
                self.selfUserID = userID
                self.selfFollowingUsersSubject.send([])
                self.selfFollowersSubject.send([])
                self.fetchFollowingIDs(cursor: nil)
                self.fetchFollowerIDs(cursor: nil)
                V2TIMManager.sharedInstance().addFriendListener(listener: self.friendshipListener)
            }
            .store(in: &cancellableSet)
    }

    private func fetchFollowingIDs(cursor: String?) {
        V2TIMManager.sharedInstance().getMyFollowingList(
            nextCursor: cursor,
            succ: { [weak self] nextCursor, userInfoList in
                guard let self = self else { return }
                let ids = (userInfoList ?? []).compactMap { $0.userID }
                self.appendFollowingIDs(ids)
                if let nextCursor = nextCursor, !nextCursor.isEmpty {
                    self.fetchFollowingIDs(cursor: nextCursor)
                }
            },
            fail: { code, message in
                print("[UserInfoStore]", "getMyFollowingList failed, code=\(code) message=\(message ?? "")")
            })
    }

    private func fetchFollowerIDs(cursor: String?) {
        V2TIMManager.sharedInstance().getMyFollowersList(
            nextCursor: cursor,
            succ: { [weak self] nextCursor, userInfoList in
                guard let self = self else { return }
                let ids = (userInfoList ?? []).compactMap { $0.userID }
                self.appendFollowerIDs(ids)
                if let nextCursor = nextCursor, !nextCursor.isEmpty {
                    self.fetchFollowerIDs(cursor: nextCursor)
                }
            },
            fail: { code, message in
                print("[UserInfoStore]", "getMyFollowersList failed, code=\(code) message=\(message ?? "")")
            })
    }

    private func appendFollowingIDs(_ ids: [String]) {
        var current = selfFollowingUsersSubject.value
        for id in ids where !current.contains(id) {
            current.append(id)
        }
        selfFollowingUsersSubject.send(current)
    }

    private func appendFollowerIDs(_ ids: [String]) {
        var current = selfFollowersSubject.value
        for id in ids where !current.contains(id) {
            current.append(id)
        }
        selfFollowersSubject.send(current)
    }

    fileprivate func applyFollowingChange(userInfoList: [V2TIMUserFullInfo], isAdd: Bool) {
        var current = selfFollowingUsersSubject.value
        for info in userInfoList {
            guard let userID = info.userID else { continue }
            if isAdd {
                if !current.contains(userID) { current.append(userID) }
            } else {
                current.removeAll { $0 == userID }
            }
        }
        selfFollowingUsersSubject.send(current)
    }

    fileprivate func applyFollowerChange(userInfoList: [V2TIMUserFullInfo], isAdd: Bool) {
        var current = selfFollowersSubject.value
        for info in userInfoList {
            guard let userID = info.userID else { continue }
            if isAdd {
                if !current.contains(userID) { current.append(userID) }
            } else {
                current.removeAll { $0 == userID }
            }
        }
        selfFollowersSubject.send(current)
    }
}

// MARK: - V2TIMFriendshipListener

private class FriendshipListener: NSObject, V2TIMFriendshipListener {

    private weak var store: UserInfoStore?

    init(store: UserInfoStore) {
        self.store = store
        super.init()
    }

    func onMyFollowingListChanged(userInfoList: [V2TIMUserFullInfo], isAdd: Bool) {
        guard !userInfoList.isEmpty else { return }
        store?.applyFollowingChange(userInfoList: userInfoList, isAdd: isAdd)
    }

    func onMyFollowersListChanged(userInfoList: [V2TIMUserFullInfo], isAdd: Bool) {
        guard !userInfoList.isEmpty else { return }
        store?.applyFollowerChange(userInfoList: userInfoList, isAdd: isAdd)
    }
}
