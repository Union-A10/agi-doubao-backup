#!/bin/bash
PROMPT="$1"
[ -z "$PROMPT" ] && echo "用法: call-pi '需求'" && exit 1
echo "🤖 Pi Agent 执行中: $PROMPT"
docker exec pi-sandbox pi -p "$PROMPT" 2>&1
