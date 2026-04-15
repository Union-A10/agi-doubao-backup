#!/usr/bin/env python3
import urllib.request, json, subprocess, sys, os
from datetime import datetime

def get_douyin():
    resp = urllib.request.urlopen("https://dabenshi.cn/other/api/hot.php?type=douyin", timeout=10)
    data = json.loads(resp.read().decode())
    return "\n".join([f'{item["index"]}. {item["title"]}' for item in data.get('data',[])[:5]])

def get_toutiao():
    resp = urllib.request.urlopen("https://www.toutiao.com/hot-event/hot-board/?origin=hot_board&landscape=hot_words", timeout=10)
    data = json.loads(resp.read().decode())
    return "\n".join([f'{i+1}. {b.get("Title",b.get("QueryWord","N/A"))}' for i,b in enumerate(data.get('data',[])[:5])])

def get_tencent():
    result = subprocess.run(["docker", "exec", "skill-sandbox", "tencent-news-cli", "hot"], capture_output=True, text=True, timeout=30)
    lines = result.stdout.split('\n')
    titles = [line.split('标题：')[1].strip() for line in lines if '标题：' in line][:5]
    return "\n".join([f'{i+1}. {t}' for i,t in enumerate(titles)])

token = sys.argv[1] if len(sys.argv) > 1 else sys.stdin.read().strip()
date_str = datetime.now().strftime("%m月%d日 %H:%M")
msg = f"""📰 三源热点新闻 {date_str}

🔥 抖音热搜 Top5：
{get_douyin()}

📱 头条热词 Top5：
{get_toutiao()}

🐧 腾讯新闻 Top5：
{get_tencent()}"""

payload = json.dumps({"receive_id": "oc_f2235f21517a2ba3c099b8acbdd160fd", "msg_type": "text", "content": json.dumps({"text": msg})})
req = urllib.request.Request("https://open.feishu.cn/open-apis/im/v1/messages?receive_id_type=chat_id", data=payload.encode(), headers={"Authorization": f"Bearer {token}", "Content-Type": "application/json"}, method="POST")
r = urllib.request.urlopen(req, timeout=10)
print(json.loads(r.read().decode()).get('code', -1))
