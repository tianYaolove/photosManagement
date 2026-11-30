import UIKit

final class TYDetailSummaryHeader: UIView {
    private let iconView = UIImageView()
    private let titleLabel = UILabel()
    private let countLabel = UILabel()
    private let storageLabel = UILabel()
    private let stack = UIStackView()
    private let statusLabel = UILabel()

    init(model: MediaCategoryModel, statusText: String?) {
        super.init(frame: .zero)
        backgroundColor = .clear
        iconView.image = UIImage(systemName: model.symbolName, withConfiguration: UIImage.SymbolConfiguration(pointSize: 22, weight: .semibold))
        iconView.tintColor = model.tintColor
        iconView.backgroundColor = model.tintColor.withAlphaComponent(0.14)
        iconView.layer.cornerRadius = 22
        iconView.contentMode = .center
        iconView.clipsToBounds = true
        addSubview(iconView)
        iconView.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            iconView.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 20), iconView.topAnchor.constraint(equalTo: topAnchor, constant: 28),
            iconView.widthAnchor.constraint(equalToConstant: 44), iconView.heightAnchor.constraint(equalToConstant: 44)
        ])
        titleLabel.text = model.subtitle
        titleLabel.font = .systemFont(ofSize: 14, weight: .medium)
        titleLabel.textColor = .secondaryLabel
        countLabel.text = model.countText
        countLabel.font = .systemFont(ofSize: 16, weight: .bold)
        storageLabel.text = model.storageSummary
        storageLabel.font = .systemFont(ofSize: 13)
        storageLabel.textColor = .secondaryLabel
        stack.axis = .vertical
        stack.spacing = 3
        stack.addArrangedSubview(titleLabel)
        stack.addArrangedSubview(countLabel)
        stack.addArrangedSubview(storageLabel)
        addSubview(stack)
        stack.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: iconView.trailingAnchor, constant: 14), stack.centerYAnchor.constraint(equalTo: iconView.centerYAnchor), stack.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -20)
        ])
        if let statusText, !statusText.isEmpty {
            statusLabel.text = statusText
            statusLabel.textColor = .secondaryLabel
            statusLabel.font = .systemFont(ofSize: 12)
            statusLabel.numberOfLines = 0
            addSubview(statusLabel)
            statusLabel.translatesAutoresizingMaskIntoConstraints = false
            NSLayoutConstraint.activate([
                statusLabel.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 20),
                statusLabel.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -20),
                statusLabel.topAnchor.constraint(equalTo: iconView.bottomAnchor, constant: 12),
                statusLabel.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -10)
            ])
        }
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }
}
