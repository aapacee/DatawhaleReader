import SwiftUI

/// 我的收藏：本地保存的收藏文章列表，支持左滑取消收藏
struct FavoritesView: View {
    let store: ArticleStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Group {
                if store.favoriteArticles.isEmpty {
                    ContentUnavailableView {
                        Label("还没有收藏的文章", systemImage: "bookmark")
                    } description: {
                        Text("阅读时点击右上角的书签按钮，就能把文章收进这里，离线也能读。")
                    }
                } else {
                    List {
                        ForEach(store.favoriteArticles) { article in
                            NavigationLink {
                                ArticleDetailView(article: article, store: store)
                            } label: {
                                FavoriteRow(article: article)
                            }
                            .listRowBackground(Color.cardBackground)
                            .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                Button(role: .destructive) {
                                    store.toggleFavorite(article.id)
                                } label: {
                                    Label("取消收藏", systemImage: "bookmark.slash")
                                }
                            }
                        }
                    }
                    .listStyle(.plain)
                    .scrollContentBackground(.hidden)
                    .background(Color.pageBackground)
                }
            }
            .background(Color.pageBackground.ignoresSafeArea())
            .navigationTitle("我的收藏")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("完成") {
                        dismiss()
                    }
                    .font(.pingFang(16, weight: .medium))
                    .foregroundStyle(Brand.blue)
                }
            }
        }
        .tint(Brand.blue)
    }
}

private struct FavoriteRow: View {
    let article: Article

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            RemoteImage(url: article.coverURL)
                .frame(width: 96, height: 60)
                .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))

            VStack(alignment: .leading, spacing: 6) {
                Text(article.title)
                    .font(.pingFang(15, weight: .semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
                HStack(spacing: 6) {
                    Text(article.category)
                    Text("·")
                    Text(article.date)
                    Spacer(minLength: 0)
                    Text("\(article.readMinutes) 分钟")
                }
                .font(.pingFang(12))
                .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 6)
    }
}
