//
//  GiftEffectPlayerView.swift
//  VideoChat
//
//  Copyright © 2026 Tencent. All rights reserved.
//

import TUICore
import UIKit

final class GiftEffectPlayerView: UIView {

    var onFinished: ((Int) -> Void)?

    private static let kServiceName = "TUIEffectPlayerService"
    private static let kGetView = "TCEffectAnimView"
    private static let kStartPlay = "startPlay"
    private static let kStopPlay = "stopPlay"
    private static let kParamPlayUrl = "playUrl"
    private static let kParamView = "view"

    private var animView: UIView?
    private var isPlaying = false
    private var hasSetup = false

    override init(frame: CGRect) {
        super.init(frame: frame)
        isUserInteractionEnabled = false
        clipsToBounds = true
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        animView?.frame = bounds
    }

    func isAvailable() -> Bool {
        ensureAnimView()
        return animView != nil
    }

    func playAnimation(_ playUrl: String) {
        guard !isPlaying else {
            onFinished?(-1)
            return
        }
        isPlaying = true
        ensureAnimView()

        guard let view = animView else {
            isPlaying = false
            onFinished?(-1)
            return
        }

        if playUrl.hasPrefix("http") {
            GiftResourceLoader.shared.load(urlString: playUrl) { [weak self] localPath in
                guard let self = self, self.isPlaying else { return }
                if let path = localPath {
                    self.startPlay(view: view, path: path)
                } else {
                    self.isPlaying = false
                    self.onFinished?(-10006)
                }
            }
        } else {
            startPlay(view: view, path: playUrl)
        }
    }

    func stopPlay() {
        isPlaying = false
        guard let view = animView else { return }
        TUICore.callService(Self.kServiceName,
                            method: Self.kStopPlay,
                            param: [Self.kParamView: view])
    }

    private func startPlay(view: UIView, path: String) {
        print("[GiftEffectPlayer] startPlay via TUICore: \(path)")
        let param: [String: Any] = [
            Self.kParamPlayUrl: path,
            Self.kParamView: view,
        ]
        TUICore.callService(Self.kServiceName,
                            method: Self.kStartPlay,
                            param: param,
                            resultCallback: { [weak self] code, _, _ in
            print("[GiftEffectPlayer] play finished, code=\(code)")
            self?.isPlaying = false
            self?.onFinished?(Int(code))
        })
    }

    private func ensureAnimView() {
        guard !hasSetup else { return }
        hasSetup = true

        let playerList = TUICore.getExtensionList(Self.kGetView, param: [:])
        guard let view = playerList.first?.data?[Self.kGetView] as? UIView else {
            print("[GiftEffectPlayer]",
                  "TCEffectAnimView unavailable, TCEffectPlayerKit is not linked or +load never ran")
            return
        }
        addSubview(view)
        view.frame = bounds
        animView = view
        print("[GiftEffectPlayer] TCEffectAnimView created via TUICore, frame=\(bounds)")
    }
}
