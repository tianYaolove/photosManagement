import UIKit

final class TYGroupCell: UITableViewCell {
    static let reuseIdentifier = "TYGroupCell"

    private let cardView = UIView()
    private let titleLabel = UILabel()
    private let subtitleLabel = UILabel()
    private let similarityLabel = UILabel()
    private let thumbnailStack = UIStackView()

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        selectionStyle = .none
        backgroundColor = .clear
        buildViewHierarchy()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func prepareForReuse() {
        super.prepareForReuse()
        thumbnailStack.arrangedSubviews.compactMap { $0 as? TYThumbnailView }.forEach { $0.cancelThumbnail() }
        thumbnailStack.arrangedSubviews.forEach { $0.removeFromSuperview() }
    }

    func configure(with group: MediaGroup, tintColor: UIColor) {
        titleLabel.text = group.title
        subtitleLabel.text = group.subtitle
        similarityLabel.text = group.similarityText
        similarityLabel.textColor = tintColor

        group.items.prefix(4).forEach { item in
            let thumbnail = TYThumbnailView()
            thumbnail.configure(with: item, cornerRadius: 12)
            thumbnail.translatesAutoresizingMaskIntoConstraints = false
            thumbnail.widthAnchor.constraint(equalToConstant: 76).isActive = true
            thumbnail.heightAnchor.constraint(equalToConstant: 76).isActive = true
            thumbnailStack.addArrangedSubview(thumbnail)
        }
    }

    private func buildViewHierarchy() {
        cardView.backgroundColor = .secondarySystemGroupedBackground
        cardView.layer.cornerRadius = 18
        cardView.layer.cornerCurve = .continuous
        contentView.addSubview(cardView)
        cardView.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            cardView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 16),
            cardView.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -16),
            cardView.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 6),
            cardView.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -6)
        ])

        titleLabel.font = .systemFont(ofSize: 16, weight: .semibold)
        subtitleLabel.font = .systemFont(ofSize: 12)
        subtitleLabel.textColor = .secondaryLabel
        similarityLabel.font = .systemFont(ofSize: 12, weight: .semibold)

        let labels = UIStackView(arrangedSubviews: [titleLabel, subtitleLabel])
        labels.axis = .vertical
        labels.spacing = 3
        cardView.addSubview(labels)
        labels.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            labels.leadingAnchor.constraint(equalTo: cardView.leadingAnchor, constant: 14),
            labels.topAnchor.constraint(equalTo: cardView.topAnchor, constant: 14)
        ])

        cardView.addSubview(similarityLabel)
        similarityLabel.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            similarityLabel.trailingAnchor.constraint(equalTo: cardView.trailingAnchor, constant: -14),
            similarityLabel.centerYAnchor.constraint(equalTo: labels.centerYAnchor)
        ])

        thumbnailStack.axis = .horizontal
        thumbnailStack.spacing = 8
        thumbnailStack.alignment = .center
        cardView.addSubview(thumbnailStack)
        thumbnailStack.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            thumbnailStack.leadingAnchor.constraint(equalTo: cardView.leadingAnchor, constant: 14),
            thumbnailStack.trailingAnchor.constraint(lessThanOrEqualTo: cardView.trailingAnchor, constant: -14),
            thumbnailStack.topAnchor.constraint(equalTo: labels.bottomAnchor, constant: 13),
            thumbnailStack.bottomAnchor.constraint(equalTo: cardView.bottomAnchor, constant: -14),
            thumbnailStack.heightAnchor.constraint(equalToConstant: 76)
        ])
    }
}
