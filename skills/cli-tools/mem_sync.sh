#!/bin/bash
# mem_sync.sh - 同步指定ID到MemPalace
ID="$1"
[ -z "$ID" ] && { echo "Usage: $0 <memory_id>"; exit 1; }
cp /root/skills/db/skill_memory.db /tmp/sync.db
docker cp /tmp/sync.db skill-sandbox:/tmp/
docker exec skill-sandbox python3 << PY
import sqlite3, chromadb
conn = sqlite3.connect('/tmp/sync.db')
c = conn.cursor()
c.execute(f"SELECT id, content, type FROM native_memories WHERE id={$ID}")
r = c.fetchone()
conn.close()
if r:
    client = chromadb.PersistentClient('/root/.mempalace/palace')
    col = client.get_or_create_collection('mempalace_drawers')
    col.upsert(documents=['['+r[2]+'] ID:'+str(r[0])+'\n'+str(r[1])[:2000]],metadatas=[{'memory_id':str(r[0]),'type':r[2],'wing':'agi-doubao','room':'memories'}],ids=['mem_'+str(r[0])])
    print(f'✅ mem_{r[0]}')
else:
    print('❌ not found')
PY
