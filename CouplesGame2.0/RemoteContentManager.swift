// RemoteContentManager.swift
// Handles fetching, caching, and ETag tracking for remote content.json
import Foundation

final class RemoteContentManager {
    static let shared = RemoteContentManager()
    private init() {}

    // MARK: - Constants
    let remoteURL = URL(string: "https://autumn-star-86a9.even-kildal.workers.dev/content.json")!
    private let etagKey = "remoteContent.etag"
    private let lastFetchKey = "remoteContent.lastFetch"
    private let cacheFileName = "remote_content.json"
    private let fetchInterval: TimeInterval = 15 * 60 // 15 minutes

    private var cacheURL: URL {
        let caches = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first!
        return caches.appendingPathComponent(cacheFileName)
    }

    // MARK: - Cached Data
    func cachedData() -> Data? {
        try? Data(contentsOf: cacheURL)
    }

    // MARK: - Remote Fetching
    enum FetchResult {
        case noChange
        case updated(Data)
    }

    @discardableResult
    func fetchIfNeeded(force: Bool = false) async -> Result<FetchResult, Error> {
        let lastFetch = UserDefaults.standard.object(forKey: lastFetchKey) as? Date ?? .distantPast
        let now = Date()
        if !force && now.timeIntervalSince(lastFetch) < fetchInterval {
            return .success(.noChange)
        }
        var request = URLRequest(url: remoteURL)
        if let etag = UserDefaults.standard.string(forKey: etagKey) {
            request.setValue(etag, forHTTPHeaderField: "If-None-Match")
        }
        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse else {
                return .failure(RemoteContentError.invalidResponse)
            }
            if http.statusCode == 304 {
                UserDefaults.standard.set(now, forKey: lastFetchKey)
                return .success(.noChange)
            } else if http.statusCode == 200 {
                // Save data, ETag, and lastFetch
                try? data.write(to: cacheURL, options: .atomic)
                if let etag = http.value(forHTTPHeaderField: "ETag") {
                    UserDefaults.standard.set(etag, forKey: etagKey)
                }
                UserDefaults.standard.set(now, forKey: lastFetchKey)
                return .success(.updated(data))
            } else {
                return .failure(RemoteContentError.unexpectedStatus(http.statusCode))
            }
        } catch {
            return .failure(error)
        }
    }

    enum RemoteContentError: Error {
        case invalidResponse
        case unexpectedStatus(Int)
    }
}
