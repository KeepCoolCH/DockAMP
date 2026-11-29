import Combine
import Foundation

@MainActor
final class AppRuntimeVersionStore: ObservableObject {
    static let python = AppRuntimeVersionStore(
        repository: "python",
        tagPattern: #"^[0-9]+\.[0-9]+-slim$"#,
        fallbackVersions: PythonServerSettings.supportedVersions
    )
    static let node = AppRuntimeVersionStore(
        repository: "node",
        tagPattern: #"^[0-9]+-slim$"#,
        fallbackVersions: ["26", "25", "24", "23", "22", "20", "19", "18"]
    )

    @Published private(set) var versions: [String]
    private let repository: String
    private let tagPattern: String
    private let fallbackVersions: [String]
    private var lastRefresh: Date?
    private var isLoading = false

    private init(repository: String, tagPattern: String, fallbackVersions: [String]) {
        self.repository = repository
        self.tagPattern = tagPattern
        self.fallbackVersions = fallbackVersions
        versions = fallbackVersions
    }

    func versions(including selection: String) -> [String] {
        versions.contains(selection) ? versions : [selection] + versions
    }

    func refreshIfNeeded() async {
        guard !isLoading, lastRefresh.map({ Date().timeIntervalSince($0) >= 3600 }) ?? true else { return }
        isLoading = true
        defer { isLoading = false }

        guard let tags = try? await DockerHubTags.fetch(repository: repository, matching: "-slim"),
              !Task.isCancelled else { return }
        let discovered = Set(tags.compactMap { tag -> String? in
            guard tag.range(of: tagPattern, options: .regularExpression) != nil else { return nil }
            return String(tag.dropLast("-slim".count))
        })
        guard !discovered.isEmpty else { return }
        versions = discovered.union(fallbackVersions).sorted { $0.compare($1, options: .numeric) == .orderedDescending }
        lastRefresh = Date()
    }
}
