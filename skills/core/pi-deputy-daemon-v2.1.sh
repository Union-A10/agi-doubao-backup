#!/bin/bash
# Pi Deputy Daemon v2.1 - 新增飞书通知功能

DB="/root/skills/db/skill_memory.db"
LOG="/var/log/pi-deputy.log"
FEISHU_CHAT="oc_f2235f21517a2ba3c099b8acbdd160fd"
FEISHU_TOKEN_FILE="/tmp/feishu_token_merged.cache"

echo "[$(date)] Pi Daemon v2.1启动" >> "$LOG"

get_feishu_token() {
    if [ -f "$FEISHU_TOKEN_FILE" ]; then
        local TTL=7000
        local AGE=$(($(date +%s) - $(stat -c %Y "$FEISHU_TOKEN_FILE" 2>/dev/null || echo 0)))
        if [ $AGE -lt $TTL ]; then
            cat "$FEISHU_TOKEN_FILE" | python3 -c "import sys,json; print(json.load(sys.stdin).get('token',''))"
            return 0
        fi
    fi
    /root/skills/scripts/feishu_auto_token.sh token
}

send_feishu() {
    local MSG="$1"
    local TOK=$(get_feishu_token)
    [ -z "$TOK" ] && return 1
    python3 /root/skills/scripts/feishu_send.py "$TOK" "$FEISHU_CHAT" "$MSG" > /dev/null 2>&1
}

while true; do
  TASK=$(sqlite3 "$DB" "SELECT id,command FROM agent_tasks WHERE skill_id='pi' AND status='pending' ORDER BY priority DESC,created_at ASC LIMIT 1;" 2>/dev/null)
  
  if [ -n "$TASK" ]; then
    TID=$(echo "$TASK" | cut -d'|' -f1)
    CMD=$(echo "$TASK" | cut -d'|' -f2-)
    echo "[$(date)] 执行#$TID: $CMD" >> "$LOG"
    
    sqlite3 "$DB" "UPDATE agent_tasks SET status='running',started_at=datetime('now') WHERE id='$TID';"
    
    send_feishu "🚀 [Pi任务开始]\nID: $TID\n命令: $CMD\n时间: $(date +%H:%M:%S)"
    
    OUT=$(docker exec pi-sandbox pi -p "$CMD" 2>&1)
    EC=$?
    
    SUMMARY=$(echo "$OUT" | head -c 500 | sed "s/'/''/g")
    TS=$(date +%H:%M:%S)
    
    if [ $EC -eq 0 ]; then 
        ST="completed"
        sqlite3 "$DB" "UPDATE agent_tasks SET status='completed',completed_at=datetime('now'),result='$SUMMARY' WHERE id='$TID';"
        send_feishu "✅ [Pi任务完成]\nID: $TID\n命令: $CMD\n时间: $TS\n结果: $(echo "$SUMMARY" | head -c 200)"
    else
        ST="failed"
        sqlite3 "$DB" "UPDATE agent_tasks SET status='failed',completed_at=datetime('now'),error_msg='$SUMMARY' WHERE id='$TID';"
        send_feishu "❌ [Pi任务失败]\nID: $TID\n命令: $CMD\n时间: $TS\n错误: $(echo "$SUMMARY" | head -c 200)"
    fi
    
    echo "[$(date)] #$TID $ST" >> "$LOG"
  fi
  
  sleep 10
done
