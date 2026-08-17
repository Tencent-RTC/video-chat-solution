//
//  VideoCallViewController.swift
//  VideoChat
//
//  Copyright © 2026 Tencent. All rights reserved.
//

import AtomicXCore
import Combine
import SnapKit
import UIKit

/// Full-screen 1v1 video call page.
public class VideoCallViewController: UIViewController {

    public private(set) static weak var currentInstance: VideoCallViewController?

    private static let kCallEndHintDuration: TimeInterval = 1.0
    private static let kCallStartedHintDuration: TimeInterval = 5.5
    private static let kCallHintBackgroundAlpha: CGFloat = 0.7

    private let callView = CallView()
    private let inviteeInfoView = InviteeInfoView()
    private let pipButton = UIButton(type: .system)
    private let callEndHintContainer = UIView()
    private let callEndHintLabel = UILabel()
    private var callEndHintGradientLayer: CAGradientLayer?
    private var cancellableSet = Set<AnyCancellable>()
    private var dismissWorkItem: DispatchWorkItem?

    deinit {
        cancellableSet.removeAll()
        dismissWorkItem?.cancel()
        print("[VideoCallViewController] deinit")
    }

    override public func viewDidLoad() {
        super.viewDidLoad()
        Self.currentInstance = self
        view.backgroundColor = Theme.textPrimary
        constructViewHierarchy()
        activateConstraints()
        setupStyles()
        openMediaDevice()
        setupBindings()
        showCallStartedHint(VideoChatLocalized("videochat_call_started_cost_hint"))
        VideoChatDataReporter.reportMetrics(.callPage)
    }

    override public func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        UIApplication.shared.isIdleTimerDisabled = true
    }

    override public func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        UIApplication.shared.isIdleTimerDisabled = false
    }

    override public func dismiss(animated flag: Bool, completion: (() -> Void)? = nil) {
        dismissCallPanels()
        super.dismiss(animated: flag, completion: completion)
    }

    override public func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        callEndHintGradientLayer?.frame = callEndHintContainer.bounds
    }

    override public var prefersStatusBarHidden: Bool {
        return true
    }

    override public var supportedInterfaceOrientations: UIInterfaceOrientationMask {
        return .portrait
    }

    // MARK: - Setup

    private func constructViewHierarchy() {
        view.addSubview(callView)
        view.addSubview(inviteeInfoView)
        view.addSubview(pipButton)
        view.addSubview(callEndHintContainer)
        callEndHintContainer.addSubview(callEndHintLabel)
    }

    private func activateConstraints() {
        callView.snp.makeConstraints { make in
            make.edges.equalToSuperview()
        }
        inviteeInfoView.snp.makeConstraints { make in
            make.top.equalTo(view.safeAreaLayoutGuide.snp.top).offset(8)
            make.leading.equalToSuperview().offset(12)
            make.trailing.lessThanOrEqualTo(pipButton.snp.leading).offset(-12)
        }
        pipButton.snp.makeConstraints { make in
            make.top.equalTo(inviteeInfoView)
            make.bottom.equalTo(inviteeInfoView)
            make.trailing.equalToSuperview().offset(-12)
            make.width.equalTo(44)
        }
        callEndHintContainer.snp.makeConstraints { make in
            make.centerX.equalToSuperview()
            make.centerY.equalToSuperview().offset(20)
        }
        callEndHintLabel.snp.makeConstraints { make in
            make.center.equalTo(callEndHintContainer)
        }
    }

    private func setupStyles() {
        pipButton.setImage(VideoChatBundle.getBundleImage(name: "icon_float_window"), for: .normal)
        pipButton.tintColor = Theme.textWhite80
        pipButton.imageView?.contentMode = .scaleAspectFit

        callView.setLayoutTemplate(.float)

        callEndHintContainer.clipsToBounds = true
        callEndHintContainer.layer.cornerRadius = 12
        callEndHintContainer.isHidden = true

        let gradientLayer = CAGradientLayer()
        gradientLayer.colors = Theme.gradientColors.map {
            $0.withAlphaComponent(Self.kCallHintBackgroundAlpha).cgColor
        }
        gradientLayer.startPoint = CGPoint(x: 0.0, y: 1.0)
        gradientLayer.endPoint = CGPoint(x: 1.0, y: 0.0)
        callEndHintContainer.layer.insertSublayer(gradientLayer, at: 0)
        callEndHintGradientLayer = gradientLayer

        callEndHintLabel.font = .systemFont(ofSize: 14)
        callEndHintLabel.textColor = Theme.textWhite
        callEndHintLabel.textAlignment = .center
        callEndHintLabel.numberOfLines = 2
        callEndHintLabel.lineBreakMode = .byTruncatingTail
    }

    private func setupBindings() {
        callView.onHangupTapped = { [weak self] in
            self?.handleHangup()
        }
        callView.onAcceptTapped = { [weak self] in
            self?.handleAccept()
        }
        callView.onRejectTapped = { [weak self] in
            self?.handleReject()
        }
        callView.onGiftTapped = { [weak self] in
            self?.showGiftPanel()
        }
        callView.onVoiceTapped = { [weak self] in
            self?.showVoicePanel()
        }
        pipButton.addTarget(self, action: #selector(onPipTapped), for: .touchUpInside)

        CallStore.shared.callEventPublisher
            .receive(on: RunLoop.main)
            .sink { [weak self] event in
                self?.handleCallEvent(event)
            }
            .store(in: &cancellableSet)

        GiftStore.shared.receivedGift
            .receive(on: RunLoop.main)
            .sink { [weak self] giftMessage in
                self?.callView.showGift(giftMessage)
            }
            .store(in: &cancellableSet)
    }

    // MARK: - Actions

    @objc
    private func onPipTapped() {
        VideoCallStore.shared.enterFloatWindow()
    }

    private func handleHangup() {
        let status = CallStore.shared.state.value.selfInfo.status
        if status == .waiting, !VideoCallStore.shared.selfIsCaller() {
            VideoCallStore.shared.reject()
        } else {
            VideoCallStore.shared.hangup()
        }
        dismiss(animated: true)
    }

    private func handleAccept() {
        VideoCallStore.shared.accept { [weak self] result in
            DispatchQueue.main.async {
                if case let .failure(error) = result {
                    VideoChatToast.show(VideoChatLocalized("videochat_accept_failed") + ": \(error.code) \(error.message)")
                    self?.dismiss(animated: true)
                }
            }
        }
    }

    private func handleReject() {
        VideoCallStore.shared.reject()
        dismiss(animated: true)
    }

    private func showGiftPanel() {
        GiftPanelView.show { gift in
            GiftStore.shared.sendGift(gift)
        }
    }

    private func showVoicePanel() {
        VideoChatToast.show(VideoChatLocalized("videochat_wip_toast"))
    }

    // MARK: - Call Event

    private func handleCallEvent(_ event: CallEvent) {
        switch event {
        case let .onCallEnded(_, _, reason, userId):
            dismissCallPanels()
            BeautyIntegration.resetBeauty()
            guard let hintText = endCallHintText(for: reason, userID: userId) else {
                dismiss(animated: true)
                return
            }
            showCallEndHint(hintText)
        case .onCallStarted, .onCallReceived, .onSuggestSwitchToCellular:
            break
        @unknown default:
            break
        }
    }

    private func endCallHintText(for reason: CallEndReason, userID: String) -> String? {
        let activeCall = CallStore.shared.state.value.activeCall
        let selfInfo = CallStore.shared.state.value.selfInfo
        guard activeCall.inviteeIds.count <= 1,
              activeCall.chatGroupId.isEmpty,
              selfInfo.id != userID else {
            return nil
        }
        switch reason {
        case .hangup: return VideoChatLocalized("videochat_toast_other_party_hung_up")
        case .reject: return VideoChatLocalized("videochat_toast_other_party_declined")
        case .noResponse: return VideoChatLocalized("videochat_toast_other_party_no_response")
        case .lineBusy: return VideoChatLocalized("videochat_toast_other_party_busy")
        case .canceled: return VideoChatLocalized("videochat_toast_other_party_cancelled")
        @unknown default: return nil
        }
    }

    private func sizeHintLabelToFit() {
        callEndHintLabel.sizeToFit()
        let insets = UIEdgeInsets(top: 12, left: 16, bottom: 12, right: 16)
        let labelWidth = callEndHintLabel.bounds.width
        let labelHeight = callEndHintLabel.bounds.height
        let containerWidth = labelWidth + insets.left + insets.right
        let containerHeight = labelHeight + insets.top + insets.bottom
        callEndHintLabel.snp.remakeConstraints { make in
            make.center.equalTo(callEndHintContainer)
            make.width.equalTo(labelWidth)
            make.height.equalTo(labelHeight)
        }
        callEndHintContainer.snp.remakeConstraints { make in
            make.centerX.equalToSuperview()
            make.centerY.equalToSuperview().offset(20)
            make.width.equalTo(containerWidth)
            make.height.equalTo(containerHeight)
            make.width.lessThanOrEqualTo(280)
            make.leading.greaterThanOrEqualToSuperview().offset(24)
            make.trailing.lessThanOrEqualToSuperview().offset(-24)
        }
    }

    private func showCallEndHint(_ text: String) {
        dismissWorkItem?.cancel()
        callEndHintLabel.text = text
        sizeHintLabelToFit()
        callEndHintContainer.alpha = 1
        callEndHintContainer.isHidden = false
        let workItem = DispatchWorkItem { [weak self] in
            self?.dismiss(animated: true)
        }
        dismissWorkItem = workItem
        DispatchQueue.main.asyncAfter(deadline: .now() + Self.kCallEndHintDuration, execute: workItem)
    }

    private func showCallStartedHint(_ text: String) {
        callEndHintLabel.text = text
        sizeHintLabelToFit()
        callEndHintContainer.alpha = 1
        callEndHintContainer.isHidden = false
        DispatchQueue.main.asyncAfter(deadline: .now() + Self.kCallStartedHintDuration) { [weak self] in
            self?.callEndHintContainer.isHidden = true
        }
    }

    // MARK: - Private

    private func dismissCallPanels() {
        GiftPanelView.dismissCurrent()
        BeautyIntegration.dismissBeautyPanel()
    }

    private func openMediaDevice() {
        DeviceStore.shared.openLocalCamera(isFront: true, completion: nil)
        DeviceStore.shared.openLocalMicrophone(completion: nil)
        DeviceStore.shared.setAudioRoute(.speakerphone)
    }

}
