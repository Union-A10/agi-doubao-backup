import urllib.request, re, json, time

def get_douyin():
    try:
        headers = {"User-Agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36", "Referer": "https://www.douyin.com/"}
        url = "https://www.douyin.com/aweme/v1/web/hot/search/list/?device_platform=webapp&aid=6383&channel=channel_pc_web&detail_list=1"
        req = urllib.request.Request(url, headers=headers)
        with urllib.request.urlopen(req, timeout=10) as resp:
            d = json.loads(resp.read())
            items = d.get("data", {}).get("word_list", [])[:5]
            return [str(i+1) + ". " + w.get("word", " ") for i, w in enumerate(items)] or ["获取失败"]
    except: return ["获取失败"]

def get_toutiao():
    try:
        url = "https://www.toutiao.com/hot-event/hot-board/?origin=hot_board&landscape=hot_words"
        req = urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0"})
        with urllib.request.urlopen(req, timeout=10) as resp:
            d = json.loads(resp.read())
            return [str(i+1) + ". " + b.get("Title", " ") for i, b in enumerate(d.get("data", [])[:5])] or ["获取失败"]
    except: return ["获取失败"]

def get_thepaper():
    try:
        url = "https://www.thepaper.cn/"
        req = urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36"})
        with urllib.request.urlopen(req, timeout=10) as resp:
            html = resp.read().decode("utf-8")
        titles = set()
        for p in [r"<h2[^>]*>([^<]{5,50})</h2>", r"\"title\":\"([^\"]{5,50})\""]:
            for t in re.findall(p, html):
                t = t.strip()
                if len(t) > 8 and not t.startswith("http") and "<" not in t:
                    titles.add(t)
        result = list(titles)[:5]
        if result: return [str(i+1) + ". " + t for i, t in enumerate(result)]
        return ["获取失败"]
    except: return ["获取失败"]

def get_token():
    url = "https://open.feishu.cn/open-apis/auth/v3/tenant_access_token/internal"
    data = json.dumps({"app_id": "cli_a90b48af79b89bd3", "app_secret": "UfjvAC01SAOeXtfU1tOD2edxCBurIJZN"}).encode()
    req = urllib.request.Request(url, data=data, headers={"Content-Type": "application/json"})
    with urllib.request.urlopen(req, timeout=10) as resp:
        tok = json.loads(resp.read()).get("tenant_access_token", "")
        if tok: open("/tmp/feishu_token.cache", "w").write(tok)
        return tok

date = time.strftime("%m月%d日 %H:%M")
msg = "📰 热点新闻 " + date + "\n\n"
msg = msg + "🔥 抖音热搜 Top5：\n" + "\n".join(get_douyin()) + "\n\n"
msg = msg + "📱 头条热词 Top5：\n" + "\n".join(get_toutiao()) + "\n\n"
msg = msg + "📺 澎湃新闻 Top5：\n" + "\n".join(get_thepaper())
print("内容预览:", msg[:150], "...")
tok = get_token()
url = "https://open.feishu.cn/open-apis/im/v1/messages?receive_id_type=chat_id"
payload = json.dumps({"receive_id": "oc_f2235f21517a2ba3c099b8acbdd160fd", "msg_type": "text", "content": json.dumps({"text": msg})}).encode()
req = urllib.request.Request(url, data=payload, headers={"Authorization": "Bearer " + tok, "Content-Type": "application/json"}, method="POST")
with urllib.request.urlopen(req, timeout=10) as resp:
    d = json.loads(resp.read())
    print("发送结果:", "✅ 成功" if d.get("code")==0 else "❌ 失败:" + str(d.get("code")))
