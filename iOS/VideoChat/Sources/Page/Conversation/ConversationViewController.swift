//
//  ConversationViewController.swift
//  VideoChat
//
//  Copyright © 2026 Tencent. All rights reserved.
//

import SnapKit
import TUIConversation
import TUICore
import UIKit

/// Conversation list page.
///
/// Built on `TUIConversationTableView` rather than `TUIConversationListController`: the latter
/// is frame-based and assumes it is the root controller under a navigation bar (search bar `y`
/// hard-coded to `statusBar_Height + navBar_Height`, list height read once in `viewDidLoad`),
/// which as an embedded child leaves a gap at the top and rows overflowing the bottom.
public class ConversationViewController: UIViewController {

    /// Matches the value `TUIConversationListController` assumes.
    private static let kBannerHeight: CGFloat = 60

    private let backgroundView = BackgroundView()
    private let bannerView = UIView()
    private let tableView = ConversationTableView()
    private var isBannerInstalled = false

    override public func viewDidLoad() {
        super.viewDidLoad()
        constructViewHierarchy()
        activateConstraints()
        setupStyles()
        setupBindings()
        VideoChatDataReporter.reportMetrics(.conversationPage)
    }

    override public func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        installBannerIfNeeded()
    }

    public func openC2CChat(userID: String, title: String?) {
        ChatRouter.openC2CChat(from: self, userID: userID, title: title)
    }

    // MARK: - Setup

    private func constructViewHierarchy() {
        view.addSubview(backgroundView)
        view.addSubview(bannerView)
        view.addSubview(tableView)
    }

    private func activateConstraints() {
        backgroundView.snp.makeConstraints { make in
            make.edges.equalToSuperview()
        }
        bannerView.snp.makeConstraints { make in
            make.top.equalTo(view.safeAreaLayoutGuide)
            make.leading.trailing.equalToSuperview()
            make.height.equalTo(Self.kBannerHeight)
        }
        tableView.snp.makeConstraints { make in
            make.top.equalTo(bannerView.snp.bottom)
            make.leading.trailing.bottom.equalToSuperview()
        }
    }

    private func setupStyles() {
        view.backgroundColor = .clear
        bannerView.backgroundColor = .clear
        tableView.backgroundColor = .clear
        tableView.separatorStyle = .none
        tableView.tipsMsgWhenNoConversation = VideoChatLocalized("videochat_conversation_empty")
    }

    private func setupBindings() {
        tableView.onSelectConversation = { [weak self] conversation in
            self?.handleSelect(conversation)
        }
        // Assigned last: the setter wires up the delegate and kicks off the first fetch.
        tableView.dataProvider = TUIConversationListDataProvider()
    }

    // MARK: - Private

    /// Installs the search banner supplied by TUISearch. `raiseExtension` needs `parentView` to
    /// already have a real size, hence running after the first layout pass. The area collapses
    /// when no extension is registered.
    private func installBannerIfNeeded() {
        guard !isBannerInstalled, bannerView.bounds.width > 0 else { return }
        isBannerInstalled = true

        let size = CGSize(width: bannerView.bounds.width, height: Self.kBannerHeight)
        let param: [String: Any] = [
            TUICore_TUIConversationExtension_ConversationListBanner_BannerSize: NSCoder.string(for: size),
            TUICore_TUIConversationExtension_ConversationListBanner_ModalVC: self,
        ]
        let isRaised = TUICore.raiseExtension(
            TUICore_TUIConversationExtension_ConversationListBanner_ClassicExtensionID,
            parentView: bannerView,
            param: param
        )
        guard !isRaised else { return }
        bannerView.snp.updateConstraints { make in
            make.height.equalTo(0)
        }
    }

    private func handleSelect(_ conversation: TUIConversationCellData) {
        // Group conversations are out of scope for a 1v1 scenario.
        guard let userID = conversation.userID, !userID.isEmpty else { return }
        openC2CChat(userID: userID, title: conversation.title)
    }
}

// MARK: - ConversationTableView

/// `convDelegate` and its protocol are internal in the Swift components, so selection is
/// received by overriding `tableViewDidSelectCell` rather than by delegation.
private final class ConversationTableView: TUIConversationTableView {

    var onSelectConversation: ((TUIConversationCellData) -> Void)?

    override func tableViewDidSelectCell(_ data: TUIConversationCellData) {
        onSelectConversation?(data)
    }
}
