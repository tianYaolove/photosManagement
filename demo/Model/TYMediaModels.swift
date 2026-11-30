import UIKit
import Photos

enum TYMediaCategoryState: Equatable {
    case pending
    case ready
    case empty
    case error(String)
    case permissionRequired
    case restricted

    var symbolName: String {
        switch self {
        case .pending: return "hourglass"
        case .ready: return "checkmark.circle.fill"
        case .empty: return "photo.on.rectangle.angled"
        case .error: return "exclamationmark.triangle.fill"
        case .permissionRequired, .restricted: return "lock.fill"
        }
    }
}

struct TYMediaItem {
    let id: UUID
    let photoAsset: PHAsset?
    var localIdentifier: String? { photoAsset?.localIdentifier }
    let title: String
    let detail: String
    let sizeText: String
    let dateText: String
    let symbolName: String
    let tintColor: UIColor
    let isVideo: Bool

    init(title: String, detail: String, sizeText: String, dateText: String, symbolName: String,
         tintColor: UIColor, isVideo: Bool = false, photoAsset: PHAsset? = nil) {
        id = UUID()
        self.photoAsset = photoAsset
        self.title = title
        self.detail = detail
        self.sizeText = sizeText
        self.dateText = dateText
        self.symbolName = symbolName
        self.tintColor = tintColor
        self.isVideo = isVideo
    }
}

struct MediaGroup {
    let id: UUID
    let title: String
    let subtitle: String
    let similarityText: String
    let items: [TYMediaItem]

    init(title: String, subtitle: String, similarityText: String, items: [TYMediaItem]) {
        id = UUID()
        self.title = title
        self.subtitle = subtitle
        self.similarityText = similarityText
        self.items = items
    }
}

nonisolated enum MediaCategory: CaseIterable, Hashable, Sendable {
    case similarPhotos
    case duplicatePhotos
    case similarVideos
    case screenshots
    case panoramas
    case videos

    var title: String {
        switch self {
        case .similarPhotos: return "相似图片"
        case .duplicatePhotos: return "重复图片"
        case .similarVideos: return "相似视频"
        case .screenshots: return "屏幕截图"
        case .panoramas: return "全景图片"
        case .videos: return "视频"
        }
    }

    var subtitle: String {
        switch self {
        case .similarPhotos: return "根据图像内容分析相似照片"
        case .duplicatePhotos: return "内容哈希完全一致的图片"
        case .similarVideos: return "根据视频画面和时长分析相似视频"
        case .screenshots: return "集中查看手机截图"
        case .panoramas: return "查看宽幅全景照片"
        case .videos: return "浏览全部视频文件"
        }
    }

    var symbolName: String {
        switch self {
        case .similarPhotos: return "square.stack.3d.up"
        case .duplicatePhotos: return "doc.on.doc"
        case .similarVideos: return "film.stack"
        case .screenshots: return "rectangle.inset.filled"
        case .panoramas: return "panorama"
        case .videos: return "video"
        }
    }

    @MainActor var tintColor: UIColor {
        switch self {
        case .similarPhotos: return UIColor(red: 0.36, green: 0.32, blue: 0.95, alpha: 1)
        case .duplicatePhotos: return UIColor(red: 0.96, green: 0.42, blue: 0.38, alpha: 1)
        case .similarVideos: return UIColor(red: 0.17, green: 0.60, blue: 0.91, alpha: 1)
        case .screenshots: return UIColor(red: 0.98, green: 0.58, blue: 0.18, alpha: 1)
        case .panoramas: return UIColor(red: 0.18, green: 0.70, blue: 0.56, alpha: 1)
        case .videos: return UIColor(red: 0.60, green: 0.38, blue: 0.89, alpha: 1)
        }
    }

    var usesGroups: Bool {
        self == .similarPhotos || self == .duplicatePhotos || self == .similarVideos
    }
}

struct MediaCategoryModel {
    let category: MediaCategory
    let countText: String
    let storageText: String
    let previewItems: [TYMediaItem]
    let groups: [MediaGroup]
    let listItems: [TYMediaItem]
    let listStatusText: String?
    let state: TYMediaCategoryState

    var storageSummary: String { storageText.hasPrefix("估算") ? storageText : "占用 \(storageText)" }
    var title: String { category.title }
    var subtitle: String { category.subtitle }
    var tintColor: UIColor { category.tintColor }
    var symbolName: String { category.symbolName }
}

final class DemoDataStore {
    static let shared = DemoDataStore()

    private(set) var categories: [MediaCategoryModel] = []
    private(set) var totalPhotoCount = 0
    private(set) var totalVideoCount = 0
    private(set) var totalEstimatedBytes: Int64 = 0
    private var currentResult: TYPhotoLibraryScanResult?
    private var similarAnalysisComplete = false
    private var duplicateAnalysisComplete = false
    private var similarVideoAnalysisComplete = false

    private init() { showPlaceholder("待授权", state: .pending) }

    func model(for category: MediaCategory) -> MediaCategoryModel {
        categories.first { $0.category == category } ?? placeholder(for: category, message: "待授权", state: .pending)
    }

    func showPlaceholder(_ message: String, state: TYMediaCategoryState) {
        totalPhotoCount = 0
        totalVideoCount = 0
        totalEstimatedBytes = 0
        currentResult = nil
        similarAnalysisComplete = false
        duplicateAnalysisComplete = false
        similarVideoAnalysisComplete = false
        categories = MediaCategory.allCases.map { placeholder(for: $0, message: message, state: state) }
    }

    func update(with result: TYPhotoLibraryScanResult) {
        totalPhotoCount = result.photoCount
        totalVideoCount = result.videoCount
        totalEstimatedBytes = result.estimatedBytes
        currentResult = result
        similarAnalysisComplete = false
        duplicateAnalysisComplete = false
        similarVideoAnalysisComplete = false
        categories = MediaCategory.allCases.map { buildModel(for: $0, result: result) }
    }

    func updateSimilarPhotoGroups(_ groups: [TYSimilarPhotoAnalyzer.Group]) {
        guard var result = currentResult else { return }
        result.similarPhotoGroups = groups
        currentResult = result
        similarAnalysisComplete = true
        categories = MediaCategory.allCases.map { buildModel(for: $0, result: result) }
    }

    func updateDuplicatePhotoGroups(_ groups: [TYDuplicatePhotoAnalyzer.Group]) {
        guard var result = currentResult else { return }
        result.duplicateGroups = groups
        currentResult = result
        duplicateAnalysisComplete = true
        categories = MediaCategory.allCases.map { buildModel(for: $0, result: result) }
    }

    func updateSimilarVideoGroups(_ groups: [TYSimilarVideoAnalyzer.Group]) {
        guard var result = currentResult else { return }
        result.similarVideoGroups = groups
        currentResult = result
        similarVideoAnalysisComplete = true
        categories = MediaCategory.allCases.map { buildModel(for: $0, result: result) }
    }

    private func buildModel(for category: MediaCategory, result: TYPhotoLibraryScanResult) -> MediaCategoryModel {
        if category == .duplicatePhotos {
            return buildDuplicatePhotoModel(from: result)
        }
        if category == .similarPhotos {
            return buildSimilarPhotoModel(from: result)
        }
        if category == .similarVideos {
            return buildSimilarVideoModel(from: result)
        }

        let bucket = result.buckets[category] ?? .init()
        let items = bucket.items.map { makeItem(from: $0, category: category) }
        let countText = "\(bucket.count.formatted()) \(category == .videos ? "个" : "张")"
        let storageText = bucket.count == 0 ? "0 KB" : "估算 \(formatBytes(bucket.estimatedBytes))"
        let status = bucket.count == 0 ? "当前可见图库中没有此类媒体。" : (bucket.count > items.count ? "仅展示最近的 \(items.count.formatted()) 项" : nil)
        return MediaCategoryModel(category: category, countText: countText, storageText: storageText, previewItems: Array(items.prefix(3)), groups: [], listItems: items, listStatusText: status, state: bucket.count == 0 ? .empty : .ready)
    }

    private func buildSimilarVideoModel(from result: TYPhotoLibraryScanResult) -> MediaCategoryModel {
        let groups = result.similarVideoGroups.enumerated().map { index, group in
            let items = group.assets.map { makeItem(from: $0, category: .similarVideos) }
            return MediaGroup(title: "相似视频分组 \(index + 1)", subtitle: "\(items.count) 个视频",
                              similarityText: "视频画面相近", items: items)
        }
        let allItems = groups.flatMap(\.items)
        let bytes = allItems.reduce(Int64(0)) { $0 + estimatedBytes(for: $1.photoAsset) }
        let status: String
        if !similarVideoAnalysisComplete {
            status = "正在分析最近最多 \(TYSimilarVideoAnalyzer.analysisLimit) 个视频，其他分类可先浏览。"
        } else if result.videoCount > TYSimilarVideoAnalyzer.analysisLimit {
            status = groups.isEmpty
                ? "最近 \(TYSimilarVideoAnalyzer.analysisLimit) 个视频中未发现相似项；图库共有 \(result.videoCount.formatted()) 个，尚未分析其余内容。"
                : "已分析最近 \(TYSimilarVideoAnalyzer.analysisLimit) 个视频；图库共有 \(result.videoCount.formatted()) 个。"
        } else {
            status = groups.isEmpty ? "当前可读取视频中未发现相似项。" : "基于视频抽帧的视觉特征分组。"
        }
        return MediaCategoryModel(category: .similarVideos,
            countText: similarVideoAnalysisComplete ? "\(groups.count.formatted()) 组 · \(allItems.count.formatted()) 个视频" : "分析中…",
            storageText: allItems.isEmpty ? "估算 0 KB" : "估算 \(formatBytes(bytes))",
            previewItems: Array(allItems.prefix(3)), groups: groups, listItems: [],
            listStatusText: status, state: !similarVideoAnalysisComplete ? .pending : (groups.isEmpty ? .empty : .ready))
    }

    private func buildSimilarPhotoModel(from result: TYPhotoLibraryScanResult) -> MediaCategoryModel {
        let groups = result.similarPhotoGroups.enumerated().map { index, group in
            let items = group.assets.map { makeItem(from: $0, category: .similarPhotos) }
            return MediaGroup(title: "相似分组 \(index + 1)", subtitle: "\(items.count) 张图片",
                              similarityText: "视觉特征相近", items: items)
        }
        let allItems = groups.flatMap(\.items)
        let bytes = allItems.reduce(Int64(0)) { $0 + estimatedBytes(for: $1.photoAsset) }
        let status: String
        if !similarAnalysisComplete {
            status = "正在分析最近最多 \(TYSimilarPhotoAnalyzer.analysisLimit) 张图片，其他分类可先浏览。"
        } else if result.photoCount > TYSimilarPhotoAnalyzer.analysisLimit {
            status = groups.isEmpty
                ? "最近 \(TYSimilarPhotoAnalyzer.analysisLimit) 张图片中未发现相似项；图库共有 \(result.photoCount.formatted()) 张，尚未分析其余内容。"
                : "已分析最近 \(TYSimilarPhotoAnalyzer.analysisLimit) 张图片；图库共有 \(result.photoCount.formatted()) 张。"
        } else {
            status = groups.isEmpty ? "当前可读取图片中未发现相似项。" : "基于图像视觉特征分组。"
        }
        return MediaCategoryModel(category: .similarPhotos,
            countText: similarAnalysisComplete ? "\(groups.count.formatted()) 组 · \(allItems.count.formatted()) 张图片" : "分析中…",
            storageText: allItems.isEmpty ? "估算 0 KB" : "估算 \(formatBytes(bytes))",
            previewItems: Array(allItems.prefix(3)), groups: groups, listItems: [],
            listStatusText: status, state: !similarAnalysisComplete ? .pending : (groups.isEmpty ? .empty : .ready))
    }

    private func buildDuplicatePhotoModel(from result: TYPhotoLibraryScanResult) -> MediaCategoryModel {
        let groups = result.duplicateGroups.enumerated().map { index, duplicateGroup in
            let items = duplicateGroup.assets.map { makeItem(from: $0, category: .duplicatePhotos) }
            let unit = "张图片"
            return MediaGroup(
                title: "重复分组 \(index + 1)",
                subtitle: "\(items.count) \(unit)",
                similarityText: "内容哈希一致 · 100%",
                items: items
            )
        }
        let duplicateItems = groups.flatMap(\.items)
        let bytes = duplicateItems.reduce(Int64(0)) { partialResult, item in
            partialResult + estimatedBytes(for: item.photoAsset)
        }
        let status: String?
        if !duplicateAnalysisComplete {
            status = "正在后台检查原图内容，其他分类可先浏览。"
        } else if groups.isEmpty {
            status = "未发现内容完全一致的重复图片。"
        } else {
            status = "已检查原图内容，哈希完全一致的图片归为同一组。"
        }
        return MediaCategoryModel(
            category: .duplicatePhotos,
            countText: "\(groups.count.formatted()) 组 · \(duplicateItems.count.formatted()) 张图片",
            storageText: groups.isEmpty ? "0 KB" : "估算 \(formatBytes(bytes))",
            previewItems: Array(duplicateItems.prefix(3)),
            groups: groups,
            listItems: [],
            listStatusText: status,
            state: !duplicateAnalysisComplete ? .pending : (groups.isEmpty ? .empty : .ready)
        )
    }

    private func makeItem(from asset: PHAsset, category: MediaCategory) -> TYMediaItem {
        let resources = PHAssetResource.assetResources(for: asset)
        let filename = (resources.first { $0.type == .photo } ?? resources.first)?.originalFilename ?? "图片"
        let dimensions = "\(asset.pixelWidth) × \(asset.pixelHeight)"
        let size = estimatedBytes(for: asset)
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "yyyy 年 M 月 d 日"
        return TYMediaItem(
            title: filename,
            detail: dimensions,
            sizeText: "估算 \(ByteCountFormatter.string(fromByteCount: size, countStyle: .file))",
            dateText: asset.creationDate.map { formatter.string(from: $0) } ?? "未知日期",
            symbolName: category.symbolName,
            tintColor: category.tintColor,
            photoAsset: asset
        )
    }

    private func estimatedBytes(for asset: PHAsset?) -> Int64 {
        guard let asset else { return 0 }
        return max(Int64(asset.pixelWidth) * Int64(asset.pixelHeight) / 2, 100_000)
    }

    private func makeItem(from asset: TYPhotoLibraryScanResult.Asset, category: MediaCategory) -> TYMediaItem {
        TYMediaItem(title: asset.title, detail: asset.detail, sizeText: asset.sizeText, dateText: asset.dateText, symbolName: category == .videos ? "video.fill" : category.symbolName, tintColor: category.tintColor, isVideo: category == .videos || category == .similarVideos, photoAsset: asset.photoAsset)
    }

    private func placeholder(for category: MediaCategory, message: String, state: TYMediaCategoryState) -> MediaCategoryModel {
        MediaCategoryModel(category: category, countText: message, storageText: "—", previewItems: [], groups: [], listItems: [], listStatusText: nil, state: state)
    }

    private func formatBytes(_ bytes: Int64) -> String { ByteCountFormatter.string(fromByteCount: bytes, countStyle: .file) }
}
