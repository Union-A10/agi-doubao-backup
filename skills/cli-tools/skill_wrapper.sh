#!/bin/bash
# Skill执行包装器 v1.0 - 日志记录+执行
DB_FILE="$HOME/skills/db/skill_memory.db"
CLI_DIR="$HOME/skills/cli-tools"

SKILL_ID="$1"
ACTION="$2"
shift 2
PARAMS="$@"

START_TIME=$(date +%s%N)

# 执行实际Skill
"$CLI_DIR/${SKILL_ID}.sh" "$ACTION" $PARAMS
EXIT_CODE=$?

# 计算耗时
END_TIME=$(date +%s%N)
DURATION_MS=$(( (END_TIME - START_TIME) / 1000000 ))

# 记录日志到数据库
STATUS="failed"
if [ $EXIT_CODE -eq 0 ]; then
    STATUS="success"
fi

sqlite3 "$DB_FILE" "INSERT INTO skill_executions (skill_id, command, params, status, duration_ms, exit_code) VALUES ('$SKILL_ID', '$ACTION', '$PARAMS', '$STATUS', $DURATION_MS, $EXIT_CODE);" 2>/dev/null

exit $EXIT_CODE
