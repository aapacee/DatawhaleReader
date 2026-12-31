import SwiftUI

/// 首页：Datawhale 文章书架（分类筛选、搜索、排序、收藏入口）
struct HomeView: View {
    @State private var store = ArticleStore()
    @State private var selectedType: String? = nil
    @State private var searchText = ""
    @State private var sort: ArticleSort = .recommended
    @State private var showFavorites = false

    private var results: [Article] {
        store.filtered(type: selectedType, query: searchText, sort: sort)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0) {
                    banner
                    searchBar
                    categoryBar

                    if let error = store.loadError {
                        ContentUnavailableView {
                            Label("文章库加载失败", systemImage: "exclamationmark.triangle")
                        } description: {
                            Text(error)
                        }
                        .padding(.top, 60)
                    } else if results.isEmpty {
                        ContentUnavailableView {
                            Label("没有找到相关文章", systemImage: "doc.text.magnifyingglass")
                        } description: {
                            Text("换个关键词，或者切换一下分类试试看")
                        }
                        .padding(.top, 60)
                    } else {
                        resultHeader
                        ForEach(results) { article in
                            NavigationLink {
                                ArticleDetailView(article: article, store: store)
                            } label: {
                                ArticleCardView(article: article)
                            }
                            .buttonStyle(.plain)
                            .padding(.horizontal, 16)
                            .padding(.top, 14)
                        }
                        footer
                    }
                }
            }
            .background(Color.pageBackground.ignoresSafeArea())
            .scrollDismissesKeyboard(.immediately)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    brandTitle
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showFavorites = true
                    } label: {
                        Image(systemName: "bookmark")
                            .font(.system(size: 16, weight: .medium))
                            .foregroundStyle(Brand.blue)
                    }
                    .accessibilityLabel("我的收藏")
                }
            }
            .sheet(isPresented: $showFavorites) {
                FavoritesView(store: store)
            }
        }
        .tint(Brand.blue)
    }

    // MARK: - 顶部区域

    private var brandTitle: some View {
        HStack(spacing: 8) {
            Image("Logo")
                .resizable()
                .frame(width: 30, height: 30)
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            VStack(alignment: .leading, spacing: 0) {
                Text("datawhale")
                    .font(.pingFang(18, weight: .semibold))
                    .foregroundStyle(.primary)
                Text("for the learner")
                    .font(.pingFang(10))
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var banner: some View {
        VStack(alignment: .leading, spacing: 7) {
            Text("Datawhale 文章书架")
                .font(.pingFang(23, weight: .semibold))
                .foregroundStyle(.primary)
            Text("一个专注于 AI 领域的开源学习社区 · 已收录 \(store.articles.count) 篇官方文章，全文离线可读")
                .font(.pingFang(13))
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 18)
        .padding(.top, 12)
    }

    private var searchBar: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(.secondary)
            TextField("搜索标题、作者或分类", text: $searchText)
                .font(.pingFang(15))
                .foregroundStyle(.primary)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .submitLabel(.search)
            if !searchText.isEmpty {
                Button {
                    searchText = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 16))
                        .foregroundStyle(.tertiary)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("清空搜索")
            }
        }
        .padding(.horizontal, 13)
        .frame(height: 44)
        .background(Color.cardBackground, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(Color.cardStroke, lineWidth: 1)
        }
        .padding(.horizontal, 16)
        .padding(.top, 16)
    }

    private var categoryBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                CategoryChip(title: "全部", count: store.articles.count, isSelected: selectedType == nil) {
                    selectedType = nil
                }
                ForEach(store.categories) { category in
                    CategoryChip(title: category.name, count: category.count, isSelected: selectedType == category.key) {
                        selectedType = category.key
                    }
                }
            }
            .padding(.horizontal, 16)
        }
        .padding(.top, 14)
    }

    private var resultHeader: some View {
        HStack(alignment: .center) {
            Text("共 \(results.count) 篇")
                .font(.pingFang(13, weight: .medium))
                .foregroundStyle(.secondary)
            Spacer()
            Menu {
                Picker("排序方式", selection: $sort) {
                    ForEach(ArticleSort.allCases) { option in
                        Text(option.name).tag(option)
                    }
                }
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "arrow.up.arrow.down")
                        .font(.system(size: 11, weight: .semibold))
                    Text(sort.name)
                        .font(.pingFang(13, weight: .medium))
                }
                .foregroundStyle(.secondary)
                .padding(.horizontal, 11)
                .frame(height: 30)
                .background(Color.cardBackground, in: Capsule())
                .overlay {
                    Capsule().stroke(Color.cardStroke, lineWidth: 1)
                }
            }
        }
        .padding(.horizontal, 18)
        .padding(.top, 18)
    }

    private var footer: some View {
        VStack(spacing: 5) {
            Text("已收录 Datawhale 官方文章 \(store.articles.count) 篇")
                .font(.pingFang(12, weight: .medium))
                .foregroundStyle(.secondary)
            Text("数据来源：Datawhale 官网与微信公众号 · 更新于 \(String(store.generatedAt.prefix(10)))")
                .font(.pingFang(11))
                .foregroundStyle(.tertiary)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 28)
        .padding(.bottom, 36)
    }
}

/// 分类筛选标签
struct CategoryChip: View {
    let title: String
    let count: Int
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 4) {
                Text(title)
                    .font(.pingFang(14, weight: isSelected ? .semibold : .regular))
                Text("\(count)")
                    .font(.pingFang(12, weight: .medium))
                    .opacity(isSelected ? 0.85 : 0.55)
            }
            .foregroundStyle(isSelected ? Color.white : Color.primary)
            .padding(.horizontal, 13)
            .frame(height: 34)
            .background(isSelected ? Brand.blue : Color.cardBackground, in: Capsule())
            .overlay {
                Capsule().stroke(isSelected ? Color.clear : Color.cardStroke, lineWidth: 1)
            }
        }
        .buttonStyle(.plain)
    }
}
