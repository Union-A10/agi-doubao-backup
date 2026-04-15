#!/bin/bash
# 飞书Token自动获取+刷新 v1.1
# 替代旧版cron-pipeline.sh中的明文Token逻辑
# 统一被Hermes调度器调用

TOKEN_FILE="/tmp/feishu_token.cache"
APP_ID="cli_a90b48af79b89bd3"
APP_SECRET="UfjvAC01SAOeXtfU1tOD2edxCBurIJZN"

# Token获取(带缓存)
token() {
    if [ -f "$TOKEN_FILE" ]; then
        local age=$(( $(date +%s) - $(stat -c %Y "$TOKEN_FILE") ))
        [ "$age" -lt 7000 ] && cat "$TOKEN_FILE" && return 0
    fi
    local R
    R=$(curl -s -X POST "https://open.feishu.cn/open-apis/auth/v3/tenant_access_token/internal" \
        -H "Content-Type: application/json" \
        -d "{\"app_id\":\"$APP_ID\",\"app_secret\":\"$APP_SECRET\"}")
    local TOK
    TOK=$(echo "$R" | python3 -c "import sys,json; print(json.load(sys.stdin).get('tenant_access_token',''))" 2>/dev/null)
    [ -n "$TOK" ] && echo "$TOK" > "$TOKEN_FILE" && echo "$TOK" && return 0
    echo "ERROR:token_failed" >&2 && return 1
}

# 发送消息
send() {
    local CHAT_ID="$1"
    local MSG="$2"
    local TOK
    TOK=$(token)
    [ -z "$TOK" ] || [ "$TOK" = "ERROR"* ] && return 1
    local PAYLOAD
    PAYLOAD=$(python3 -c "
import json
print(json.dumps({
    'receive_id': '$CHAT_ID',
    'msg_type': 'text',
    'content': json.dumps({'text': '''$MSG'''})
}))
" 2>/dev/null)
    local R
    R=$(curl -s -X POST "https://open.feishu.cn/open-apis/im/v1/messages?receive_id_type=chat_id" \
        -H "Authorization: Bearer $TOK" \
        -H "Content-Type: application/json" \
        -d "$PAYLOAD")
    echo "$R" | python3 -c "import sys,json; r=json.load(sys.stdin); print('OK' if r.get('code')==0 else 'FAIL:'+str(r.get('code')))" 2>/dev/null
}

case "${1:-token}" in
    token) token ;;
    send)  send "$2" "$3" ;;
    *)     echo "用法: feishu_auto_token.sh [token|send chat_id msg]" ;;
esac