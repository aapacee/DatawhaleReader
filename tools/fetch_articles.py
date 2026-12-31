#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""从 Datawhale 官网公开接口抓取全部「资讯」文章（与公众号同步的官方内容库）。

数据源：
  列表  GET https://backend.datawhale.cn/api/article/v2/list?page=1&size=64&sort=stickyPrior,publishTime,desc&onShelve=true
  详情  GET https://backend.datawhale.cn/api/article/v2/query?id=<id>   -> contentUrl（DipWAP JSON / WST 文本）

抓取结果缓存在 tools/cache/：
  cache/list.json            文章元数据列表
  cache/content/<id>.json    DipWAP 正文 JSON
  cache/content/<id>.wst     WST 正文（极少数老文章）

用法：python tools/fetch_articles.py
"""
from __future__ import annotations

import gzip
import json
import os
import sys
import time
import urllib.request
from concurrent.futures import ThreadPoolExecutor

ROOT = os.path.dirname(os.path.abspath(__file__))
CACHE = os.path.join(ROOT, "cache")
CONTENT = os.path.join(CACHE, "content")

LIST_API = "https://backend.datawhale.cn/api/article/v2/list"
QUERY_API = "https://backend.datawhale.cn/api/article/v2/query"
HEADERS = {"User-Agent": "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) DatawhaleArchive/1.0", "Accept": "*/*"}


def fetch(url: str, retries: int = 3) -> bytes:
    last: Exception | None = None
    for attempt in range(retries):
        try:
            req = urllib.request.Request(url, headers={**HEADERS, "Accept-Encoding": "identity"})
            with urllib.request.urlopen(req, timeout=45) as resp:
                raw = resp.read()
            if raw[:2] == b"\x1f\x8b":
                raw = gzip.decompress(raw)
            return raw
        except Exception as exc:  # noqa: BLE001
            last = exc
            time.sleep(0.8 * (attempt + 1))
    raise RuntimeError(f"fetch failed: {url}: {last}")


def fetch_list() -> list[dict]:
    rows: list[dict] = []
    page = 1
    total = None
    while True:
        url = f"{LIST_API}?page={page}&size=64&sort=stickyPrior,publishTime,desc&onShelve=true"
        payload = json.loads(fetch(url))
        data = payload["data"]
        total = data["totalRowCount"]
        batch = data["rows"]
        rows.extend(batch)
        print(f"  列表第 {page} 页：{len(batch)} 篇（累计 {len(rows)}/{total}）")
        if not batch or len(rows) >= total:
            break
        page += 1
        time.sleep(0.2)
    # 去重，保留接口返回顺序
    seen: set[int] = set()
    unique = []
    for r in rows:
        if r["id"] not in seen:
            seen.add(r["id"])
            unique.append(r)
    return unique


def fetch_one(article: dict) -> str:
    aid = article["id"]
    detail = json.loads(fetch(f"{QUERY_API}?id={aid}"))["data"]
    content_url = detail.get("contentUrl")
    if not content_url:
        return "no-content-url"
    ext = os.path.splitext(content_url.split("?")[0])[1].lower() or ".json"
    target = os.path.join(CONTENT, f"{aid}{ext if ext in ('.json', '.wst') else '.json'}")
    if os.path.exists(target) and os.path.getsize(target) > 20:
        return "cached"
    raw = fetch(content_url)
    if ext == ".json":
        json.loads(raw)  # 校验 JSON 合法性
    with open(target, "wb") as fh:
        fh.write(raw)
    return "ok"


def main() -> int:
    os.makedirs(CONTENT, exist_ok=True)
    print("拉取文章列表…")
    rows = fetch_list()
    with open(os.path.join(CACHE, "list.json"), "w", encoding="utf-8") as fh:
        json.dump(rows, fh, ensure_ascii=False)
    print(f"共 {len(rows)} 篇，开始下载正文…")
    results: list[tuple[int, str]] = []
    with ThreadPoolExecutor(max_workers=8) as pool:
        for i, (article, status) in enumerate(zip(rows, pool.map(fetch_one, rows)), 1):
            results.append((article["id"], status))
            if i % 50 == 0 or i == len(rows):
                print(f"  {i}/{len(rows)}")
            time.sleep(0.05)
    failed = [x for x in results if x[1] not in ("ok", "cached")]
    print(f"完成：成功 {len(results) - len(failed)}，失败 {len(failed)}")
    for item in failed[:20]:
        print("  未缓存：", item)
    return 0


if __name__ == "__main__":
    sys.exit(main())
