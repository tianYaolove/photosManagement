import UIKit

final class TYGroupSummaryHeader: UIView {
    private let titleLabel = UILabel()
    private let subtitleLabel = UILabel()
    private let scoreLabel = UILabel()

    init(group: MediaGroup, tintColor: UIColor) {
        super.init(frame: .zero)
        backgroundColor = .clear

        titleLabel.text = group.title
        titleLabel.font = .systemFont(ofSize: 18, weight: .bold)
        titleLabel.textColor = .label

        subtitleLabel.text = group.subtitle
        subtitleLabel.font = .systemFont(ofSize: 13)
        subtitleLabel.textColor = .secondaryLabel

        scoreLabel.text = group.similarityText
        scoreLabel.font = .systemFont(ofSize: 13, weight: .semibold)
        scoreLabel.textColor = tintColor

        let textStack = UIStackView(arrangedSubviews: [titleLabel, subtitleLabel])
        textStack.axis = .vertical
        textStack.spacing = 5

        let spacer = UIView()
        let row = UIStackView(arrangedSubviews: [textStack, spacer, scoreLabel])
        row.axis = .horizontal
        row.alignment = .center
        row.spacing = 12
        textStack.setContentHuggingPriority(.defaultLow, for: .horizontal)
        textStack.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        scoreLabel.setContentHuggingPriority(.required, for: .horizontal)
        scoreLabel.setContentCompressionResistancePriority(.required, for: .horizontal)

        addSubview(row)
        row.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            row.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 20),
            row.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -20),
            row.topAnchor.constraint(equalTo: topAnchor, constant: 20),
            row.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -16)
        ])
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }
}
