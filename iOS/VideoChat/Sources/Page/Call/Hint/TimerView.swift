//
//  TimerView.swift
//  VideoChat
//
//  Copyright © 2026 Tencent. All rights reserved.
//

import AtomicXCore
import Combine
import UIKit

/// Call duration label, rendered as `mm:ss`, or `HH:mm:ss` past an hour.
class TimerView: UILabel {

    private var timer: Timer?
    private var elapsedSeconds: Int = 0
    private var cancellableSet = Set<AnyCancellable>()

    override init(frame: CGRect) {
        super.init(frame: frame)
        setupStyles()
        setupBindings()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    deinit {
        timer?.invalidate()
    }

    private func setupStyles() {
        font = .systemFont(ofSize: 14)
        textColor = Theme.textWhite80
        textAlignment = .center
        text = ""
    }

    private func setupBindings() {
        CallStore.shared.state
            .subscribe(StatePublisherSelector(keyPath: \CallState.selfInfo))
            .receive(on: RunLoop.main)
            .sink { [weak self] selfInfo in
                if selfInfo.status == .accept {
                    self?.startTimer()
                } else {
                    self?.stopTimer()
                }
            }
            .store(in: &cancellableSet)
    }

    private func startTimer() {
        guard timer == nil else { return }
        // Seed from the engine's duration so the local count cannot drift from the server.
        elapsedSeconds = Int(CallStore.shared.state.value.activeCall.duration)
        updateText()
        timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            guard let self = self else { return }
            self.elapsedSeconds += 1
            self.updateText()
        }
    }

    private func stopTimer() {
        timer?.invalidate()
        timer = nil
        elapsedSeconds = 0
        text = ""
    }

    private func updateText() {
        let hours = elapsedSeconds / 3600
        let minutes = (elapsedSeconds % 3600) / 60
        let seconds = elapsedSeconds % 60
        if hours > 0 {
            text = String(format: "%02d:%02d:%02d", hours, minutes, seconds)
        } else {
            text = String(format: "%02d:%02d", minutes, seconds)
        }
    }
}
