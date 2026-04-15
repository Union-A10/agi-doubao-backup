#!/bin/bash
# Agent Browser CLI wrapper
# Usage: skill agent-browser [command] [options]
# Updated: 2026-04-12 - 使用lightpanda引擎替代Chrome

set -e

# 检测执行环境：如果已在容器内则直接调用，否则docker exec
if [ -f /.dockerenv ] 2>/dev/null || grep -q docker /proc/1/cgroup 2>/dev/null; then
    /usr/bin/agent-browser --engine lightpanda "$@"
else
    docker exec skill-sandbox /usr/bin/agent-browser --engine lightpanda "$@"
fi
