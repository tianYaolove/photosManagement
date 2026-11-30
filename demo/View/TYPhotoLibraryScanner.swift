import Photos
import UIKit

enum TYPhotoLibraryScannerError: LocalizedError, Sendable {
    case notAuthorized
    #if DEBUG
    case demoFailure
    #endif

    var errorDescription: String? {
        switch self {
        case .notAuthorized:
            return "照片图库访问状态已变化，请重新授权后再试。"
        #if DEBUG
        case .demoFailure:
            return "这是一次模拟读取失败。点击重新读取，即可继续读取图库。"
        #endif
        }
    }
}

nonisolated struct TYPhotoLibraryScanResult: Sendable {
    struct Asset: Sendable {
        let photoAsset: PHAsset
        let title: String
        let detail: String
        let sizeText: String
        let dateText: String
        let estimatedBytes: Int64
    }

    struct Bucket: Sendable {
        var count = 0
        var estimatedBytes: Int64 = 0
        var items: [Asset] = []
    }

    var photoCount = 0
    var videoCount = 0
    var estimatedBytes: Int64 = 0
    var photoItems: [Asset] = []
    var videoItems: [Asset] = []
    var buckets: [MediaCategory: Bucket] = [:]
    var duplicateGroups: [TYDuplicatePhotoAnalyzer.Group] = []
    var similarPhotoGroups: [TYSimilarPhotoAnalyzer.Group] = []
    var similarVideoGroups: [TYSimilarVideoAnalyzer.Group] = []
}

@MainActor
final class TYPhotoLibraryScanner {
    static let shared = TYPhotoLibraryScanner()

    private let workerQueue = DispatchQueue(label: "com.demo.photo-library-scan", qos: .userInitiated)
    private let imageManager = PHCachingImageManager()

    var authorizationStatus: PHAuthorizationStatus {
        PHPhotoLibrary.authorizationStatus(for: .readWrite)
    }

    func requestAccessIfNeeded() async -> PHAuthorizationStatus {
        let status = authorizationStatus
        guard status == .notDetermined else { return status }
        return await PHPhotoLibrary.requestAuthorization(for: .readWrite)
    }

    func scan() async -> Result<TYPhotoLibraryScanResult, TYPhotoLibraryScannerError> {
        await withCheckedContinuation { continuation in
            workerQueue.async {
                do {
                    continuation.resume(returning: .success(try Self.buildResult()))
                } catch let error as TYPhotoLibraryScannerError {
                    continuation.resume(returning: .failure(error))
                } catch {
                    continuation.resume(returning: .failure(.notAuthorized))
                }
            }
        }
    }

    private nonisolated static func buildResult() throws -> TYPhotoLibraryScanResult {
        let status = PHPhotoLibrary.authorizationStatus(for: .readWrite)
        guard status == .authorized || status == .limited else {
            throw TYPhotoLibraryScannerError.notAuthorized
        }
        let mediaTypeImage = PHAssetMediaType.image.rawValue
        let mediaTypeVideo = PHAssetMediaType.video.rawValue
        let options = PHFetchOptions()
        options.predicate = NSPredicate(format: "mediaType == %d OR mediaType == %d", mediaTypeImage, mediaTypeVideo)
        options.sortDescriptors = [NSSortDescriptor(key: "creationDate", ascending: false)]
        let assets = PHAsset.fetchAssets(with: options)
        let maxItemsPerCategory = 1000
        let dateFormatter = DateFormatter()
        dateFormatter.locale = Locale(identifier: "zh_CN")
        dateFormatter.dateFormat = "yyyy 年 M 月 d 日"
        var result = TYPhotoLibraryScanResult()

        func record(_ asset: PHAsset, in category: MediaCategory, estimatedBytes: Int64, item: inout TYPhotoLibraryScanResult.Asset?) {
            var bucket = result.buckets[category, default: .init()]
            bucket.count += 1
            bucket.estimatedBytes += estimatedBytes
            guard bucket.items.count < maxItemsPerCategory else {
                result.buckets[category] = bucket
                return
            }
            let row = item ?? makeItem(from: asset, estimatedBytes: estimatedBytes, dateFormatter: dateFormatter)
            item = row
            bucket.items.append(row)
            result.buckets[category] = bucket
        }

        // Aggregate the entire authorized fetch result without building a row for every asset.
        let batchSize = 256
        let assetCount = assets.count
        for start in stride(from: 0, to: assetCount, by: batchSize) {
            autoreleasepool {
                for index in start..<min(start + batchSize, assetCount) {
                    let asset = assets.object(at: index)
                    var item: TYPhotoLibraryScanResult.Asset?
                    switch asset.mediaType {
                    case .video:
                        result.videoCount += 1
                        let bytes = max(Int64(max(asset.duration, 0) * 2_000_000), 1_000_000)
                        result.estimatedBytes += bytes
                        if result.videoItems.count < maxItemsPerCategory {
                            item = makeItem(from: asset, estimatedBytes: bytes, dateFormatter: dateFormatter)
                            result.videoItems.append(item!)
                        }
                        record(asset, in: .videos, estimatedBytes: bytes, item: &item)
                    case .image:
                        result.photoCount += 1
                        let isScreenshot = asset.mediaSubtypes.contains(.photoScreenshot)
                        let isPanorama = asset.mediaSubtypes.contains(.photoPanorama)
                        let bytes = max(Int64(asset.pixelWidth) * Int64(asset.pixelHeight) / 2, 100_000)
                        result.estimatedBytes += bytes
                        if result.photoItems.count < maxItemsPerCategory {
                            item = makeItem(from: asset, estimatedBytes: bytes, dateFormatter: dateFormatter)
                            result.photoItems.append(item!)
                        }
                        guard isScreenshot || isPanorama else { continue }
                        if isScreenshot { record(asset, in: .screenshots, estimatedBytes: bytes, item: &item) }
                        if isPanorama { record(asset, in: .panoramas, estimatedBytes: bytes, item: &item) }
                    default:
                        continue
                    }
                }
            }
        }
        return result
    }

    private nonisolated static func makeItem(
        from asset: PHAsset,
        estimatedBytes: Int64,
        dateFormatter: DateFormatter,
    ) -> TYPhotoLibraryScanResult.Asset {
        let isVideo = asset.mediaType == .video
        let resources = PHAssetResource.assetResources(for: asset)
        let primaryType: PHAssetResourceType = isVideo ? .video : .photo
        let filename = (resources.first { $0.type == primaryType } ?? resources.first)?.originalFilename
        let dimensions = "\(asset.pixelWidth) × \(asset.pixelHeight)"
        let seconds = max(Int(asset.duration.rounded()), 0)
        let duration = String(format: "%02d:%02d", seconds / 60, seconds % 60)
        return .init(
            photoAsset: asset,
            title: filename ?? (isVideo ? "视频" : "图片"),
            detail: isVideo ? "\(duration) · \(dimensions)" : dimensions,
            sizeText: "估算 \(ByteCountFormatter.string(fromByteCount: estimatedBytes, countStyle: .file))",
            dateText: asset.creationDate.map { dateFormatter.string(from: $0) } ?? "未知日期",
            estimatedBytes: estimatedBytes
        )
    }

    func analyzeSimilarVideos(completion: @escaping ([TYSimilarVideoAnalyzer.Group]) -> Void) {
        workerQueue.async {
            let options = PHFetchOptions()
            options.predicate = NSPredicate(format: "mediaType == %d", PHAssetMediaType.video.rawValue)
            options.sortDescriptors = [NSSortDescriptor(key: "creationDate", ascending: false)]
            let fetchResult = PHAsset.fetchAssets(with: options)
            var assets: [PHAsset] = []
            assets.reserveCapacity(min(fetchResult.count, TYSimilarVideoAnalyzer.analysisLimit))
            for index in 0..<min(fetchResult.count, TYSimilarVideoAnalyzer.analysisLimit) {
                assets.append(fetchResult.object(at: index))
            }
            TYSimilarVideoAnalyzer.makeGroups(from: assets, completion: completion)
        }
    }

    func analyzeDuplicatePhotos(completion: @escaping ([TYDuplicatePhotoAnalyzer.Group]) -> Void) {
        workerQueue.async {
            let options = PHFetchOptions()
            options.predicate = NSPredicate(format: "mediaType == %d", PHAssetMediaType.image.rawValue)
            options.sortDescriptors = [NSSortDescriptor(key: "creationDate", ascending: false)]
            let assets = PHAsset.fetchAssets(with: options)
            let groups = TYDuplicatePhotoAnalyzer.makeGroups(from: assets)
            DispatchQueue.main.async { completion(groups) }
        }
    }

    func requestThumbnail(for asset: PHAsset, targetSize: CGSize, completion: @escaping @MainActor (UIImage) -> Void) -> PHImageRequestID {
        let options = PHImageRequestOptions()
        options.deliveryMode = .opportunistic
        options.resizeMode = .fast
        options.isNetworkAccessAllowed = false
        return imageManager.requestImage(for: asset, targetSize: targetSize, contentMode: .aspectFill, options: options) { image, _ in
            guard let image else { return }
            DispatchQueue.main.async { completion(image) }
        }
    }

    func cancelThumbnail(_ requestID: PHImageRequestID) {
        imageManager.cancelImageRequest(requestID)
    }
}
