#!/bin/bash
# Skill调用包装器 v1.1 - 集成记忆数据库
# 用法: skill_wrapper <skill_id> <action> [参数]

DB_FILE="$HOME/skills/db/skill_memory.db"
CALLER="$HOME/skills/cli-tools/skill_caller.sh"
LOGGER="$HOME/skills/cli-tools/skill_logger.sh"

if [ $# -lt 2 ]; then
    echo "用法: skill_wrapper <skill_id> <action> [参数]"
    exit 1
fi

SKILL_ID="$1"
ACTION="$2"
shift 2
PARAMS="$@"

START_TIME=$(date +%s%N)

OUTPUT=$("$CALLER" "$SKILL_ID" "$ACTION" "$@" 2>&1)
EXIT_CODE=$?

END_TIME=$(date +%s%N)
DURATION_MS=$(( (END_TIME - START_TIME) / 1000000 ))

if [ $EXIT_CODE -eq 0 ]; then STATUS="success"; else STATUS="failed"; fi

# 记录日志(后台执行，不阻塞)
("$LOGGER" "$SKILL_ID" "$ACTION" "$PARAMS" "$STATUS" "$DURATION_MS" "$EXIT_CODE" > /dev/null 2>&1 &)

echo "$OUTPUT"
exit $EXIT_CODE
