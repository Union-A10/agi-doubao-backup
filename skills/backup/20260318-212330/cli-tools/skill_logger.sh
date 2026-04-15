#!/bin/bash
# Skill日志记录器 v1.0
# 用法: skill_logger <skill_id> <action> <params> <status> <duration> <exit_code>

DB_FILE="$HOME/skills/db/skill_memory.db"

if [ $# -lt 6 ]; then
    echo "用法: skill_logger <skill_id> <action> <params> <status> <duration> <exit_code>"
    exit 1
fi

SKILL_ID="$1"
ACTION="$2"
PARAMS="$3"
STATUS="$4"
DURATION="$5"
EXIT_CODE="$6"

sqlite3 "$DB_FILE" "INSERT INTO skill_executions (skill_id, command, params, status, duration_ms, exit_code) VALUES ('$SKILL_ID', '$ACTION', '$PARAMS', '$STATUS', $DURATION, $EXIT_CODE);"

if [ "$STATUS" = "success" ]; then
    sqlite3 "$DB_FILE" "UPDATE skill_stats SET total_calls = total_calls + 1, success_calls = success_calls + 1, avg_duration_ms = (avg_duration_ms * total_calls + $DURATION) / (total_calls + 1), last_used = CURRENT_TIMESTAMP, updated_at = CURRENT_TIMESTAMP WHERE skill_id = '$SKILL_ID';"
else
    sqlite3 "$DB_FILE" "UPDATE skill_stats SET total_calls = total_calls + 1, failed_calls = failed_calls + 1, last_used = CURRENT_TIMESTAMP, updated_at = CURRENT_TIMESTAMP WHERE skill_id = '$SKILL_ID';"
fi

echo "日志已记录"
