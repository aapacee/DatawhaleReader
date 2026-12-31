import Foundation

/// 文章分类（综合、AI新闻早知道、AI+X高校行…）
struct ArticleCategory: Codable, Hashable, Identifiable, Sendable {
    let key: String
    let name: String
    let count: Int

    var id: String { key }
}

/// 一篇 Datawhale 文章（元数据 + 已转换好的正文 HTML）
struct Article: Codable, Identifiable, Sendable {
    let id: Int
    let title: String
    let intro: String
    let author: String
    let category: String
    let type: String
    let date: String
    let datetime: String
    let cover: String
    let url: String
    let html: String
    let wordCount: Int
    let readMinutes: Int
    let stickyPrior: Int
    let rank: Int

    var isPinned: Bool { stickyPrior > 0 }
    var coverURL: URL? { URL(string: cover) }
    var originalURL: URL? { URL(string: url) }

    /// 供本地搜索使用的归一化文本
    var searchableText: String {
        "\(title) \(intro) \(author) \(category)".lowercased()
    }
}

extension Article: Equatable, Hashable {
    static func == (lhs: Article, rhs: Article) -> Bool { lhs.id == rhs.id }
    func hash(into hasher: inout Hasher) { hasher.combine(id) }
}

/// articles.json 顶层结构
struct ArticleLibrary: Codable, Sendable {
    let generatedAt: String
    let source: String
    let count: Int
    let categories: [ArticleCategory]
    let articles: [Article]
}

/// 首页排序方式
enum ArticleSort: String, CaseIterable, Identifiable {
    case recommended
    case newest
    case oldest

    var id: String { rawValue }

    var name: String {
        switch self {
        case .recommended: return "推荐排序"
        case .newest: return "最新发布"
        case .oldest: return "最早发布"
        }
    }
}
