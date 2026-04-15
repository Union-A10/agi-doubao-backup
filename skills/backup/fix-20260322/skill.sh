#!/bin/bash
# Skill统一入口 v2.1 - 智能路由 + 强制参数 + 日志记录
# 合并 skill.sh v2.0 和 skill_caller.sh v1.6 的优点
# 更新时间: 2026-03-22

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
CLI_DIR="$SCRIPT_DIR"
DB_FILE="$HOME/skills/db/skill_memory.db"
REGISTRY="$HOME/skills/registry/skill_registry.json"

# 日志记录函数
log_to_db() {
    local skill_id="$1" action="$2" params="$3" status="$4" duration="$5"
    sqlite3 "$DB_FILE" "INSERT INTO skill_executions (skill_id, command, params, status, duration_ms) VALUES ('$skill_id', '$action', '$params', '$status', $duration);" 2>/dev/null
}

# 智能路由
route_skill() {
    local skill_id="$1"
    shift
    local use_docker=false
    
    # 从registry读取高危标记（自动检测write权限）
    local permissions=$(jq -r --arg id "$skill_id" '.skills[] | select(.id == $id) | .permissions' "$REGISTRY" 2>/dev/null)
    if echo "$permissions" | grep -q "write"; then
        use_docker=true
    fi
    
    # 判断执行路径
    if [ "$use_docker" = true ]; then
        echo "[$skill_id] 检测到写权限，自动启用Docker隔离"
        "$CLI_DIR/skill_docker_runner.sh" "$skill_id" "$@"
    else
        "$CLI_DIR/${skill_id}.sh" "$@"
    fi
}

# 统计查询功能
show_stats() {
    sqlite3 "$DB_FILE" "SELECT skill_id, total_calls, success_calls, failed_calls, ROUND(avg_duration_ms,2) FROM skill_stats;"
}

# 主逻辑
case "$1" in
    list)
        jq -r '.skills[] | "✓ \(.name) (\(.id)) [\(.type)] - \(.description)"' "$REGISTRY"
        ;;
    stats)
        show_stats
        ;;
    log)
        shift; log_to_db "$@"; echo "日志已记录"
        ;;
    *)
        if [ $# -lt 1 ]; then
            echo "用法: skill <skill_id> <命令> [参数]"
            echo "     skill list    - 列出所有Skill"
            echo "     skill stats   - 查看统计"
            exit 1
        fi
        START_TIME=$(date +%s%N)
        route_skill "$@"
        ;;
esac
