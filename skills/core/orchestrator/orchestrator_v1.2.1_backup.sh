#!/bin/bash
V="1.2.1"
DB="/root/skills/db/skill_memory.db"
LOG="/root/skills/core/orchestrator/logs/orc.log"

gen_id(){ echo "orch-$(date +%s)-$RANDOM"; }

submit_task(){
  local SKILL="$1" CMD="$2" PARAMS="$3" PR="${4:-9}"
  local ID=$(gen_id) TS=$(date "+%H:%M:%S")
  sqlite3 "$DB" "INSERT INTO agent_tasks (id, skill_id, command, params, status, priority, created_at) VALUES('$ID','$SKILL','$CMD','$PARAMS','pending',$PR,'$TS');"
  echo "$ID"
}

wait_task(){
  local ID="$1" MAX="${2:-60}" COUNT=0
  while [ $COUNT -lt $MAX ]; do
    local STATUS=$(sqlite3 "$DB" "SELECT status FROM agent_tasks WHERE id='$ID';" 2>/dev/null)
    [ "$STATUS" = "completed" ] && { echo "completed"; return 0; }
    [ "$STATUS" = "failed" ] && { echo "failed"; return 1; }
    sleep 1
    COUNT=$((COUNT+1))
  done
  echo "timeout"
}

run(){
  local DESC="${1:-task}"
  echo "🚀 Orchestrator v$V - $DESC"
  mkdir -p "$(dirname $LOG)"
  echo "[$(date +%H:%M:%S)] 🚀 ORCH: $DESC" >> "$LOG"
  
  local TID1=$(submit_task "sysmon" "status" "[]" 9)
  local TID2=$(submit_task "akshare" "index" "[]" 8)
  echo "  📋 Submitted: $TID1, $TID2"
  
  echo "⏳ Waiting..."
  local R1=$(wait_task "$TID1" 60)
  local R2=$(wait_task "$TID2" 60)
  
  local ALL_DONE=true
  [ "$R1" = "completed" ] && echo "  ✅ sysmon done" || { echo "  ❌ sysmon: $R1"; ALL_DONE=false; }
  [ "$R2" = "completed" ] && echo "  ✅ akshare done" || { echo "  ❌ akshare: $R1"; ALL_DONE=false; }
  
  local STATUS=$([ "$ALL_DONE" = true ] && echo "completed" || echo "partial")
  echo "✅ {status:\"$STATUS\", tasks:\"$TID1 $TID2\"}"
  echo "[$(date +%H:%M:%S)] ✅ ORCH done: $STATUS" >> "$LOG"
}

list(){
  echo "=== Recent Tasks ==="
  sqlite3 "$DB" "SELECT id,skill_id,status,priority,created_at FROM agent_tasks WHERE id LIKE 'orch-%' ORDER BY created_at DESC LIMIT 10;" 2>/dev/null || echo "(empty)"
}

logs(){ tail -10 "$LOG" 2>/dev/null || echo "(no logs)"; }
version(){ echo "v$V"; }
help(){ echo "Orchestrator v$V - run|list|logs|version"; }

case "${1:-}" in
  run) run "$2" ;;
  list) list ;;
  logs) logs ;;
  version) version ;;
  *) help ;;
esac
