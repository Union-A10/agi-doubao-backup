#!/bin/bash
# Task Daemon v2.1 - 统一任务调度守护进程
# 修复：正确捕获skill.sh的退出码

DB="/root/skills/db/skill_memory.db"
LOG="/var/log/skills/daemon.log"
SKILL_CLI="/root/skills/cli-tools/skill.sh"
LOCK="/tmp/task-daemon.lock"
FEISHU_CHAT="oc_f2235f21517a2ba3c099b8acbdd160fd"

mkdir -p "$(dirname "$LOG")"

exec 200>"$LOCK"
flock -n 200 || exit 0

log(){ echo "[$(date '+%Y-%m-%d %H:%M:%S')] $1" >> "$LOG"; }

# ===== 飞书通知 =====
get_feishu_token(){
  local TOKEN_FILE="/tmp/feishu_token.cache"
  local TTL=7000
  if [ -f "$TOKEN_FILE" ]; then
    local AGE=$(($(date +%s) - $(stat -c %Y "$TOKEN_FILE" 2>/dev/null || echo 0)))
    if [ $AGE -lt $TTL ] && [ -s "$TOKEN_FILE" ]; then
      cat "$TOKEN_FILE"
      return 0
    fi
  fi
  local R=$(curl -s -X POST "https://open.feishu.cn/open-apis/auth/v3/tenant_access_token/internal" \
    -H "Content-Type: application/json" \
    -d '{"app_id":"cli_a90b48af79b89bd3","app_secret":"UfjvAC01SAOeXtfU1tOD2edxCBurIJZN"}')
  local T=$(echo "$R" | python3 -c "import sys,json; print(json.load(sys.stdin).get('tenant_access_token',''))")
  [ -n "$T" ] && echo "$T" > "$TOKEN_FILE" && echo "$T"
}

send_feishu(){
    local MSG="$1"
    local TOK=$(get_feishu_token);
    [ -z "$TOK" ] && return 1
    python3 /root/skills/scripts/feishu_send.py "$TOK" "$FEISHU_CHAT" "$MSG" > /dev/null 2>&1
}

# ===== 依赖检查 =====
check_deps(){
  local TID="$1"
  local PENDING=$(sqlite3 "$DB" "SELECT COUNT(*) FROM task_dependencies td
    JOIN agent_tasks at ON td.depends_on_task_id = at.id
    WHERE td.task_id = '$TID' AND at.status != 'completed'")
  [ "$PENDING" -eq 0 ]
}

# ===== 执行任务 =====
exec_task(){
  local ID="$1" SKILL="$2" CMD="$3"
  
  log "▶️  Executing: $ID [$SKILL/$CMD]"
  
  sqlite3 "$DB" "UPDATE agent_tasks SET status='running', started_at=datetime('now', 'localtime') WHERE id='$ID'"
  
  # 正确捕获退出码
  local RESULT=""
  local EXIT_CODE=0
  if [ -x "$SKILL_CLI" ]; then
    local TMP_OUT=$(mktemp)
    "$SKILL_CLI" "$SKILL" "$CMD" > "$TMP_OUT" 2>&1
    EXIT_CODE=$?
    RESULT=$(head -c 2000 "$TMP_OUT")
    rm -f "$TMP_OUT"
  else
    RESULT="Skill CLI not found"
    EXIT_CODE=1
  fi
  
  local TS=$(date '+%Y-%m-%d %H:%M:%S')
  
  if [ $EXIT_CODE -eq 0 ]; then
    sqlite3 "$DB" "UPDATE agent_tasks SET status='completed', result='$(echo "$RESULT" | sed "s/'/''/g")', completed_at=datetime('now', 'localtime') WHERE id='$ID'"
    log "✅ Completed: $ID"
    send_feishu "✅ [$TS] 任务完成\nID: $ID\nSkill: $SKILL/$CMD\n状态: 成功"
  else
    local RETRY=$(sqlite3 "$DB" "SELECT retry_count, max_retries FROM agent_tasks WHERE id='$ID'")
    local CURR=$(echo "$RETRY" | cut -d'|' -f1)
    local MAX=$(echo "$RETRY" | cut -d'|' -f2)
    
    if [ "$CURR" -lt "$MAX" ]; then
      sqlite3 "$DB" "UPDATE agent_tasks SET status='pending', retry_count=retry_count+1, error_msg='$(echo "$RESULT" | sed "s/'/''/g")' WHERE id='$ID'"
      log "🔄 Retry $((CURR+1))/$MAX: $ID"
      send_feishu "🔄 [$TS] 任务重试\nID: $ID\nSkill: $SKILL/$CMD\n第$((CURR+1))次重试（上限$MAX）"
    else
      sqlite3 "$DB" "UPDATE agent_tasks SET status='failed', error_msg='$(echo "$RESULT" | sed "s/'/''/g")', completed_at=datetime('now', 'localtime') WHERE id='$ID'"
      log "❌ Failed: $ID"
      send_feishu "❌ [$TS] 任务失败\nID: $ID\nSkill: $SKILL/$CMD\n状态: 失败（已达重试上限）\n错误: $(echo "$RESULT" | head -c 200)"
    fi
  fi
}

# ===== 主循环 =====
log "━━━━ Daemon Tick ━━━━"

TASKS=$(sqlite3 "$DB" "SELECT id, skill_id, command, args FROM agent_tasks 
  WHERE status='pending' 
  ORDER BY priority DESC, created_at ASC 
  LIMIT 5")

if [ -z "$TASKS" ]; then
  log "💤 No pending tasks"
  exit 0
fi

echo "$TASKS" | while IFS='|' read -r ID SKILL CMD ARGS; do
  [ -z "$ID" ] && continue
  
  if ! check_deps "$ID"; then
    log "⏳ Waiting deps: $ID"
    continue
  fi
  
  exec_task "$ID" "$SKILL" "$CMD" "$PARAMS"
done

log "━━━━ Done ━━━━"