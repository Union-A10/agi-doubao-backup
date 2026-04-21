#!/bin/bash
# Pi Agent 监控器 v2

PI_LOG="/tmp/pi-executions.log"
HOST_DIR="/root/skills/logs/pi-agent"
DB="/root/skills/db/skill_memory.db"

mkdir -p "$HOST_DIR"
docker exec pi-sandbox cat "$PI_LOG" 2>/dev/null >> "$HOST_DIR/pi-$(date +%Y%m%d).log"

# 解析日志并写入DB
if [ -s "$HOST_DIR/pi-$(date +%Y%m%d).log" ]; then
    grep "END:" "$HOST_DIR/pi-$(date +%Y%m%d).log" | tail -20 | while read line; do
        skill=$(echo "$line" | awk '{print $4}')
        sqlite3 "$DB" "INSERT OR IGNORE INTO skill_executions(skill_id,status) VALUES('pi-$skill','success');"
    done
    
    docker exec pi-sandbox sh -c "> $PI_LOG"
    echo "[$(date)] Imported $(grep -c "END:" "$HOST_DIR/pi-$(date +%Y%m%d).log" | tail -1) Pi operations"
fi
