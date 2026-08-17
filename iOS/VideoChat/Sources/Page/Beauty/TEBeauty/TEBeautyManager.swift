//
//  TEBeautyManager.swift
//  VideoChat
//
//  Copyright © 2026 Tencent. All rights reserved.
//

import RTCRoomEngine
import TUICore
#if canImport(TXLiteAVSDK_Professional)
import TXLiteAVSDK_Professional
#elseif canImport(TXLiteAVSDK_TRTC)
import TXLiteAVSDK_TRTC
#endif
import UIKit

/// Bridges the app to the Tencent Effect SDK through TUICore services exposed by
/// `TEBeautyKitWrapper`, so no business code depends on the effect SDK directly. When the beauty
/// pod is absent, ``isSupportTEBeauty()`` returns `false` and every entry point degrades.
public final class TEBeautyManager: NSObject {

    static let kPanelHeight: CGFloat = 250

    public static let shared = TEBeautyManager()

    /// TUICore service and extension identifiers, matching `TEBeautyKitWrapper` verbatim.
    private enum ServiceKey {
        static let getBeautyPanel = "TUICore_TEBeautyExtension_GetBeautyPanel"
        static let destroyBeautyPanel = "TUICore_TEBeautyExtension_Destroy_BeautyPanel"
        static let beautyService = "TUICore_TEBeautyService"
        static let processVideoFrameWithPixelData = "TUICore_TEBeautyService_ProcessVideoFrameWithPixelData"
        static let processVideoFramePixelValue = "TUICore_TEBeautyService_ProcessVideoFrame_PixelValue"
        static let checkResource = "TUICore_TEBeautyService_CheckResource"
    }

    private var isVideoProcessorAttached = false

    /// Keeps the SDK panel (and its beauty engine) alive after the sheet closes, so the effect
    /// stays applied for the whole call and only resets on ``clearBeautyView()``.
    private var cachedBeautyPanel: UIView?

    private lazy var trtcCloud: TRTCCloud = TUICallEngine.createInstance().getTRTCCloudInstance()

    private override init() {
        super.init()
    }

    /// Whether this build ships the beauty feature, probed via the wrapper's TUICore service.
    public func isSupportTEBeauty() -> Bool {
        return TUICore.getService(ServiceKey.beautyService) != nil
    }

    public func obtainBeautyPanel(width: CGFloat) -> UIView? {
        let extensionList = TUICore.getExtensionList(ServiceKey.getBeautyPanel,
                                                     param: ["width": width, "height": Self.kPanelHeight])
        let panel = extensionList.first?.data?[ServiceKey.getBeautyPanel] as? UIView
        cachedBeautyPanel = panel
        return panel
    }

    public func clearBeautyView() {
        TUICore.callService(ServiceKey.beautyService, method: ServiceKey.destroyBeautyPanel, param: nil)
        cachedBeautyPanel = nil
    }

    public func checkBeautyResource(completion: @escaping () -> Void) {
        guard isSupportTEBeauty() else {
            print("[TEBeautyManager] checkBeautyResource skipped, beauty not supported")
            return
        }
        TUICore.callService(ServiceKey.beautyService,
                            method: ServiceKey.checkResource,
                            param: nil) { code, message, _ in
            guard code == 0 else {
                print("[TEBeautyManager]", "checkBeautyResource failed, code=\(code) message=\(message ?? "")")
                return
            }
            completion()
        }
    }

    /// Installs the video pre-processor so beauty applies to the local capture stream.
    /// Idempotent: attaching twice would replace the delegate and drop frames.
    public func setCustomVideoProcess() {
        guard isSupportTEBeauty() else {
            print("[TEBeautyManager] setCustomVideoProcess skipped, beauty not supported")
            return
        }
        guard !isVideoProcessorAttached else { return }
        isVideoProcessorAttached = true
        trtcCloud.setLocalVideoProcessDelegete(self, pixelFormat: ._32BGRA, bufferType: .pixelBuffer)
        print("[TEBeautyManager] video processor attached")
    }

    public func removeCustomVideoProcess() {
        guard isVideoProcessorAttached else { return }
        isVideoProcessorAttached = false
        trtcCloud.setLocalVideoProcessDelegete(nil, pixelFormat: ._32BGRA, bufferType: .pixelBuffer)
        print("[TEBeautyManager] video processor detached")
    }

    func startLocalPreview(in view: UIView) {
        trtcCloud.startLocalPreview(true, view: view)
    }

    func stopLocalPreview() {
        trtcCloud.stopLocalPreview()
    }
}

// MARK: - TRTCVideoFrameDelegate

extension TEBeautyManager: TRTCVideoFrameDelegate {

    /// - Note: The `CVPixelBuffer` must cross the TUICore service boundary as a raw pointer
    ///   wrapped in an `NSValue`; that is the wrapper's contract, passing the object fails.
    public func onProcessVideoFrame(_ srcFrame: TRTCVideoFrame, dstFrame: TRTCVideoFrame) -> UInt32 {
        guard let pixelBuffer = srcFrame.pixelBuffer else { return 0 }
        let pixelBufferValue = NSValue(pointer: Unmanaged.passUnretained(pixelBuffer).toOpaque())
        let result = TUICore.callService(ServiceKey.beautyService,
                                         method: ServiceKey.processVideoFrameWithPixelData,
                                         param: [ServiceKey.processVideoFramePixelValue: pixelBufferValue])
        guard let resultValue = result as? NSValue, let pointerValue = resultValue.pointerValue else { return 0 }
        dstFrame.pixelBuffer = Unmanaged<CVPixelBuffer>.fromOpaque(pointerValue).takeUnretainedValue()
        return 0
    }
}
