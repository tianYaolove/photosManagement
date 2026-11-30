import UIKit
import Photos
import PhotosUI

final class TYViewController: UIViewController {
    
    private let tableView = UITableView(frame: .zero, style: .insetGrouped)
    private let dataStore = DemoDataStore.shared
    private let photoLibraryScanner = TYPhotoLibraryScanner.shared

    private var photoLibraryStatusText = "等待照片图库授权"
    private var photoLibraryStatsText = "照片 — · 视频 — · 占用 —"
    private var authorizationStatus: PHAuthorizationStatus = .notDetermined
    private var isRefreshing = false
    private var scanGeneration = 0
    private var hasStarted = false
    private var isManagingSelection = false
    #if DEBUG
    private var simulateScanFailureOnce = ProcessInfo.processInfo.arguments.contains("-TYDemoScanFailure")
    #endif

    override func viewDidLoad() {
        super.viewDidLoad()
        configureNavigationBar()
        configureTableView()
        NotificationCenter.default.addObserver(
            self, selector: #selector(sceneDidActivate(_:)), name: UIScene.didActivateNotification, object: nil
        )
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        guard !hasStarted else { return }
        hasStarted = true
        scanPhotoLibrary()
    }

    private func configureNavigationBar() {
        title = "媒体整理"
        navigationItem.largeTitleDisplayMode = .always
        navigationController?.navigationBar.prefersLargeTitles = true
        navigationController?.navigationBar.tintColor = .label
    }

    private func configureTableView() {
        view.backgroundColor = .systemGroupedBackground
        tableView.backgroundColor = .systemGroupedBackground
        tableView.separatorStyle = .none
        tableView.dataSource = self
        tableView.delegate = self
        tableView.register(TYCategoryCell.self, forCellReuseIdentifier: TYCategoryCell.reuseIdentifier)
        tableView.rowHeight = UITableView.automaticDimension
        tableView.estimatedRowHeight = 190
        tableView.sectionHeaderHeight = 110
        tableView.contentInset = UIEdgeInsets(top: 4, left: 0, bottom: 20, right: 0)
        tableView.verticalScrollIndicatorInsets.bottom = 20
        view.addSubview(tableView)
        tableView.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            tableView.topAnchor.constraint(equalTo: view.topAnchor),
            tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            tableView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
    }

    @objc private func sceneDidActivate(_ notification: Notification) {
        guard hasStarted, let currentScene = view.window?.windowScene,
              let scene = notification.object as? UIScene, scene === currentScene,
              !isManagingSelection else { return }
        scanPhotoLibrary(resetResults: authorizationStatus == .limited)
    }

    @objc private func refreshTapped() {
        scanPhotoLibrary()
    }

    private func scanPhotoLibrary(resetResults: Bool = false) {
        guard !isRefreshing else { return }
        scanGeneration += 1
        let currentGeneration = scanGeneration
        isRefreshing = true
        navigationItem.rightBarButtonItem?.isEnabled = false
        Task { [weak self] in
            guard let self else { return }
            defer {
                self.isRefreshing = false
                self.navigationItem.rightBarButtonItem?.isEnabled = true
            }
            var status = await self.photoLibraryScanner.requestAccessIfNeeded()
            var shouldReset = resetResults
            while true {
                switch status {
                case .authorized, .limited:
                    if shouldReset || self.authorizationStatus != status {
                        self.dataStore.showPlaceholder("读取中", state: .pending)
                        self.photoLibraryStatsText = "照片读取中 · 视频读取中 · 占用计算中"
                    }
                    self.authorizationStatus = status
                    self.photoLibraryStatusText = status == .limited ? "仅可读取已选照片和视频 · 正在读取" : "正在后台读取图库"
                    self.updatePages()
                    let scanResult = await self.readLibrary()
                    let currentStatus = self.photoLibraryScanner.authorizationStatus
                    guard currentStatus == status else {
                        status = currentStatus
                        shouldReset = true
                        continue
                    }
                    switch scanResult {
                    case .success(let result):
                        self.dataStore.update(with: result)
                        TYSimilarPhotoAnalyzer.makeGroups(from: result.photoItems.map(\.photoAsset)) { [weak self] groups in
                            guard let self, self.scanGeneration == currentGeneration else { return }
                            self.dataStore.updateSimilarPhotoGroups(groups)
                            self.updatePages()
                        }
                        self.photoLibraryScanner.analyzeDuplicatePhotos { [weak self] groups in
                            guard let self, self.scanGeneration == currentGeneration else { return }
                            self.dataStore.updateDuplicatePhotoGroups(groups)
                            self.updatePages()
                        }
                        self.photoLibraryScanner.analyzeSimilarVideos { [weak self] groups in
                            guard let self, self.scanGeneration == currentGeneration else { return }
                            self.dataStore.updateSimilarVideoGroups(groups)
                            self.updatePages()
                        }
                        let counts = "\(result.photoCount.formatted()) 张照片 · \(result.videoCount.formatted()) 个视频"
                        self.photoLibraryStatsText = "\(result.photoCount.formatted()) 张照片 · \(result.videoCount.formatted()) 个视频 · 估算 \(Self.formatBytes(result.estimatedBytes))"
                        self.photoLibraryStatusText = status == .limited ? "部分授权 · \(counts)" : counts
                    case .failure(let error):
                        self.authorizationStatus = self.photoLibraryScanner.authorizationStatus
                        self.dataStore.showPlaceholder("读取失败", state: .error(error.localizedDescription))
                        self.photoLibraryStatsText = "照片 — · 视频 — · 占用 —"
                        self.photoLibraryStatusText = "读取图库失败，可点击详情页中的“重新读取”再试。"
                    }
                case .denied:
                    self.authorizationStatus = status
                    self.photoLibraryStatusText = "未获图库访问权限，可前往系统设置开启。"
                    self.dataStore.showPlaceholder("未授权", state: .permissionRequired)
                    self.photoLibraryStatsText = "照片 — · 视频 — · 占用 —"
                case .restricted:
                    self.authorizationStatus = status
                    self.photoLibraryStatusText = "系统限制了照片图库访问。"
                    self.dataStore.showPlaceholder("访问受限", state: .restricted)
                    self.photoLibraryStatsText = "照片 — · 视频 — · 占用 —"
                case .notDetermined:
                    self.authorizationStatus = status
                    self.photoLibraryStatusText = "尚未获得图库访问权限。"
                    self.dataStore.showPlaceholder("待授权", state: .permissionRequired)
                    self.photoLibraryStatsText = "照片 — · 视频 — · 占用 —"
                @unknown default:
                    self.authorizationStatus = status
                    self.dataStore.showPlaceholder("访问受限", state: .restricted)
                    self.photoLibraryStatusText = "暂时无法确认图库访问权限。"
                    self.photoLibraryStatsText = "照片 — · 视频 — · 占用 —"
                }
                self.updatePages()
                return
            }
        }
    }

    private func readLibrary() async -> Result<TYPhotoLibraryScanResult, TYPhotoLibraryScannerError> {
        #if DEBUG
        if simulateScanFailureOnce {
            simulateScanFailureOnce = false
            return .failure(.demoFailure)
        }
        #endif
        return await photoLibraryScanner.scan()
    }

    private var libraryAction: UIAction? {
        switch authorizationStatus {
        case .denied:
            return UIAction(title: "打开设置") { _ in
                guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
                UIApplication.shared.open(url)
            }
        case .limited:
            return UIAction(title: "管理可访问照片") { [weak self] _ in
                guard let self, !self.isRefreshing, !self.isManagingSelection else { return }
                self.isManagingSelection = true
                PHPhotoLibrary.shared().presentLimitedLibraryPicker(from: self) { [weak self] _ in
                    DispatchQueue.main.async {
                        self?.isManagingSelection = false
                        self?.scanPhotoLibrary(resetResults: true)
                    }
                }
            }
        default:
            return nil
        }
    }

    private static func formatBytes(_ bytes: Int64) -> String {
        guard bytes > 0 else { return "—" }
        return ByteCountFormatter.string(fromByteCount: bytes, countStyle: .file)
    }

    private func updatePages() {
        if authorizationStatus == .authorized || authorizationStatus == .limited {
            if navigationItem.rightBarButtonItem == nil {
                let button = UIBarButtonItem(barButtonSystemItem: .refresh, target: self, action: #selector(refreshTapped))
                button.accessibilityLabel = "重新读取图库"
                navigationItem.rightBarButtonItem = button
            }
            navigationItem.rightBarButtonItem?.isEnabled = !isRefreshing
        } else {
            navigationItem.rightBarButtonItem = nil
        }
        tableView.reloadData()
        for case let detail as TYDetailViewController in navigationController?.viewControllers ?? [] {
            let model = dataStore.model(for: detail.category)
            detail.update(with: model)
            if model.state != .ready, navigationController?.topViewController is TYGroupDetailViewController {
                navigationController?.popToViewController(detail, animated: false)
            }
        }
    }

}

extension TYViewController: UITableViewDataSource, UITableViewDelegate {
    func numberOfSections(in tableView: UITableView) -> Int { 1 }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        dataStore.categories.count
    }

    func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        nil
    }

    func tableView(_ tableView: UITableView, viewForHeaderInSection section: Int) -> UIView? {
        let header = TYHomeHeaderView(status: photoLibraryStatusText, stats: photoLibraryStatsText, action: libraryAction)
        header.frame.size.width = tableView.bounds.width
        return header
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: TYCategoryCell.reuseIdentifier, for: indexPath) as! TYCategoryCell
        cell.configure(with: dataStore.categories[indexPath.row])
        return cell
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        let model = dataStore.categories[indexPath.row]
        navigationController?.pushViewController(
            TYDetailViewController(model: model, onRetry: { [weak self] in
                self?.scanPhotoLibrary(resetResults: true)
            }),
            animated: true
        )
    }
}
