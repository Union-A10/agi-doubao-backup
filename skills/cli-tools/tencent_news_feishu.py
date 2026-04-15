#!/usr/bin/env python3
"""腾讯新闻定时飞书推送 - 带自动刷新token"""
import json, urllib.request, subprocess, sys, os, time

APP_ID = "cli_a90b48af79b89bd3"
APP_SECRET = "UfjvAC01SAOeXtfU1tOD2edxCBurIJZN"
CHAT_ID = "oc_f2235f21517a2ba3c099b8acbdd160fd"
TOKEN_CACHE = "/tmp/feishu_token_news.cache"
TOKEN_TTL = 7000  # 提前100秒刷新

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
                print(f"[Token] 刷新成功，过期时间: {expire_time}")
        except Exception as e:
            print(f"[Token] 获取失败: {e}")
            return None
    else:
        print(f"[Token] 使用缓存，过期时间: {expire_time}")
    return token

def get_tencent_news(limit=5):
    """获取腾讯新闻热点"""
    try:
        cmd = 'docker exec skill-sandbox bash -c "source /root/.profile && tencent-news-cli hot --limit=' + str(limit) + '"'
        result = subprocess.run(cmd, shell=True, capture_output=True, text=True, timeout=30)
        if result.returncode == 0:
            return result.stdout
        print(f"[News] 获取失败: {result.stderr}")
        return None
    except Exception as e:
        print(f"[News] 执行失败: {e}")
        return None

def send_feishu(token, msg):
    """发送飞书消息"""
    url = "https://open.feishu.cn/open-apis/im/v1/messages?receive_id_type=chat_id"
    payload = json.dumps({"receive_id": CHAT_ID, "msg_type": "text", "content": json.dumps({"text": msg})}).encode()
    req = urllib.request.Request(url, data=payload, headers={"Authorization": "Bearer " + token, "Content-Type": "application/json"}, method="POST")
    try:
        with urllib.request.urlopen(req, timeout=10) as resp:
            return json.loads(resp.read().decode())
    except Exception as e:
        print(f"[Send] 发送失败: {e}")
        return None

def main():
    print("=" * 40)
    print("腾讯新闻飞书推送开始")
    date = time.strftime("%m月%d日 %H:%M")
    
    # 获取新闻
    news = get_tencent_news(5)
    if not news:
        print("❌ 获取新闻失败")
        sys.exit(1)
    
    # 解析新闻标题
    lines = news.split("\n")
    msg_lines = ["📰 腾讯新闻热点 " + date + "\n"]
    count = 0
    for line in lines:
        if line.strip().startswith(("1.", "2.", "3.", "4.", "5.")):
            if "标题：" in line:
                title = line.split("标题：")[1].strip()
                count += 1
                msg_lines.append(f"{count}. {title}")
    
    if count == 0:
        print("❌ 解析新闻失败")
        sys.exit(1)
    
    msg = "\n".join(msg_lines)
    print(f"📰 内容预览: {msg[:100]}...")
    
    # 获取token并发送
    token = get_token()
    if not token:
        print("❌ 获取token失败")
        sys.exit(1)
    
    result = send_feishu(token, msg)
    if result and result.get("code") == 0:
        print("✅ 发送成功!")
    else:
        print("❌ 发送失败:", result)
    print("=" * 40)

if __name__ == "__main__":
    main()
