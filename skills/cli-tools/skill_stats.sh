#!/bin/bash
# Skill统计查询

DB="/root/skills/db/skill_memory.db"

show_stats() {
    echo "=== Skill执行统计 ==="
    echo ""
    echo "今日执行:"
    sqlite3 "$DB" "SELECT COUNT(*) FROM skill_executions WHERE date(created_at) = date('now', 'localtime');" 2>/dev/null || echo "0"
    echo ""
    echo "本周执行:"
    sqlite3 "$DB" "SELECT COUNT(*) FROM skill_executions WHERE created_at >= datetime('now', '-7 days');" 2>/dev/null || echo "0"
    echo ""
    echo "总计执行:"
    sqlite3 "$DB" "SELECT COUNT(*) FROM skill_executions;" 2>/dev/null || echo "0"
    echo ""
    echo "Top 10 Skills:"
    sqlite3 "$DB" "SELECT skill_id, COUNT(*) as cnt FROM skill_executions GROUP BY skill_id ORDER BY cnt DESC LIMIT 10;" 2>/dev/null || echo "暂无数据"
}

show_logs() {
    echo "=== 最近执行记录 ==="
    sqlite3 "$DB" "SELECT created_at, skill_id, status, substr(args,1,50) FROM skill_executions ORDER BY created_at DESC LIMIT 10;" 2>/dev/null || echo "暂无记录"
}

case "$1" in
    log|logs) show_logs ;;
    *) show_stats ;;
esac
