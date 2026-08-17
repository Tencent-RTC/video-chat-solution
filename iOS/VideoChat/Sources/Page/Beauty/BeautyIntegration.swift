//
//  BeautyIntegration.swift
//  VideoChat
//
//  Copyright © 2026 Tencent. All rights reserved.
//

import UIKit

/// Single entry point for the beauty feature: the call page and the beauty preview page both go
/// through here, so neither depends on ``TEBeautyManager`` directly.
public enum BeautyIntegration {

    /// Used to avoid presenting the panel twice.
    private static weak var currentPanel: VideoChatBottomPanel?

    public static func isSupportTEBeauty() -> Bool {
        return TEBeautyManager.shared.isSupportTEBeauty()
    }

    public static func setupVideoProcessor() {
        TEBeautyManager.shared.setCustomVideoProcess()
    }

    /// Downloads the panel resources first if needed.
    public static func showBeautyPanel() {
        guard isSupportTEBeauty() else {
            print("[BeautyIntegration] showBeautyPanel skipped, beauty not supported")
            return
        }
        guard currentPanel == nil else { return }

        TEBeautyManager.shared.checkBeautyResource {
            DispatchQueue.main.async {
                realShowBeautyPanel()
            }
        }
    }

    /// Closes the panel without tearing down the beauty engine, so the effect keeps applying
    /// while the call continues in the float window (PiP).
    public static func dismissBeautyPanel() {
        currentPanel?.dismiss()
        currentPanel = nil
    }

    /// Call on ending the call or leaving the preview. Closes the panel and resets the engine.
    public static func resetBeauty() {
        dismissBeautyPanel()
        TEBeautyManager.shared.removeCustomVideoProcess()
        TEBeautyManager.shared.clearBeautyView()
    }

    private static func realShowBeautyPanel() {
        guard let contentView = TEBeautyPanelView.make(width: UIScreen.main.bounds.width) else { return }
        let panel = VideoChatBottomPanel()
        panel.setContent(contentView)
        panel.onDismiss = {
            // The SDK panel is a shared instance, so detach it on close to keep it reusable.
            contentView.detachPanel()
            currentPanel = nil
        }
        currentPanel = panel
        panel.show()
        VideoChatDataReporter.reportMetrics(.beautyPanel)
    }
}
