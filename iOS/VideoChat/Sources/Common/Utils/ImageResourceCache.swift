//
//  ImageResourceCache.swift
//  VideoChat
//
//  Copyright © 2026 Tencent. All rights reserved.
//

import Kingfisher
import UIKit

public final class ImageResourceCache {

    private let fileManager = FileManager.default
    private let cacheDirectory: URL

    public init() {
        let caches = fileManager.urls(for: .cachesDirectory, in: .userDomainMask).first
        ?? URL(fileURLWithPath: NSTemporaryDirectory())
        cacheDirectory = caches.appendingPathComponent("VideoChatImageCache", isDirectory: true)
        createCacheDirectoryIfNeeded()
    }

    public func cacheNetworkImage(_ urlString: String?, completion: @escaping (String?) -> Void) {
        guard let urlString = urlString, !urlString.isEmpty, let url = URL(string: urlString) else {
            completion(nil)
            return
        }

        let localURL = cacheDirectory.appendingPathComponent(cacheFileName(for: urlString))
        if fileManager.fileExists(atPath: localURL.path) {
            completion(localURL.path)
            return
        }

        KingfisherManager.shared.retrieveImage(with: url) { [weak self] result in
            guard let self = self else {
                completion(nil)
                return
            }
            switch result {
            case let .success(imageResult):
                let path = self.writeToDisk(image: imageResult.image, at: localURL)
                DispatchQueue.main.async { completion(path) }
            case let .failure(error):
                print("[ImageResourceCache] download failed: \(error.localizedDescription)")
                DispatchQueue.main.async { completion(nil) }
            }
        }
    }

    public func defaultAvatarPath() -> String? {
        let localURL = cacheDirectory.appendingPathComponent("default_avatar.png")
        if fileManager.fileExists(atPath: localURL.path) {
            return localURL.path
        }
        guard let image = AvatarView.defaultAvatarImage else { return nil }
        return writeToDisk(image: image, at: localURL)
    }

    // MARK: - Private

    private func createCacheDirectoryIfNeeded() {
        guard !fileManager.fileExists(atPath: cacheDirectory.path) else { return }
        try? fileManager.createDirectory(at: cacheDirectory, withIntermediateDirectories: true)
    }

    private func cacheFileName(for urlString: String) -> String {
        return "\(urlString.hashValue.magnitude).png"
    }

    private func writeToDisk(image: UIImage, at url: URL) -> String? {
        guard let data = image.pngData() else { return nil }
        do {
            try data.write(to: url, options: .atomic)
            return url.path
        } catch {
            print("[ImageResourceCache] write failed: \(error.localizedDescription)")
            return nil
        }
    }
}
