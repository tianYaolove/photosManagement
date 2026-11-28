import UIKit

final class TYEmptyStateView: UIView {
    private let iconView = UIImageView()
    private let titleLabel = UILabel()
    private let messageLabel = UILabel()
    private let actionButton = UIButton(type: .system)
    private var action: (() -> Void)?

    init(state: TYMediaCategoryState, title: String, message: String, actionTitle: String? = nil, action: (() -> Void)? = nil) {
        super.init(frame: .zero)
        self.action = action
        iconView.image = UIImage(systemName: state.symbolName, withConfiguration: UIImage.SymbolConfiguration(pointSize: 34, weight: .medium))
        switch state {
        case .error:
            iconView.tintColor = .systemRed
        default:
            iconView.tintColor = .tertiaryLabel
        }
        iconView.contentMode = .center
        titleLabel.text = title
        titleLabel.font = .systemFont(ofSize: 18, weight: .semibold)
        titleLabel.textAlignment = .center
        messageLabel.text = message
        messageLabel.font = .systemFont(ofSize: 14)
        messageLabel.textColor = .secondaryLabel
        messageLabel.textAlignment = .center
        messageLabel.numberOfLines = 0
        if let actionTitle {
            actionButton.setTitle(actionTitle, for: .normal)
            actionButton.addTarget(self, action: #selector(buttonTapped), for: .touchUpInside)
        } else {
            actionButton.isHidden = true
        }
        let stack = UIStackView(arrangedSubviews: [iconView, titleLabel, messageLabel, actionButton])
        stack.axis = .vertical
        stack.alignment = .center
        stack.spacing = 10
        addSubview(stack)
        stack.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 32),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -32),
            stack.centerYAnchor.constraint(equalTo: centerYAnchor),
            iconView.heightAnchor.constraint(equalToConstant: 44)
        ])
    }

    @objc private func buttonTapped() { action?() }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }
}
