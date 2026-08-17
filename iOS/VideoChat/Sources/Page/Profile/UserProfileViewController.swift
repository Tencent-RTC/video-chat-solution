//
//  UserProfileViewController.swift
//  VideoChat
//
//  Copyright © 2026 Tencent. All rights reserved.
//

import AtomicXCore
import Combine
import ImSDK_Plus
import SnapKit
import UIKit

/// User profile page with an immersive cover, profile card, moments grid and action bar.
public class UserProfileViewController: UIViewController {

    private static let kBottomBarReservedHeight: CGFloat = 90
    private static let kMomentsPhotoCount = 6

    /// Also keeps the back button clear of the system swipe-back area near the screen edge.
    private static let kBackButtonMargin: CGFloat = 20

    private let userID: String

    private let coverView = ProfileCoverView()
    private let scrollView = UIScrollView()
    private let contentStack = UIStackView()
    private let userInfoView = UserInfoView()
    private let momentsView = UserProfileMomentsView()
    private let bottomBarView = UserProfileBottomView()
    private let backButton = BackButton()

    private var userFullInfo: V2TIMUserFullInfo?
    private var cancellableSet = Set<AnyCancellable>()

    public init(userID: String) {
        self.userID = userID
        super.init(nibName: nil, bundle: nil)
    }

    required public init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    deinit {
        cancellableSet.removeAll()
        print("[UserProfileViewController] deinit")
    }

    override public func viewDidLoad() {
        super.viewDidLoad()
        constructViewHierarchy()
        activateConstraints()
        setupStyles()
        setupBindings()
        loadData()
    }

    override public func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        // The page is immersive and draws its own back button. Do not touch
        // `interactivePopGestureRecognizer` here, see `RootNavigationController`.
        navigationController?.setNavigationBarHidden(true, animated: animated)
    }

    // MARK: - Setup

    private func constructViewHierarchy() {
        view.addSubview(coverView)
        view.addSubview(scrollView)
        scrollView.addSubview(contentStack)
        contentStack.addArrangedSubview(makeTopSpacer())
        contentStack.addArrangedSubview(userInfoView)
        contentStack.addArrangedSubview(momentsView)
        contentStack.addArrangedSubview(makeBottomSpacer())
        view.addSubview(bottomBarView)
        view.addSubview(backButton)
    }

    private func activateConstraints() {
        coverView.snp.makeConstraints { make in
            make.top.leading.trailing.equalToSuperview()
            make.height.equalTo(ProfileCoverView.kDefaultHeight)
        }
        scrollView.snp.makeConstraints { make in
            make.top.leading.trailing.equalToSuperview()
            make.bottom.equalToSuperview().offset(-Self.kBottomBarReservedHeight)
        }
        contentStack.snp.makeConstraints { make in
            make.top.bottom.equalToSuperview()
            make.leading.trailing.equalToSuperview().inset(16)
            make.width.equalTo(scrollView).offset(-32)
        }
        bottomBarView.snp.makeConstraints { make in
            make.leading.trailing.bottom.equalToSuperview()
        }
        backButton.snp.makeConstraints { make in
            make.top.equalTo(view.safeAreaLayoutGuide.snp.top).offset(8)
            make.leading.equalToSuperview().offset(Self.kBackButtonMargin)
        }
    }

    private func setupStyles() {
        view.backgroundColor = Theme.bgPageLight
        scrollView.showsVerticalScrollIndicator = false
        // The avatar overhangs the top of the card, so subviews must not be clipped.
        scrollView.clipsToBounds = false

        contentStack.axis = .vertical
        contentStack.alignment = .fill
        contentStack.spacing = 0
        contentStack.setCustomSpacing(12, after: userInfoView)
    }

    private func setupBindings() {
        backButton.onTapped = { [weak self] in
            self?.goBack()
        }
        bottomBarView.onChatTapped = { [weak self] in
            self?.handleChat()
        }
        bottomBarView.onCallTapped = { [weak self] in
            self?.handleVideoCall()
        }
        bottomBarView.onFollowTapped = { [weak self] in
            self?.handleToggleFollow()
        }

        UserInfoStore.shared.selfFollowingUsers
            .receive(on: RunLoop.main)
            .sink { [weak self] followingIDs in
                guard let self = self else { return }
                self.bottomBarView.setFollowed(followingIDs.contains(self.userID))
            }
            .store(in: &cancellableSet)
    }

    private func makeTopSpacer() -> UIView {
        let spacer = UIView()
        let avatarOverhang: CGFloat = 68 / 3
        let height = max(UIScreen.main.bounds.height / 4 - avatarOverhang, 0)
        spacer.snp.makeConstraints { make in
            make.height.equalTo(height)
        }
        return spacer
    }

    private func makeBottomSpacer() -> UIView {
        let spacer = UIView()
        spacer.snp.makeConstraints { make in
            make.height.equalTo(24)
        }
        return spacer
    }

    // MARK: - Data

    private func loadData() {
        UserInfoStore.shared.getUserProfile(userID, onResult: { [weak self] info in
            DispatchQueue.main.async {
                guard let self = self, let info = info else { return }
                self.userFullInfo = info
                self.coverView.setCoverURL(info.faceURL)
                self.userInfoView.bind(Self.convertToUserProfile(info), showSignature: true)
                self.momentsView.loadPhotos(Array(repeating: info.faceURL, count: Self.kMomentsPhotoCount))
            }
        }, onError: {
            print("[UserProfile] getUserProfile failed")
        })

        UserInfoStore.shared.getUserFollowInfo(userID, onSuccess: { [weak self] followingCount, followersCount in
            DispatchQueue.main.async {
                self?.userInfoView.setStats(following: followingCount, followers: followersCount, likes: 0)
            }
        }, onError: {
            print("[UserProfile] getUserFollowInfo failed")
        })
    }

    private static func convertToUserProfile(_ info: V2TIMUserFullInfo) -> UserProfile {
        var profile = UserProfile(userID: info.userID ?? "",
                                  nickname: info.nickName,
                                  avatarURL: info.faceURL)
        profile.selfSignature = info.selfSignature
        profile.birthday = info.birthday
        profile.gender = Gender.fromV2TIMGender(info.gender)
        return profile
    }

    // MARK: - Actions

    /// The page may be pushed from the meet page or presented as the root of a modal container.
    /// In the latter case `popViewController` is a silent no-op, so fall back to dismissal.
    private func goBack() {
        if let navigationController = navigationController, navigationController.viewControllers.count > 1 {
            navigationController.popViewController(animated: true)
            return
        }
        dismiss(animated: true)
    }

    private func handleChat() {
        ChatRouter.openC2CChat(from: self, userID: userID, title: userFullInfo?.nickName)
    }

    private func handleVideoCall() {
        VideoCallStore.shared.calls(userIDs: [userID], mediaType: .video, params: nil) { result in
            if case let .failure(error) = result {
                print("[UserProfile] call failed, code=\(error.code) message=\(error.message)")
                VideoChatToast.show("\(error.message)")
            }
        }
    }

    private func handleToggleFollow() {
        let userIDs = [userID]
        if UserInfoStore.shared.isFollowing(userID) {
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
