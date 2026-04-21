#!/bin/bash
DB="/root/skills/db/skill_memory.db"
LOG="/var/log/pi-deputy.log"
echo "[$(date)] Pi Daemon启动" >> "$LOG"

while true; do
  TASK=$(sqlite3 "$DB" "SELECT id,command FROM agent_tasks WHERE skill_id='pi' AND status='pending' ORDER BY priority DESC,created_at ASC LIMIT 1;" 2>/dev/null)
  
  if [ -n "$TASK" ]; then
    TID=$(echo "$TASK" | cut -d'|' -f1)
    CMD=$(echo "$TASK" | cut -d'|' -f2-)
    echo "[$(date)] 执行#$TID: $CMD" >> "$LOG"
    
    # 使用参数化更新
    sqlite3 "$DB" << SQL
UPDATE agent_tasks SET status='running',started_at=datetime('now') WHERE id=$TID;
SQL
    
    # 执行Pi
    OUT=$(docker exec pi-sandbox sh -c "pi -p '$CMD'" 2>&1)
    EC=$?
    
    if [ $EC -eq 0 ]; then ST="completed"; else ST="failed"; fi
    
    # 更新结果（限制长度）
    SUMMARY=$(echo "$OUT" | head -c 400 | sed "s/'/''/g" | sed 's/"/\"/g')
    sqlite3 "$DB" "UPDATE agent_tasks SET status='$ST',completed_at=datetime('now'),result='$SUMMARY' WHERE id=$TID;"
    
    echo "[$(date)] #$TID $ST" >> "$LOG"
  fi
  
  sleep 10
done
