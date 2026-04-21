#!/usr/bin/env python3
import sqlite3,json,sys
from datetime import datetime
DB="/root/skills/db/skill_memory.db"
def delegate(cmd,args,p=5,t=300):
    tid='collab-'+datetime.now().strftime('%Y%m%d%H%M%S')
    conn=sqlite3.connect(DB)
    c=conn.cursor()
    c.execute('INSERT INTO agent_tasks (id,skill_id,command,args,status,priority,timeout,created_at) VALUES (?,?,?,?,?,?,?,?)',(tid,'openharness',cmd,json.dumps(args),'pending',p,t,datetime.now().isoformat()))
    conn.commit()
    conn.close()
    return tid
def get_result(tid):
    conn=sqlite3.connect(DB)
    c=conn.cursor()
    c.execute('SELECT status,result,error_msg FROM agent_tasks WHERE id=?',(tid,))
    r=c.fetchone()
    conn.close()
    return {'status':r[0],'result':r[1],'error':r[2]} if r else {'status':'not_found'}
if __name__=='__main__':
    cmd=sys.argv[1] if len(sys.argv)>1 else ''
    if cmd=='submit': print(json.dumps({'task_id':delegate(sys.argv[2],json.loads(sys.argv[3]) if len(sys.argv)>3 else {})}))
    elif cmd=='result': print(json.dumps(get_result(sys.argv[2])))
