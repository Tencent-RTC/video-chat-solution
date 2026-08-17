//
//  InviteeInfoView.swift
//  VideoChat
//
//  Copyright © 2026 Tencent. All rights reserved.
//

import AtomicXCore
import Combine
import SnapKit
import UIKit

/// Capsule in the call page's top-left corner: remote avatar, follow button and call timer.
/// The follow state is driven one-way by ``UserInfoStore``.
class InviteeInfoView: UIView {

    private static let kCapsuleHeight: CGFloat = 40
    private static let kAvatarSize: CGFloat = 32
    private static let kPadding: CGFloat = 4

    private static let kFollowButtonCornerRadius: CGFloat = 8

    private let capsuleView = UIView()
    private let contentStack = UIStackView()
    private let avatarView = AvatarView()
    private let followButton = UIButton(type: .system)
    private let timerView = TimerView()

    private var remoteUserID = ""
    private var isFollowed = false
    private var cancellableSet = Set<AnyCancellable>()

    override init(frame: CGRect) {
        super.init(frame: frame)
        setupViews()
        setupStyles()
        setupConstraints()
        setupBindings()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    deinit {
        cancellableSet.removeAll()
        print("[InviteeInfoView] deinit")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        capsuleView.layer.cornerRadius = Self.kCapsuleHeight / 2
        followButton.layer.cornerRadius = Self.kFollowButtonCornerRadius
    }

    // MARK: - Setup

    private func setupViews() {
        addSubview(capsuleView)
        capsuleView.addSubview(contentStack)
        contentStack.addArrangedSubview(avatarView)
        contentStack.addArrangedSubview(followButton)
        contentStack.addArrangedSubview(timerView)
    }

    private func setupStyles() {
        backgroundColor = .clear

        // A translucent dark fill keeps the text readable over the video.
        capsuleView.backgroundColor = Theme.bgOverlayDark
        capsuleView.clipsToBounds = true

        contentStack.axis = .horizontal
        contentStack.alignment = .center
        contentStack.spacing = 6

        followButton.titleLabel?.font = .systemFont(ofSize: 12, weight: .medium)
        followButton.setTitleColor(Theme.textWhite, for: .normal)
        followButton.backgroundColor = Theme.bgTagFrosted
        followButton.clipsToBounds = true
        followButton.contentEdgeInsets = UIEdgeInsets(top: 4, left: 10, bottom: 4, right: 10)

        timerView.font = .systemFont(ofSize: 13, weight: .medium)
        timerView.textColor = Theme.textWhite
        // A subscription reveals the duration on connect.
        timerView.isHidden = true
    }

    private func setupConstraints() {
        capsuleView.snp.makeConstraints { make in
            make.leading.top.bottom.equalToSuperview()
            make.height.equalTo(Self.kCapsuleHeight)
            // The capsule hugs its content, so only cap it at the superview's width.
            make.trailing.lessThanOrEqualToSuperview()
        }
        contentStack.snp.makeConstraints { make in
            make.edges.equalToSuperview().inset(UIEdgeInsets(top: Self.kPadding,
                                                             left: Self.kPadding,
                                                             bottom: Self.kPadding,
                                                             right: 10))
        }
        avatarView.snp.makeConstraints { make in
            make.width.height.equalTo(Self.kAvatarSize)
        }
    }

    private func setupBindings() {
        followButton.addTarget(self, action: #selector(onFollowTapped), for: .touchUpInside)

        // The remote participant is the first entry that is not the local user.
        CallStore.shared.state
            .subscribe(StatePublisherSelector(keyPath: \CallState.allParticipants))
            .receive(on: RunLoop.main)
            .sink { [weak self] participants in
                self?.updateRemoteParticipant(participants)
            }
            .store(in: &cancellableSet)

        UserInfoStore.shared.selfFollowingUsers
            .receive(on: RunLoop.main)
            .sink { [weak self] followingIDs in
                guard let self = self, !self.remoteUserID.isEmpty else { return }
                self.applyFollowState(followingIDs.contains(self.remoteUserID))
            }
            .store(in: &cancellableSet)

        // Hiding the timer keeps the capsule narrow while waiting.
        CallStore.shared.state
            .subscribe(StatePublisherSelector(keyPath: \CallState.selfInfo))
            .receive(on: RunLoop.main)
            .sink { [weak self] selfInfo in
                self?.timerView.isHidden = (selfInfo.status != .accept)
            }
            .store(in: &cancellableSet)
    }

    // MARK: - Private

    private func updateRemoteParticipant(_ participants: [CallParticipantInfo]) {
        let selfID = CallStore.shared.state.value.selfInfo.id
        guard let remote = participants.first(where: { $0.id != selfID }) else { return }
        remoteUserID = remote.id
        avatarView.loadAvatar(remote.avatarURL)
        applyFollowState(UserInfoStore.shared.isFollowing(remote.id))
    }

    private func applyFollowState(_ followed: Bool) {
        isFollowed = followed
        let key = followed ? "videochat_followed" : "videochat_follow"
        followButton.setTitle(VideoChatLocalized(key), for: .normal)
        followButton.backgroundColor = followed
        ? Theme.accentColor
        : Theme.bgTagFrosted
    }

    @objc
    private func onFollowTapped() {
        guard !remoteUserID.isEmpty else { return }
        let userIDs = [remoteUserID]
        if isFollowed {
            UserInfoStore.shared.unfollowUsers(userIDs, onError: {
                DispatchQueue.main.async {
                    VideoChatToast.show(VideoChatLocalized("videochat_unfollow_failed"))
                }
            })
        } else {
            UserInfoStore.shared.followUsers(userIDs, onError: {
                DispatchQueue.main.async {
                    VideoChatToast.show(VideoChatLocalized("videochat_follow_failed"))
                }
            })
        }
    }
}
