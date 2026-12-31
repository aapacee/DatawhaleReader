import SwiftUI

/// 文章阅读页：苹方排版、三种主题、字号调节、收藏与分享
struct ArticleDetailView: View {
    let article: Article
    let store: ArticleStore

    @AppStorage("readerFontSize") private var fontSize: Double = ReaderDefaults.fontSize
    @AppStorage("readerTheme") private var themeRaw: String = ReaderDefaults.theme.rawValue
    @State private var showSettings = false
    /// 沉浸式阅读：单击正文隐藏顶栏与状态栏，再单击恢复
    @State private var isImmersive = false

    private var theme: ReaderTheme { ReaderTheme(rawValue: themeRaw) ?? .paper }
    private var isFavorite: Bool { store.isFavorite(article.id) }

    private func toggleChrome() {
        withAnimation(.easeInOut(duration: 0.22)) {
            isImmersive.toggle()
        }
    }

    var body: some View {
        ZStack {
            theme.backgroundColor.ignoresSafeArea()
            ArticleWebView(
                articleID: article.id,
                html: ArticleHTMLBuilder.document(article: article, fontSize: fontSize, theme: theme),
                fontSize: fontSize,
                theme: theme,
                onToggleChrome: toggleChrome
            )
            .ignoresSafeArea(edges: .bottom)
        }
        .navigationTitle(article.category)
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(theme.backgroundColor, for: .navigationBar)
        .toolbarBackground(isImmersive ? .hidden : .visible, for: .navigationBar)
        .toolbarColorScheme(theme.isDark ? .dark : .light, for: .navigationBar)
        .toolbar(isImmersive ? .hidden : .visible, for: .navigationBar)
        .statusBarHidden(isImmersive)
        .persistentSystemOverlays(isImmersive ? .hidden : .automatic)
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                Button {
                    store.toggleFavorite(article.id)
                } label: {
                    Image(systemName: isFavorite ? "bookmark.fill" : "bookmark")
                        .foregroundStyle(isFavorite ? Brand.blue : Color.primary)
                }
                .accessibilityLabel(isFavorite ? "取消收藏" : "收藏")

                Button {
                    showSettings = true
                } label: {
                    Text("Aa")
                        .font(.pingFang(17, weight: .semibold))
                }
                .accessibilityLabel("阅读设置")

                if let url = article.originalURL {
                    ShareLink(item: url) {
                        Image(systemName: "square.and.arrow.up")
                    }
                    .accessibilityLabel("分享")
                }
            }
        }
        .sheet(isPresented: $showSettings) {
            ReaderSettingsSheet(fontSize: $fontSize, themeRaw: $themeRaw, article: article)
                .presentationDetents([.height(350)])
                .presentationDragIndicator(.visible)
        }
    }
}

/// 字号与主题设置面板
struct ReaderSettingsSheet: View {
    @Binding var fontSize: Double
    @Binding var themeRaw: String
    let article: Article

    var body: some View {
        VStack(alignment: .leading, spacing: 22) {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text("字号")
                        .font(.pingFang(13, weight: .medium))
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text("\(Int(fontSize)) pt")
                        .font(.pingFang(13, weight: .medium))
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                }
                HStack(spacing: 12) {
                    Text("A")
                        .font(.pingFang(14, weight: .medium))
                        .foregroundStyle(.secondary)
                    Slider(value: $fontSize, in: ReaderDefaults.minFontSize...ReaderDefaults.maxFontSize, step: 1)
                        .tint(Brand.blue)
                    Text("A")
                        .font(.pingFang(24, weight: .semibold))
                        .foregroundStyle(.primary)
                }
            }

            VStack(alignment: .leading, spacing: 12) {
                Text("主题")
                    .font(.pingFang(13, weight: .medium))
                    .foregroundStyle(.secondary)
                HStack(spacing: 12) {
                    ForEach(ReaderTheme.allCases) { item in
                        Button {
                            themeRaw = item.rawValue
                        } label: {
                            VStack(spacing: 7) {
                                ZStack {
                                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                                        .fill(item.swatchColor)
                                        .frame(height: 48)
                                        .overlay {
                                            RoundedRectangle(cornerRadius: 11, style: .continuous)
                                                .stroke(Color.primary.opacity(0.14), lineWidth: 1)
                                        }
                                    Text("Aa")
                                        .font(.pingFang(16, weight: .semibold))
                                        .foregroundStyle(item.isDark ? Color.white.opacity(0.86) : Color.black.opacity(0.76))
                                }
                                Text(item.name)
                                    .font(.pingFang(12, weight: themeRaw == item.rawValue ? .semibold : .regular))
                                    .foregroundStyle(themeRaw == item.rawValue ? Brand.blue : Color.secondary)
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            if let url = article.originalURL {
                Link(destination: url) {
                    HStack(spacing: 6) {
                        Image(systemName: "safari")
                        Text(article.url.contains("mp.weixin.qq.com") ? "在微信公众平台查看原文" : "在 datawhale.cn 查看原文")
                    }
                    .font(.pingFang(14, weight: .medium))
                    .foregroundStyle(Brand.blue)
                    .frame(maxWidth: .infinity)
                    .frame(height: 44)
                    .background(Brand.blue.opacity(0.10), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
            }

            Spacer(minLength: 0)
        }
        .padding(.horizontal, 20)
        .padding(.top, 24)
        .padding(.bottom, 12)
        .background(Color.pageBackground.ignoresSafeArea())
    }
}
