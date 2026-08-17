//
//  SettingsViewController.swift
//  VideoChat
//
//  Copyright © 2026 Tencent. All rights reserved.
//

import AtomicXCore
import Combine
import RTCRoomEngine
import SnapKit
import TUICore
import UIKit

/// Settings page shown under the "mine" tab.
public class SettingsViewController: UIViewController {

    private static let kOnlineStatusKey = "videochat_settings.online_status_enabled"

    private static let kTopSpacerHeight: CGFloat = 220

    /// Injected by the app layer to return to login.
    public var onLogoutRequested: (() -> Void)?

    private let backgroundView = BackgroundView()
    private let coverView = ProfileCoverView()
    private let scrollView = UIScrollView()
    private let contentStack = UIStackView()
    private let userInfoView = UserInfoView()
    private var cancellableSet = Set<AnyCancellable>()

    private var lastFollowingCount = 0
    private var lastFollowersCount = 0

    override public func viewDidLoad() {
        super.viewDidLoad()
        constructViewHierarchy()
        activateConstraints()
        setupStyles()
        setupRows()
        setupBindings()
    }

    deinit {
        cancellableSet.removeAll()
        print("[SettingsViewController] deinit")
    }

    override public func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        // The page uses an immersive cover layout.
        navigationController?.setNavigationBarHidden(true, animated: animated)
    }

    // MARK: - Setup

    private func constructViewHierarchy() {
        view.addSubview(backgroundView)
        view.addSubview(coverView)
        view.addSubview(scrollView)
        scrollView.addSubview(contentStack)
        contentStack.addArrangedSubview(makeTopSpacer())
        contentStack.addArrangedSubview(userInfoView)
    }

    private func activateConstraints() {
        backgroundView.snp.makeConstraints { make in
            make.edges.equalToSuperview()
        }
        coverView.snp.makeConstraints { make in
            make.top.leading.trailing.equalToSuperview()
            make.height.equalTo(ProfileCoverView.kDefaultHeight)
        }
        scrollView.snp.makeConstraints { make in
            make.top.equalTo(view.safeAreaLayoutGuide.snp.top)
            make.leading.trailing.equalToSuperview()
            make.bottom.equalTo(view.safeAreaLayoutGuide)
        }
        contentStack.snp.makeConstraints { make in
            make.edges.equalToSuperview().inset(UIEdgeInsets(top: 0, left: 16, bottom: 16, right: 16))
            make.width.equalTo(scrollView).offset(-32)
        }
    }

    private func setupStyles() {
        view.backgroundColor = .clear
        scrollView.showsVerticalScrollIndicator = false
        // The avatar overhangs the top of the info card, so subviews must not be clipped.
        scrollView.clipsToBounds = false
        contentStack.axis = .vertical
        contentStack.spacing = 10
        contentStack.alignment = .fill
        contentStack.setCustomSpacing(16, after: userInfoView)
    }

    private func setupRows() {
        let isOnlineStatusOn = UserDefaults.standard.bool(forKey: Self.kOnlineStatusKey)

        let onlineRow = SettingsRowBuilder.makeSwitchRow(
            title: VideoChatLocalized("videochat_online_status"),
            systemImage: "circle.fill",
            iconColor: Theme.bgOnlineGreen,
            isOn: isOnlineStatusOn) { isOn in
                UserDefaults.standard.set(isOn, forKey: Self.kOnlineStatusKey)
            }

        let voiceRow = SettingsRowBuilder.makeNavigationRow(
            title: VideoChatLocalized("videochat_voice_changer"),
            systemImage: "waveform",
            iconColor: Theme.accentColor) {
                VideoChatToast.show(VideoChatLocalized("videochat_wip_toast"))
            }

        let beautyRow = SettingsRowBuilder.makeNavigationRow(
            title: VideoChatLocalized("videochat_beauty"),
            systemImage: "wand.and.stars",
            iconColor: Theme.accentColor) { [weak self] in
                self?.openBeautyPage()
            }

        let giftRow = SettingsRowBuilder.makeNavigationRow(
            title: VideoChatLocalized("videochat_my_gifts"),
            systemImage: "gift",
            iconColor: Theme.accentColor) {
                VideoChatToast.show(VideoChatLocalized("videochat_wip_toast"))
            }

        let groupedCard = SettingsRowBuilder.makeGroupedCard(rows: [onlineRow, voiceRow, beautyRow, giftRow])
        contentStack.addArrangedSubview(groupedCard)

        let spacer = UIView()
        spacer.snp.makeConstraints { make in
            make.height.equalTo(12)
        }
        contentStack.addArrangedSubview(spacer)

        contentStack.addArrangedSubview(
            SettingsRowBuilder.makeDangerRow(title: VideoChatLocalized("videochat_logout_title")) { [weak self] in
                self?.handleLogout()
            })
    }

    private func setupBindings() {
        LoginStore.shared.state
            .subscribe(StatePublisherSelector(keyPath: \LoginState.loginUserInfo))
            .receive(on: RunLoop.main)
            .sink { [weak self] userProfile in
                guard let profile = userProfile else { return }
                self?.coverView.setCoverURL(profile.avatarURL)
                self?.userInfoView.bind(profile, showSignature: true)
            }
            .store(in: &cancellableSet)

        UserInfoStore.shared.selfFollowingUsers
            .receive(on: RunLoop.main)
            .sink { [weak self] following in
                self?.updateStats(followingCount: following.count)
            }
            .store(in: &cancellableSet)

        UserInfoStore.shared.selfFollowers
            .receive(on: RunLoop.main)
            .sink { [weak self] followers in
                self?.updateStats(followersCount: followers.count)
            }
            .store(in: &cancellableSet)
    }

    // MARK: - Private

    private func makeTopSpacer() -> UIView {
        let spacer = UIView()
        spacer.snp.makeConstraints { make in
            make.height.equalTo(Self.kTopSpacerHeight)
        }
        return spacer
    }

    private func openBeautyPage() {
        guard BeautyIntegration.isSupportTEBeauty() else {
            VideoChatToast.show(VideoChatLocalized("videochat_beauty_unavailable"))
            return
        }
        let beautyViewController = BeautyViewController()
        beautyViewController.hidesBottomBarWhenPushed = true
        navigationController?.pushViewController(beautyViewController, animated: true)
    }

    /// The two counts arrive from separate subscriptions, so each is cached and the row is
    /// rebuilt from both.
    private func updateStats(followingCount: Int? = nil, followersCount: Int? = nil) {
        if let followingCount = followingCount {
            lastFollowingCount = followingCount
        }
        if let followersCount = followersCount {
            lastFollowersCount = followersCount
        }
        userInfoView.setStats(following: lastFollowingCount, followers: lastFollowersCount, likes: 0)
    }

    private func handleLogout() {
        LoginStore.shared.logout { [weak self] result in
            DispatchQueue.main.async {
                switch result {
                case .success:
                    VideoChatKit.shared.reset()
                    self?.teardownEngine()
                    self?.onLogoutRequested?()
                case let .failure(error):
                    VideoChatToast.show(VideoChatLocalized("videochat_logout_failed") + ": \(error.code) \(error.message)")
                }
            }
        }
    }

    private func teardownEngine() {
        TUILogin.logout {
            print("[Settings] TUILogin logout success")
        } fail: { code, message in
            print("[Settings] TUILogin logout failed: \(code) \(message ?? "")")
        }
        TUICallEngine.destroyInstance()
    }
}
