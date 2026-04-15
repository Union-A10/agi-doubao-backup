#!/bin/bash
DB_FILE="$HOME/skills/db/skill_memory.db"
show_help() {
    echo "Skill智能推荐 v1.0"
    echo "用法: skill_suggest <command>"
    echo "  auto       自动推荐"
}
command_auto() {
    echo "=== 智能推荐 ==="
    sqlite3 "$DB_FILE" "SELECT skill_id, total_calls, ROUND(success_calls*100.0/total_calls,1) as rate FROM skill_stats ORDER BY total_calls DESC LIMIT 5;"
}
if [ $# -lt 1 ]; then show_help; exit 0; fi
case "$1" in auto) command_auto ;; *) show_help ;; esac
