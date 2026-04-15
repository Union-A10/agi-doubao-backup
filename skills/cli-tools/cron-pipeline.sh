#!/bin/bash
P="${1:-daily-sysmon}"
CHAT_ID="oc_f2235f21517a2ba3c099b8acbdd160fd"
TOKEN_FILE="/tmp/feishu_token.cache"

get_token() {
    if [ -f "$TOKEN_FILE" ]; then
        age=$(($(date +%s) - $(stat -c %Y "$TOKEN_FILE")))
        [ $age -lt 7000 ] && cat "$TOKEN_FILE" && return
    fi
    TOK=$(curl -s -X POST "https://open.feishu.cn/open-apis/auth/v3/tenant_access_token/internal" \
        -H "Content-Type: application/json" \
        -d '{"app_id":"cli_a90b48af79b89bd3","app_secret":"UfjvAC01SAOeXtfU1tOD2edxCBurIJZN"}' \
        | grep -o '"tenant_access_token":"[^"]*"' | cut -d'"' -f4)
    [ -n "$TOK" ] && echo "$TOK" > "$TOKEN_FILE"
    echo "$TOK"
}

get_douyin() {
    curl -s "https://www.toutiao.com/hot-event/hot-board/?origin=hot_board" 2>/dev/null | \
    python3 -c "import sys,json; d=json.load(sys.stdin); [print(f'{i+1}. {b[\"Word\"]}') for i,b in enumerate(d.get('data',[])[:3])]" 2>/dev/null || echo "获取失败"
}

get_toutiao() {
    curl -s "https://www.toutiao.com/hot-event/hot-board/?origin=hot_board&landscape=hot_words" 2>/dev/null | \
    python3 -c "import sys,json; d=json.load(sys.stdin); [print(f'{i+1}. {b[\"Word\"]}') for i,b in enumerate(d.get('data',[])[:3])]" 2>/dev/null || echo "获取失败"
}

get_netease() {
    curl -s "https://news.163.com/special/get_hot_data/?callback=get_hot_data" 2>/dev/null | \
    python3 -c "import sys,json,re; d=sys.stdin.read(); d=re.sub(r'^get_hot_data\((.*)\)$',r'\1',d); j=json.loads(d); [print(f'{i+1}. {b[\"title\"]}') for i,b in enumerate(j[:3])]" 2>/dev/null || echo "获取失败"
}

gen_msg() {
    case "$P" in
        daily-sysmon) /root/skills/cli-tools/skill.sh sysmon status 2>/dev/null | head -6 ;;
        hourly-news)
            DATE=$(date +"%m月%d日 %H:%M")
            echo "📰 热点新闻 $DATE"
            echo ""
            echo "🔥 抖音热搜："
            get_douyin
            echo ""
            echo "📱 头条热词："
            get_toutiao
            echo ""
            echo "📺 网易新闻："
            get_netease
            ;;
        *) echo "Pipeline: $P" ;;
    esac
}

send() {
    local tok="$1" msg="$2"
    echo "$msg" | python3 -c "
import sys,json,subprocess
msg=sys.stdin.read()
payload=json.dumps({'receive_id':'$CHAT_ID','msg_type':'text','content':json.dumps({'text':msg})})
r=subprocess.run(['curl','-s','-X','POST','https://open.feishu.cn/open-apis/im/v1/messages?receive_id_type=chat_id','-H','Authorization: Bearer $tok','-H','Content-Type: application/json','-d',payload],capture_output=True,text=True)
d=json.loads(r.stdout)
c=d.get('code',-1)
print('OK' if c==0 else 'RETRY' if c==99991661 else 'FAIL:'+str(c))
"
}

MSG=$(gen_msg)
TOK=$(get_token)
RES=$(send "$TOK" "$MSG")
[ "$RES" = "RETRY" ] && rm -f "$TOKEN_FILE" && TOK=$(get_token) && RES=$(send "$TOK" "$MSG")
echo "$RES"