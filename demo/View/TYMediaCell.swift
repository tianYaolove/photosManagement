import UIKit

final class TYMediaCell: UITableViewCell {
    static let reuseIdentifier = "TYMediaCell"

    private let thumbnail = TYThumbnailView()
    private let titleLabel = UILabel()
    private let detailLabel = UILabel()
    private let sizeLabel = UILabel()
    private let dateLabel = UILabel()
    private let moreImageView = UIImageView(image: UIImage(systemName: "ellipsis"))

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        selectionStyle = .default
        backgroundColor = .clear
        buildViewHierarchy()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func prepareForReuse() {
        super.prepareForReuse()
        thumbnail.cancelThumbnail()
    }

    func configure(with item: TYMediaItem, tintColor: UIColor) {
        thumbnail.configure(with: item, cornerRadius: 14)
        titleLabel.text = item.title
        detailLabel.text = item.detail
        sizeLabel.text = item.sizeText
        dateLabel.text = item.dateText
        moreImageView.tintColor = tintColor
    }

    private func buildViewHierarchy() {
        thumbnail.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(thumbnail)
        NSLayoutConstraint.activate([
            thumbnail.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 20),
            thumbnail.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 8),
            thumbnail.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -8),
            thumbnail.widthAnchor.constraint(equalToConstant: 72),
            thumbnail.heightAnchor.constraint(equalToConstant: 72)
        ])

        titleLabel.font = .systemFont(ofSize: 16, weight: .semibold)
        detailLabel.font = .systemFont(ofSize: 12)
        detailLabel.textColor = .secondaryLabel
        sizeLabel.font = .systemFont(ofSize: 13, weight: .medium)
        dateLabel.font = .systemFont(ofSize: 12)
        dateLabel.textColor = .secondaryLabel

        let topStack = UIStackView(arrangedSubviews: [titleLabel, detailLabel])
        topStack.axis = .vertical
        topStack.spacing = 3
        let bottomStack = UIStackView(arrangedSubviews: [sizeLabel, dateLabel])
        bottomStack.axis = .vertical
        bottomStack.spacing = 3
        let textStack = UIStackView(arrangedSubviews: [topStack, bottomStack])
        textStack.axis = .vertical
        textStack.spacing = 10
        contentView.addSubview(textStack)
        textStack.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            textStack.leadingAnchor.constraint(equalTo: thumbnail.trailingAnchor, constant: 14),
            textStack.centerYAnchor.constraint(equalTo: contentView.centerYAnchor),
            textStack.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -48)
        ])

        moreImageView.tintColor = .tertiaryLabel
        contentView.addSubview(moreImageView)
        moreImageView.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            moreImageView.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -20),
            moreImageView.centerYAnchor.constraint(equalTo: contentView.centerYAnchor),
            moreImageView.widthAnchor.constraint(equalToConstant: 20),
            moreImageView.heightAnchor.constraint(equalToConstant: 20)
        ])
    }
}
