//
//  MeetView.swift
//  VideoChat
//
//  Copyright © 2026 Tencent. All rights reserved.
//

import Combine
import ImSDK_Plus
import SnapKit
import UIKit

/// Callbacks raised by ``MeetView``. The view owns no navigation: it reports intent and the
/// hosting view controller decides where to go.
public protocol MeetViewDelegate: AnyObject {
    func meetViewDidRequestRefresh(_ meetView: MeetView)
    func meetViewDidRequestLoadMore(_ meetView: MeetView)
    func meetView(_ meetView: MeetView, didSelectUser userID: String)
    func meetView(_ meetView: MeetView, didRequestChatWith userID: String)
    func meetView(_ meetView: MeetView, didRequestVideoCallWith userID: String)
}

/// User list for the 1v1 social lobby, switchable between a single-column list and a
/// two-column card grid. Stateless with respect to paging: hand it a full data snapshot
/// through ``setPageUsers(_:hasMore:)``.
public class MeetView: UIView {

    public enum Template {
        case list
        case grid
    }

    /// How long to wait before giving up on a refresh and hiding the spinner.
    private static let kLoadingTimeout: TimeInterval = 15.0

    /// Height-to-width ratio of a grid card.
    private static let kCardAspectRatio: CGFloat = 1.34

    public weak var delegate: MeetViewDelegate?

    private lazy var collectionView = makeCollectionView()
    private let refreshControl = UIRefreshControl()
    private let emptyLabel = UILabel()

    private var users: [V2TIMUserFullInfo] = []
    private var currentTemplate: Template = .list
    private var isLoadingMore = false
    private var hasMore = true
    private var loadingTimeoutTimer: Timer?
    private var cancellableSet = Set<AnyCancellable>()

    override public init(frame: CGRect) {
        super.init(frame: frame)
        setupViews()
        setupStyles()
        setupConstraints()
        setupBindings()
        VideoChatDataReporter.reportMetrics(.meetPage)
    }

    required public init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    deinit {
        loadingTimeoutTimer?.invalidate()
    }

    public func setLayoutTemplate(_ template: Template) {
        guard currentTemplate != template else { return }
        currentTemplate = template
        collectionView.collectionViewLayout = makeLayout(for: template)
        collectionView.reloadData()
    }

    public func setPageUsers(_ users: [V2TIMUserFullInfo], hasMore: Bool) {
        cancelLoadingTimeout()
        self.hasMore = hasMore
        isLoadingMore = false
        refreshControl.endRefreshing()
        self.users = users
        collectionView.reloadData()
        updateEmptyState()
    }

    // MARK: - Setup

    private func setupViews() {
        addSubview(collectionView)
        addSubview(emptyLabel)
    }

    private func setupStyles() {
        backgroundColor = .clear

        emptyLabel.text = VideoChatLocalized("videochat_meet_empty")
        emptyLabel.textColor = Theme.textHint
        emptyLabel.font = .systemFont(ofSize: 15)
        emptyLabel.textAlignment = .center
        emptyLabel.isHidden = true

        refreshControl.tintColor = Theme.accentColor
    }

    private func setupConstraints() {
        collectionView.snp.makeConstraints { make in
            make.edges.equalToSuperview()
        }
        emptyLabel.snp.makeConstraints { make in
            make.center.equalToSuperview()
            make.leading.trailing.equalToSuperview().inset(32)
        }
    }

    private func setupBindings() {
        refreshControl.addTarget(self, action: #selector(onPullToRefresh), for: .valueChanged)

        UserInfoStore.shared.selfFollowingUsers
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                self?.collectionView.reloadData()
            }
            .store(in: &cancellableSet)
    }

    // MARK: - Private

    private func makeCollectionView() -> UICollectionView {
        let view = UICollectionView(frame: .zero, collectionViewLayout: makeLayout(for: .list))
        view.backgroundColor = .clear
        view.alwaysBounceVertical = true
        view.showsVerticalScrollIndicator = false
        // `.always` so the safe area and the bottom inset add up, keeping the last row
        // clear of the tab bar.
        view.contentInsetAdjustmentBehavior = .always
        view.contentInset = UIEdgeInsets(top: 8, left: 0, bottom: 16, right: 0)
        view.dataSource = self
        view.delegate = self
        view.register(MeetUserListCell.self, forCellWithReuseIdentifier: MeetUserListCell.reuseIdentifier)
        view.register(MeetUserCardCell.self, forCellWithReuseIdentifier: MeetUserCardCell.reuseIdentifier)
        view.refreshControl = refreshControl
        return view
    }

    private func makeLayout(for template: Template) -> UICollectionViewFlowLayout {
        let layout = UICollectionViewFlowLayout()
        layout.minimumLineSpacing = template == .grid ? 12 : 8
        layout.minimumInteritemSpacing = template == .grid ? 12 : 0
        layout.sectionInset = UIEdgeInsets(top: 0, left: 16, bottom: 0, right: 16)
        return layout
    }

    private func updateEmptyState() {
        let isEmpty = users.isEmpty
        emptyLabel.isHidden = !isEmpty
        collectionView.isHidden = isEmpty
    }

    @objc
    private func onPullToRefresh() {
        scheduleLoadingTimeout()
        delegate?.meetViewDidRequestRefresh(self)
    }

    private func scheduleLoadingTimeout() {
        cancelLoadingTimeout()
        loadingTimeoutTimer = Timer.scheduledTimer(withTimeInterval: Self.kLoadingTimeout,
                                                   repeats: false) { [weak self] _ in
            guard let self = self else { return }
            self.isLoadingMore = false
            self.refreshControl.endRefreshing()
        }
    }

    private func cancelLoadingTimeout() {
        loadingTimeoutTimer?.invalidate()
        loadingTimeoutTimer = nil
    }
}

// MARK: - UICollectionViewDataSource

extension MeetView: UICollectionViewDataSource {

    public func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        return users.count
    }

    public func collectionView(_ collectionView: UICollectionView,
                               cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        switch currentTemplate {
        case .list:
            let cell = collectionView.dequeueReusableCell(withReuseIdentifier: MeetUserListCell.reuseIdentifier,
                                                          for: indexPath)
            guard let listCell = cell as? MeetUserListCell,
                  users.indices.contains(indexPath.item) else {
                return cell
            }
            listCell.bind(users[indexPath.item])
            listCell.onChatTapped = { [weak self] userID in
                guard let self = self else { return }
                self.delegate?.meetView(self, didRequestChatWith: userID)
            }
            return listCell
        case .grid:
            let cell = collectionView.dequeueReusableCell(withReuseIdentifier: MeetUserCardCell.reuseIdentifier,
                                                          for: indexPath)
            guard let cardCell = cell as? MeetUserCardCell,
                  users.indices.contains(indexPath.item) else {
                return cell
            }
            cardCell.bind(users[indexPath.item])
            cardCell.onChatTapped = { [weak self] userID in
                guard let self = self else { return }
                self.delegate?.meetView(self, didRequestChatWith: userID)
            }
            return cardCell
        }
    }
}

// MARK: - UICollectionViewDelegateFlowLayout

extension MeetView: UICollectionViewDelegateFlowLayout {

    public func collectionView(_ collectionView: UICollectionView,
                               layout collectionViewLayout: UICollectionViewLayout,
                               sizeForItemAt indexPath: IndexPath) -> CGSize {
        let horizontalInset: CGFloat = 32
        switch currentTemplate {
        case .list:
            return CGSize(width: collectionView.bounds.width - horizontalInset,
                          height: MeetUserListCell.kItemHeight)
        case .grid:
            let width = (collectionView.bounds.width - horizontalInset - 12) / 2
            return CGSize(width: width, height: width * Self.kCardAspectRatio)
        }
    }

    public func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        guard users.indices.contains(indexPath.item) else { return }
        let userID = users[indexPath.item].userID ?? ""
        guard !userID.isEmpty else { return }
        delegate?.meetView(self, didSelectUser: userID)
    }

    public func scrollViewDidScroll(_ scrollView: UIScrollView) {
        guard !isLoadingMore, hasMore, !users.isEmpty else { return }
        let offsetY = scrollView.contentOffset.y
        let threshold = scrollView.contentSize.height - scrollView.bounds.height - 200
        guard threshold > 0, offsetY >= threshold else { return }
        isLoadingMore = true
        scheduleLoadingTimeout()
        delegate?.meetViewDidRequestLoadMore(self)
    }
}
