//
//  LoginView.swift
//  App
//
//  Copyright © 2026 Tencent. All rights reserved.
//

import SnapKit
import UIKit
import VideoChat

protocol LoginViewDelegate: AnyObject {

    /// - Parameter userID: The entered user ID, already trimmed.
    func loginView(_ loginView: LoginView, didTapLoginWith userID: String)
}

/// Login page.
class LoginView: UIView {

    weak var delegate: LoginViewDelegate?

    private let backgroundView = BackgroundView()
    private let titleLabel = UILabel()
    private let subtitleLabel = UILabel()
    private let inputContainer = UIView()
    private let userIDTextField = UITextField()
    private let loginButton = UIButton(type: .custom)
    private let loginButtonGradient = Theme.horizontalGradientLayer(cornerRadius: 26)
    private let loadingIndicator = UIActivityIndicatorView(style: .medium)

    /// The entered user ID, already trimmed.
    var inputUserID: String {
        return userIDTextField.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
    }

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

    override func layoutSubviews() {
        super.layoutSubviews()
        loginButtonGradient.frame = loginButton.bounds
    }

    /// Disables the button to prevent duplicate submissions.
    func setLoading(_ loading: Bool) {
        loginButton.isEnabled = !loading
        loginButton.alpha = loading ? 0.6 : 1.0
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
        addSubview(inputContainer)
        inputContainer.addSubview(userIDTextField)
        addSubview(loginButton)
        addSubview(loadingIndicator)
    }

    private func setupStyles() {
        titleLabel.text = AppLocalized("app_main_title")
        titleLabel.font = .systemFont(ofSize: 36, weight: .bold)
        titleLabel.textAlignment = .center
        titleLabel.textColor = Theme.accentColor

        subtitleLabel.text = AppLocalized("app_login_subtitle")
        subtitleLabel.font = .systemFont(ofSize: 15)
        subtitleLabel.textAlignment = .center
        subtitleLabel.textColor = Theme.textHint

        inputContainer.backgroundColor = Theme.bgCardWhite
        inputContainer.layer.cornerRadius = 26
        inputContainer.layer.borderWidth = 1
        inputContainer.layer.borderColor = Theme.strokeTagLight.cgColor

        userIDTextField.placeholder = AppLocalized("app_hint_user_id")
        userIDTextField.font = .systemFont(ofSize: 16)
        userIDTextField.textColor = Theme.textPrimary
        userIDTextField.autocorrectionType = .no
        userIDTextField.autocapitalizationType = .none
        userIDTextField.clearButtonMode = .whileEditing
        userIDTextField.returnKeyType = .go

        loginButton.setTitle(AppLocalized("app_btn_login"), for: .normal)
        loginButton.setTitleColor(Theme.textWhite, for: .normal)
        loginButton.titleLabel?.font = .systemFont(ofSize: 17, weight: .semibold)
        loginButton.layer.cornerRadius = 26
        loginButton.clipsToBounds = true
        loginButton.layer.insertSublayer(loginButtonGradient, at: 0)

        loadingIndicator.color = Theme.primaryColor
        loadingIndicator.hidesWhenStopped = true
    }

    private func setupConstraints() {
        backgroundView.snp.makeConstraints { make in
            make.edges.equalToSuperview()
        }
        titleLabel.snp.makeConstraints { make in
            make.top.equalTo(safeAreaLayoutGuide.snp.top).offset(120)
            make.leading.trailing.equalToSuperview().inset(32)
        }
        subtitleLabel.snp.makeConstraints { make in
            make.top.equalTo(titleLabel.snp.bottom).offset(8)
            make.leading.trailing.equalTo(titleLabel)
        }
        inputContainer.snp.makeConstraints { make in
            make.top.equalTo(subtitleLabel.snp.bottom).offset(56)
            make.leading.trailing.equalToSuperview().inset(32)
            make.height.equalTo(52)
        }
        userIDTextField.snp.makeConstraints { make in
            make.edges.equalToSuperview().inset(UIEdgeInsets(top: 0, left: 20, bottom: 0, right: 20))
        }
        loginButton.snp.makeConstraints { make in
            make.top.equalTo(inputContainer.snp.bottom).offset(20)
            make.leading.trailing.equalTo(inputContainer)
            make.height.equalTo(52)
        }
        loadingIndicator.snp.makeConstraints { make in
            make.top.equalTo(loginButton.snp.bottom).offset(24)
            make.centerX.equalToSuperview()
        }
    }

    private func setupBindings() {
        loginButton.addTarget(self, action: #selector(onLoginButtonTapped), for: .touchUpInside)
        userIDTextField.delegate = self
    }

    @objc
    private func onLoginButtonTapped() {
        delegate?.loginView(self, didTapLoginWith: inputUserID)
    }
}

// MARK: - UITextFieldDelegate

extension LoginView: UITextFieldDelegate {

    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        textField.resignFirstResponder()
        delegate?.loginView(self, didTapLoginWith: inputUserID)
        return true
    }
}
