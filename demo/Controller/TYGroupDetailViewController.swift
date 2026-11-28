import UIKit

final class TYGroupDetailViewController: UIViewController {
    private let group: MediaGroup
    private let tintColor: UIColor
    private let tableView = UITableView(frame: .zero, style: .plain)

    init(group: MediaGroup, tintColor: UIColor) {
        self.group = group
        self.tintColor = tintColor
        super.init(nibName: nil, bundle: nil)
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = group.title
        view.backgroundColor = .systemGroupedBackground
        tableView.backgroundColor = .systemGroupedBackground
        tableView.separatorStyle = .none
        tableView.dataSource = self
        tableView.delegate = self
        tableView.register(TYMediaCell.self, forCellReuseIdentifier: TYMediaCell.reuseIdentifier)
        tableView.rowHeight = 88
        let header = TYGroupSummaryHeader(group: group, tintColor: tintColor)
        header.frame = CGRect(x: 0, y: 0, width: view.bounds.width, height: 88)
        tableView.tableHeaderView = header
        view.addSubview(tableView)
        tableView.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            tableView.topAnchor.constraint(equalTo: view.topAnchor), tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor), tableView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }
}

extension TYGroupDetailViewController: UITableViewDataSource, UITableViewDelegate {
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int { group.items.count }
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: TYMediaCell.reuseIdentifier, for: indexPath) as! TYMediaCell
        cell.configure(with: group.items[indexPath.row], tintColor: tintColor)
        return cell
    }
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        let item = group.items[indexPath.row]
        let alert = UIAlertController(title: item.title, message: "演示预览：这里可以继续接入大图、播放、选择和删除操作。", preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "知道了", style: .default))
        present(alert, animated: true)
    }
}
