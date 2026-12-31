#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""解析 tools/cache/wechat_feed.xml 中的 Datawhale 公众号文章。

RSS 的 content:encoded 是公众号原文 HTML（含大量编辑器内联样式），本模块把它清洗成
与官网文章一致的语义化 HTML（p / h2-h4 / figure.img / ul / ol / pre / table / blockquote），
以便 App 用统一的苹方主题排版，不引入公众号的固定配色（夜间模式下会突兀）。

依赖：beautifulsoup4（pip install beautifulsoup4）
"""
from __future__ import annotations

import html
import os
import re
import xml.etree.ElementTree as ET
from datetime import datetime, timezone, timedelta
from email.utils import parsedate_to_datetime
from urllib.parse import parse_qs, unquote, urlparse

from bs4 import BeautifulSoup, NavigableString, Tag

FEED_FILE = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "tools", "cache", "wechat_feed.xml")
CST = timezone(timedelta(hours=8))

DROP_TAGS = {
    "script", "style", "iframe", "svg", "noscript", "template", "button", "input",
    "textarea", "select", "form", "video", "audio", "canvas", "object", "embed",
    "mpvoice", "mp-common-profile", "mp-common-videosnap", "mp-style-type", "qqmusic",
}
BLOCK_TAGS = {"p", "h1", "h2", "h3", "h4", "h5", "h6", "ul", "ol", "table", "pre", "blockquote", "figure", "hr", "div", "section"}

META_RE = re.compile(r"\d{4}-\d{2}-\d{2}\s+\d{1,2}:\d{2}")
TAIL_RE = re.compile(r"(点赞|在看|三连|跳转微信打开|关注我们|往期推荐|推荐阅读|星标|分享.*收藏)")


def esc(text: str) -> str:
    return html.escape(text, quote=False)


def esc_attr(text: str) -> str:
    return html.escape(text, quote=True)


def safe_url(url: str) -> str:
    url = html.unescape((url or "").strip())
    if url.startswith("//"):
        url = "https:" + url
    if url.startswith("http://"):
        url = "https://" + url[len("http://"):]
    if url.startswith("https://") or url.startswith("mailto:"):
        return url
    return ""


def resolve_proxy(url: str) -> str:
    """把 wechat2rss 的 img-proxy / link-proxy 还原成原始地址。"""
    raw = html.unescape((url or "").strip())
    if "wechat2rss.xlab.app" in raw:
        params = parse_qs(urlparse(raw).query)
        target = params.get("u", [""])[0]
        if target:
            return safe_url(unquote(target))
    return safe_url(raw)


def clean_text(value: str) -> str:
    value = html.unescape(value or "")
    value = value.replace("\u00a0", " ").replace("\u200b", "").replace("\ufeff", "")
    return re.sub(r"\s+", " ", value).strip()


def decode_content(raw: str) -> str:
    raw = raw.strip()
    raw = re.sub(r"^<!\[CDATA\[", "", raw)
    raw = re.sub(r"\]\]>$", "", raw)
    return raw


def normalize_whitespace(text: str) -> str:
    return re.sub(r"\s+", " ", text.replace("\u00a0", " ").replace("\u200b", ""))


# ----------------------------- 文本 / 行内渲染 -----------------------------

def render_inline(node) -> str:
    if isinstance(node, NavigableString):
        # 注释节点等直接跳过
        if type(node).__name__ in ("Comment", "CData", "ProcessingInstruction", "Declaration"):
            return ""
        return esc(normalize_whitespace(str(node)))
    if not isinstance(node, Tag):
        return ""
    name = node.name.lower()
    if name in ("img", "figure"):
        return ""
    if name == "br":
        return "<br>"
    inner = "".join(render_inline(child) for child in node.children)
    if name in ("strong", "b"):
        return f"<strong>{inner}</strong>" if inner.strip() else inner
    if name in ("em", "i"):
        return f"<em>{inner}</em>" if inner.strip() else inner
    if name == "code":
        if node.find(["img", "p", "div"]):
            return inner
        return f"<code>{esc(node.get_text())}</code>"
    if name == "a":
        href = resolve_proxy(node.get("href") or "")
        if href and not href.startswith("javascript"):
            return f'<a href="{esc_attr(href)}" rel="noopener noreferrer">{inner}</a>'
        return inner
    if name in ("del", "s", "strike"):
        return f"<s>{inner}</s>"
    if name == "mark":
        return f"<mark>{inner}</mark>"
    if name in ("u", "ins"):
        return f"<u>{inner}</u>"
    if name == "sup":
        return f"<sup>{inner}</sup>"
    if name == "sub":
        return f"<sub>{inner}</sub>"
    # 其余容器（span / font / section 等）直接展开
    return inner


def render_img(img: Tag) -> str:
    src = resolve_proxy(img.get("src") or img.get("data-src") or "")
    if not src.startswith("https://"):
        return ""
    # 跳过小图标 / 二维码 / 分割线装饰图
    try:
        width = int(float(img.get("data-w") or 0))
    except (TypeError, ValueError):
        width = 0
    if 0 < width < 80:
        return ""
    if any(k in src for k in ("qrcode", "wx_fmt=ico", "icon")):
        return ""
    return (f'<figure class="img"><img src="{esc_attr(src)}" alt="" loading="lazy" '
            f'decoding="async" referrerpolicy="no-referrer"></figure>')


# ----------------------------- 块级渲染 -----------------------------

def render_list(node: Tag) -> str:
    tag = "ol" if node.name.lower() == "ol" else "ul"
    items = []
    for li in node.find_all("li", recursive=False):
        inner = render_blocks(list(li.children))
        if inner.strip():
            items.append(f"<li>{inner}</li>")
    if not items:
        return ""
    return f"<{tag}>{''.join(items)}</{tag}>"


def render_table(node: Tag) -> str:
    rows = []
    for tr in node.find_all("tr"):
        cells = []
        for cell in tr.find_all(["td", "th"], recursive=False):
            inner = render_blocks(list(cell.children))
            if not inner.strip():
                inner = render_inline(cell)
            tag = "th" if cell.name.lower() == "th" else "td"
            colspan = cell.get("colspan")
            rowspan = cell.get("rowspan")
            span = ""
            if colspan and str(colspan).isdigit() and int(colspan) > 1:
                span += f' colspan="{int(colspan)}"'
            if rowspan and str(rowspan).isdigit() and int(rowspan) > 1:
                span += f' rowspan="{int(rowspan)}"'
            cells.append(f"<{tag}{span}>{inner}</{tag}>")
        if cells:
            rows.append(f"<tr>{''.join(cells)}</tr>")
    if not rows:
        return ""
    return f'<div class="table-wrap"><table>{"".join(rows)}</table></div>'


def render_code_block(node: Tag) -> str:
    text = node.get_text("\n")
    # 去掉首尾多余空行
    text = re.sub(r"^\n+", "", text).rstrip()
    if not text.strip():
        return ""
    return f"<pre><code>{esc(text)}</code></pre>"


def render_block(node: Tag) -> str:
    name = node.name.lower()
    if name == "p":
        inline = "".join(render_inline(child) for child in node.children)
        figures = [render_img(img) for img in node.find_all("img")]
        out = []
        text = re.sub(r"<[^>]+>", "", inline).replace("&nbsp;", " ").strip()
        cleaned = re.sub(r"\s+", " ", inline).strip()
        # 仅清理掉完全空白的行内 HTML（但保留 <br>）
        if text or "<br>" in cleaned:
            out.append(f"<p>{cleaned}</p>")
        out.extend(f for f in figures if f)
        return "".join(out)
    if name in ("h1", "h2", "h3", "h4", "h5", "h6"):
        # 公众号内文标题整体降一级：h1 → h2（App 内 h2 带强调竖线），其余顺延，最低 h4
        level = min(max(int(name[1]) + 1, 2), 4)
        inline = re.sub(r"\s+", " ", "".join(render_inline(c) for c in node.children)).strip()
        out = []
        if inline:
            out.append(f"<h{level}>{inline}</h{level}>")
        out.extend(f for f in (render_img(img) for img in node.find_all("img")) if f)
        return "".join(out)
    if name == "img":
        return render_img(node)
    if name == "figure":
        return "".join(f for f in (render_img(img) for img in node.find_all("img")) if f)
    if name in ("ul", "ol"):
        return render_list(node)
    if name == "table":
        return render_table(node)
    if name == "pre":
        return render_code_block(node)
    if name == "blockquote":
        inner = render_blocks(list(node.children))
        return f"<blockquote>{inner}</blockquote>" if inner.strip() else ""
    if name == "hr":
        return "<hr>"
    # div / section 等容器
    return render_blocks(list(node.children))


def render_blocks(nodes) -> str:
    out: list[str] = []
    buf: list = []

    def flush() -> None:
        if not buf:
            return
        inline = re.sub(r"\s+", " ", "".join(render_inline(n) for n in buf)).strip()
        buf.clear()
        if inline and re.sub(r"<[^>]+>", "", inline).strip():
            out.append(f"<p>{inline}</p>")

    for node in nodes:
        if isinstance(node, NavigableString):
            if normalize_whitespace(str(node)).strip():
                buf.append(node)
            continue
        if not isinstance(node, Tag):
            continue
        name = node.name.lower()
        if name in BLOCK_TAGS:
            flush()
            out.append(render_block(node))
        elif name == "img":
            flush()
            out.append(render_img(node))
        else:
            buf.append(node)
    flush()
    return "".join(x for x in out if x)


# ----------------------------- 整篇清洗 -----------------------------

def is_meta_line(text: str) -> bool:
    if len(text) > 48 or not META_RE.search(text):
        return False
    return "Datawhale" in text or bool(re.match(r"^(原创\s+)?\S.*?\d{4}-\d{2}-\d{2}\s+\d{1,2}:\d{2}\s+\S{1,8}$", text))


def is_tail_line(text: str) -> bool:
    t = re.sub(r"\s+", "", text)
    if not t or len(t) > 30:
        return False
    if t == "跳转微信打开":
        return True
    if "点赞" in t and ("三连" in t or "在看" in t or "赞" in t):
        return True
    if t.startswith("往期推荐") or t.startswith("推荐阅读"):
        return True
    return False


def cut_from(element: Tag) -> None:
    """删除 element 及其后的全部内容（用于截掉文末「点赞 / 三连 / 跳转微信打开」等尾巴）。"""
    node = element
    while node is not None and node.parent is not None:
        for sib in list(node.next_siblings):
            if isinstance(sib, Tag):
                sib.decompose()
        node = node.parent
    try:
        element.decompose()
    except Exception:  # noqa: BLE001
        pass


def convert_wechat_html(raw_html: str) -> tuple[str, str]:
    """返回 (清洗后的正文 HTML, 首图 URL)。"""
    soup = BeautifulSoup(decode_content(raw_html), "html.parser")

    for tag in soup.find_all(True):
        name = tag.name.lower()
        if name in DROP_TAGS or name.startswith("mp-"):
            tag.decompose()
    # 处理 a 标签：话题链接去掉，其余还原代理地址
    for a in soup.find_all("a"):
        if a.parent is None:
            continue
        href = resolve_proxy(a.get("href") or "")
        classes = " ".join(a.get("class") or [])
        if not href or href.startswith("javascript") or "wx_topic_link" in classes:
            a.unwrap()
        else:
            a["href"] = href
            for key in list(a.attrs):
                if key != "href":
                    del a.attrs[key]
    # 内联加粗的 span 保留为 strong
    for tag in soup.find_all(["span", "font"]):
        if tag.parent is None:
            continue
        style = (tag.get("style") or "").replace(" ", "").lower()
        if (re.search(r"font-weight:(bold|bolder|[6-9]00)", style)
                and not tag.find(["p", "div", "img", "table", "ul", "pre"])
                and tag.find_parent("strong") is None):
            tag.name = "strong"
    for tag in soup.find_all(["span", "font", "center"]):
        if tag.parent is None:
            continue
        tag.unwrap()
    for b in soup.find_all("b"):
        b.name = "strong"
    # b 标签在 html.parser 里是 NavigableString 的问题不存在；统一处理
    # section 展开
    for tag in soup.find_all("section"):
        if tag.parent is None:
            continue
        tag.unwrap()

    # 去掉文首「原创 Datawhale 2026-12-31 17:10 浙江」元信息行
    for p in soup.find_all(["p", "div"], recursive=True):
        if p.parent is None:
            continue
        text = clean_text(p.get_text(" "))
        if is_meta_line(text):
            p.decompose()
            break

    # 去掉文末推广尾巴（从第一处匹配开始截断）
    for node in soup.find_all(["p", "div", "section"]):
        if node.parent is None:
            continue
        text = clean_text(node.get_text(" "))
        if is_tail_line(text):
            cut_from(node)
            break

    body = soup.body or soup
    html_out = render_blocks(list(body.children))
    # 去掉连续空段、首尾空白
    html_out = re.sub(r"<p>\s*</p>", "", html_out)
    html_out = re.sub(r"\s{2,}", " ", html_out).strip()
    cover = ""
    m = re.search(r'<figure class="img"><img src="([^"]+)"', html_out)
    if m:
        cover = html.unescape(m.group(1))
    return html_out, cover


# ----------------------------- RSS 解析 -----------------------------

def strip_description(raw: str) -> str:
    raw = decode_content(raw or "")
    text = re.sub(r"<[^>]+>", " ", raw)
    text = clean_text(html.unescape(text))
    text = re.sub(r"https?://\S+", "", text)
    text = re.sub(r"\s+", " ", text).strip(" -—·")
    return text


def parse_feed(feed_path: str = FEED_FILE) -> list[dict]:
    """解析 RSS，返回文章字典列表（按发布时间倒序）。

    每项字段：id / title / intro / author / date / datetime / cover / url / html / wordCount /
    readMinutes / category / type / stickyPrior。
    """
    tree = ET.parse(feed_path)
    channel = tree.getroot().find("channel")
    if channel is None:
        return []
    articles: list[dict] = []
    for index, item in enumerate(channel.findall("item")):
        title = clean_text(item.findtext("title") or "")
        link = clean_text(item.findtext("link") or "")
        if not title or not link:
            continue
        raw_content = item.findtext("{http://purl.org/rss/1.0/modules/content/}encoded") or ""
        html_out, cover = convert_wechat_html(raw_content)
        if not html_out:
            continue
        description = strip_description(item.findtext("description") or "")
        plain = clean_text(re.sub(r"<[^>]+>", " ", html_out))
        intro = description or plain
        if len(intro) > 96:
            intro = intro[:96].rstrip("，、；：,.;: ") + "…"
        pub = item.findtext("pubDate") or ""
        try:
            dt = parsedate_to_datetime(pub).astimezone(CST)
        except (TypeError, ValueError):
            dt = datetime.now(CST)
        mid_match = re.search(r"mid=(\d+)", link)
        mid = int(mid_match.group(1)) if mid_match else 9000000000 + index
        # 首图作为封面；没有则留空，由客户端占位图兜底
        words = len(re.sub(r"\s+", "", plain))
        articles.append({
            "id": mid,
            "title": title,
            "intro": intro,
            "author": "Datawhale",
            "category": "公众号文章",
            "type": "WECHAT",
            "date": dt.strftime("%Y-%m-%d"),
            "datetime": dt.strftime("%Y-%m-%dT%H:%M:%S"),
            "cover": cover,
            "url": link.replace("http://mp.weixin.qq.com", "https://mp.weixin.qq.com"),
            "html": html_out,
            "wordCount": words,
            "readMinutes": max(1, round(words / 400 + 0.5)),
            "stickyPrior": 0,
            "_mid": mid,
        })
    # 按发布时间倒序（同一时间保持原顺序）
    articles.sort(key=lambda a: a["datetime"], reverse=True)
    return articles


if __name__ == "__main__":
    items = parse_feed()
    print(f"解析到 {len(items)} 篇公众号文章")
    for a in items:
        print(a["date"], a["id"], a["title"][:36], "|", a["wordCount"], "字 | 图", a["html"].count("<img"), "| cover", bool(a["cover"]))
