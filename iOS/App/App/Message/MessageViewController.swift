//
//  MessageViewController.swift
//  App
//
//  Copyright © 2026 Tencent. All rights reserved.
//

import SnapKit
import TUIContact
import TUICore
import UIKit
import VideoChat

/// Message page hosting the conversation list and the contact list behind two tabs.
class MessageViewController: UIViewController {

    private enum Tab: Int, CaseIterable {
        case messages
        case contacts

        var title: String {
            switch self {
            case .messages: return AppLocalized("app_tab_messages")
            case .contacts: return AppLocalized("app_tab_contacts")
            }
        }
    }

    private let backgroundView = BackgroundView()
    private let tabContainer = UIView()
    private var tabButtons: [UIButton] = []
    private var tabIndicators: [UIView] = []
    private let actionButton = UIControl()
    private let actionPlusLabel = GradientLabel()
    private let contentContainer = UIView()

    private let conversationViewController = ConversationViewController()

    /// Held by the host so it can trigger the add-friend flow, see `onActionButtonTapped()`.
    private let contactViewController = TUIContactController()

    /// Wraps the contact page so its internal pushes become modal presentations: it pushes child
    /// pages straight onto `navigationController` and, with the navigation bar always hidden,
    /// those pages would have no back button. See `EmbeddedNavigationController`.
    private lazy var contactNavigationController = EmbeddedNavigationController(
        rootViewController: contactViewController
    )

    private var currentTab: Tab = .messages

    /// In tab order. Cannot be named `childViewControllers`; that clashes with the existing
    /// `UIViewController` property and would be treated as an invalid override.
    private var tabChildViewControllers: [UIViewController] {
        [conversationViewController, contactNavigationController]
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        constructViewHierarchy()
        activateConstraints()
        setupStyles()
        setupBindings()
        selectTab(initialTab())
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.setNavigationBarHidden(true, animated: animated)
    }

    // MARK: - Setup

    private func constructViewHierarchy() {
        view.addSubview(backgroundView)
        view.addSubview(tabContainer)
        view.addSubview(actionButton)
        actionButton.addSubview(actionPlusLabel)
        view.addSubview(contentContainer)

        for tab in Tab.allCases {
            let button = UIButton(type: .system)
            button.setTitle(tab.title, for: .normal)
            button.tag = tab.rawValue
            tabContainer.addSubview(button)
            tabButtons.append(button)

            let indicator = UIView()
            indicator.backgroundColor = Theme.accentColor
            indicator.layer.cornerRadius = 1.5
            tabContainer.addSubview(indicator)
            tabIndicators.append(indicator)
        }

        for child in tabChildViewControllers {
            addChild(child)
            contentContainer.addSubview(child.view)
            child.didMove(toParent: self)
        }
    }

    private func activateConstraints() {
        backgroundView.snp.makeConstraints { make in
            make.edges.equalToSuperview()
        }
        tabContainer.snp.makeConstraints { make in
            make.top.equalTo(view.safeAreaLayoutGuide.snp.top)
            make.leading.equalToSuperview().offset(16)
            make.height.equalTo(44)
            make.trailing.lessThanOrEqualTo(actionButton.snp.leading).offset(-8)
        }
        actionButton.snp.makeConstraints { make in
            make.centerY.equalTo(tabContainer)
            make.trailing.equalToSuperview().offset(-16)
            make.width.height.equalTo(32)
        }
        actionPlusLabel.snp.makeConstraints { make in
            make.center.equalToSuperview()
        }
        contentContainer.snp.makeConstraints { make in
            make.top.equalTo(tabContainer.snp.bottom)
            make.leading.trailing.equalToSuperview()
            // Pinned to the safe area so the last conversation row is not hidden by the tab bar.
            make.bottom.equalTo(view.safeAreaLayoutGuide.snp.bottom)
        }

        for child in tabChildViewControllers {
            child.view.snp.makeConstraints { make in
                make.edges.equalToSuperview()
            }
        }

        var previousButton: UIButton?
        for (index, button) in tabButtons.enumerated() {
            button.snp.makeConstraints { make in
                make.top.bottom.equalToSuperview()
                if let previous = previousButton {
                    make.leading.equalTo(previous.snp.trailing).offset(20)
                } else {
                    make.leading.equalToSuperview()
                }
                if index == tabButtons.count - 1 {
                    make.trailing.equalToSuperview()
                }
            }
            tabIndicators[index].snp.makeConstraints { make in
                make.centerX.equalTo(button)
                make.bottom.equalToSuperview().offset(-4)
                make.width.equalTo(20)
                make.height.equalTo(3)
            }
            previousButton = button
        }
    }

    private func setupStyles() {
        view.backgroundColor = .clear
        contentContainer.backgroundColor = .clear
        contactNavigationController.view.backgroundColor = .clear

        actionPlusLabel.text = "+"
        actionPlusLabel.font = .systemFont(ofSize: 28, weight: .bold)
        actionPlusLabel.isUserInteractionEnabled = false
    }

    private func setupBindings() {
        for button in tabButtons {
            button.addTarget(self, action: #selector(onTabButtonTapped(_:)), for: .touchUpInside)
        }
        actionButton.addTarget(self, action: #selector(onActionButtonTapped), for: .touchUpInside)
    }

    // MARK: - Actions

    @objc
    private func onTabButtonTapped(_ sender: UIButton) {
        guard let tab = Tab(rawValue: sender.tag) else { return }
        selectTab(tab)
    }

    /// Opens the add-friend flow. Only the C2C entry is offered; group chat is out of scope.
    @objc
    private func onActionButtonTapped() {
        guard currentTab == .contacts else { return }
        contactViewController.addToContactsOrGroups(type: .c2c)
    }

    // MARK: - Private
    private func initialTab() -> Tab {
        return .messages
    }

    /// Both pages own live data sources, so visibility is toggled instead of rebuilding them.
    private func selectTab(_ tab: Tab) {
        currentTab = tab
        for (index, button) in tabButtons.enumerated() {
            let isSelected = (index == tab.rawValue)
            button.titleLabel?.font = .systemFont(ofSize: isSelected ? 17 : 15,
                                                 weight: isSelected ? .bold : .regular)
            button.setTitleColor(isSelected ? Theme.accentColor : Theme.textHint, for: .normal)
            tabIndicators[index].isHidden = !isSelected
        }
        conversationViewController.view.isHidden = (tab != .messages)
        contactNavigationController.view.isHidden = (tab != .contacts)
        // The conversation list gets its search entry from a TUISearch banner extension,
        // so only the contact tab needs the host to supply an add button.
        actionButton.isHidden = (tab != .contacts)
    }
}
