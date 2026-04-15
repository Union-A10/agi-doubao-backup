#!/bin/bash
# Skill文档快速查询工具 v1.0
DB="/root/skills/db/skill_memory.db"

case "$1" in
    all)
        sqlite3 -header -column "$DB" "SELECT skill_id, skill_name, skill_type, permissions, health_score FROM skill_docs ORDER BY skill_type;"
        ;;
    by-type)
        sqlite3 -header -column "$DB" "SELECT skill_id, skill_name, commands FROM skill_docs WHERE skill_type='$2' ORDER BY skill_id;"
        ;;
    by-perm)
        sqlite3 -header -column "$DB" "SELECT skill_id, skill_name, commands FROM skill_docs WHERE permissions='$2' ORDER BY skill_id;"
        ;;
    by-id)
        sqlite3 -header -column "$DB" "SELECT * FROM skill_docs WHERE skill_id='$2';"
        ;;
    cmd)
        sqlite3 -header -column "$DB" "SELECT skill_id, commands FROM skill_docs ORDER BY skill_id;"
        ;;
    health)
        sqlite3 -header -column "$DB" "SELECT skill_id, skill_name, health_score FROM skill_docs WHERE health_score < 100 ORDER BY health_score;"
        ;;
    *)
        echo "用法: skill_query.sh {all|by-type|by-perm|by-id|cmd|health}"
        echo "  all      - 列出所有Skill"
        echo "  by-type  - 按类型查询 (system/data/media/web/...)"
        echo "  by-perm  - 按权限查询 (read/write/execute)"
        echo "  by-id    - 查单个Skill详情"
        echo "  cmd      - 显示所有命令"
        echo "  health   - 健康度低于100%的"
        ;;
esac
