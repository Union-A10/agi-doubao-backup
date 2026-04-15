#!/bin/bash
DB_FILE="$HOME/skills/db/skill_memory.db"
WRAPPER="$HOME/skills/cli-tools/skill_wrapper.sh"

if [ $# -lt 2 ]; then
    echo "Skill智能重试 v1.0"
    echo "用法: skill_retry <skill_id> <action> [参数]"
    exit 1
fi

SKILL_ID="$1"
ACTION="$2"
shift 2
PARAMS="$@"

SUCCESS_RATE=$(sqlite3 "$DB_FILE" "SELECT CASE WHEN total_calls > 0 THEN success_calls * 100.0 / total_calls ELSE -1 END FROM skill_stats WHERE skill_id = \"$SKILL_ID\";")

if [ "$SUCCESS_RATE" = "" ] || [ "$SUCCESS_RATE" = "-1" ]; then
    MAX_RETRIES=1
    echo "[$SKILL_ID] 无历史记录，默认重试1次"
elif [ "${SUCCESS_RATE%.*}" -ge 90 ]; then
    MAX_RETRIES=0
    echo "[$SKILL_ID] 成功率${SUCCESS_RATE}%，高可靠，不重试"
elif [ "${SUCCESS_RATE%.*}" -ge 70 ]; then
    MAX_RETRIES=1
    echo "[$SKILL_ID] 成功率${SUCCESS_RATE}%，中等可靠，最多重试1次"
else
    MAX_RETRIES=2
    echo "[$SKILL_ID] 成功率${SUCCESS_RATE}%，较低可靠，最多重试2次"
fi

RETRY_COUNT=0
while [ $RETRY_COUNT -le $MAX_RETRIES ]; do
    if [ $RETRY_COUNT -gt 0 ]; then
        echo "第 $RETRY_COUNT 次重试..."
        sleep 1
    fi
    "$WRAPPER" "$SKILL_ID" "$ACTION" $PARAMS
    EXIT_CODE=$?
    if [ $EXIT_CODE -eq 0 ]; then
        echo "执行成功"
        exit 0
    fi
    RETRY_COUNT=$((RETRY_COUNT + 1))
done

echo "达到最大重试次数，执行失败"
exit 1
