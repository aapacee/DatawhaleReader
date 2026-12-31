import SwiftUI
import WebKit

/// 渲染单篇文章的 WKWebView 封装。
/// - 首次加载整篇 HTML；切换字号 / 主题时只调用页面内的 applyStyle(fs, theme) 更新 CSS 变量，不丢失滚动位置。
/// - 点击正文里的外链时用系统浏览器打开，不在阅读页内跳转。
struct ArticleWebView: UIViewRepresentable {
    let articleID: Int
    let html: String
    let fontSize: Double
    let theme: ReaderTheme

    @MainActor
    final class Coordinator: NSObject, WKNavigationDelegate {
        var loadedArticleID: Int?
        var appliedStyle: String = ""

        func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction) async -> WKNavigationActionPolicy {
            guard navigationAction.navigationType == .linkActivated,
                  let url = navigationAction.request.url else {
                return .allow
            }
            let scheme = (url.scheme ?? "").lowercased()
            if scheme == "http" || scheme == "https" || scheme == "mailto" {
                UIApplication.shared.open(url, options: [:], completionHandler: nil)
            }
            return .cancel
        }
    }

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIView(context: Context) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        configuration.defaultWebpagePreferences.allowsContentJavaScript = true
        configuration.allowsInlineMediaPlayback = true
        configuration.mediaTypesRequiringUserActionForPlayback = .all

        let webView = WKWebView(frame: .zero, configuration: configuration)
        webView.navigationDelegate = context.coordinator
        webView.isOpaque = false
        webView.backgroundColor = UIColor(theme.backgroundColor)
        webView.scrollView.backgroundColor = UIColor(theme.backgroundColor)
        webView.scrollView.showsVerticalScrollIndicator = true
        webView.scrollView.contentInsetAdjustmentBehavior = .never
        webView.allowsBackForwardNavigationGestures = false
        webView.allowsLinkPreview = false

        context.coordinator.loadedArticleID = articleID
        context.coordinator.appliedStyle = styleKey
        webView.loadHTMLString(html, baseURL: nil)
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {
        let coordinator = context.coordinator
        if coordinator.loadedArticleID != articleID {
            coordinator.loadedArticleID = articleID
            coordinator.appliedStyle = styleKey
            applyBackground(to: webView)
            webView.loadHTMLString(html, baseURL: nil)
            return
        }
        if coordinator.appliedStyle != styleKey {
            coordinator.appliedStyle = styleKey
            applyBackground(to: webView)
            let js = "if (typeof applyStyle === 'function') { applyStyle(\(Int(fontSize)), '\(theme.rawValue)'); }"
            webView.evaluateJavaScript(js, completionHandler: nil)
        }
    }

    private var styleKey: String { "\(Int(fontSize))-\(theme.rawValue)" }

    private func applyBackground(to webView: WKWebView) {
        let color = UIColor(theme.backgroundColor)
        webView.backgroundColor = color
        webView.scrollView.backgroundColor = color
    }
}
