import SwiftUI
@preconcurrency import WebKit

@main
struct DatawhaleReaderApp: App {
    var body: some Scene {
        WindowGroup { LibraryView() }
    }
}

struct LibraryView: UIViewRepresentable {
    @MainActor final class Navigation: NSObject, WKNavigationDelegate {
        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            Task {
                let file = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appending(path: "history-v2.json")
                let saved = (try? String(contentsOf: file, encoding: .utf8)) ?? "[]"
                @MainActor func refresh(_ xml: String) async throws -> String? {
                    try await webView.callAsyncJavaScript(
                        "return updateFeed(historyJSON, sourceXML)",
                        arguments: ["historyJSON": saved, "sourceXML": xml],
                        in: nil, contentWorld: .page) as? String
                }
                _ = try? await refresh("")
                let feed = URL(string: "https://wechat2rss.xlab.app/feed/4d620d988cb21cfeefd2263207221f0dc70df9ff.xml")!
                do {
                    let (data, response) = try await URLSession.shared.data(from: feed)
                    guard (response as? HTTPURLResponse)?.statusCode == 200,
                          let xml = String(data: data, encoding: .utf8), xml.contains("<item>"),
                          let archive = try await refresh(xml) else { return }
                    try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
                    try archive.write(to: file, atomically: true, encoding: .utf8)
                } catch {
                    _ = try? await webView.evaluateJavaScript("document.querySelector('#sync').textContent='同步失败，显示本机存档'")
                }
            }
        }

        func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction,
                     decisionHandler: @escaping @MainActor @Sendable (WKNavigationActionPolicy) -> Void) {
            guard let url = action.request.url else { decisionHandler(.cancel); return }
            if url.isFileURL { decisionHandler(.allow); return }
            if action.navigationType == .linkActivated && url.scheme == "https" {
                UIApplication.shared.open(url)
            }
            decisionHandler(.cancel)
        }
    }

    func makeCoordinator() -> Navigation { Navigation() }

    func makeUIView(context: Context) -> WKWebView {
        let view = WKWebView()
        view.navigationDelegate = context.coordinator
        view.scrollView.contentInsetAdjustmentBehavior = .never
        view.scrollView.bounces = false
        if let url = Bundle.main.url(forResource: "index", withExtension: "html") {
            view.loadFileURL(url, allowingReadAccessTo: url.deletingLastPathComponent())
        }
        return view
    }

    func updateUIView(_ view: WKWebView, context: Context) {}
}
