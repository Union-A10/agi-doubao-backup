#!/usr/bin/env python3
"""飞书消息发送 - 支持多行文本和特殊字符"""
import sys, json, urllib.request

def send_message(token, chat_id, message):
    payload = {
        "receive_id": chat_id,
        "msg_type": "text",
        "content": json.dumps({"text": message}, ensure_ascii=False)
    }
    data = json.dumps(payload, ensure_ascii=False).encode()
    req = urllib.request.Request(
        "https://open.feishu.cn/open-apis/im/v1/messages?receive_id_type=chat_id",
        data=data,
        headers={"Authorization": f"Bearer {token}", "Content-Type": "application/json"},
        method="POST"
    )
    resp = urllib.request.urlopen(req, timeout=10)
    result = json.loads(resp.read().decode())
    print(json.dumps(result, ensure_ascii=False, indent=2))
    return result.get("code", -1)

if __name__ == "__main__":
    if len(sys.argv) < 4:
        print("Usage: feishu_send.py <token> <chat_id> <message>")
        sys.exit(1)
    send_message(sys.argv[1], sys.argv[2], sys.argv[3])
