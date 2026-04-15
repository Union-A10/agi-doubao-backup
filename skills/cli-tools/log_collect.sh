#!/bin/bash
# 日志收集脚本 v1.0
DB_PATH="/root/skills/db/skill_memory.db"
LOG_DIR="/root/agents/logs"

case "$1" in
    scheduler)
        tail -n ${2:-50} "$LOG_DIR/scheduler.log" 2>/dev/null | while IFS= read -r line; do
            ts=$(echo "$line" | cut -d, -f1)
            lvl=$(echo "$line" | grep -oP "\[(DEBUG|INFO|WARN|ERROR)\]" | tr -d "[]")
            lvl=${lvl:-INFO}
            msg=$(echo "$line" | sed "s/.*\] //")
            [ -n "$msg" ] && sqlite3 "$DB_PATH" "INSERT INTO system_logs (source,level,component,message) VALUES('scheduler','$lvl','scheduler','$(echo "$msg" | sed "s/'/''/g")')" 2>/dev/null
        done
        echo "✅ 调度器日志已收集"
        ;;
    skill)
        sqlite3 -separator '|' "$DB_PATH" "SELECT skill_id,status,substr(created_at,1,19) FROM skill_executions ORDER BY created_at DESC LIMIT ${2:-50};" 2>/dev/null | while IFS='|' read -r s st t; do
            [ -n "$s" ] && sqlite3 "$DB_PATH" "INSERT INTO system_logs(source,level,component,message,skill_id) VALUES('skill','$([ "$st" = failed ] && echo ERROR || echo INFO)','$s','执行$st','$s')" 2>/dev/null
        done
        echo "✅ Skill日志已收集"
        ;;
    recent)
        sqlite3 -separator '|' "$DB_PATH" "SELECT substr(timestamp,1,19),source,level,message FROM system_logs ORDER BY timestamp DESC LIMIT ${2:-20};" 2>/dev/null
        ;;
    errors)
        sqlite3 -separator '|' "$DB_PATH" "SELECT substr(timestamp,1,19),source,message FROM system_logs WHERE level IN('ERROR','CRITICAL') ORDER BY timestamp DESC LIMIT 20;" 2>/dev/null
        ;;
    stats)
        sqlite3 "$DB_PATH" "SELECT source,level,count(*) FROM system_logs group by source,level order by source;" 2>/dev/null
        ;;
    *)
        echo "用法: log_collect.sh [scheduler|skill|recent N|errors|stats]"
        ;;
esac
