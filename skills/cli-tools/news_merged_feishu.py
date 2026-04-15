#!/usr/bin/env python3
"""三源新闻推送：抖音+头条+腾讯新闻 → 飞书
每小时执行，飞书Token自动刷新"""
import json, urllib.request, subprocess, sys, os, time

# 配置
APP_ID = "cli_a90b48af79b89bd3"
APP_SECRET = "UfjvAC01SAOeXtfU1tOD2edxCBurIJZN"
CHAT_ID = "oc_f2235f21517a2ba3c099b8acbdd160fd"
TOKEN_CACHE = "/tmp/feishu_token_merged.cache"
TOKEN_TTL = 7000

def get_token():
    """获取飞书token，自动刷新"""
    now = time.time()
    token, expire_time = "", 0
    if os.path.exists(TOKEN_CACHE):
        try:
            with open(TOKEN_CACHE, "r") as f:
                data = json.load(f)
                token = data.get("token", "")
                expire_time = data.get("expire_time", 0)
        except: pass
    if not token or now >= expire_time:
        url = "https://open.feishu.cn/open-apis/auth/v3/tenant_access_token/internal"
        payload = json.dumps({"app_id": APP_ID, "app_secret": APP_SECRET}).encode()
        req = urllib.request.Request(url, data=payload, headers={"Content-Type": "application/json"})
        try:
            with urllib.request.urlopen(req, timeout=10) as resp:
                data = json.loads(resp.read().decode())
                token = data.get("tenant_access_token", "")
                expire_time = now + TOKEN_TTL
                with open(TOKEN_CACHE, "w") as f:
                    json.dump({"token": token, "expire_time": expire_time}, f)
        except Exception as e:
            print(f"[Token] 失败: {e}")
            return None
    return token

def get_douyin():
    """获取抖音热榜"""
    try:
        cmd = 'curl -s "https://www.iesdouyin.com/web/api/v2/hotsearch/billboard/" -H "User-Agent: Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36" -H "Referer: https://www.douyin.com/" | python3 -c "import sys,json; d=json.load(sys.stdin); [print(f\'{i+1}. {item[chr(119)+chr(111)+chr(114)+chr(100)]}\') for i,item in enumerate(d.get(chr(100)+chr(97)+chr(116)+chr(97),[]).get(chr(119)+chr(111)+chr(114)+chr(100)+chr(95)+chr(108)+chr(105)+chr(115)+chr(116),[])[:5])]"'
        result = subprocess.run(cmd, shell=True, capture_output=True, text=True, timeout=15)
        lines = [line for line in result.stdout.strip().split('\n') if line.strip()]
        return lines[:5] if lines else ["获取失败"]
    except Exception as e:
        return [f"获取失败: {str(e)[:30]}"]

def get_toutiao():
    """获取头条热榜"""
    try:
        cmd = 'curl -s "https://www.toutiao.com/hot-event/hot-board/?origin=hot_board&landscape=hot_words" | python3 -c "import sys,json; d=json.load(sys.stdin); [print(f\'{i+1}. {b.get(chr(84)+chr(105)+chr(116)+chr(108)+chr(101), b.get(chr(87)+chr(111)+chr(114)+chr(100), \"N/A\"))}\') for i,b in enumerate(d.get(chr(100)+chr(97)+chr(116)+chr(97),[])[:5])]"'
        result = subprocess.run(cmd, shell=True, capture_output=True, text=True, timeout=15)
        lines = [line for line in result.stdout.strip().split('\n') if line.strip()]
        return lines[:5] if lines else ["获取失败"]
    except Exception as e:
        return [f"获取失败: {str(e)[:30]}"]

def get_tencent_news():
    """通过CLI获取腾讯新闻热点"""
    try:
        result = subprocess.run(['tencent-news-cli', 'hot'], capture_output=True, text=True, timeout=30)
        lines = result.stdout.split('\n')
        titles = []
        for line in lines:
            if '标题：' in line:
                title = line.split('标题：')[1].strip()
                titles.append(title)
            if len(titles) >= 5:
                break
        return [f"{i+1}. {t}" for i, t in enumerate(titles)] if titles else ["获取失败"]
    except Exception as e:
        return [f"获取失败: {str(e)[:30]}"]

def send_feishu(token, msg):
    """发送飞书消息"""
    url = "https://open.feishu.cn/open-apis/im/v1/messages?receive_id_type=chat_id"
    payload = json.dumps({
        "receive_id": CHAT_ID,
        "msg_type": "text",
        "content": json.dumps({"text": msg})
    }).encode()
    req = urllib.request.Request(
        url,
        data=payload,
        headers={"Authorization": "Bearer " + token, "Content-Type": "application/json"},
        method="POST"
    )
    try:
        with urllib.request.urlopen(req, timeout=10) as resp:
            return json.loads(resp.read().decode())
    except Exception as e:
        return {"code": -1, "msg": str(e)}

def main():
    date = time.strftime("%m月%d日 %H:%M")
    
    # 获取三源新闻
    douyin = get_douyin()
    toutiao = get_toutiao()
    tencent = get_tencent_news()
    
    # 组装消息
    msg = f"📰 三源热点新闻 {date}\n\n"
    msg += "🔥 抖音热搜 Top5：\n" + "\n".join(douyin) + "\n\n"
    msg += "📱 头条热词 Top5：\n" + "\n".join(toutiao) + "\n\n"
    msg += "🐧 腾讯新闻 Top5：\n" + "\n".join(tencent)
    
    print("内容预览:", msg[:100], "...")
    
    # 获取token并发送
    token = get_token()
    if not token:
        print("❌ 获取token失败")
        sys.exit(1)
    
    result = send_feishu(token, msg)
    if result.get("code") == 0:
        print("✅ 发送成功!")
    else:
        print(f"❌ 发送失败: {result}")

if __name__ == "__main__":
    main()
