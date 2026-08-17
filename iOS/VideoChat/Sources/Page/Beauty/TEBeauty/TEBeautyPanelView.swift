//
//  TEBeautyPanelView.swift
//  VideoChat
//
//  Copyright © 2026 Tencent. All rights reserved.
//

import SnapKit
import UIKit

/// Container that hosts the effect SDK's beauty panel inside a bottom sheet.
class TEBeautyPanelView: UIView {

    private weak var beautyPanel: UIView?

    static func make(width: CGFloat) -> TEBeautyPanelView? {
        guard let panel = TEBeautyManager.shared.obtainBeautyPanel(width: width) else {
            print("[TEBeautyPanelView] obtain beauty panel failed")
            return nil
        }
        return TEBeautyPanelView(panel: panel)
    }

    private init(panel: UIView) {
        super.init(frame: .zero)
        beautyPanel = panel
        // The wrapper caches a single panel instance, so detach it from its previous parent
        // before showing it again.
        panel.removeFromSuperview()
        addSubview(panel)
        panel.snp.makeConstraints { make in
            make.edges.equalToSuperview()
        }
        snp.makeConstraints { make in
            make.height.equalTo(TEBeautyManager.kPanelHeight)
        }
        TEBeautyManager.shared.setCustomVideoProcess()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    /// Without this the SDK panel would be released along with this view and could not be reused.
    func detachPanel() {
        beautyPanel?.removeFromSuperview()
    }
}
