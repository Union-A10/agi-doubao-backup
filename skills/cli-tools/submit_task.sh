#!/bin/bash
# 提交Agent任务 - v1.0
# 用法: submit_task.sh <skill_id> <command> [priority] [timeout]

SKILL_ID="$1"
COMMAND="$2"
PRIORITY="${3:-0}"
TIMEOUT="${4:-300}"

if [ -z "$SKILL_ID" ] || [ -z "$COMMAND" ]; then
    echo '{"status":"FAILED","error":"Usage: submit_task.sh <skill_id> <command> [priority] [timeout]"}'
    exit 1
fi

TASK_ID="task-$(date +%Y%m%d-%H%M%S)-$RANDOM"
TASK_FILE="/root/agents/tasks/${TASK_ID}.json"

mkdir -p /root/agents/tasks

cat > "$TASK_FILE" << EOF
{
    "id": "$TASK_ID",
    "skill": "$SKILL_ID",
    "command": "$COMMAND",
    "params": [],
    "priority": $PRIORITY,
    "timeout": $TIMEOUT,
    "retry_count": 0,
    "status": "pending",
    "created_at": "$(date -Iseconds)"
}
EOF

echo "{\"task_id\": \"$TASK_ID\", \"status\": \"submitted\"}"
