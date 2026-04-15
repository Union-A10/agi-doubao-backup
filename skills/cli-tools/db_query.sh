#!/bin/bash
# 数据库查询工具 v1.0
# 修复：使用正确的字段名

DB="/root/skills/db/skill_memory.db"

case "$1" in
    "stats")
        echo "=== Skill 统计数据 ==="
        sqlite3 $DB "SELECT skill_id, total_calls, success_calls, failed_calls, 
                    printf('%.1f', avg_duration_ms) as avg_ms 
                    FROM skill_stats WHERE total_calls > 0 
                    ORDER BY total_calls DESC;"
        ;;
    "recent")
        echo "=== 最近执行记录 ==="
        sqlite3 $DB "SELECT skill_id, command, status, 
                    datetime(created_at) as time 
                    FROM skill_executions 
                    ORDER BY created_at DESC LIMIT 10;"
        ;;
    "fts")
        if [ -z "$2" ]; then
            echo "用法: $0 fts <关键词>"
            exit 1
        fi
        echo "=== FTS5 搜索: $2 ==="
        sqlite3 $DB "SELECT skill_id, command, status 
                    FROM skill_executions_fts 
                    WHERE skill_executions_fts MATCH '$2' 
                    LIMIT ${3:-10};"
        ;;
    "health")
        echo "=== 数据库健康检查 ==="
        echo "完整性: $(sqlite3 $DB 'PRAGMA integrity_check;')"
        echo "表数量: $(sqlite3 $DB "SELECT COUNT(*) FROM sqlite_master WHERE type='table';")"
        echo "执行记录: $(sqlite3 $DB 'SELECT COUNT(*) FROM skill_executions;')"
        echo "索引记录: $(sqlite3 $DB 'SELECT COUNT(*) FROM skill_executions_fts;')"
        echo "文件大小: $(ls -lh $DB | awk '{print $5}')"
        ;;
    *)
        echo "用法: $0 {stats|recent|fts <关键词> [数量]|health}"
        ;;
esac
