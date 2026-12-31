import Foundation
import Observation

/// 文章仓库：启动时从 App 内置资源 articles.json 加载全部 Datawhale 文章，
/// 提供分类筛选、搜索、排序与本地收藏（UserDefaults 持久化）。
@Observable
final class ArticleStore: @unchecked Sendable {
    private(set) var articles: [Article] = []
    private(set) var categories: [ArticleCategory] = []
    private(set) var generatedAt: String = ""
    private(set) var loadError: String?
    private(set) var favoriteIDs: Set<Int> = []

    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private let favoritesKey = "datawhale.favorite.ids.v1"
    @ObservationIgnored private var searchIndex: [Int: String] = [:]

    init(bundle: Bundle = .main, defaults: UserDefaults = .standard) {
        self.defaults = defaults
        loadFavorites()
        loadLibrary(from: bundle)
    }

    // MARK: - 加载内置文章库

    private func loadLibrary(from bundle: Bundle) {
        guard let url = bundle.url(forResource: "articles", withExtension: "json") else {
            loadError = "未找到内置文章数据 articles.json"
            return
        }
        do {
            let data = try Data(contentsOf: url)
            let library = try JSONDecoder().decode(ArticleLibrary.self, from: data)
            articles = library.articles
            categories = library.categories
            generatedAt = library.generatedAt
            var index: [Int: String] = [:]
            index.reserveCapacity(library.articles.count)
            for article in library.articles {
                index[article.id] = article.searchableText
            }
            searchIndex = index
        } catch {
            loadError = "文章数据解析失败：\(error.localizedDescription)"
        }
    }

    // MARK: - 查询

    func article(withID id: Int) -> Article? {
        if let found = articles.first(where: { $0.id == id }) {
            return found
        }
        return nil
    }

    func count(for type: String?) -> Int {
        guard let type else { return articles.count }
        return articles.reduce(0) { $0 + ($1.type == type ? 1 : 0) }
    }

    func filtered(type: String?, query: String, sort: ArticleSort) -> [Article] {
        let tokens = query.lowercased().split(whereSeparator: { $0 == " " || $0 == "\u{3000}" }).map { String($0) }
        var result: [Article]
        if let type {
            result = articles.filter { $0.type == type }
        } else {
            result = articles
        }
        if !tokens.isEmpty {
            result = result.filter { article in
                guard let text = searchIndex[article.id] else { return false }
                return tokens.allSatisfy { text.contains($0) }
            }
        }
        switch sort {
        case .recommended:
            result.sort { $0.rank < $1.rank }
        case .newest:
            result.sort { ($0.datetime, $0.rank) > ($1.datetime, $1.rank) }
        case .oldest:
            result.sort { ($0.datetime, $0.rank) < ($1.datetime, $1.rank) }
        }
        return result
    }

    // MARK: - 收藏

    func isFavorite(_ id: Int) -> Bool {
        favoriteIDs.contains(id)
    }

    func toggleFavorite(_ id: Int) {
        if favoriteIDs.contains(id) {
            favoriteIDs.remove(id)
        } else {
            favoriteIDs.insert(id)
        }
        persistFavorites()
    }

    var favoriteArticles: [Article] {
        articles
            .filter { favoriteIDs.contains($0.id) }
            .sorted { ($0.datetime, $0.rank) > ($1.datetime, $1.rank) }
    }

    private func loadFavorites() {
        let stored = defaults.array(forKey: favoritesKey) as? [Int] ?? []
        favoriteIDs = Set(stored)
    }

    private func persistFavorites() {
        defaults.set(Array(favoriteIDs), forKey: favoritesKey)
    }
}
