import SwiftUI
@preconcurrency import WebKit

@main
struct DatawhaleReaderApp: App {
    var body: some Scene {
        WindowGroup { LibraryView() }
    }
}

struct LibraryView: View {
    @StateObject private var reader = ReaderSession()
    @State private var selection = 0

    var body: some View {
        TabView(selection: $selection) {
            Tab("阅读", systemImage: "book", value: 0) { page(0) }
            Tab("收藏", systemImage: "bookmark", value: 1) { page(1) }
            Tab("足迹", systemImage: "clock", value: 2) { page(2) }
            Tab("搜索", systemImage: "magnifyingglass", value: 3) { page(3) }
        }
    }

    private func page(_ index: Int) -> some View {
        ReaderHost(reader: reader, index: index, active: selection == index)
            .toolbar(reader.reading ? .hidden : .visible, for: .tabBar)
    }
}

// Keep one article document and one feed sync across the four native tabs.
struct ReaderHost: UIViewRepresentable {
    let reader: ReaderSession
    let index: Int
    let active: Bool

    func makeUIView(context: Context) -> UIView { UIView() }

    func updateUIView(_ host: UIView, context: Context) {
        guard active else { return }
        reader.attach(to: host, index: index)
    }
}

@MainActor final class ReaderSession: NSObject, ObservableObject, WKNavigationDelegate {
    @Published var reading = false
    private let browser = WKWebView()
    private var section = 0
    private var ready = false

    override init() {
        super.init()
        browser.navigationDelegate = self
        browser.scrollView.contentInsetAdjustmentBehavior = .never
        browser.scrollView.bounces = false
        browser.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        let handler = ReaderEvents()
        handler.session = self
        browser.configuration.userContentController.add(handler, name: "readerVisibility")
        if let url = Bundle.main.url(forResource: "index", withExtension: "html") {
            browser.loadFileURL(url, allowingReadAccessTo: url.deletingLastPathComponent())
        }
    }

    func attach(to host: UIView, index: Int) {
        if browser.superview !== host {
            browser.removeFromSuperview()
            browser.frame = host.bounds
            host.addSubview(browser)
        }
        guard section != index else { return }
        section = index
        showSection()
    }

    private func showSection() {
        guard ready else { return }
        browser.evaluateJavaScript("window.selectSection?.(\(section))", completionHandler: nil)
    }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            ready = true
            showSection()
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


@MainActor final class ReaderEvents: NSObject, WKScriptMessageHandler {
    weak var session: ReaderSession?
    func userContentController(_ userContentController: WKUserContentController,
                               didReceive message: WKScriptMessage) {
        guard message.frameInfo.isMainFrame, let visible = message.body as? Bool else { return }
        session?.reading = visible
    }
}
