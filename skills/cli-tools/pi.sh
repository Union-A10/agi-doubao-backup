#!/bin/bash
# Pi Coding Agent Skill Wrapper
# 通过docker exec调用pi容器内的pi命令

CMD="$1"
ARGS="${2:-}"

if [ -z "$CMD" ]; then
    echo "用法: pi <command> [args]"
    exit 1
fi

# 调用Pi Agent
docker exec pi-sandbox pi -p "$CMD ${ARGS}"
