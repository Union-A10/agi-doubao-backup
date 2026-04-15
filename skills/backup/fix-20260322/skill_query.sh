#!/bin/bash
# Skill查询工具 v1.0
# 用法: skill_query [stats|logs|top]

DB_FILE="$HOME/skills/db/skill_memory.db"

if [ $# -lt 1 ]; then
    echo "Skill查询工具 v1.0"
    echo "用法: skill_query <command> [参数]"
    echo ""
    echo "可用命令:"
    echo "  stats              显示所有Skill统计信息"
    echo "  logs [skill_id]    显示执行日志(可指定Skill)"
    echo "  top [n]            显示使用最多的N个Skill(默认5)"
    echo "  success            显示成功率排名"
    exit 0
fi

COMMAND="$1"
shift

case "$COMMAND" in
    stats)
        echo "=== Skill使用统计 ==="
        sqlite3 "$DB_FILE" "SELECT skill_id, total_calls, success_calls, failed_calls, ROUND(success_calls*100.0/total_calls,1)||'%' as success_rate, ROUND(avg_duration_ms,0)||'ms' as avg_time, last_used FROM skill_stats ORDER BY total_calls DESC;"
        ;;
    logs)
        if [ -n "$1" ]; then
            echo "=== $1 最近执行记录 ==="
            sqlite3 "$DB_FILE" "SELECT datetime(created_at,'localtime') as time, command, params, status, duration_ms||'ms' FROM skill_executions WHERE skill_id='$1' ORDER BY created_at DESC LIMIT 10;"
        else
            echo "=== 最近执行记录 ==="
            sqlite3 "$DB_FILE" "SELECT datetime(created_at,'localtime') as time, skill_id, command, status, duration_ms||'ms' FROM skill_executions ORDER BY created_at DESC LIMIT 20;"
        fi
        ;;
    top)
        N=${1:-5}
        echo "=== 使用最多的 $N 个Skill ==="
        sqlite3 "$DB_FILE" "SELECT skill_id, total_calls, ROUND(success_calls*100.0/total_calls,1)||'%' as success_rate FROM skill_stats ORDER BY total_calls DESC LIMIT $N;"
        ;;
    success)
        echo "=== Skill成功率排名 ==="
        sqlite3 "$DB_FILE" "SELECT skill_id, total_calls, ROUND(success_calls*100.0/total_calls,1)||'%' as success_rate FROM skill_stats WHERE total_calls > 0 ORDER BY success_rate DESC, total_calls DESC;"
        ;;
    *)
        echo "未知命令: $COMMAND"
        echo "运行 'skill_query' 查看帮助"
        exit 1
        ;;
esac
