import AVFoundation
import Foundation
import Photos
import Vision

struct TYSimilarVideoAnalyzer {
    struct Group {
        let assets: [PHAsset]
        let distance: Float
    }

    static let analysisLimit = 300
    private static let sampleCount = 5
    private static let maxGroups = 150
    private static let distanceThreshold: Float = 0.42
    private static let maximumFrameDistance: Float = 0.68
    private static let signatureCache = NSCache<NSString, TYVideoSignatureBox>()

    static func makeGroups(from assets: [PHAsset], completion: @escaping ([Group]) -> Void) {
        signatureCache.countLimit = analysisLimit * 2
        DispatchQueue.global(qos: .utility).async {
            let candidates = Array(assets.prefix(analysisLimit).filter { $0.mediaType == .video })
            var signatures: [(asset: PHAsset, signature: TYVideoSignature)] = []
            signatures.reserveCapacity(candidates.count)

            for asset in candidates {
                autoreleasepool {
                    guard let signature = cachedSignature(for: asset) else { return }
                    signatures.append((asset, signature))
                }
            }

            var groups: [Group] = []
            var consumed = Set<Int>()
            for i in signatures.indices where !consumed.contains(i) {
                guard groups.count < maxGroups else { break }
                var members = [signatures[i].asset]
                var distances: [Float] = []

                for j in signatures.indices where j > i && !consumed.contains(j) {
                    guard let distance = videoDistance(signatures[i].signature, signatures[j].signature),
                          distance <= distanceThreshold else { continue }
                    members.append(signatures[j].asset)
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

    private static func cachedSignature(for asset: PHAsset) -> TYVideoSignature? {
        let key = cacheKey(for: asset) as NSString
        if let cached = signatureCache.object(forKey: key) {
            return cached.signature
        }
        guard let signature = makeSignature(for: asset) else { return nil }
        signatureCache.setObject(TYVideoSignatureBox(signature), forKey: key)
        return signature
    }

    private static func cacheKey(for asset: PHAsset) -> String {
        let modifiedAt = asset.modificationDate?.timeIntervalSince1970 ?? 0
        return "\(asset.localIdentifier)|\(modifiedAt)|\(asset.duration)|\(asset.pixelWidth)x\(asset.pixelHeight)|video-feature-v1"
    }

    private static func makeSignature(for asset: PHAsset) -> TYVideoSignature? {
        guard let avAsset = requestAVAsset(for: asset), avAsset.duration.isNumeric else { return nil }
        let duration = CMTimeGetSeconds(avAsset.duration)
        guard duration.isFinite, duration > 0 else { return nil }

        let generator = AVAssetImageGenerator(asset: avAsset)
        generator.appliesPreferredTrackTransform = true
        generator.maximumSize = CGSize(width: 256, height: 256)
        generator.requestedTimeToleranceBefore = .zero
        generator.requestedTimeToleranceAfter = .zero

        var observations: [VNFeaturePrintObservation] = []
        observations.reserveCapacity(sampleCount)
        for index in 0..<sampleCount {
            let progress = (Double(index) + 0.5) / Double(sampleCount)
            let time = CMTime(seconds: duration * progress, preferredTimescale: 600)
            guard let image = try? generator.copyCGImage(at: time, actualTime: nil),
                  let observation = featurePrint(for: image) else { continue }
            observations.append(observation)
        }
        guard observations.count >= max(2, sampleCount / 2) else { return nil }
        return TYVideoSignature(duration: duration, observations: observations)
    }

    private static func requestAVAsset(for asset: PHAsset) -> AVAsset? {
        let options = PHVideoRequestOptions()
        options.version = .current
        options.deliveryMode = .highQualityFormat
        options.isNetworkAccessAllowed = false

        let semaphore = DispatchSemaphore(value: 0)
        var requestedAsset: AVAsset?
        PHImageManager.default().requestAVAsset(forVideo: asset, options: options) { avAsset, _, _ in
            requestedAsset = avAsset
            semaphore.signal()
        }
        semaphore.wait()
        return requestedAsset
    }

    private static func featurePrint(for image: CGImage) -> VNFeaturePrintObservation? {
        let request = VNGenerateImageFeaturePrintRequest()
        request.imageCropAndScaleOption = .scaleFit
        do {
            try VNImageRequestHandler(cgImage: image, options: [:]).perform([request])
            return request.results?.first
        } catch {
            return nil
        }
    }

    private static func videoDistance(_ lhs: TYVideoSignature, _ rhs: TYVideoSignature) -> Float? {
        guard !lhs.observations.isEmpty, !rhs.observations.isEmpty else { return nil }
        let durationRatio = min(lhs.duration, rhs.duration) / max(lhs.duration, rhs.duration)
        guard durationRatio >= 0.55 else { return nil }

        let forward = nearestFrameDistances(from: lhs.observations, to: rhs.observations)
        let backward = nearestFrameDistances(from: rhs.observations, to: lhs.observations)
        let allDistances = forward + backward
        guard allDistances.count >= 2, allDistances.max() ?? .greatestFiniteMagnitude <= maximumFrameDistance else {
            return nil
        }
        return allDistances.reduce(0, +) / Float(allDistances.count)
    }

    private static func nearestFrameDistances(
        from source: [VNFeaturePrintObservation],
        to target: [VNFeaturePrintObservation]
    ) -> [Float] {
        source.compactMap { sourceObservation in
            var nearest: Float = .greatestFiniteMagnitude
            for targetObservation in target {
                var distance: Float = 0
                guard (try? sourceObservation.computeDistance(&distance, to: targetObservation)) != nil else { continue }
                nearest = min(nearest, distance)
            }
            return nearest.isFinite ? nearest : nil
        }
    }
}

private struct TYVideoSignature {
    let duration: Double
    let observations: [VNFeaturePrintObservation]
}

private final class TYVideoSignatureBox {
    let signature: TYVideoSignature

    init(_ signature: TYVideoSignature) {
        self.signature = signature
    }
}
