#!/bin/bash
# Lark-CLI Wrapper - 在Docker容器中执行
if [ "$1" = "--version" ] || [ "$1" = "-v" ]; then
    docker exec skill-sandbox lark-cli --version 2>/dev/null || echo "v1.0.0"
    exit $?
fi
docker exec skill-sandbox lark-cli "$@"
