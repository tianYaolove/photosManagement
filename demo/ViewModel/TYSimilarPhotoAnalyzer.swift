import Foundation
import Photos
import UIKit
import Vision

struct TYSimilarPhotoAnalyzer {
    struct Group {
        let assets: [PHAsset]
        let distance: Float
    }

    static let analysisLimit = 1000
    private static let maxGroups = 500
    private static let distanceThreshold: Float = 0.38
    private static let featureCache = NSCache<NSString, VNFeaturePrintObservation>()
    private static let featureCacheLimit = 2_000

    static func makeGroups(from assets: [PHAsset], completion: @escaping ([Group]) -> Void) {
        featureCache.countLimit = featureCacheLimit
        DispatchQueue.global(qos: .utility).async {
            let candidates = Array(assets.prefix(analysisLimit).filter { $0.mediaType == .image })
            var prints: [(asset: PHAsset, observation: VNFeaturePrintObservation)] = []
            prints.reserveCapacity(candidates.count)

            for asset in candidates {
                autoreleasepool {
                    let key = featureCacheKey(for: asset) as NSString
                    let observation: VNFeaturePrintObservation
                    if let cached = featureCache.object(forKey: key) {
                        observation = cached
                    } else {
                        guard let image = thumbnail(for: asset), let computed = featurePrint(for: image) else { return }
                        observation = computed
                        featureCache.setObject(computed, forKey: key)
                    }
                    prints.append((asset, observation))
                }
            }

            // Greedy representative matching avoids transitive chaining of unrelated photos.
            var groups: [Group] = []
            var consumed = Set<Int>()
            for i in prints.indices where !consumed.contains(i) {
                guard groups.count < maxGroups else { break }
                var members = [prints[i].asset]
                var distances: [Float] = []
                for j in prints.indices where j > i && !consumed.contains(j) {
                    var distance: Float = 0
                    guard (try? prints[i].observation.computeDistance(&distance, to: prints[j].observation)) != nil,
                          distance <= distanceThreshold else { continue }
                    members.append(prints[j].asset)
                    distances.append(distance)
                    consumed.insert(j)
                }
                if members.count > 1 {
                    consumed.insert(i)
                    groups.append(Group(assets: members, distance: distances.max() ?? 0))
                }
            }
            DispatchQueue.main.async { completion(groups) }
        }
    }

    private static func featureCacheKey(for asset: PHAsset) -> String {
        let modifiedAt = asset.modificationDate?.timeIntervalSince1970 ?? 0
        return "\(asset.localIdentifier)|\(modifiedAt)|\(asset.pixelWidth)x\(asset.pixelHeight)|vision-feature-v1"
    }

    private static func featurePrint(for image: UIImage) -> VNFeaturePrintObservation? {
        guard let cgImage = image.cgImage else { return nil }
        let request = VNGenerateImageFeaturePrintRequest()
        request.imageCropAndScaleOption = .scaleFit
        do {
            try VNImageRequestHandler(cgImage: cgImage, orientation: CGImagePropertyOrientation(image.imageOrientation)).perform([request])
            return request.results?.first
        } catch {
            return nil
        }
    }

    private static func thumbnail(for asset: PHAsset) -> UIImage? {
        let options = PHImageRequestOptions()
        options.deliveryMode = .highQualityFormat
        options.resizeMode = .fast
        options.isSynchronous = true
        options.isNetworkAccessAllowed = false
        var image: UIImage?
        PHImageManager.default().requestImage(for: asset, targetSize: CGSize(width: 256, height: 256), contentMode: .aspectFit, options: options) { result, info in
            guard info?[PHImageResultIsDegradedKey] as? Bool != true else { return }
            image = result
        }
        return image
    }
}

private extension CGImagePropertyOrientation {
    init(_ orientation: UIImage.Orientation) {
        switch orientation {
        case .up: self = .up
        case .down: self = .down
        case .left: self = .left
        case .right: self = .right
        case .upMirrored: self = .upMirrored
        case .downMirrored: self = .downMirrored
        case .leftMirrored: self = .leftMirrored
        case .rightMirrored: self = .rightMirrored
        @unknown default: self = .up
        }
    }
}
