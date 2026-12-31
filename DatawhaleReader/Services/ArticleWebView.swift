import SwiftUI
import WebKit

/// 渲染单篇文章的 WKWebView 封装。
/// - 首次加载整篇 HTML；切换字号 / 主题时只调用页面内的 applyStyle(fs, theme) 更新 CSS 变量，不丢失滚动位置。
/// - 点击正文里的外链时用系统浏览器打开，不在阅读页内跳转。
/// - 单击正文（文字 / 图片 / 空白处）会回调 onToggleChrome，用于沉浸式阅读时隐藏或显示顶栏与状态栏。
struct ArticleWebView: UIViewRepresentable {
    let articleID: Int
    let html: String
    let fontSize: Double
    let theme: ReaderTheme
    var onToggleChrome: () -> Void = {}

    @MainActor
    final class Coordinator: NSObject, WKNavigationDelegate, WKScriptMessageHandler {
        var loadedArticleID: Int?
        var appliedStyle: String = ""
        var onToggleChrome: (() -> Void)?

        func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
            guard message.name == "toggleChrome" else { return }
            onToggleChrome?()
        }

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

        let controller = configuration.userContentController
        controller.removeScriptMessageHandler(forName: "toggleChrome")
        controller.add(context.coordinator, name: "toggleChrome")
        controller.addUserScript(WKUserScript(source: Self.tapScript, injectionTime: .atDocumentEnd, forMainFrameOnly: true))
        context.coordinator.onToggleChrome = onToggleChrome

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

    static func dismantleUIView(_ uiView: WKWebView, coordinator: Coordinator) {
        uiView.configuration.userContentController.removeScriptMessageHandler(forName: "toggleChrome")
        coordinator.onToggleChrome = nil
    }

    func updateUIView(_ webView: WKWebView, context: Context) {
        let coordinator = context.coordinator
        coordinator.onToggleChrome = onToggleChrome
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

    /// 注入正文页的单击监听：点击非链接 / 非交互元素时通知原生切换顶栏显隐
    private static let tapScript = """
    (function () {
      document.addEventListener('click', function (e) {
        var el = e.target;
        if (!el) return;
        if (el.closest && el.closest('a, button, input, textarea, select, summary, video, audio, label')) return;
        var sel = window.getSelection ? String(window.getSelection()) : '';
        if (sel && sel.length > 0) return;
        if (window.webkit && window.webkit.messageHandlers && window.webkit.messageHandlers.toggleChrome) {
          window.webkit.messageHandlers.toggleChrome.postMessage('');
        }
      }, false);
    })();
    """

    private func applyBackground(to webView: WKWebView) {
        let color = UIColor(theme.backgroundColor)
        webView.backgroundColor = color
        webView.scrollView.backgroundColor = color
    }
}
