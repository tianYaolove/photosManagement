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
        case .similarPhotos: return "相似图片分组演示"
        case .duplicatePhotos: return "重复图片分组演示"
        case .similarVideos: return "相似视频分组演示"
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
    let ruleText: String?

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

    private init() { showPlaceholder("待授权", state: .pending) }

    func model(for category: MediaCategory) -> MediaCategoryModel {
        categories.first { $0.category == category } ?? placeholder(for: category, message: "待授权", state: .pending)
    }

    func showPlaceholder(_ message: String, state: TYMediaCategoryState) {
        totalPhotoCount = 0
        totalVideoCount = 0
        totalEstimatedBytes = 0
        categories = MediaCategory.allCases.map { placeholder(for: $0, message: message, state: state) }
    }

    func update(with result: TYPhotoLibraryScanResult) {
        totalPhotoCount = result.photoCount
        totalVideoCount = result.videoCount
        totalEstimatedBytes = result.estimatedBytes
        categories = MediaCategory.allCases.map { buildModel(for: $0, result: result) }
    }

    private func buildModel(for category: MediaCategory, result: TYPhotoLibraryScanResult) -> MediaCategoryModel {
        if category.usesGroups {
            let isVideo = category == .similarVideos
            let source = isVideo ? result.videoItems : result.photoItems
            let total = isVideo ? result.videoCount : result.photoCount
            let pairCount = source.count / 2
            let groupedAssets = source.prefix(pairCount * 2)
            let items = groupedAssets.map { makeItem(from: $0, category: category) }
            let groups = makeDemoGroups(items: items, category: category)
            let bytes = groupedAssets.reduce(Int64(0)) { $0 + $1.estimatedBytes }
            let unit = isVideo ? "个视频" : "张图片"
            let status = if groups.isEmpty {
                "至少需要 2 \(unit)才能生成演示分组。"
            } else if total > source.count {
                "仅取最近 \(source.count.formatted()) \(unit)用于演示。"
            } else {
                "点击分组查看组内媒体。"
            }
            return MediaCategoryModel(
                category: category, countText: "\(groups.count.formatted()) 组 · \(items.count.formatted()) \(unit)",
                storageText: "估算 \(formatBytes(bytes))", previewItems: Array(items.prefix(3)),
                groups: groups, listItems: [], listStatusText: status,
                state: groups.isEmpty ? .empty : .ready, ruleText: demoRule(for: category)
            )
        }

        let bucket = result.buckets[category] ?? .init()
        let items = bucket.items.map { makeItem(from: $0, category: category) }
        let countText = "\(bucket.count.formatted()) \(category == .videos ? "个" : "张")"
        let storageText = bucket.count == 0 ? "0 KB" : "估算 \(formatBytes(bucket.estimatedBytes))"
        let status = bucket.count == 0 ? "当前可见图库中没有此类媒体。" : (bucket.count > items.count ? "仅展示最近的 \(items.count.formatted()) 项" : nil)
        return MediaCategoryModel(category: category, countText: countText, storageText: storageText, previewItems: Array(items.prefix(3)), groups: [], listItems: items, listStatusText: status, state: bucket.count == 0 ? .empty : .ready, ruleText: nil)
    }

    private func makeDemoGroups(items: [TYMediaItem], category: MediaCategory) -> [MediaGroup] {
        let isVideo = category == .similarVideos
        let unit = isVideo ? "个视频" : "张图片"
        let score = category == .duplicatePhotos ? "100%" : (isVideo ? "91%" : "93%")
        return (0..<(items.count / 2)).map { index in
            let start = index * 2
            return MediaGroup(title: "演示分组 \(index + 1)", subtitle: "2 \(unit)",
                              similarityText: "示例分数 \(score)", items: Array(items[start..<(start + 2)]))
        }
    }

    private func makeItem(from asset: TYPhotoLibraryScanResult.Asset, category: MediaCategory) -> TYMediaItem {
        TYMediaItem(title: asset.title, detail: asset.detail, sizeText: asset.sizeText, dateText: asset.dateText, symbolName: category == .videos ? "video.fill" : category.symbolName, tintColor: category.tintColor, isVideo: category == .videos || category == .similarVideos, photoAsset: asset.photoAsset)
    }

    private func demoRule(for category: MediaCategory) -> String {
        let unit = category == .similarVideos ? "个视频" : "张图片"
        return "演示规则：按创建时间从新到旧，每 2 \(unit)组成一组；单独剩下的媒体不入组。未检测内容，分数仅作展示。"
    }

    private func placeholder(for category: MediaCategory, message: String, state: TYMediaCategoryState) -> MediaCategoryModel {
        MediaCategoryModel(category: category, countText: message, storageText: "—", previewItems: [], groups: [], listItems: [], listStatusText: nil, state: state, ruleText: category.usesGroups ? demoRule(for: category) : nil)
    }

    private func formatBytes(_ bytes: Int64) -> String { ByteCountFormatter.string(fromByteCount: bytes, countStyle: .file) }
}
