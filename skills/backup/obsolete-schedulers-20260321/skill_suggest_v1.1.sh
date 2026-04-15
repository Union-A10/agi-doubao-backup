#!/bin/bash
DB_FILE="$HOME/skills/db/skill_memory.db"

show_help() {
    echo "Skill智能推荐 v1.1"
    echo "用法: skill_suggest <command>"
    echo "  auto       智能推荐"
    echo "  favorite   常用参数"
    echo "  trend      使用趋势"
    echo "  context    最近活跃"
}

command_auto() {
    echo "=== 智能推荐 ==="
    sqlite3 "$DB_FILE" "SELECT skill_id, total_calls, ROUND(success_calls*100.0/total_calls,1) as rate FROM skill_stats ORDER BY total_calls DESC LIMIT 5;"
}

command_favorite() {
    echo "=== 常用参数 ==="
    sqlite3 "$DB_FILE" "SELECT skill_id, command, params, COUNT(*) as cnt FROM skill_executions WHERE params != \"\" GROUP BY skill_id, command, params ORDER BY cnt DESC LIMIT 5;"
}

command_trend() {
    echo "=== 7天趋势 ==="
    sqlite3 "$DB_FILE" "SELECT DATE(created_at) as date, COUNT(*) as total, SUM(CASE WHEN status=\"success\" THEN 1 ELSE 0 END) as success FROM skill_executions WHERE created_at >= DATE(\"now\",\"-7 days\") GROUP BY DATE(created_at) ORDER BY date DESC LIMIT 7;"
}

command_context() {
    echo "=== 最近活跃 ==="
    sqlite3 "$DB_FILE" "SELECT skill_id, COUNT(*) as recent, MAX(datetime(created_at,\"localtime\")) as last_time FROM skill_executions WHERE created_at >= datetime(\"now\",\"-1 hour\") GROUP BY skill_id ORDER BY recent DESC LIMIT 3;"
}

if [ $# -lt 1 ]; then show_help; exit 0; fi

case "$1" in
    auto) command_auto ;;
    favorite) command_favorite ;;
    trend) command_trend ;;
    context) command_context ;;
    *) show_help ;;
esac
