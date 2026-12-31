#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""把 tools/cache 里的 Datawhale 官方文章数据转换为 App 离线阅读资源。

输出：DatawhaleReader/Resources/articles.json

DipWAP 是 Datawhale 官网富文本编辑器的文档 JSON（ProseMirror 风格），
本脚本把它转换为语义化 HTML，供 WKWebView 以苹方字体排版渲染。

用法：python tools/build_articles.py
"""
from __future__ import annotations

import html
import json
import os
import re
import sys
from datetime import datetime

from wechat_rss import parse_feed as parse_wechat_feed

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CACHE = os.path.join(ROOT, "tools", "cache")
CONTENT = os.path.join(CACHE, "content")
OUTPUT = os.path.join(ROOT, "DatawhaleReader", "Resources", "articles.json")

CATEGORY_NAMES = {
    "COMPREHENSIVE": "综合",
    "HOT": "热门",
    "ACTIVITY": "活动",
    "COMPETITION": "竞赛",
    "REAL_STUFF": "干货",
    "JOB_HUNT": "求职",
    "DEEPSEEK": "DeepSeek微学习",
    "TEENAGER_AI": "青少年AI",
    "AI_NEWS": "AI新闻早知道",
    "AI_X_UNIVERSITY": "AI+X高校行",
    "COMMUNITY_STORY": "社区故事",
    "WECHAT": "公众号文章",
}
CATEGORY_ORDER = [
    "WECHAT", "COMPREHENSIVE", "AI_NEWS", "AI_X_UNIVERSITY", "COMMUNITY_STORY",
    "DEEPSEEK", "TEENAGER_AI", "HOT", "REAL_STUFF", "ACTIVITY", "COMPETITION", "JOB_HUNT",
]

EMOJI = {
    "bulb": "💡", "heart": "❤️", "pushpin": "📌", "round_pushpin": "📍", "cake": "🎂",
    "baguette_bread": "🥖", "bell": "🔔", "chestnut": "🌰", "pencil2": "✏️", "sunrise": "🌅",
    "umbrella_on_ground": "⛱️", "trophy": "🏆", "bullettrain_front": "🚅", "writing_hand": "✍️",
    "thinking_face": "🤔", "tada": "🎉", "thumbsup": "👍", "+1": "👍", "grinning": "😀",
    "dizzy": "💫", "earth_asia": "🌏", "star2": "🌟", "star": "⭐", "fire": "🔥", "warning": "⚠️",
    "memo": "📝", "books": "📚", "rocket": "🚀", "sparkles": "✨", "eyes": "👀", "link": "🔗",
    "gift": "🎁", "hundred": "💯", "raised_hands": "🙌", "point_right": "👉", "sunglasses": "😎",
    "wrench": "🔧", "hammer_and_wrench": "🛠️", "computer": "💻", "smile": "😄", "clap": "👏",
    "ok_hand": "👌", "moneybag": "💰", "calendar": "📅", "clock1": "🕐", "email": "📧",
    "phone": "📞", "checkered_flag": "🏁", "check_mark": "✅", "white_check_mark": "✅",
    "x": "❌", "question": "❓", "exclamation": "❗", "zap": "⚡", "crown": "👑", "music": "🎵",
    "art": "🎨", "seedling": "🌱", "coffee": "☕", "bookmark_tabs": "📑", "label": "🏷️",
}
EMOJI_SUFFIX = {"s": "", "2": "", "3": "", "_face": "", "_with_sweat": "😅"}


def esc(text: str) -> str:
    return html.escape(text, quote=True)


def safe_url(url: str) -> str:
    url = (url or "").strip()
    if url.startswith("http://"):
        url = "https://" + url[len("http://"):]
    if url.startswith("https://") or url.startswith("mailto:"):
        return url
    return ""


def hex_color(value, fallback: str) -> str:
    value = (value or "").strip()
    if re.fullmatch(r"#[0-9a-fA-F]{3}([0-9a-fA-F]{3})?", value):
        return value
    return fallback


def emoji_for(name: str) -> str:
    if not name:
        return "💡"
    if name in EMOJI:
        return EMOJI[name]
    if name.endswith("_face") and name in EMOJI:
        return EMOJI[name]
    return "📌"


def render_marks(text: str, marks: list[dict] | None) -> str:
    out = esc(text)
    if not marks:
        return out
    has = {m.get("type") for m in marks}
    if "code" in has:
        out = f"<code>{out}</code>"
    if "highlight" in has:
        out = f"<mark>{out}</mark>"
    if "underline" in has:
        out = f"<u>{out}</u>"
    if "italic" in has:
        out = f"<em>{out}</em>"
    if "strike" in has:
        out = f"<s>{out}</s>"
    if "bold" in has:
        out = f"<strong>{out}</strong>"
    for m in marks:
        if m.get("type") == "link":
            href = safe_url((m.get("attrs") or {}).get("href", ""))
            if href:
                out = f'<a href="{esc(href)}" rel="noopener noreferrer">{out}</a>'
    return out


def plain_text(node) -> str:
    if isinstance(node, list):
        return "".join(plain_text(x) for x in node)
    if not isinstance(node, dict):
        return ""
    t = node.get("type")
    if t == "text":
        return node.get("text", "")
    if t == "hardBreak":
        return "\n"
    if t in ("image", "video", "horizontalRule"):
        return ""
    inner = plain_text(node.get("content") or [])
    if t in ("paragraph", "heading", "listItem", "tableCell", "tableRow"):
        return inner + ("\n" if t in ("paragraph", "heading") else "")
    return inner


def render_inline(nodes: list[dict] | None) -> str:
    if not nodes:
        return ""
    parts: list[str] = []
    for node in nodes:
        t = node.get("type")
        if t == "text":
            parts.append(render_marks(node.get("text", ""), node.get("marks")))
        elif t == "hardBreak":
            parts.append("<br>")
        elif t == "math_inline":
            raw = plain_text(node).strip()
            parts.append(f'<code class="math">{esc(raw)}</code>')
        elif t in ("image", "video", "attachment-block"):
            parts.append(render_block(node))
        elif t == "paragraph":
            parts.append(f"<p>{render_inline(node.get('content'))}</p>")
        else:
            parts.append(render_inline(node.get("content") or []))
    return "".join(parts)


def render_image(node: dict) -> str:
    attrs = node.get("attrs") or {}
    src = safe_url(attrs.get("src") or "")
    if not src:
        return ""
    style = ""
    width = str(attrs.get("width") or "").strip()
    if re.fullmatch(r"\d+(\.\d+)?%", width):
        style = f"width:{width};"
    elif re.fullmatch(r"\d+(\.\d+)?(px)?", width) and width not in ("0", ""):
        style = f"width:{width}px;max-width:100%;"
    return (f'<figure class="img"><img src="{esc(src)}" alt="" loading="lazy" '
            f'decoding="async" referrerpolicy="no-referrer" style="{style}"></figure>')


def render_list(node: dict, ordered: bool) -> str:
    tag = "ol" if ordered else "ul"
    attrs = node.get("attrs") or {}
    start = ""
    if ordered:
        s = attrs.get("start")
        if isinstance(s, (int, float)) and int(s) != 1:
            start = f' start="{int(s)}"'
    items = []
    for item in node.get("content") or []:
        if item.get("type") != "listItem":
            continue
        inner = render_children(item.get("content") or [], in_list=True)
        items.append(f"<li>{inner}</li>")
    if not items:
        return ""
    return f"<{tag}{start}>{''.join(items)}</{tag}>"


def render_table(node: dict) -> str:
    rows_html = []
    for row in node.get("content") or []:
        if row.get("type") != "tableRow":
            continue
        cells = []
        for cell in row.get("content") or []:
            if cell.get("type") != "tableCell":
                continue
            attrs = cell.get("attrs") or {}
            span = ""
            if int(attrs.get("colspan") or 1) > 1:
                span += f' colspan="{int(attrs["colspan"])}"'
            if int(attrs.get("rowspan") or 1) > 1:
                span += f' rowspan="{int(attrs["rowspan"])}"'
            inner = render_children(cell.get("content") or [])
            cells.append(f"<td{span}>{inner}</td>")
        rows_html.append(f"<tr>{''.join(cells)}</tr>")
    if not rows_html:
        return ""
    return f'<div class="table-wrap"><table>{"".join(rows_html)}</table></div>'


def render_code(node: dict) -> str:
    attrs = node.get("attrs") or {}
    lang = re.sub(r"[^A-Za-z0-9_+#.-]", "", str(attrs.get("language") or ""))
    code = plain_text(node.get("content") or []).rstrip("\n")
    cls = f' class="language-{esc(lang)}"' if lang else ""
    return f"<pre><code{cls}>{esc(code)}</code></pre>"


def render_callout(node: dict) -> str:
    attrs = node.get("attrs") or {}
    bg = hex_color(attrs.get("bgColor"), "#eef3ff")
    bd = hex_color(attrs.get("bdColor"), "#9db8f5")
    emoji = emoji_for(attrs.get("emoji") or "")
    inner = render_children(node.get("content") or [])
    return (f'<div class="callout" style="background:{bg};border-color:{bd}">'
            f'<div class="callout-emoji">{emoji}</div><div class="callout-body">{inner}</div></div>')


def render_fold(node: dict) -> str:
    attrs = node.get("attrs") or {}
    bg = hex_color(attrs.get("bgColor"), "#eef3ff")
    bd = hex_color(attrs.get("bdColor"), "#9db8f5")
    header_html = ""
    body_html = ""
    for child in node.get("content") or []:
        if child.get("type") == "foldBlockHeader":
            emoji = emoji_for((child.get("attrs") or {}).get("emoji") or "")
            header_html = f"{emoji} {render_inline(child.get('content') or [])}"
        elif child.get("type") == "foldBlockContent":
            body_html = render_children(child.get("content") or [])
    return (f'<details class="fold" open style="background:{bg};border-color:{bd}">'
            f"<summary>{header_html}</summary><div class=\"fold-body\">{body_html}</div></details>")


def render_multiple_choice(node: dict) -> str:
    parts = ['<div class="quiz">']
    for child in node.get("content") or []:
        t = child.get("type")
        if t == "mcQuestion":
            parts.append(f'<div class="quiz-q">{render_children(child.get("content") or [])}</div>')
        elif t == "mcChoices":
            correct = (child.get("attrs") or {}).get("correctIndex")
            opts = []
            for idx, opt in enumerate(child.get("content") or []):
                mark = " correct" if idx == correct else ""
                opts.append(f'<div class="quiz-choice{mark}">{render_children([opt])}</div>')
            parts.append("".join(opts))
        elif t == "mcSolution":
            parts.append(f'<details class="quiz-solution"><summary>查看解析</summary>'
                         f'{render_children(child.get("content") or [])}</details>')
    parts.append("</div>")
    return "".join(parts)


def render_block(node: dict) -> str:
    t = node.get("type")
    if t == "paragraph":
        inner = render_inline(node.get("content"))
        if not inner:
            return ""
        return f"<p>{inner}</p>"
    if t == "heading":
        level = int((node.get("attrs") or {}).get("level") or 2)
        level = min(max(level, 2), 6)
        inner = render_inline(node.get("content"))
        if not inner:
            return ""
        return f"<h{level}>{inner}</h{level}>"
    if t == "image":
        return render_image(node)
    if t == "bulletList":
        return render_list(node, ordered=False)
    if t == "orderedList":
        return render_list(node, ordered=True)
    if t == "blockquote":
        return f"<blockquote>{render_children(node.get('content') or [])}</blockquote>"
    if t == "codeBlock":
        return render_code(node)
    if t == "horizontalRule":
        return "<hr>"
    if t == "table":
        return render_table(node)
    if t == "callout":
        return render_callout(node)
    if t == "foldBlock":
        return render_fold(node)
    if t == "grid":
        cols = node.get("content") or []
        n = max(1, len(cols))
        inner = "".join(f'<div class="col">{render_children(c.get("content") or [])}</div>' for c in cols)
        return f'<div class="grid" style="grid-template-columns:repeat({n},minmax(0,1fr))">{inner}</div>'
    if t == "column":
        return f'<div class="col">{render_children(node.get("content") or [])}</div>'
    if t == "math_display":
        raw = plain_text(node.get("content") or []).strip()
        return f'<div class="math-display">{esc(raw)}</div>'
    if t == "video":
        attrs = node.get("attrs") or {}
        src = safe_url(attrs.get("src") or "")
        if not src:
            return ""
        return f'<video controls playsinline preload="metadata" src="{esc(src)}"></video>'
    if t == "attachment-block":
        attrs = node.get("attrs") or {}
        src = safe_url(attrs.get("src") or "")
        name = attrs.get("fileName") or "附件"
        ftype = attrs.get("fileType") or ""
        size = attrs.get("fileSize") or 0
        try:
            size_text = f"{int(size) / 1024 / 1024:.1f} MB" if int(size) >= 1024 * 1024 else f"{int(size) / 1024:.0f} KB"
        except Exception:  # noqa: BLE001
            size_text = ""
        label = f"📎 {esc(str(name))}" + (f".{esc(str(ftype))}" if ftype else "")
        if src:
            return (f'<a class="attachment" href="{esc(src)}" rel="noopener noreferrer">{label}'
                    f'<span class="attachment-size">{esc(size_text)}</span></a>')
        return f'<div class="attachment">{label}<span class="attachment-size">{esc(size_text)}</span></div>'
    if t == "multipleChoice":
        return render_multiple_choice(node)
    if t == "hardBreak":
        return "<br>"
    # 未知块：递归渲染子节点
    return render_children(node.get("content") or [])


def render_children(nodes: list[dict] | None, in_list: bool = False) -> str:
    out: list[str] = []
    for node in nodes or []:
        if not isinstance(node, dict):
            continue
        t = node.get("type")
        if in_list and t in ("paragraph", "heading"):
            inner = render_inline(node.get("content"))
            if inner:
                tag = "p" if t == "paragraph" else "h4"
                out.append(f"<{tag}>{inner}</{tag}>")
            continue
        if in_list and t == "text":
            out.append(render_marks(node.get("text", ""), node.get("marks")))
            continue
        out.append(render_block(node))
    return "".join(out)


def convert_dipwap(doc: dict) -> str:
    return render_children(doc.get("content") or [])


def convert_wst(raw: str) -> str:
    """极少数老文章为 WST 文本格式，做基础排版转换。"""
    text = raw.replace("\r\n", "\n").replace("\r", "\n")
    blocks: list[str] = []
    in_code = False
    code_buf: list[str] = []
    for line in text.split("\n"):
        if line.strip().startswith("```"):
            if in_code:
                blocks.append(f"<pre><code>{esc(chr(10).join(code_buf))}</code></pre>")
                code_buf, in_code = [], False
            else:
                in_code = True
            continue
        if in_code:
            code_buf.append(line)
            continue
        s = line.strip()
        if not s:
            continue
        if re.fullmatch(r":(bg|bc|icon):.*", s):
            continue
        s = re.sub(r"\{color:[^}]+\}", "", s)
        s = re.sub(r"`([^`]*)`", r"<code>\1</code>", s)
        s = re.sub(r"\*\*([^*]+)\*\*", r"<strong>\1</strong>", s)
        m = re.match(r"^(#{1,4})\s*(.*)$", s)
        if m:
            level = min(max(len(m.group(1)), 2), 4)
            blocks.append(f"<h{level}>{m.group(2)}</h{level}>")
        else:
            blocks.append(f"<p>{s}</p>")
    if code_buf:
        blocks.append(f"<pre><code>{esc(chr(10).join(code_buf))}</code></pre>")
    return "".join(blocks)


def load_body(aid: int, editor_type: str) -> tuple[str, int]:
    json_path = os.path.join(CONTENT, f"{aid}.json")
    wst_path = os.path.join(CONTENT, f"{aid}.wst")
    if os.path.exists(json_path):
        with open(json_path, "rb") as fh:
            doc = json.load(fh)
        body = convert_dipwap(doc)
        words = len(re.sub(r"\s+", "", plain_text(doc)))
        return body, words
    if os.path.exists(wst_path):
        raw = open(wst_path, encoding="utf-8", errors="ignore").read()
        body = convert_wst(raw)
        return body, len(re.sub(r"\s+", "", raw))
    return "", 0


def format_datetime(value: str) -> tuple[str, str]:
    try:
        dt = datetime.fromisoformat(value)
    except ValueError:
        return value[:10], value
    return dt.strftime("%Y-%m-%d"), dt.strftime("%Y-%m-%dT%H:%M:%S")


def clean_text(value: str | None) -> str:
    return re.sub(r"\s+", " ", (value or "")).strip()


def normalize_title(title: str) -> str:
    return re.sub(r"[\s\W_]+", "", title or "")


def main() -> int:
    rows = json.load(open(os.path.join(CACHE, "list.json"), encoding="utf-8"))
    articles = []
    missing = []
    for r in rows:
        aid = int(r["id"])
        body, words = load_body(aid, r.get("editorType") or "")
        if not body:
            missing.append(aid)
        date_text, datetime_text = format_datetime(r.get("publishTime") or "")
        category = CATEGORY_NAMES.get(r.get("type") or "", "综合")
        author = clean_text(r.get("author")) or "Datawhale"
        read_minutes = max(1, round(words / 400 + 0.5)) if words else 1
        articles.append({
            "id": aid,
            "title": clean_text(r.get("title")),
            "intro": clean_text(r.get("intro")),
            "author": author,
            "category": category,
            "type": r.get("type") or "COMPREHENSIVE",
            "date": date_text,
            "datetime": datetime_text,
            "cover": safe_url(r.get("coverUrl") or ""),
            "url": f"https://www.datawhale.cn/article/{aid}",
            "html": body,
            "wordCount": words,
            "readMinutes": read_minutes,
            "stickyPrior": int(r.get("stickyPrior") or 0),
            "rank": 0,
        })
    # 合并公众号最新文章（Wechat2RSS 镜像，含全文），与官网文章按标题去重
    wechat_path = os.path.join(CACHE, "wechat_feed.xml")
    wechat: list[dict] = []
    if os.path.exists(wechat_path):
        seen = {normalize_title(a["title"]) for a in articles}
        for item in parse_wechat_feed(wechat_path):
            key = normalize_title(item["title"])
            if key in seen:
                continue
            seen.add(key)
            item.pop("_mid", None)
            wechat.append(item)
    # 公众号最新文章排在推荐排序最前面，官网文章顺序顺延
    articles = wechat + articles
    for idx, article in enumerate(articles):
        article["rank"] = idx
    counts: dict[str, int] = {}
    for a in articles:
        counts[a["type"]] = counts.get(a["type"], 0) + 1
    categories = [
        {"key": key, "name": CATEGORY_NAMES[key], "count": counts[key]}
        for key in CATEGORY_ORDER if counts.get(key)
    ]
    payload = {
        "generatedAt": datetime.now().strftime("%Y-%m-%dT%H:%M:%S"),
        "source": "https://www.datawhale.cn + 微信公众号 Datawhale",
        "count": len(articles),
        "categories": categories,
        "articles": articles,
    }
    os.makedirs(os.path.dirname(OUTPUT), exist_ok=True)
    with open(OUTPUT, "w", encoding="utf-8") as fh:
        json.dump(payload, fh, ensure_ascii=False, separators=(",", ":"))
    size = os.path.getsize(OUTPUT) / 1024 / 1024
    print(f"已生成 {OUTPUT}")
    print(f"文章 {len(articles)} 篇（官网 {len(articles) - len(wechat)} + 公众号 {len(wechat)}），分类 {[(c['name'], c['count']) for c in categories]}")
    print(f"JSON 体积 {size:.2f} MB；无正文 {len(missing)} 篇 {missing[:10]}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
