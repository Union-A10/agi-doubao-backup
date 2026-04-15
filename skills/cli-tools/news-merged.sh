#!/bin/bash
# 三源新闻推送 v3.0 - 修复时间+发送问题
# 使用独立Python脚本，避免heredoc问题

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TOKEN_FILE="/tmp/feishu_token_merged.cache"

# 获取飞书Token
get_token() {
    if [ -f "$TOKEN_FILE" ]; then
        age=$(($(date +%s) - $(stat -c %Y "$TOKEN_FILE")))
        [ $age -lt 7000 ] && cat "$TOKEN_FILE" && return
    fi
    TOK=$(curl -s -X POST "https://open.feishu.cn/open-apis/auth/v3/tenant_access_token/internal" \
        -H "Content-Type: application/json" \
        -d '{"app_id":"cli_a90b48af79b89bd3","app_secret":"UfjvAC01SAOeXtfU1tOD2edxCBurIJZN"}' \
        | python3 -c "import sys,json; print(json.load(sys.stdin).get('tenant_access_token',''))")
    [ -n "$TOK" ] && echo "$TOK" > "$TOKEN_FILE" && chmod 600 "$TOKEN_FILE"
    echo "$TOK"
}

TOK=$(get_token)
[ -z "$TOK" ] && echo "Token failed" && exit 1

# 调用Python脚本发送
RES=$(python3 "$SCRIPT_DIR/news_send.py" "$TOK" 2>&1)

# Token过期重试
if [ "$RES" != "0" ]; then
    rm -f "$TOKEN_FILE"
    TOK=$(get_token)
    RES=$(python3 "$SCRIPT_DIR/news_send.py" "$TOK" 2>&1)
fi

echo "$RES"
