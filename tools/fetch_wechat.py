#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""抓取 Datawhale 微信公众号最新文章。

公众号历史消息接口需要微信登录态，无法直接抓取；这里改用公开的 Wechat2RSS 镜像
（https://wechat2rss.xlab.app）订阅 Datawhale 公众号，RSS 里带全文 HTML，覆盖最近约 20 篇。

输出：tools/cache/wechat_feed.xml

用法：python tools/fetch_wechat.py
"""
from __future__ import annotations

import os
import sys
import time
import urllib.request

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CACHE = os.path.join(ROOT, "tools", "cache")
OUTPUT = os.path.join(CACHE, "wechat_feed.xml")

# Datawhale 公众号（__biz=MzIyNjM2MzQyNg==）对应的 Wechat2RSS 订阅源
FEED_URL = "https://wechat2rss.xlab.app/feed/4d620d988cb21cfeefd2263207221f0dc70df9ff.xml"
UA = "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0 Safari/537.36"


def fetch(url: str, retries: int = 3) -> bytes:
    last: Exception | None = None
    for attempt in range(retries):
        try:
            req = urllib.request.Request(url, headers={"User-Agent": UA, "Accept": "application/xml,text/xml,*/*"})
            with urllib.request.urlopen(req, timeout=30) as resp:
                return resp.read()
        except Exception as exc:  # noqa: BLE001
            last = exc
            time.sleep(1.5 * (attempt + 1))
    raise RuntimeError(f"抓取失败：{url}：{last}")


def main() -> int:
    os.makedirs(CACHE, exist_ok=True)
    raw = fetch(FEED_URL)
    if b"<item>" not in raw:
        print("RSS 返回内容异常，未写入缓存", file=sys.stderr)
        return 1
    with open(OUTPUT, "wb") as fh:
        fh.write(raw)
    print(f"已保存 {OUTPUT}（{len(raw) / 1024:.0f} KB，{raw.count(b'<item>')} 篇）")
    return 0


if __name__ == "__main__":
    sys.exit(main())
