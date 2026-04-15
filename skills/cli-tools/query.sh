#!/bin/bash
# Skill数据库查询工具

DB_FILE="/root/skills/db/skill_memory.db"

if [ $# -lt 1 ]; then
    echo "Usage: query.sh \"SELECT ...;\""
    echo "Database: $DB_FILE"
    exit 1
fi

SQL="$1"
sqlite3 "$DB_FILE" "$SQL" -header -column
