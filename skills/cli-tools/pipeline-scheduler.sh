#!/bin/bash
# Data Pipeline v2.0
P="${1:-daily-sysmon}"
CHAT_ID="oc_f2235f21517a2ba3c099b8acbdd160fd"
T="/tmp/feishu_token.cache"
LOG="/root/skills/logs/pipeline_${P}.log"
mkdir -p /root/skills/logs
log() { echo "$(date '%H:%M:%S') $1" | tee -a "$LOG"; }
get_tok() {
  [[ -f "$T" ]] && [[ $(($(date +%s) - $(stat -c %Y "$T"))) -lt 7000 ]] && { cat "$T"; return 0; }
  R=$(curl -s -X POST "https://open.feishu.cn/open-apis/auth/v3/tenant_access_token/internal" -H "Content-Type: application/json" -d '{"app_id":"cli_a90b48af79b89bd3","app_secret":"***"}')
  echo "$R" | docker exec -i skill-sandbox python3 -c "import sys,json; d=json.load(sys.stdin); t=d.get('tenant_access_token',''); open('$T','w').write(t) if t else None; print(t)"
}
send() {
  local msg="$1" tok=$(get_tok)
  [[ -z "$tok" ]] && { log "[FAIL] No token"; return 1; }
  D=$(docker exec -i skill-sandbox python3 -c "import json; c=json.dumps({'text':'$msg'},ensure_ascii=False); print(json.dumps({'receive_id':'$CHAT_ID','msg_type':'text','content':c}))")
  R=$(curl -s -X POST "https://open.feishu.cn/open-apis/im/v1/messages?receive_id_type=chat_id" -H "Authorization: Bearer $tok" -H "Content-Type: application/json" -d "$D")
  echo "$R" | docker exec -i skill-sandbox python3 -c "import sys,json; r=json.load(sys.stdin); print('OK' if r.get('code')==0 else FAIL)"
}
gen_msg() {
  case "$P" in
    daily-sysmon) S=$(/root/skills/cli-tools/skill.sh sysmon status 2>/dev/null || echo "监控暂不可用"); echo "🖥️ 系统日报\n━━━━━━\n$S" ;;
    hourly-finance) echo "📊 金融快讯\n━━━━━━\n$(date '+%Y-%m-%d %H:%M') 数据待接入" ;;
    *) echo "🔄 Pipeline: $P" ;;
  esac
}
log "[START]"
MSG=$(gen_msg)
R=$(send "$MSG")
log "[$R] $P"
