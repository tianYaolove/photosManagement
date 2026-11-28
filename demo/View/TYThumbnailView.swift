import UIKit
import Photos

final class TYThumbnailView: UIView {
    private let imageView = UIImageView()
    private let playBadge = UIImageView(image: UIImage(systemName: "play.fill"))
    private var representedAsset: PHAsset?
    private var thumbnailRequestID: PHImageRequestID?
    private var requestVersion = 0

    override init(frame: CGRect) {
        super.init(frame: frame)
        layer.cornerCurve = .continuous
        clipsToBounds = true

        imageView.contentMode = .center
        imageView.clipsToBounds = true
        addSubview(imageView)
        imageView.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            imageView.leadingAnchor.constraint(equalTo: leadingAnchor),
            imageView.trailingAnchor.constraint(equalTo: trailingAnchor),
            imageView.topAnchor.constraint(equalTo: topAnchor),
            imageView.bottomAnchor.constraint(equalTo: bottomAnchor)
        ])

        playBadge.tintColor = .white
        playBadge.contentMode = .center
        playBadge.backgroundColor = UIColor.black.withAlphaComponent(0.32)
        playBadge.layer.cornerRadius = 12
        playBadge.isHidden = true
        addSubview(playBadge)
        playBadge.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            playBadge.centerXAnchor.constraint(equalTo: centerXAnchor),
            playBadge.centerYAnchor.constraint(equalTo: centerYAnchor),
            playBadge.widthAnchor.constraint(equalToConstant: 24),
            playBadge.heightAnchor.constraint(equalToConstant: 24)
        ])
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func configure(with item: TYMediaItem, cornerRadius: CGFloat) {
        layer.cornerRadius = cornerRadius
        cancelThumbnail()
        representedAsset = item.photoAsset
        imageView.contentMode = .center
        imageView.backgroundColor = item.tintColor
        imageView.image = UIImage(
            systemName: item.symbolName,
            withConfiguration: UIImage.SymbolConfiguration(pointSize: 24, weight: .semibold)
        )
        imageView.tintColor = UIColor.white.withAlphaComponent(0.92)
        playBadge.isHidden = !item.isVideo

        loadThumbnailIfVisible()
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        if window == nil {
            cancelThumbnail()
        } else {
            loadThumbnailIfVisible()
        }
    }

    private func loadThumbnailIfVisible() {
        guard window != nil, thumbnailRequestID == nil, let representedAsset else { return }
        let version = requestVersion
        thumbnailRequestID = TYPhotoLibraryScanner.shared.requestThumbnail(
            for: representedAsset,
            targetSize: CGSize(width: 240, height: 240)
        ) { [weak self] image in
            guard let self, self.requestVersion == version else { return }
            self.thumbnailRequestID = nil
            self.imageView.image = image
            self.imageView.contentMode = .scaleAspectFill
        }
    }

    func cancelThumbnail() {
        requestVersion += 1
        if let thumbnailRequestID {
            TYPhotoLibraryScanner.shared.cancelThumbnail(thumbnailRequestID)
            self.thumbnailRequestID = nil
        }
    }
}
