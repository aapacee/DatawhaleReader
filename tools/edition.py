"""Build the WeChat-only edition from fresh and historical Datawhale RSS files."""
import json
import re
from pathlib import Path
from urllib.parse import urlparse, parse_qs
from bs4 import BeautifulSoup
from wechat_rss import parse_feed

root = Path(__file__).resolve().parent
out = root.parent / 'DatawhaleReader/Resources/library.js'
entries = {}
for feed in [*sorted((root/'cache/history').glob('*.xml')), root/'cache/wechat_feed.xml']:
    for a in parse_feed(str(feed)):
        u = urlparse(a["url"])
        q = parse_qs(u.query)
        if u.hostname != "mp.weixin.qq.com" or q.get("__biz") != ["MzIyNjM2MzQyNg=="]:
            continue
        key = q["mid"][0] + "-" + q["idx"][0]
        assert re.fullmatch(r'\d+-\d+', key)
        soup = BeautifulSoup(a["html"], "html.parser")
        author = 'Datawhale'
        heading = soup.find(['h2','h3','p'])
        if heading and heading.get_text(strip=True).startswith("Datawhale干货"):
            match = re.fullmatch(r'Datawhale干货\s*(?:教程)?作者：\s*(.{1,35})', heading.get_text())
            if match:
                author = match[1].strip()
                heading.decompose()
        for tag in soup.select('a'):
            if not tag.get('href','').startswith('https://'):
                tag.unwrap()
        entries[key] = dict(id=key,title=a["title"],author=author,date=a["date"],
                            min=a["readMinutes"],url=a["url"],html=str(soup),
                            text=soup.get_text(" ",strip=True))
items = sorted(entries.values(), key=lambda a:(a["date"],a["id"]),reverse=True)
assert items and all(x["text"] for x in items)
out.write_text("const books="+json.dumps(items,ensure_ascii=False)+";\n", encoding="utf8")
print(len(items), items[-1]["date"],items[0]["date"])
