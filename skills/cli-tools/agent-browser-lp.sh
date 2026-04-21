#!/bin/bash
# Agent Browser with Lightpanda Backend
# Usage: skill agent-browser-lp <command> [args...]
# Example: skill agent-browser-lp open https://example.com

export AGENT_BROWSER_ENGINE=lightpanda

# 检查是否在容器内运行
if [ -f /.dockerenv ] 2>/dev/null || grep -q docker /proc/1/cgroup 2>/dev/null; then
    # 已在容器内，直接调用
    agent-browser "$@"
else
    # 在宿主机，通过docker exec运行
    docker exec \
        -e AGENT_BROWSER_ENGINE=lightpanda \
        skill-sandbox \
        agent-browser "$@"
fi
