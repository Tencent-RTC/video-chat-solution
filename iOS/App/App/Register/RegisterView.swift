//
//  RegisterView.swift
//  App
//
//  Copyright © 2026 Tencent. All rights reserved.
//

import Kingfisher
import SnapKit
import UIKit
import VideoChat

protocol RegisterViewDelegate: AnyObject {

    /// - Parameters:
    ///   - nickName: The entered nickname, already trimmed.
    ///   - avatarURL: The currently selected avatar URL.
    func registerView(_ registerView: RegisterView, didTapRegisterWith nickName: String, avatarURL: String)
}

/// Register page shown to brand-new accounts so they can pick a nickname + random avatar.
class RegisterView: UIView {

    weak var delegate: RegisterViewDelegate?

    /// Candidate avatars (avatar_1 through avatar_25); a random one is pre-selected.
    private static let kAvatarPool: [String] = (1...25).map {
        "https://im.sdk.qcloud.com/download/tuikit-resource/avatar/avatar_\($0).png"
    }

    private let backgroundView = BackgroundView()
    private let titleLabel = UILabel()
    private let subtitleLabel = UILabel()
    private let avatarImageView = UIImageView()
    private let changeAvatarButton = UIButton(type: .system)
    private let inputContainer = UIView()
    private let nickNameField = UITextField()
    private let registerButton = UIButton(type: .custom)
    private let registerButtonGradient = Theme.horizontalGradientLayer(cornerRadius: 26)
    private let loadingIndicator = UIActivityIndicatorView(style: .medium)

    private(set) var selectedAvatarURL: String = ""

    /// The entered nickname, already trimmed.
    var inputNickName: String {
        return nickNameField.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
    }

    override init(frame: CGRect) {
        super.init(frame: frame)
        setupViews()
        setupStyles()
        setupConstraints()
        setupBindings()
        randomizeAvatar()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        registerButtonGradient.frame = registerButton.bounds
    }

    /// Disables the register button to prevent duplicate submissions.
    func setLoading(_ loading: Bool) {
        registerButton.isEnabled = !loading
        registerButton.alpha = loading ? 0.6 : 1.0
        if loading {
            loadingIndicator.startAnimating()
        } else {
            loadingIndicator.stopAnimating()
        }
    }

    // MARK: - Setup

    private func setupViews() {
        addSubview(backgroundView)
        addSubview(titleLabel)
        addSubview(subtitleLabel)
        addSubview(avatarImageView)
        addSubview(changeAvatarButton)
        addSubview(inputContainer)
        inputContainer.addSubview(nickNameField)
        addSubview(registerButton)
        addSubview(loadingIndicator)
    }

    private func setupStyles() {
        titleLabel.text = AppLocalized("app_register_title")
        titleLabel.font = .systemFont(ofSize: 28, weight: .bold)
        titleLabel.textAlignment = .center
        titleLabel.textColor = Theme.accentColor

        subtitleLabel.text = AppLocalized("app_register_subtitle")
        subtitleLabel.font = .systemFont(ofSize: 14)
        subtitleLabel.textAlignment = .center
        subtitleLabel.textColor = Theme.textHint

        avatarImageView.contentMode = .scaleAspectFill
        avatarImageView.layer.cornerRadius = 50
        avatarImageView.clipsToBounds = true
        avatarImageView.backgroundColor = Theme.bgCardWhite

        changeAvatarButton.setTitle(AppLocalized("app_register_shuffle_avatar"), for: .normal)
        changeAvatarButton.setTitleColor(Theme.accentColor, for: .normal)
        changeAvatarButton.titleLabel?.font = .systemFont(ofSize: 14, weight: .medium)

        inputContainer.backgroundColor = Theme.bgCardWhite
        inputContainer.layer.cornerRadius = 26
        inputContainer.layer.borderWidth = 1
        inputContainer.layer.borderColor = Theme.strokeTagLight.cgColor

        nickNameField.placeholder = AppLocalized("app_register_hint_nickname")
        nickNameField.font = .systemFont(ofSize: 16)
        nickNameField.textColor = Theme.textPrimary
        nickNameField.clearButtonMode = .whileEditing
        nickNameField.returnKeyType = .done

        registerButton.setTitle(AppLocalized("app_register_btn"), for: .normal)
        registerButton.setTitleColor(Theme.textWhite, for: .normal)
        registerButton.titleLabel?.font = .systemFont(ofSize: 17, weight: .semibold)
        registerButton.layer.cornerRadius = 26
        registerButton.clipsToBounds = true
        registerButton.layer.insertSublayer(registerButtonGradient, at: 0)
        registerButton.isEnabled = false
        registerButton.alpha = 0.6

        loadingIndicator.color = Theme.primaryColor
        loadingIndicator.hidesWhenStopped = true
    }

    private func setupConstraints() {
        backgroundView.snp.makeConstraints { make in
            make.edges.equalToSuperview()
        }
        titleLabel.snp.makeConstraints { make in
            make.top.equalTo(safeAreaLayoutGuide.snp.top).offset(80)
            make.leading.trailing.equalToSuperview().inset(32)
        }
        subtitleLabel.snp.makeConstraints { make in
            make.top.equalTo(titleLabel.snp.bottom).offset(8)
            make.leading.trailing.equalTo(titleLabel)
        }
        avatarImageView.snp.makeConstraints { make in
            make.top.equalTo(subtitleLabel.snp.bottom).offset(40)
            make.centerX.equalToSuperview()
            make.size.equalTo(100)
        }
        changeAvatarButton.snp.makeConstraints { make in
            make.top.equalTo(avatarImageView.snp.bottom).offset(12)
            make.centerX.equalToSuperview()
        }
        inputContainer.snp.makeConstraints { make in
            make.top.equalTo(changeAvatarButton.snp.bottom).offset(32)
            make.leading.trailing.equalToSuperview().inset(32)
            make.height.equalTo(52)
        }
        nickNameField.snp.makeConstraints { make in
            make.edges.equalToSuperview().inset(UIEdgeInsets(top: 0, left: 20, bottom: 0, right: 20))
        }
        registerButton.snp.makeConstraints { make in
            make.top.equalTo(inputContainer.snp.bottom).offset(20)
            make.leading.trailing.equalTo(inputContainer)
            make.height.equalTo(52)
        }
        loadingIndicator.snp.makeConstraints { make in
            make.top.equalTo(registerButton.snp.bottom).offset(24)
            make.centerX.equalToSuperview()
        }
    }

    private func setupBindings() {
        changeAvatarButton.addTarget(self, action: #selector(onChangeAvatarTapped), for: .touchUpInside)
        registerButton.addTarget(self, action: #selector(onRegisterTapped), for: .touchUpInside)
        nickNameField.delegate = self
        nickNameField.addTarget(self, action: #selector(onNickNameChanged), for: .editingChanged)
    }

    // MARK: - Avatar

    private func randomizeAvatar() {
        selectedAvatarURL = Self.kAvatarPool.randomElement() ?? Self.kAvatarPool[0]
        let placeholder = AvatarView.defaultAvatarImage
        avatarImageView.kf.setImage(with: URL(string: selectedAvatarURL), placeholder: placeholder)
    }

    // MARK: - Actions

    @objc
    private func onChangeAvatarTapped() {
        randomizeAvatar()
    }

    @objc
    private func onRegisterTapped() {
        guard !inputNickName.isEmpty else { return }
        nickNameField.resignFirstResponder()
        delegate?.registerView(self, didTapRegisterWith: inputNickName, avatarURL: selectedAvatarURL)
    }

    @objc
    private func onNickNameChanged() {
        let enabled = !inputNickName.isEmpty
        registerButton.isEnabled = enabled
        registerButton.alpha = enabled ? 1.0 : 0.6
    }
}

// MARK: - UITextFieldDelegate

extension RegisterView: UITextFieldDelegate {

    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        textField.resignFirstResponder()
        onRegisterTapped()
        return true
    }
}
