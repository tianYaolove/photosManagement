import UIKit

final class TYHomeHeaderView: UIView {
    private let titleLabel = UILabel()
    private let subtitleLabel = UILabel()
    private let statsLabel = UILabel()

    init(status: String, stats: String, action: UIAction?) {
        super.init(frame: .zero)
        backgroundColor = .clear

        titleLabel.text = "快速找到可以整理的内容"
        titleLabel.font = .systemFont(ofSize: 20, weight: .bold)
        titleLabel.textColor = .label

        subtitleLabel.text = status
        subtitleLabel.font = .systemFont(ofSize: 13, weight: .regular)
        subtitleLabel.textColor = .secondaryLabel
        subtitleLabel.numberOfLines = 2
        subtitleLabel.accessibilityIdentifier = "photoLibraryStatus"

        statsLabel.text = stats
        statsLabel.font = .systemFont(ofSize: 13, weight: .semibold)
        statsLabel.textColor = .label
        statsLabel.numberOfLines = 1
        statsLabel.accessibilityIdentifier = "photoLibrarySummary"

        let stack = UIStackView(arrangedSubviews: [titleLabel, subtitleLabel, statsLabel])
        stack.axis = .vertical
        stack.alignment = .leading
        stack.spacing = 5
        if let action {
            let button = UIButton(type: .system, primaryAction: action)
            button.titleLabel?.font = .systemFont(ofSize: 14, weight: .semibold)
            stack.addArrangedSubview(button)
        }
        addSubview(stack)
        stack.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 20),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -20),
            stack.centerYAnchor.constraint(equalTo: centerYAnchor)
        ])
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
}
