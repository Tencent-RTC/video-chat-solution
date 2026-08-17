//
//  MeetPageViewController.swift
//  App
//
//  Copyright © 2026 Tencent. All rights reserved.
//

import ImSDK_Plus
import SnapKit
import TUICore
import UIKit
import VideoChat

/// Meet page hosting the "nearby" and "following" sub-tabs.
class MeetPageViewController: UIViewController {

    private enum PageTag: String, CaseIterable {
        case nearby
        case follow

        var title: String {
            switch self {
            case .nearby: return AppLocalized("app_page_nearby")
            case .follow: return AppLocalized("app_page_follow")
            }
        }
    }

    private let socialManager: SocialManager
    private let backgroundView = BackgroundView()
    private let segmentedControl = UISegmentedControl(items: PageTag.allCases.map { $0.title })
    private let layoutToggleButton = UIButton(type: .system)
    private let meetView = MeetView()
    private var currentPage: PageTag = .nearby

    private var isCardLayout = false

    init(socialManager: SocialManager) {
        self.socialManager = socialManager
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        constructViewHierarchy()
        activateConstraints()
        setupStyles()
        setupBindings()
        loadPageData(for: currentPage)
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.setNavigationBarHidden(true, animated: animated)
    }

    // MARK: - Setup

    private func constructViewHierarchy() {
        view.addSubview(backgroundView)
        view.addSubview(segmentedControl)
        view.addSubview(layoutToggleButton)
        view.addSubview(meetView)
    }

    private func activateConstraints() {
        backgroundView.snp.makeConstraints { make in
            make.edges.equalToSuperview()
        }
        segmentedControl.snp.makeConstraints { make in
            make.top.equalTo(view.safeAreaLayoutGuide.snp.top).offset(8)
            make.leading.equalToSuperview().offset(16)
            make.trailing.equalTo(layoutToggleButton.snp.leading).offset(-12)
            make.height.equalTo(34)
        }
        layoutToggleButton.snp.makeConstraints { make in
            make.centerY.equalTo(segmentedControl)
            make.trailing.equalToSuperview().offset(-16)
            make.width.height.equalTo(38)
        }
        meetView.snp.makeConstraints { make in
            make.top.equalTo(segmentedControl.snp.bottom).offset(8)
            make.leading.trailing.bottom.equalToSuperview()
        }
    }

    private func setupStyles() {
        segmentedControl.selectedSegmentIndex = 0
        segmentedControl.selectedSegmentTintColor = Theme.accentColor
        segmentedControl.setTitleTextAttributes([.foregroundColor: Theme.textWhite], for: .selected)
        segmentedControl.setTitleTextAttributes([.foregroundColor: Theme.textSecondary], for: .normal)

        layoutToggleButton.tintColor = Theme.accentColor
        applyLayoutTemplate()
    }

    private func setupBindings() {
        meetView.delegate = self
        segmentedControl.addTarget(self, action: #selector(onPageChanged), for: .valueChanged)
        layoutToggleButton.addTarget(self, action: #selector(onLayoutToggleTapped), for: .touchUpInside)
    }

    // MARK: - Actions

    @objc
    private func onLayoutToggleTapped() {
        isCardLayout = !isCardLayout
        applyLayoutTemplate()
    }

    @objc
    private func onPageChanged() {
        guard let page = PageTag.allCases[safe: segmentedControl.selectedSegmentIndex] else { return }
        currentPage = page
        meetView.setPageUsers([], hasMore: false)
        loadPageData(for: page)
    }

    // MARK: - Private

    private func applyLayoutTemplate() {
        let iconName = isCardLayout ? "square.grid.2x2" : "line.3.horizontal"
        let config = UIImage.SymbolConfiguration(pointSize: 22, weight: .medium)
        layoutToggleButton.setImage(UIImage(systemName: iconName, withConfiguration: config), for: .normal)
        meetView.setLayoutTemplate(isCardLayout ? .grid : .list)
    }

    private func loadPageData(for page: PageTag) {
        let handler: ([V2TIMUserFullInfo]) -> Void = { [weak self] users in
            DispatchQueue.main.async {
                guard let self = self, self.currentPage == page else { return }
                // The sample data set is fixed and unpaged.
                self.meetView.setPageUsers(users, hasMore: false)
            }
        }
        switch page {
        case .nearby:
            socialManager.fetchNearbyUsers(completion: handler)
        case .follow:
            socialManager.fetchFollowingList(completion: handler)
        }
    }
}

// MARK: - MeetViewDelegate

extension MeetPageViewController: MeetViewDelegate {

    func meetViewDidRequestRefresh(_ meetView: MeetView) {
        loadPageData(for: currentPage)
    }

    func meetViewDidRequestLoadMore(_ meetView: MeetView) {
        // The sample data set is unpaged.
    }

    func meetView(_ meetView: MeetView, didSelectUser userID: String) {
        let profileViewController = UserProfileViewController(userID: userID)
        // The profile page is full screen, so the tab bar has to go.
        profileViewController.hidesBottomBarWhenPushed = true
        navigationController?.pushViewController(profileViewController, animated: true)
    }

    func meetView(_ meetView: MeetView, didRequestChatWith userID: String) {
        ChatRouter.openC2CChat(from: self, userID: userID, title: nil)
    }

    func meetView(_ meetView: MeetView, didRequestVideoCallWith userID: String) {
        VideoCallStore.shared.calls(userIDs: [userID], mediaType: .video, params: nil) { result in
            if case let .failure(error) = result {
                VideoChatToast.show(AppLocalized("app_call_failed") + ": \(error.code) \(error.message)")
            }
        }
    }
}

// MARK: - Collection Safe Subscript

private extension Array {

    subscript(safe index: Int) -> Element? {
        return indices.contains(index) ? self[index] : nil
    }
}
