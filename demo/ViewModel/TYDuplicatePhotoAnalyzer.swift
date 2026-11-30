import Foundation
import Photos
import CryptoKit

struct TYDuplicatePhotoAnalyzer {
    struct Group {
        let fingerprint: String
        let assets: [PHAsset]
    }

    private static let resourceManager = PHAssetResourceManager.default()
    private static let maxDisplayedGroups = 500
    private static let maxDisplayedAssets = 1000

    static func makeGroups(from assets: PHFetchResult<PHAsset>) -> [Group] {
        guard assets.count > 1 else { return [] }

        var dimensionCounts: [String: Int] = [:]
        dimensionCounts.reserveCapacity(min(assets.count, 10_000))
        for index in 0..<assets.count {
            let asset = assets.object(at: index)
            guard asset.mediaType == .image else { continue }
            dimensionCounts[dimensionKey(for: asset), default: 0] += 1
        }

        let cache = TYDuplicatePhotoHashCache()
        var firstAssetByHash: [String: PHAsset] = [:]
        firstAssetByHash.reserveCapacity(min(assets.count, 10_000))
        var duplicateBuckets: [String: [PHAsset]] = [:]
        var retainedAssetCount = 0

        for index in 0..<assets.count {
            autoreleasepool {
                let asset = assets.object(at: index)
                guard asset.mediaType == .image,
                      dimensionCounts[dimensionKey(for: asset), default: 0] > 1,
                      let fingerprint = cachedOrCalculatedFingerprint(for: asset, cache: cache) else { return }

                if var group = duplicateBuckets[fingerprint] {
                    guard group.count < maxDisplayedAssets else { return }
                    group.append(asset)
                    duplicateBuckets[fingerprint] = group
                    retainedAssetCount += 1
                } else if let firstAsset = firstAssetByHash.removeValue(forKey: fingerprint) {
                    guard duplicateBuckets.count < maxDisplayedGroups else { return }
                    duplicateBuckets[fingerprint] = [firstAsset, asset]
                    retainedAssetCount += 2
                } else {
                    firstAssetByHash[fingerprint] = asset
                }
            }
        }
        cache.save()

        return duplicateBuckets.map { fingerprint, assets in
            Group(fingerprint: fingerprint, assets: assets)
        }
        .sorted { lhs, rhs in
            let leftDate = lhs.assets.compactMap(\.creationDate).max() ?? .distantPast
            let rightDate = rhs.assets.compactMap(\.creationDate).max() ?? .distantPast
            return leftDate > rightDate
        }
    }

    private static func dimensionKey(for asset: PHAsset) -> String {
        "\(asset.pixelWidth)x\(asset.pixelHeight)"
    }

    private static func cachedOrCalculatedFingerprint(for asset: PHAsset, cache: TYDuplicatePhotoHashCache) -> String? {
        let key = cacheKey(for: asset)
        if let cached = cache.value(forKey: key) { return cached }
        guard let fingerprint = fingerprint(for: asset) else { return nil }
        cache.set(fingerprint, forKey: key)
        return fingerprint
    }

    private static func cacheKey(for asset: PHAsset) -> String {
        let modification = asset.modificationDate?.timeIntervalSince1970 ?? 0
        return "\(asset.localIdentifier)|\(modification)|\(asset.pixelWidth)x\(asset.pixelHeight)"
    }

    private static func fingerprint(for asset: PHAsset) -> String? {
        guard let resource = photoResource(for: asset) else { return nil }

        let options = PHAssetResourceRequestOptions()
        options.isNetworkAccessAllowed = false
        let accumulator = TYSHA256Accumulator()
        let semaphore = DispatchSemaphore(value: 0)
        var requestError: Error?

        resourceManager.requestData(
            for: resource,
            options: options,
            dataReceivedHandler: { data in accumulator.append(data) },
            completionHandler: { error in
                requestError = error
                semaphore.signal()
            }
        )
        semaphore.wait()

        guard requestError == nil else { return nil }
        return accumulator.finalize()
    }

    private static func photoResource(for asset: PHAsset) -> PHAssetResource? {
        let resources = PHAssetResource.assetResources(for: asset)
        return resources.first(where: { $0.type == .photo })
            ?? resources.first(where: { $0.type == .fullSizePhoto })
            ?? resources.first(where: { $0.type == .alternatePhoto })
    }
}

private final class TYSHA256Accumulator {
    private var hasher = SHA256()

    func append(_ data: Data) {
        hasher.update(data: data)
    }

    func finalize() -> String {
        hasher.finalize().map { String(format: "%02x", $0) }.joined()
    }
}

private final class TYDuplicatePhotoHashCache {
    private var values: [String: String]
    private let url: URL

    init() {
        let directory = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        url = directory.appendingPathComponent("TYDuplicatePhotoHashCache.json")
        values = (try? Data(contentsOf: url)).flatMap { try? JSONDecoder().decode([String: String].self, from: $0) } ?? [:]
    }

    func value(forKey key: String) -> String? {
        values[key]
    }

    func set(_ value: String, forKey key: String) {
        values[key] = value
    }

    func save() {
        guard let data = try? JSONEncoder().encode(values) else { return }
        try? data.write(to: url, options: .atomic)
    }
}
