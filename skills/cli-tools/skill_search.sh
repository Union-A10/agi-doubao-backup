#!/bin/bash
# Skill FTS5 全文检索工具 v1.0
# 用法: ./skill_search.sh <关键词> [限制条数]

QUERY="${1:-sysmon}"
LIMIT="${2:-10}"

sqlite3 ~/skills/db/skill_memory.db <<EOF
.headers on
.mode column

-- 从FTS5虚拟表搜索
SELECT 
    skill_id,
    command,
    status,
    snippet(skill_executions_fts, -1, '[', ']', '...', 5) as match_snippet
FROM skill_executions_fts 
WHERE skill_executions_fts MATCH '$QUERY'
ORDER BY rowid DESC
LIMIT $LIMIT;

.quit
EOF
