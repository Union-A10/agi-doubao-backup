#!/usr/bin/env python3
"""Data Pipeline - 飞书定时推送"""
import json, subprocess, sys

def cmd(s):
    try: return subprocess.check_output(s, shell=True, text=True, stderr=subprocess.DEVNULL)
    except: return ""

# 获取Token
tok_file = "/tmp/feishu_token.cache"
tok = ""
try:
    with open(tok_file) as f: c = f.read().strip()
    if c:
        import time, os
        if time.time() - os.path.getmtime(tok_file) < 7000: tok = c
except: pass

if not tok:
    r = cmd("curl -s -X POST https://open.feishu.cn/open-apis/auth/v3/tenant_access_token/internal -H 'Content-Type: application/json' -d '{"app_id":"cli_a90b48af79b89bd3","app_secret":"***"}'")
    d = json.loads(r)
    tok = d.get("tenant_access_token", "")
    if tok: open(tok_file, "w").write(tok)

# 生成消息
name = sys.argv[1] if len(sys.argv) > 1 else "daily-sysmon"
if name == "daily-sysmon":
    msg = cmd("/root/skills/cli-tools/skill.sh sysmon status").strip()
elif name == "hourly-finance":
    from datetime import datetime
    msg = "金融快讯 " + datetime.now().strftime("%H:%M")
else:
    msg = "Pipeline: " + name

# 发送
content = json.dumps({"text": msg})
payload = json.dumps({"receive_id": "oc_f2235f21517a2ba3c099b8acbdd160fd", "msg_type": "text", "content": content})
r = cmd("curl -s -X POST 'https://open.feishu.cn/open-apis/im/v1/messages?receive_id_type=chat_id' -H 'Authorization: Bearer " + tok + "' -H 'Content-Type: application/json' -d '" + payload + "'")
d = json.loads(r)
print("OK" if d.get("code") == 0 else "FAIL:" + str(d.get("code")))
