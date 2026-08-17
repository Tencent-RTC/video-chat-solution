//
//  PermissionRequest.swift
//  VideoChat
//
//  Copyright © 2026 Tencent. All rights reserved.
//

import AtomicXCore
import AVFoundation
import UIKit

public enum PermissionRequest {

    public static func requestPermissions(mediaType: CallMediaType,
                                          onGranted: @escaping () -> Void,
                                          onDenied: @escaping () -> Void) {
        requestAudio { audioGranted in
            guard audioGranted else {
                print("[PermissionRequest] microphone denied")
                DispatchQueue.main.async { onDenied() }
                return
            }
            guard mediaType == .video else {
                DispatchQueue.main.async { onGranted() }
                return
            }
            requestVideo { videoGranted in
                if !videoGranted {
                    print("[PermissionRequest] camera denied")
                }
                DispatchQueue.main.async {
                    videoGranted ? onGranted() : onDenied()
                }
            }
        }
    }

    private static func requestAudio(completion: @escaping (Bool) -> Void) {
        request(for: .audio, completion: completion)
    }

    private static func requestVideo(completion: @escaping (Bool) -> Void) {
#if targetEnvironment(simulator)
        print("[PermissionRequest] simulator detected, bypass camera check")
        completion(true)
#else
        request(for: .video, completion: completion)
#endif
    }

    private static func request(for mediaType: AVMediaType, completion: @escaping (Bool) -> Void) {
        switch AVCaptureDevice.authorizationStatus(for: mediaType) {
        case .authorized:
            completion(true)
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: mediaType) { granted in
                completion(granted)
            }
        case .denied, .restricted:
            completion(false)
        @unknown default:
            completion(false)
        }
    }
}
