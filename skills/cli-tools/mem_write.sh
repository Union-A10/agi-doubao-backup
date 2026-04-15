#!/bin/bash
# mem_write.sh - 四层记忆统一写入 v1.0
# Usage: mem_write.sh "内容" [type]
DB="/root/skills/db/skill_memory.db"
CONTENT="$1"
TYPE="${2:-user}"
[ -z "$CONTENT" ] && { echo "Usage: $0 '内容' [type]"; exit 1; }
# Layer 1: SQLite
MID=$(sqlite3 "$DB" "PRAGMA wal_checkpoint; INSERT INTO native_memories(content,type)VALUES('$CONTENT','$TYPE');SELECT last_insert_rowid();")
[ -z "$MID" ] && { echo "❌ SQLite failed"; exit 1; }
echo "{\"id\":$MID,\"status\":\"ok\",\"layers\":[\"sqlite\"],\"note\":\"use mem_sync.sh $MID to sync full\"}"
