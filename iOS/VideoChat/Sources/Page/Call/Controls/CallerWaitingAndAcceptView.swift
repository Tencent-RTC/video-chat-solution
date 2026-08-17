//
//  CallerWaitingAndAcceptView.swift
//  VideoChat
//
//  Copyright © 2026 Tencent. All rights reserved.
//

import AtomicXCore
import Combine
import SnapKit
import UIKit

/// Control panel shown while the caller waits and once the call is connected.
///
/// ```
/// [speaker]  [microphone]  [camera]
/// [gift]     [voice]       [beauty]  [hangup]
/// ```
class CallerWaitingAndAcceptView: UIView {

    private static let kRowSpacing: CGFloat = 16

    var onHangupTapped: (() -> Void)?
    var onGiftTapped: (() -> Void)?
    var onVoiceTapped: (() -> Void)?

    private let rowStack = UIStackView()
    private let topRowStack = UIStackView()
    private let bottomRowStack = UIStackView()

    private lazy var speakerButton = ControlButton(imageName: "icon_handsfree_on",
                                                   title: VideoChatLocalized("videochat_text_speaker"))
    private lazy var micButton = ControlButton(imageName: "icon_mute",
                                               title: VideoChatLocalized("videochat_text_disable_mute"))
    private lazy var cameraButton = ControlButton(imageName: "icon_camera_on",
                                                  title: VideoChatLocalized("videochat_text_enable_camera"))
    private lazy var giftButton = ControlButton(imageName: "icon_gift",
                                                title: VideoChatLocalized("videochat_text_gift"),
                                                style: .gradient)
    private lazy var voiceButton = ControlButton(imageName: "icon_voice_changer",
                                                 title: VideoChatLocalized("videochat_text_voice_changer"),
                                                 style: .gradient)
    private lazy var beautyButton = ControlButton(imageName: "icon_beauty",
                                                  title: VideoChatLocalized("videochat_beauty"),
                                                  style: .gradient)
    private lazy var hangupButton = ControlButton(imageName: "icon_hangup",
                                                  title: VideoChatLocalized("videochat_text_hangup"),
                                                  style: .danger)

    private var cancellableSet = Set<AnyCancellable>()

    override init(frame: CGRect) {
        super.init(frame: frame)
        setupViews()
        setupStyles()
        setupConstraints()
        setupBindings()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    deinit {
        cancellableSet.removeAll()
        print("[CallerWaitingAndAcceptView] deinit")
    }

    // MARK: - Setup

    private func setupViews() {
        addSubview(rowStack)
        rowStack.addArrangedSubview(topRowStack)
        rowStack.addArrangedSubview(bottomRowStack)

        topRowStack.addArrangedSubview(speakerButton)
        topRowStack.addArrangedSubview(micButton)
        topRowStack.addArrangedSubview(cameraButton)

        bottomRowStack.addArrangedSubview(giftButton)
        bottomRowStack.addArrangedSubview(voiceButton)
        bottomRowStack.addArrangedSubview(beautyButton)
        bottomRowStack.addArrangedSubview(hangupButton)
    }

    private func setupStyles() {
        backgroundColor = .clear

        rowStack.axis = .vertical
        rowStack.alignment = .fill
        rowStack.spacing = Self.kRowSpacing

        for stack in [topRowStack, bottomRowStack] {
            stack.axis = .horizontal
            stack.distribution = .fillEqually
            stack.alignment = .top
        }
    }

    private func setupConstraints() {
        rowStack.snp.makeConstraints { make in
            make.edges.equalToSuperview().inset(UIEdgeInsets(top: 0, left: 32, bottom: 0, right: 32))
        }
    }

    private func setupBindings() {
        hangupButton.addTarget(self, action: #selector(onHangupButtonTapped), for: .touchUpInside)
        micButton.addTarget(self, action: #selector(onMicButtonTapped), for: .touchUpInside)
        cameraButton.addTarget(self, action: #selector(onCameraButtonTapped), for: .touchUpInside)
        speakerButton.addTarget(self, action: #selector(onSpeakerButtonTapped), for: .touchUpInside)
        giftButton.addTarget(self, action: #selector(onGiftButtonTapped), for: .touchUpInside)
        voiceButton.addTarget(self, action: #selector(onVoiceButtonTapped), for: .touchUpInside)
        beautyButton.addTarget(self, action: #selector(onBeautyButtonTapped), for: .touchUpInside)

        observeDeviceStatus()
    }

    private func observeDeviceStatus() {
        DeviceStore.shared.state
            .subscribe(StatePublisherSelector(keyPath: \DeviceState.microphoneStatus))
            .receive(on: RunLoop.main)
            .sink { [weak self] status in
                let isMuted = (status == .off)
                self?.micButton.updateIcon(imageName: isMuted ? "icon_mute_on" : "icon_mute")
                let key = isMuted ? "videochat_text_enable_mute" : "videochat_text_disable_mute"
                self?.micButton.updateTitle(VideoChatLocalized(key))
                self?.micButton.isSelectedState = isMuted
            }
            .store(in: &cancellableSet)

        DeviceStore.shared.state
            .subscribe(StatePublisherSelector(keyPath: \DeviceState.cameraStatus))
            .receive(on: RunLoop.main)
            .sink { [weak self] status in
                let isOff = (status == .off)
                self?.cameraButton.updateIcon(imageName: isOff ? "icon_camera_off" : "icon_camera_on")
                let key = isOff ? "videochat_text_disable_camera" : "videochat_text_enable_camera"
                self?.cameraButton.updateTitle(VideoChatLocalized(key))
                self?.cameraButton.isSelectedState = isOff
            }
            .store(in: &cancellableSet)

        DeviceStore.shared.state
            .subscribe(StatePublisherSelector(keyPath: \DeviceState.currentAudioRoute))
            .receive(on: RunLoop.main)
            .sink { [weak self] route in
                let isSpeaker = (route == .speakerphone)
                self?.speakerButton.updateIcon(imageName: isSpeaker ? "icon_handsfree_on" : "icon_handsfree")
                self?.speakerButton.isSelectedState = isSpeaker
            }
            .store(in: &cancellableSet)
    }

    // MARK: - Actions

    @objc
    private func onHangupButtonTapped() {
        onHangupTapped?()
    }

    @objc
    private func onMicButtonTapped() {
        if DeviceStore.shared.state.value.microphoneStatus == .on {
            DeviceStore.shared.closeLocalMicrophone()
        } else {
            DeviceStore.shared.openLocalMicrophone(completion: nil)
        }
    }

    @objc
    private func onCameraButtonTapped() {
        if DeviceStore.shared.state.value.cameraStatus == .on {
            DeviceStore.shared.closeLocalCamera()
            return
        }
        // The user may have revoked the permission in Settings meanwhile.
        PermissionRequest.requestPermissions(mediaType: .video, onGranted: {
            let isFront = DeviceStore.shared.state.value.isFrontCamera
            DeviceStore.shared.openLocalCamera(isFront: isFront, completion: nil)
        }, onDenied: {
            VideoChatToast.show(VideoChatLocalized("videochat_toast_permission_denied"))
        })
    }

    @objc
    private func onSpeakerButtonTapped() {
        let isSpeaker = DeviceStore.shared.state.value.currentAudioRoute == .speakerphone
        DeviceStore.shared.setAudioRoute(isSpeaker ? .earpiece : .speakerphone)
    }

    @objc
    private func onGiftButtonTapped() {
        onGiftTapped?()
    }

    @objc
    private func onVoiceButtonTapped() {
        onVoiceTapped?()
    }

    @objc
    private func onBeautyButtonTapped() {
        BeautyIntegration.showBeautyPanel()
    }
}
