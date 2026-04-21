#!/usr/bin/env python3
import sqlite3, json, sys
from datetime import datetime
DB = "/root/skills/db/skill_memory.db"
def get_db(): return sqlite3.connect(DB)
def claim_task():
    conn = get_db(); cur = conn.cursor()
    cur.execute("UPDATE agent_tasks SET status='running', started_at=? WHERE id = (SELECT id FROM agent_tasks WHERE skill_id='openharness' AND status='pending' ORDER BY priority DESC, created_at ASC LIMIT 1) RETURNING id, command, args, timeout", (datetime.now().isoformat(),))
    row = cur.fetchone(); conn.commit(); conn.close()
    if row: return {"task_id": row[0], "command": row[1], "args": json.loads(row[2]) if row[2] else {}, "timeout": row[3] or 300}
    return None
def complete_task(task_id, result, error=None):
    conn = get_db(); cur = conn.cursor()
    if error: cur.execute("UPDATE agent_tasks SET status='failed', error_msg=?, completed_at=?, retry_count=retry_count+1 WHERE id=?", (error, datetime.now().isoformat(), task_id))
    else: cur.execute("UPDATE agent_tasks SET status='completed', result=?, completed_at=? WHERE id=?", (json.dumps(result), datetime.now().isoformat(), task_id))
    conn.commit(); conn.close()
def list_pending():
    conn = get_db(); cur = conn.cursor()
    cur.execute("SELECT id, skill_id, command, args, priority, created_at FROM agent_tasks WHERE status='pending' ORDER BY priority DESC, created_at ASC")
    rows = cur.fetchall(); conn.close()
    return [{"id": r[0], "skill_id": r[1], "command": r[2], "args": r[3], "priority": r[4], "created_at": r[5]} for r in rows]
if __name__ == "__main__":
    cmd = sys.argv[1] if len(sys.argv) > 1 else ""
    if cmd == "claim": task = claim_task(); print(json.dumps(task) if task else "{}")
    elif cmd == "complete": complete_task(sys.argv[2], sys.argv[3] if len(sys.argv) > 3 else "", sys.argv[4] if len(sys.argv) > 4 else None); print(json.dumps({"status": "ok"}))
    elif cmd == "list": print(json.dumps(list_pending(), indent=2))
    else: print(json.dumps({"error": "need cmd"}))