//
//  SingleCallControlsView.swift
//  VideoChat
//
//  Copyright © 2026 Tencent. All rights reserved.
//

import AtomicXCore
import Combine
import SnapKit
import UIKit

/// Container for the 1v1 call controls. Swaps between ``CallerWaitingAndAcceptView`` (caller
/// waiting or call connected) and ``CalleeWaitingView`` (callee waiting).
class SingleCallControlsView: UIView {

    var onHangupTapped: (() -> Void)?
    var onAcceptTapped: (() -> Void)?
    var onRejectTapped: (() -> Void)?
    var onGiftTapped: (() -> Void)?
    var onVoiceTapped: (() -> Void)?

    private enum PanelKind {
        case callerWaitingOrAccepted
        case calleeWaiting
    }

    private var currentPanel: UIView?

    /// Used to skip rebuilding on unrelated status changes.
    private var appliedPanelKind: PanelKind?

    private var cancellableSet = Set<AnyCancellable>()

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .clear
        setupBindings()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    deinit {
        cancellableSet.removeAll()
        print("[SingleCallControlsView] deinit")
    }

    // MARK: - Setup

    private func setupBindings() {
        CallStore.shared.state
            .subscribe(StatePublisherSelector(keyPath: \CallState.selfInfo))
            .receive(on: RunLoop.main)
            .sink { [weak self] selfInfo in
                self?.updatePanel(for: selfInfo.status)
            }
            .store(in: &cancellableSet)
    }

    // MARK: - Private

    private func updatePanel(for status: CallParticipantStatus) {
        let kind = resolvePanelKind(for: status)
        guard let kind = kind else {
            removeCurrentPanel()
            appliedPanelKind = nil
            return
        }
        // Keeping the existing panel preserves its buttons' device-state subscriptions.
        guard kind != appliedPanelKind else { return }
        appliedPanelKind = kind
        removeCurrentPanel()
        installPanel(makePanel(for: kind))
    }

    private func resolvePanelKind(for status: CallParticipantStatus) -> PanelKind? {
        switch status {
        case .waiting:
            return VideoCallStore.shared.selfIsCaller() ? .callerWaitingOrAccepted : .calleeWaiting
        case .accept:
            return .callerWaitingOrAccepted
        case .none:
            return nil
        @unknown default:
            return nil
        }
    }

    private func makePanel(for kind: PanelKind) -> UIView {
        switch kind {
        case .callerWaitingOrAccepted:
            let panel = CallerWaitingAndAcceptView()
            panel.onHangupTapped = { [weak self] in
                self?.onHangupTapped?()
            }
            panel.onGiftTapped = { [weak self] in
                self?.onGiftTapped?()
            }
            panel.onVoiceTapped = { [weak self] in
                self?.onVoiceTapped?()
            }
            return panel
        case .calleeWaiting:
            let panel = CalleeWaitingView()
            panel.onAcceptTapped = { [weak self] in
                self?.onAcceptTapped?()
            }
            panel.onRejectTapped = { [weak self] in
                self?.onRejectTapped?()
            }
            return panel
        }
    }

    private func installPanel(_ panel: UIView) {
        addSubview(panel)
        panel.snp.makeConstraints { make in
            make.edges.equalToSuperview()
        }
        currentPanel = panel
    }

    private func removeCurrentPanel() {
        currentPanel?.removeFromSuperview()
        currentPanel = nil
    }
}
