#!/bin/bash
DB="/root/skills/db/skill_memory.db"
LOG="/root/skills/logs/unified_memory.log"
[ ! -f "$LOG" ] && touch "$LOG"
CONTENT="$1"
TYPE="${2:-user}"
[ -z "$CONTENT" ] && { echo "Usage: $0 <content> [type]"; exit 1; }
echo "[$(date +%H:%M)] START $TYPE" >> "$LOG"
MID=$(sqlite3 "$DB" "INSERT INTO native_memories(content,type)VALUES('$CONTENT','$TYPE');SELECT last_insert_rowid();" 2>&1)
[ -z "$MID" ] && { echo "❌ SQLite failed"; exit 1; }
echo "[$MID] SQLite OK" >> "$LOG"
echo "{\"id\":$MID,\"type\":\"$TYPE\",\"status\":\"ok\"}"
