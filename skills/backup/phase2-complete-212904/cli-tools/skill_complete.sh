#!/bin/bash
DB_FILE="$HOME/skills/db/skill_memory.db"

if [ $# -lt 2 ]; then
    echo "Skill参数补全 v1.0"
    echo "用法: skill_complete <skill_id> <action>"
    exit 1
fi

SKILL_ID="$1"
ACTION="$2"

echo "=== $SKILL_ID $ACTION 常用参数 ==="
sqlite3 "$DB_FILE" "SELECT params, COUNT(*) as cnt, ROUND(AVG(duration_ms),0) as avg_time FROM skill_executions WHERE skill_id = \"$SKILL_ID\" AND command = \"$ACTION\" AND status = \"success\" AND params != \"\" GROUP BY params ORDER BY cnt DESC LIMIT 3;"
echo ""
echo "提示: 可复制上方参数直接使用"
