#!/bin/bash
# pi-mcp-caller: 豆包通过MCP调用Pi的统一入口
# 用法: pi-mcp-caller "prompt" [timeout_seconds]

PROMPT="$1"
TIMEOUT="${2:-120}"

if [ -z "$PROMPT" ]; then
    echo '{"status":"error","message":"Empty prompt"}'
    exit 1
fi

# 记录调用
sqlite3 /root/skills/db/skill_memory.db "INSERT INTO skill_executions(skill_id,command,status,created_at) VALUES('pi-invoked','$PROMPT','running',datetime('now'));" 2>/dev/null

# 执行Pi
OUTPUT=$(timeout "$TIMEOUT" docker exec pi-sandbox pi -p "$PROMPT" 2>&1)
EXIT_CODE=$?

# 判断结果
if [ $EXIT_CODE -eq 0 ]; then
    STATUS="success"
    RESPONSE="$OUTPUT"
elif [ $EXIT_CODE -eq 124 ]; then
    STATUS="timeout"
    RESPONSE="Pi执行超时(${TIMEOUT}秒)"
else
    STATUS="error"
    RESPONSE="Pi执行失败(退出码:$EXIT_CODE)"
fi

# 更新记录
sqlite3 /root/skills/db/skill_memory.db "UPDATE skill_executions SET status='$STATUS',output_summary='$(echo "$OUTPUT" | head -c 200 | sed "s/'/''/g")' WHERE skill_id='pi-invoked' AND command='$PROMPT' ORDER BY id DESC LIMIT 1;" 2>/dev/null

# 输出JSON格式结果(for MCP)
echo "{\"status\":\"$STATUS\",\"exit_code\":$EXIT_CODE,\"result\":\"$(echo "$RESPONSE" | sed 's/"/\\"/g' | head -c 2000)\"}"
