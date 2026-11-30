import UIKit

final class TYDetailViewController: UIViewController {
    private var model: MediaCategoryModel
    private let onRetry: (() -> Void)?
    var category: MediaCategory { model.category }

    private let tableView = UITableView(frame: .zero, style: .plain)

    init(model: MediaCategoryModel, onRetry: (() -> Void)? = nil) {
        self.model = model
        self.onRetry = onRetry
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = model.title
        view.backgroundColor = .systemGroupedBackground
        configureTableView()
        render()
    }

    func update(with newModel: MediaCategoryModel) {
        model = newModel
        guard isViewLoaded else { return }
        render()
    }

    private func configureTableView() {
        tableView.backgroundColor = .systemGroupedBackground
        tableView.separatorStyle = .none
        tableView.delegate = self
        tableView.dataSource = self
        tableView.register(TYGroupCell.self, forCellReuseIdentifier: TYGroupCell.reuseIdentifier)
        tableView.register(TYMediaCell.self, forCellReuseIdentifier: TYMediaCell.reuseIdentifier)
        tableView.rowHeight = UITableView.automaticDimension
        tableView.estimatedRowHeight = 154
        view.addSubview(tableView)
        tableView.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            tableView.topAnchor.constraint(equalTo: view.topAnchor),
            tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            tableView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
    }

    private func render() {
        title = model.title

        let header = TYDetailSummaryHeader(model: model, statusText: model.listStatusText)
        let availableWidth = max(view.bounds.width - 40, 1)
        let statusHeight = (model.listStatusText as NSString?)?.boundingRect(
            with: CGSize(width: availableWidth, height: .greatestFiniteMagnitude),
            options: [.usesLineFragmentOrigin, .usesFontLeading],
            attributes: [.font: UIFont.systemFont(ofSize: 12)],
            context: nil
        ).height ?? 0
        let headerHeight: CGFloat = model.listStatusText == nil ? 112 : 84 + ceil(statusHeight) + 22
        header.frame = CGRect(x: 0, y: 0, width: view.bounds.width, height: headerHeight)
        tableView.tableHeaderView = header

        if model.state == .ready {
            tableView.tableFooterView = nil
        } else {
            tableView.tableFooterView = makeStateFooter()
        }
        tableView.isHidden = false
        tableView.reloadData()
    }

    private func makeStateFooter() -> UIView {
        let title: String
        let message: String
        let actionTitle: String?
        let action: (() -> Void)?

        switch model.state {
        case .pending:
            title = "正在准备内容"
            message = "扫描在后台进行，完成后会自动刷新。"
            actionTitle = nil
            action = nil
        case .empty:
            title = "暂无内容"
            message = model.listStatusText ?? "当前没有可展示的媒体。"
            actionTitle = nil
            action = nil
        case .error(let error):
            title = "读取失败"
            message = error
            actionTitle = "重新读取"
            action = onRetry
        case .permissionRequired:
            title = "需要照片权限"
            message = "请在系统设置中允许访问照片和视频。"
            actionTitle = "打开设置"
            action = {
                guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
                UIApplication.shared.open(url)
            }
        case .restricted:
            title = "照片访问受限"
            message = "当前设备或系统策略限制了图库访问，请联系设备管理员或稍后重试。"
            actionTitle = nil
            action = nil
        case .ready:
            title = ""
            message = ""
            actionTitle = nil
            action = nil
        }

        let footer = UIView(frame: CGRect(x: 0, y: 0, width: tableView.bounds.width, height: 260))
        let stateView = TYEmptyStateView(state: model.state, title: title, message: message,
                                         actionTitle: actionTitle, action: action)
        footer.addSubview(stateView)
        stateView.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            stateView.topAnchor.constraint(equalTo: footer.topAnchor),
            stateView.leadingAnchor.constraint(equalTo: footer.leadingAnchor),
            stateView.trailingAnchor.constraint(equalTo: footer.trailingAnchor),
            stateView.bottomAnchor.constraint(equalTo: footer.bottomAnchor)
        ])
        return footer
    }

}

extension TYDetailViewController: UITableViewDataSource, UITableViewDelegate {
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        model.category.usesGroups ? model.groups.count : model.listItems.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        if model.category.usesGroups {
            let cell = tableView.dequeueReusableCell(withIdentifier: TYGroupCell.reuseIdentifier, for: indexPath) as! TYGroupCell
            cell.configure(with: model.groups[indexPath.row], tintColor: model.tintColor)
            return cell
        }

        let cell = tableView.dequeueReusableCell(withIdentifier: TYMediaCell.reuseIdentifier, for: indexPath) as! TYMediaCell
        cell.configure(with: model.listItems[indexPath.row], tintColor: model.tintColor)
        return cell
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)

        if model.category.usesGroups {
            let group = model.groups[indexPath.row]
            navigationController?.pushViewController(
                TYGroupDetailViewController(group: group, tintColor: model.tintColor),
                animated: true
            )
            return
        }

        showPreview(for: model.listItems[indexPath.row])
    }

    private func showPreview(for item: TYMediaItem) {
        let alert = UIAlertController(
            title: item.title,
            message: "演示预览：这里可以继续接入大图、播放、选择和删除操作。",
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: "知道了", style: .default))
        present(alert, animated: true)
    }
}
