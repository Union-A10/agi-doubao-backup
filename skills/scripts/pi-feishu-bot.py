#!/usr/bin/env python3
import json, subprocess, sys
CHAT_ID = "oc_f2235f21517a2ba3c099b8acbdd160fd"

def call_pi(prompt):
    r = subprocess.run(["docker", "exec", "pi-sandbox", "pi", "-p", prompt],
                       capture_output=True, text=True, timeout=120)
    return r.stdout if r.returncode == 0 else f"错误: {r.stderr}"

def send_feishu(text):
    token = subprocess.run(["/root/skills/scripts/feishu_auto_token.sh", "token"],
                          capture_output=True, text=True).stdout.strip()
    subprocess.run(["curl", "-s", "-X", "POST",
        "https://open.feishu.cn/open-apis/im/v1/messages",
        "-H", f"Authorization: Bearer {token}",
        "-H", "Content-Type: application/json",
        "-d", json.dumps({"receive_id": CHAT_ID, "msg_type": "text",
            "content": json.dumps({"text": text[:2000]})})],
        capture_output=True)

if __name__ == "__main__":
    msg = sys.argv[1] if len(sys.argv) > 1 else sys.stdin.read().strip()
    if not msg: print("用法: pi-bot '消息'"); sys.exit(1)
    cleaned = msg[3:].strip() if msg.startswith(("@Pi", "@pi")) else msg
    result = call_pi(cleaned)
    send_feishu(f"🤖 Pi:\n{result}")
