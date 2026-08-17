//
//  GiftResourceLoader.swift
//  VideoChat
//
//  Copyright © 2026 Tencent. All rights reserved.
//

import CommonCrypto
import Foundation

final class GiftResourceLoader {

    static let shared = GiftResourceLoader()

    private let fileManager = FileManager.default
    private lazy var cacheDir: URL = {
        let caches = fileManager.urls(for: .cachesDirectory, in: .userDomainMask).first!
        return caches.appendingPathComponent("gift_effects", isDirectory: true)
    }()

    private init() {
        try? fileManager.createDirectory(at: cacheDir, withIntermediateDirectories: true)
    }

    func load(urlString: String, completion: @escaping (String?) -> Void) {
        let localFile = cacheDir.appendingPathComponent(cacheFileName(for: urlString))
        if fileManager.fileExists(atPath: localFile.path),
           let attributes = try? fileManager.attributesOfItem(atPath: localFile.path),
           let size = attributes[.size] as? Int64, size > 0 {
            print("[GiftResourceLoader] cache hit: \(localFile.path)")
            DispatchQueue.main.async { completion(localFile.path) }
            return
        }
        DispatchQueue.global().async { [self] in
            let path = download(urlString, to: localFile)
            DispatchQueue.main.async { completion(path) }
        }
    }

    private func download(_ urlString: String, to dest: URL) -> String? {
        guard let url = URL(string: urlString) else {
            print("[GiftResourceLoader] invalid url: \(urlString)")
            return nil
        }
        do {
            print("[GiftResourceLoader] downloading: \(urlString)")
            let data = try Data(contentsOf: url)
            try fileManager.createDirectory(at: dest.deletingLastPathComponent(), withIntermediateDirectories: true)
            try data.write(to: dest, options: .atomic)
            print("[GiftResourceLoader] done: \(dest.path) size=\(data.count)")
            return dest.path
        } catch {
            print("[GiftResourceLoader] download failed: \(error.localizedDescription)")
            try? fileManager.removeItem(at: dest)
            return nil
        }
    }

    private func cacheFileName(for urlString: String) -> String {
        let ext = urlString.components(separatedBy: ".").last?.components(separatedBy: "?").first ?? "mp4"
        return "gift_\(md5(urlString)).\(ext)"
    }

    private func md5(_ text: String) -> String {
        let data = Data(text.utf8)
        var digest = [UInt8](repeating: 0, count: Int(CC_MD5_DIGEST_LENGTH))
        data.withUnsafeBytes { ptr in
            _ = CC_MD5(ptr.baseAddress, CC_LONG(data.count), &digest)
        }
        return digest.map { String(format: "%02x", $0) }.joined()
    }
}
