#!/bin/bash
# 飞书消息推送 v1.0 - 通用封装

# 配置
CHAT_ID="oc_f2235f21517a2ba3c099b8acbdd160fd"
APP_ID="cli_a90b48af79b89bd3"
APP_SECRET="***"  # 需要替换为真实secret

echo "📤 飞书推送: $@"

# 调用飞书CLI发送
# 格式: feishu-notify.sh "消息内容"
