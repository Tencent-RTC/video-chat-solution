//
//  CallView.swift
//  VideoChat
//
//  Copyright © 2026 Tencent. All rights reserved.
//

import AtomicXCore
import Combine
import SnapKit
import UIKit

class CallView: UIView {

    private struct ParticipantAvatarInfo {
        var originalURL: String
        var cachedPath: String?
    }

    private let coreView = CallCoreView(frame: .zero)
    private let functionContainer = UIView()
    private let controlsView = SingleCallControlsView()
    private let giftAnimationView = GiftAnimationView()
    private let imageResourceCache = ImageResourceCache()
    private var participantAvatarInfoMap: [String: ParticipantAvatarInfo] = [:]
    private var cancellableSet = Set<AnyCancellable>()

    deinit {
        cancellableSet.removeAll()
        print("[CallView] deinit")
    }

    var onHangupTapped: (() -> Void)? {
        get { controlsView.onHangupTapped }
        set { controlsView.onHangupTapped = newValue }
    }

    var onAcceptTapped: (() -> Void)? {
        get { controlsView.onAcceptTapped }
        set { controlsView.onAcceptTapped = newValue }
    }

    var onRejectTapped: (() -> Void)? {
        get { controlsView.onRejectTapped }
        set { controlsView.onRejectTapped = newValue }
    }

    var onGiftTapped: (() -> Void)? {
        get { controlsView.onGiftTapped }
        set { controlsView.onGiftTapped = newValue }
    }

    var onVoiceTapped: (() -> Void)? {
        get { controlsView.onVoiceTapped }
        set { controlsView.onVoiceTapped = newValue }
    }

    func showGift(_ giftMessage: GiftMessage) {
        giftAnimationView.showGift(giftMessage)
    }

    override init(frame: CGRect) {
        super.init(frame: frame)
        setupViews()
        setupConstraints()
        setupBindings()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func setLayoutTemplate(_ template: CallLayoutTemplate) {
        functionContainer.isHidden = (template == .pip)
        coreView.setLayoutTemplate(template)
    }

    // MARK: - Setup

    private func setupViews() {
        addSubview(coreView)
        addSubview(functionContainer)
        functionContainer.addSubview(controlsView)
        addSubview(giftAnimationView)
    }

    // MARK: - Hit Test Pass-Through

    override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
        let controlsPoint = convert(point, to: controlsView)
        if controlsView.bounds.contains(controlsPoint) {
            return controlsView.hitTest(controlsPoint, with: event)
        }
        return coreView.hitTest(point, with: event)
    }

    private func setupConstraints() {
        coreView.snp.makeConstraints { make in
            make.edges.equalToSuperview()
        }
        functionContainer.snp.makeConstraints { make in
            make.edges.equalToSuperview()
        }
        controlsView.snp.makeConstraints { make in
            make.leading.trailing.equalToSuperview()
            make.bottom.equalTo(safeAreaLayoutGuide.snp.bottom).offset(-16)
        }
        giftAnimationView.snp.makeConstraints { make in
            make.edges.equalToSuperview()
        }
    }

    private func setupBindings() {
        CallStore.shared.state
            .subscribe(StatePublisherSelector(keyPath: \CallState.allParticipants))
            .receive(on: RunLoop.main)
            .sink { [weak self] participants in
                self?.updateParticipantsAvatars(participants)
            }
            .store(in: &cancellableSet)
    }

    // MARK: - Avatar Sync

    private func updateParticipantsAvatars(_ participants: [CallParticipantInfo]) {
        let removedAny = removeStaleParticipants(participants)
        let toUpdate = findAvatarsToUpdate(participants)
        guard !toUpdate.isEmpty else {
            if removedAny { applyAvatarMap() }
            return
        }
        cacheAvatarsAndApply(toUpdate)
    }

    private func removeStaleParticipants(_ participants: [CallParticipantInfo]) -> Bool {
        let currentIDs = Set(participants.map { $0.id })
        let removed = participantAvatarInfoMap.keys.filter { !currentIDs.contains($0) }
        removed.forEach { participantAvatarInfoMap.removeValue(forKey: $0) }
        return !removed.isEmpty
    }

    private func findAvatarsToUpdate(_ participants: [CallParticipantInfo]) -> [(id: String, url: String)] {
        var toUpdate: [(id: String, url: String)] = []
        for participant in participants {
            let url = participant.avatarURL
            let existing = participantAvatarInfoMap[participant.id]
            if existing?.originalURL != url {
                toUpdate.append((id: participant.id, url: url))
                participantAvatarInfoMap[participant.id] = ParticipantAvatarInfo(originalURL: url,
                                                                                 cachedPath: existing?.cachedPath)
            }
        }
        return toUpdate
    }

    private func cacheAvatarsAndApply(_ toUpdate: [(id: String, url: String)]) {
        let group = DispatchGroup()
        let lock = NSLock()
        var completed = 0
        let total = toUpdate.count
        for item in toUpdate {
            group.enter()
            imageResourceCache.cacheNetworkImage(item.url) { [weak self] cachedPath in
                guard let self = self else { group.leave(); return }
                self.onAvatarCached(participantID: item.id, cachedPath: cachedPath)
                lock.lock()
                completed += 1
                let shouldApply = (completed == total)
                lock.unlock()
                if shouldApply {
                    self.applyAvatarMap()
                }
                group.leave()
            }
        }
    }

    private func onAvatarCached(participantID: String, cachedPath: String?) {
        guard var info = participantAvatarInfoMap[participantID] else { return }
        info.cachedPath = cachedPath ?? imageResourceCache.defaultAvatarPath()
        if info.cachedPath == nil {
            participantAvatarInfoMap.removeValue(forKey: participantID)
        } else {
            participantAvatarInfoMap[participantID] = info
        }
    }

    private func applyAvatarMap() {
        coreView.setParticipantAvatars(avatars: buildAvatarPathMap())
    }

    private func buildAvatarPathMap() -> [String: String] {
        return participantAvatarInfoMap.compactMapValues { $0.cachedPath }
    }
}
