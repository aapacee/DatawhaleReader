import Foundation

/// 把文章（含标题、作者、日期）包装成适合 WKWebView 排版的完整 HTML 文档。
/// 全局使用苹方（PingFang SC）字体，主题与字号通过 CSS 变量实时切换，无需重新加载页面。
enum ArticleHTMLBuilder {

    static func document(article: Article, fontSize: Double, theme: ReaderTheme) -> String {
        let category = escape(article.category)
        let title = escape(article.title)
        let author = escape(article.author)
        let date = escape(article.date)
        let minutes = article.readMinutes
        let body = article.html.isEmpty
            ? "<p class=\"empty\">这篇文章的正文以图片为主，可以点击右上角分享按钮前往 Datawhale 官网查看原文。</p>"
            : article.html

        return """
        <!DOCTYPE html>
        <html lang="zh-CN" data-theme="\(theme.rawValue)" style="--fs:\(Int(fontSize))px">
        <head>
        <meta charset="utf-8">
        <meta name="viewport" content="width=device-width, initial-scale=1, maximum-scale=1, viewport-fit=cover">
        <meta name="theme-color" content="\(theme.backgroundHex)">
        <style>
        \(css)
        </style>
        </head>
        <body>
        <article class="article">
          <header class="head">
            <span class="chip">\(category)</span>
            <h1 class="title">\(title)</h1>
            <div class="meta"><span>\(author)</span><span class="dot">·</span><span>\(date)</span><span class="dot">·</span><span>约 \(minutes) 分钟</span></div>
          </header>
          <section class="content">
        \(body)
          </section>
          <footer class="foot">
            <div class="foot-line">· 完 ·</div>
            <div class="foot-source">内容来自 Datawhale 官方资讯</div>
          </footer>
        </article>
        <script>
        function applyStyle(fs, theme) {
          var root = document.documentElement;
          root.setAttribute('data-theme', theme);
          root.style.setProperty('--fs', fs + 'px');
          var bg = getComputedStyle(root).getPropertyValue('--bg').trim();
          var meta = document.querySelector('meta[name="theme-color"]');
          if (meta && bg) { meta.setAttribute('content', bg); }
        }
        </script>
        </body>
        </html>
        """
    }

    private static func escape(_ text: String) -> String {
        var out = text
        out = out.replacingOccurrences(of: "&", with: "&amp;")
        out = out.replacingOccurrences(of: "<", with: "&lt;")
        out = out.replacingOccurrences(of: ">", with: "&gt;")
        out = out.replacingOccurrences(of: "\"", with: "&quot;")
        out = out.replacingOccurrences(of: "'", with: "&#39;")
        return out
    }

    private static let css = """
    :root {
      --fs: 18px;
    }
    html[data-theme="paper"] {
      --bg: #F7F2E8;
      --fg: #2A2622;
      --muted: #7C7468;
      --line: rgba(0, 0, 0, 0.08);
      --line-strong: rgba(0, 0, 0, 0.15);
      --code-bg: rgba(0, 0, 0, 0.052);
      --mark-bg: #FFE49A;
      --mark-fg: #2A2622;
      --accent: #2F7FD8;
      --card: #FFFDF8;
      --chip-bg: rgba(47, 127, 216, 0.10);
    }
    html[data-theme="white"] {
      --bg: #FFFFFF;
      --fg: #1F1F1F;
      --muted: #8A8A8A;
      --line: rgba(0, 0, 0, 0.07);
      --line-strong: rgba(0, 0, 0, 0.13);
      --code-bg: rgba(0, 0, 0, 0.045);
      --mark-bg: #FFE9A8;
      --mark-fg: #1F1F1F;
      --accent: #2F7FD8;
      --card: #FFFFFF;
      --chip-bg: rgba(47, 127, 216, 0.09);
    }
    html[data-theme="night"] {
      --bg: #101113;
      --fg: #C9C9CE;
      --muted: #82828B;
      --line: rgba(255, 255, 255, 0.09);
      --line-strong: rgba(255, 255, 255, 0.16);
      --code-bg: rgba(255, 255, 255, 0.075);
      --mark-bg: rgba(255, 214, 102, 0.26);
      --mark-fg: #F2E3B8;
      --accent: #6FAEFF;
      --card: #17181B;
      --chip-bg: rgba(111, 174, 255, 0.14);
    }
    * { box-sizing: border-box; -webkit-tap-highlight-color: transparent; }
    html, body {
      margin: 0;
      padding: 0;
      background: var(--bg);
      color: var(--fg);
    }
    body {
      font-family: "PingFang SC", "PingFangSC-Regular", -apple-system, "Helvetica Neue", "Hiragino Sans GB", sans-serif;
      font-size: var(--fs);
      line-height: 1.85;
      -webkit-text-size-adjust: 100%;
      text-rendering: optimizeLegibility;
      -webkit-font-smoothing: antialiased;
      overflow-wrap: break-word;
      word-break: break-word;
    }
    .article {
      max-width: 720px;
      margin: 0 auto;
      padding: 22px 20px calc(56px + env(safe-area-inset-bottom, 0px));
    }
    .head { margin-bottom: 26px; }
    .chip {
      display: inline-block;
      font-size: 12px;
      line-height: 1.5;
      font-weight: 500;
      color: var(--accent);
      background: var(--chip-bg);
      padding: 3px 11px;
      border-radius: 999px;
      margin-bottom: 12px;
    }
    h1.title {
      font-size: 1.52em;
      line-height: 1.36;
      font-weight: 600;
      margin: 0 0 12px;
      letter-spacing: 0.01em;
    }
    .meta {
      font-size: 13px;
      line-height: 1.6;
      color: var(--muted);
      padding-bottom: 18px;
      border-bottom: 1px solid var(--line);
    }
    .meta .dot { margin: 0 6px; }
    .content > :first-child { margin-top: 0; }
    p {
      margin: 0 0 1.05em;
      text-align: justify;
      text-justify: inter-ideograph;
    }
    h2, h3, h4, h5, h6 {
      font-weight: 600;
      line-height: 1.42;
      color: var(--fg);
      margin: 1.65em 0 0.65em;
      letter-spacing: 0.01em;
    }
    h2 {
      font-size: 1.28em;
      padding-left: 11px;
      border-left: 4px solid var(--accent);
    }
    h3 { font-size: 1.14em; }
    h4 { font-size: 1.03em; }
    h5, h6 { font-size: 1em; }
    strong { font-weight: 600; }
    em { font-style: italic; }
    a {
      color: var(--accent);
      text-decoration: none;
      word-break: break-all;
    }
    mark {
      background: var(--mark-bg);
      color: var(--mark-fg);
      padding: 0 2px;
      border-radius: 3px;
    }
    u { text-decoration: underline; text-underline-offset: 3px; }
    s { text-decoration: line-through; opacity: 0.8; }
    code {
      font-family: ui-monospace, "SF Mono", Menlo, "PingFang SC", monospace;
      font-size: 0.88em;
      background: var(--code-bg);
      padding: 1px 5px;
      border-radius: 4px;
      word-break: break-all;
    }
    pre {
      margin: 1.25em 0;
      padding: 14px 16px;
      background: var(--code-bg);
      border-radius: 12px;
      overflow-x: auto;
      -webkit-overflow-scrolling: touch;
    }
    pre code {
      display: block;
      background: transparent;
      padding: 0;
      font-size: 0.84em;
      line-height: 1.65;
      white-space: pre;
      word-break: normal;
      color: var(--fg);
    }
    figure.img {
      margin: 1.35em 0;
      text-align: center;
    }
    img {
      display: inline-block;
      max-width: 100%;
      height: auto;
      border-radius: 10px;
      vertical-align: middle;
      background: var(--code-bg);
    }
    blockquote {
      margin: 1.25em 0;
      padding: 2px 0 2px 14px;
      border-left: 3px solid var(--line-strong);
      color: var(--muted);
    }
    blockquote p { margin-bottom: 0.5em; text-align: left; }
    blockquote p:last-child { margin-bottom: 0; }
    ul, ol {
      margin: 0.55em 0 1.05em;
      padding-left: 1.45em;
    }
    li { margin-bottom: 0.42em; }
    li > p { margin: 0 0 0.4em; text-align: left; }
    li > p:last-child { margin-bottom: 0; }
    li > ul, li > ol { margin-top: 0.35em; margin-bottom: 0.35em; }
    hr {
      border: none;
      height: 1px;
      background: var(--line);
      margin: 2em 0;
    }
    .table-wrap {
      margin: 1.3em 0;
      overflow-x: auto;
      -webkit-overflow-scrolling: touch;
      border-radius: 10px;
      border: 1px solid var(--line);
    }
    table {
      border-collapse: collapse;
      width: 100%;
      font-size: 0.9em;
      line-height: 1.6;
    }
    td, th {
      border: 1px solid var(--line);
      padding: 8px 10px;
      vertical-align: top;
      min-width: 72px;
    }
    td p, th p { margin: 0 0 0.3em; text-align: left; }
    td p:last-child { margin-bottom: 0; }
    .callout {
      display: flex;
      align-items: flex-start;
      gap: 10px;
      padding: 13px 14px;
      margin: 1.35em 0;
      border: 1px solid var(--line-strong);
      border-radius: 12px;
      background: var(--card);
    }
    .callout-emoji {
      flex: none;
      font-size: 1.1em;
      line-height: 1.7;
    }
    .callout-body { flex: 1; min-width: 0; }
    .callout-body p:last-child { margin-bottom: 0; }
    html[data-theme="night"] .callout {
      background: rgba(255, 255, 255, 0.055) !important;
      border-color: rgba(255, 255, 255, 0.12) !important;
    }
    details.fold {
      margin: 1.3em 0;
      padding: 12px 15px;
      border: 1px solid var(--line-strong);
      border-radius: 12px;
      background: var(--card);
    }
    html[data-theme="night"] details.fold {
      background: rgba(255, 255, 255, 0.055) !important;
      border-color: rgba(255, 255, 255, 0.12) !important;
    }
    details.fold summary {
      font-weight: 600;
      line-height: 1.6;
      cursor: pointer;
      outline: none;
    }
    details.fold summary p { display: inline; margin: 0; }
    .fold-body { padding-top: 8px; }
    .fold-body p:last-child { margin-bottom: 0; }
    video {
      display: block;
      width: 100%;
      margin: 1.3em 0;
      border-radius: 12px;
      background: #000;
    }
    .attachment {
      display: flex;
      align-items: center;
      justify-content: space-between;
      gap: 12px;
      margin: 1.1em 0;
      padding: 12px 14px;
      border: 1px solid var(--line-strong);
      border-radius: 12px;
      background: var(--card);
      color: var(--fg);
      font-size: 0.92em;
      line-height: 1.5;
    }
    .attachment-size {
      flex: none;
      color: var(--muted);
      font-size: 0.86em;
    }
    .grid {
      display: grid;
      gap: 8px;
      align-items: start;
      margin: 1.25em 0;
    }
    .col { min-width: 0; }
    .col figure.img { margin: 0; }
    .col p { margin: 0 0 0.6em; }
    .math {
      font-family: ui-monospace, "SF Mono", Menlo, monospace;
      font-style: italic;
      background: transparent;
      padding: 0 1px;
    }
    .math-display {
      margin: 1.3em 0;
      padding: 12px 14px;
      text-align: center;
      font-family: ui-monospace, "SF Mono", Menlo, monospace;
      font-size: 0.9em;
      background: var(--code-bg);
      border-radius: 10px;
      overflow-x: auto;
      white-space: pre-wrap;
    }
    .quiz {
      margin: 1.35em 0;
      padding: 14px 15px;
      border: 1px solid var(--line-strong);
      border-radius: 12px;
      background: var(--card);
    }
    .quiz-q { font-weight: 600; margin-bottom: 8px; }
    .quiz-q p { margin-bottom: 0.4em; }
    .quiz-choice {
      padding: 7px 10px;
      margin: 6px 0;
      border-radius: 8px;
      background: var(--code-bg);
      font-size: 0.94em;
    }
    .quiz-choice p { margin: 0; text-align: left; }
    .quiz-choice.correct { box-shadow: inset 0 0 0 1.5px var(--accent); }
    .quiz-solution { margin-top: 10px; font-size: 0.94em; }
    .quiz-solution summary { color: var(--accent); cursor: pointer; font-weight: 500; }
    .empty { color: var(--muted); }
    .foot {
      margin-top: 3em;
      padding-top: 1.6em;
      border-top: 1px solid var(--line);
      text-align: center;
      color: var(--muted);
      font-size: 13px;
      line-height: 1.9;
    }
    .foot-line { letter-spacing: 0.3em; font-size: 13px; }
    .foot-source { opacity: 0.85; }
    """
}
