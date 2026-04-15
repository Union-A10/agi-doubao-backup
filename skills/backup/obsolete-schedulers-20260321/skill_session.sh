#!/bin/bash
# Skill会话管理系统 v1.0
# 支持跨会话状态保持

DB_FILE="$HOME/skills/db/skill_memory.db"

show_help() {
    echo "Skill会话管理 v1.0"
    echo "用法: skill_session \u003ccommand\u003e"
    echo "  current    显示当前会话"
    echo "  list       列出活跃会话"
    echo "  resume \u003csession\u003e  恢复会话"
}

get_session_id() {
    echo "session-$(date +%Y%m%d-%H%M%S)-$$"
}

current_session() {
    local sid=$(get_session_id)
    echo "当前会话ID: $sid"
}

list_sessions() {
    echo "=== 活跃会话 ==="
    sqlite3 "$DB_FILE" "SELECT DISTINCT session_id, MAX(created_at) as last_active FROM skill_executions WHERE created_at \u003e= datetime(\"now\",\"-24 hours\") GROUP BY session_id ORDER BY last_active DESC LIMIT 10;" 2\u003e/dev/null || echo "(无活跃会话)"
}

if [ $# -lt 1 ]; then show_help; exit 0; fi

case "$1" in
    current) current_session ;;
    list) list_sessions ;;
    *) show_help ;;
esac
