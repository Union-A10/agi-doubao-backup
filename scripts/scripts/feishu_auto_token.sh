#!/bin/bash
# 飞书Token自动刷新脚本 - 容器内版本
# 2小时过期，自动缓存，7000秒提前刷新

APP_ID="cli_a90b48af79b89bd3"
APP_SECRET="UfjvAC01SAOeXtfU1tOD2edxCBurIJZN"
TOKEN_FILE="/tmp/feishu_token.cache"
TTL=7000  # 约1小时57分钟

get_token() {
    # 检查缓存是否有效
    if [ -f "$TOKEN_FILE" ]; then
        AGE=$(($(date +%s) - $(stat -c %Y "$TOKEN_FILE" 2>/dev/null || echo 0)))
        if [ $AGE -lt $TTL ] && [ -s "$TOKEN_FILE" ]; then
            cat "$TOKEN_FILE"
            return 0
        fi
    fi
    
    # 刷新token
    RESPONSE=$(curl -s -X POST "https://open.feishu.cn/open-apis/auth/v3/tenant_access_token/internal" \
        -H "Content-Type: application/json" \
        -d "{\"app_id\": \"$APP_ID\", \"app_secret\": \"$APP_SECRET\"}")
    
    NEW_TOKEN=$(echo "$RESPONSE" | python3 -c "import sys,json; print(json.load(sys.stdin).get('tenant_access_token',''))")
    
    if [ -n "$NEW_TOKEN" ]; then
        echo "$NEW_TOKEN" > "$TOKEN_FILE"
        chmod 600 "$TOKEN_FILE"
        echo "$NEW_TOKEN"
    else
        echo "Error: Failed to get token" >&2
        echo "$RESPONSE" >&2
        return 1
    fi
}

send_message() {
    local chat_id="$1"
    local message="$2"
    local token=$(get_token)
    
    if [ -z "$token" ]; then
        echo "Error: Cannot get token" >&2
        return 1
    fi
    
    python3 /root/skills/scripts/feishu_send.py "$token" "$chat_id" "$message"
}

# 主命令
case "$1" in
    token) get_token ;;
    send) send_message "$2" "$3" ;;
    *) echo "Usage: $0 {token|send <chat_id> <message>}" ; echo "缓存文件: $TOKEN_FILE (TTL: ${TTL}s)" ;;
esac