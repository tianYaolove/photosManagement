import UIKit

final class TYCategoryCell: UITableViewCell {
    static let reuseIdentifier = "TYCategoryCell"

    private let cardView = UIView()
    private let iconView = UIImageView()
    private let titleLabel = UILabel()
    private let subtitleLabel = UILabel()
    private let countLabel = UILabel()
    private let storageLabel = UILabel()
    private let arrowView = UIImageView(image: UIImage(systemName: "chevron.right"))
    private let previewStack = UIStackView()
    private let textStack = UIStackView()
    private var previewTopConstraint: NSLayoutConstraint!
    private var previewBottomConstraint: NSLayoutConstraint!
    private var previewHeightConstraint: NSLayoutConstraint!
    private var textStackBottomConstraint: NSLayoutConstraint!

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        selectionStyle = .none
        backgroundColor = .clear
        contentView.backgroundColor = .clear
        buildViewHierarchy()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func prepareForReuse() {
        super.prepareForReuse()
        previewStack.arrangedSubviews.compactMap { $0 as? TYThumbnailView }.forEach { $0.cancelThumbnail() }
        previewStack.arrangedSubviews.forEach { $0.removeFromSuperview() }
    }

    func configure(with model: MediaCategoryModel) {
        previewStack.arrangedSubviews.compactMap { $0 as? TYThumbnailView }.forEach { $0.cancelThumbnail() }
        previewStack.arrangedSubviews.forEach { $0.removeFromSuperview() }

        titleLabel.text = model.title
        subtitleLabel.text = model.subtitle
        countLabel.text = model.countText
        storageLabel.text = model.storageSummary
        iconView.image = UIImage(systemName: model.symbolName)
        iconView.tintColor = model.tintColor
        iconView.backgroundColor = model.tintColor.withAlphaComponent(0.14)

        let previewItems = Array(model.previewItems.prefix(3))
        previewStack.isHidden = previewItems.isEmpty
        if previewItems.isEmpty {
            previewTopConstraint.isActive = false
            previewBottomConstraint.isActive = false
            previewHeightConstraint.isActive = false
            textStackBottomConstraint.isActive = true
        } else {
            textStackBottomConstraint.isActive = false
            previewTopConstraint.isActive = true
            previewBottomConstraint.isActive = true
            previewHeightConstraint.isActive = true
        }

        previewItems.forEach { item in
            let thumbnail = TYThumbnailView()
            thumbnail.configure(with: item, cornerRadius: 10)
            thumbnail.translatesAutoresizingMaskIntoConstraints = false
            thumbnail.widthAnchor.constraint(equalToConstant: 52).isActive = true
            thumbnail.heightAnchor.constraint(equalToConstant: 52).isActive = true
            previewStack.addArrangedSubview(thumbnail)
        }
    }

    private func buildViewHierarchy() {
        cardView.backgroundColor = .secondarySystemGroupedBackground
        cardView.layer.cornerRadius = 18
        cardView.layer.cornerCurve = .continuous
        cardView.layer.shadowColor = UIColor.black.cgColor
        cardView.layer.shadowOpacity = 0.04
        cardView.layer.shadowRadius = 8
        cardView.layer.shadowOffset = CGSize(width: 0, height: 3)
        contentView.addSubview(cardView)
        cardView.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            cardView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 16),
            cardView.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -16),
            cardView.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 6),
            cardView.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -6)
        ])

        iconView.contentMode = .center
        iconView.layer.cornerRadius = 22
        iconView.clipsToBounds = true
        cardView.addSubview(iconView)
        iconView.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            iconView.leadingAnchor.constraint(equalTo: cardView.leadingAnchor, constant: 16),
            iconView.topAnchor.constraint(equalTo: cardView.topAnchor, constant: 16),
            iconView.widthAnchor.constraint(equalToConstant: 44),
            iconView.heightAnchor.constraint(equalToConstant: 44)
        ])

        titleLabel.font = .systemFont(ofSize: 17, weight: .semibold)
        titleLabel.numberOfLines = 1
        subtitleLabel.font = .systemFont(ofSize: 12, weight: .regular)
        subtitleLabel.textColor = .secondaryLabel
        subtitleLabel.numberOfLines = 2
        countLabel.font = .systemFont(ofSize: 14, weight: .semibold)
        countLabel.numberOfLines = 1
        storageLabel.font = .systemFont(ofSize: 12, weight: .regular)
        storageLabel.textColor = .secondaryLabel
        storageLabel.numberOfLines = 1

        textStack.addArrangedSubview(titleLabel)
        textStack.addArrangedSubview(subtitleLabel)
        textStack.addArrangedSubview(countLabel)
        textStack.addArrangedSubview(storageLabel)
        textStack.axis = .vertical
        textStack.spacing = 3
        cardView.addSubview(textStack)
        textStack.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            textStack.leadingAnchor.constraint(equalTo: iconView.trailingAnchor, constant: 12),
            textStack.topAnchor.constraint(equalTo: cardView.topAnchor, constant: 14),
            textStack.trailingAnchor.constraint(equalTo: cardView.trailingAnchor, constant: -42)
        ])

        arrowView.tintColor = .tertiaryLabel
        arrowView.contentMode = .center
        cardView.addSubview(arrowView)
        arrowView.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            arrowView.trailingAnchor.constraint(equalTo: cardView.trailingAnchor, constant: -16),
            arrowView.centerYAnchor.constraint(equalTo: iconView.centerYAnchor),
            arrowView.widthAnchor.constraint(equalToConstant: 16),
            arrowView.heightAnchor.constraint(equalToConstant: 20)
        ])

        previewStack.axis = .horizontal
        previewStack.spacing = 8
        previewStack.alignment = .center
        cardView.addSubview(previewStack)
        previewStack.translatesAutoresizingMaskIntoConstraints = false
        previewTopConstraint = previewStack.topAnchor.constraint(equalTo: textStack.bottomAnchor, constant: 12)
        previewBottomConstraint = previewStack.bottomAnchor.constraint(equalTo: cardView.bottomAnchor, constant: -14)
        previewHeightConstraint = previewStack.heightAnchor.constraint(equalToConstant: 52)
        textStackBottomConstraint = textStack.bottomAnchor.constraint(equalTo: cardView.bottomAnchor, constant: -14)
        NSLayoutConstraint.activate([
            previewStack.leadingAnchor.constraint(equalTo: cardView.leadingAnchor, constant: 16),
            previewTopConstraint,
            previewBottomConstraint,
            previewHeightConstraint
        ])
        textStackBottomConstraint.isActive = false
    }
}
