#!/bin/bash
# ══════════════════════════════════════════════════
# Hermes Scheduler v1.0 - Skill系统联动调度器
# 核心理念：Skill是能力，Hermes是节奏
# ══════════════════════════════════════════════════
set -euo pipefail

VERSION="1.0"
HERMES_DIR="/root/hermes-scheduler"
SKILL_DIR="/root/skills"
SKILL_SH="$SKILL_DIR/skill.sh"
PIPELINE_SH="$SKILL_DIR/cli-tools/cron-pipeline.sh"
DB="$SKILL_DIR/db/skill_memory.db"
REGISTRY="$SKILL_DIR/registry/skill_registry.json"
LOG_DIR="$HERMES_DIR/logs"
SCHEDULE_DIR="$HERMES_DIR/cron"
SKILL_LINK_DIR="$HERMES_DIR/skills"
MEM_DIR="$HERMES_DIR/memories"

mkdir -p "$LOG_DIR" "$SCHEDULE_DIR" "$SKILL_LINK_DIR" "$MEM_DIR"

# ===== 日志系统 =====
log() {
    local LEVEL="${1:-INFO}" MSG="$2"
    local TS="$(date '+%Y-%m-%d %H:%M:%S')"
    echo "[$TS][$LEVEL] $MSG" | tee -a "$LOG_DIR/hermes.log"
}

# ===== 飞书Token =====
get_feishu_token() {
    local TOKEN_FILE="/tmp/feishu_token.cache"
    if [ -f "$TOKEN_FILE" ]; then
        local age=$(( $(date +%s) - $(stat -c %Y "$TOKEN_FILE") ))
        [ "$age" -lt 7000 ] && cat "$TOKEN_FILE" && return 0
    fi
    # 走skill.sh调用，复用已有Token逻辑
    local TOK=$("$SKILL_DIR/scripts/feishu_auto_token.sh" token 2>/dev/null)
    [ -n "$TOK" ] && echo "$TOK"
}

send_feishu() {
    local MSG="$1"
    local CHAT_ID="${FEISHU_CHAT_ID:-oc_f2235f21517a2ba3c099b8acbdd160fd}"
    local TOK
    TOK=$(get_feishu_token)
    [ -z "$TOK" ] && { log WARN "飞书Token获取失败"; return 1; }

    local PAYLOAD
    PAYLOAD=$(python3 -c "
import json
print(json.dumps({
    'receive_id': '$CHAT_ID',
    'msg_type': 'text',
    'content': json.dumps({'text': '''$MSG'''})
}))
" 2>/dev/null)

    local R
    R=$(curl -s -X POST "https://open.feishu.cn/open-apis/im/v1/messages?receive_id_type=chat_id" \
        -H "Authorization: Bearer $TOK" \
        -H "Content-Type: application/json" \
        -d "$PAYLOAD")
    echo "$R" | python3 -c "import sys,json; r=json.load(sys.stdin); print('OK' if r.get('code')==0 else 'FAIL:'+str(r.get('code')))" 2>/dev/null
}

# ===== 调度任务注册 =====
register_schedule() {
    local NAME="$1" SCHEDULE="$2" SKILL_ID="$3" CMD="$4"
    local DESC="${5:-}"
    cat > "$SCHEDULE_DIR/${NAME}.json" << EOF
{
    "name": "$NAME",
    "schedule": "$SCHEDULE",
    "skill_id": "$SKILL_ID",
    "command": "$CMD",
    "description": "$DESC",
    "enabled": true,
    "created_at": "$(date -Iseconds)"
}
EOF
    log INFO "注册调度: $NAME → skill $SKILL_ID $CMD [$SCHEDULE]"
    sync_to_crontab
}

remove_schedule() {
    local NAME="$1"
    rm -f "$SCHEDULE_DIR/${NAME}.json"
    log INFO "移除调度: $NAME"
    sync_to_crontab
}

list_schedules() {
    echo "=== Hermes调度任务列表 ==="
    for f in "$SCHEDULE_DIR"/*.json; do
        [ -f "$f" ] || continue
        local NAME=$(basename "$f" .json)
        local ENABLED=$(jq -r '.enabled' "$f" 2>/dev/null || echo "true")
        local SCHED=$(jq -r '.schedule' "$f" 2>/dev/null || echo "?")
        local SKILL=$(jq -r '.skill_id' "$f" 2>/dev/null || echo "?")
        local CMD=$(jq -r '.command' "$f" 2>/dev/null || echo "?")
        local MARK="✅"
        [ "$ENABLED" = "false" ] && MARK="⏸️"
        echo "$MARK $NAME  $SCHED  → skill $SKILL $CMD"
    done
}

# ===== 同步到系统crontab =====
sync_to_crontab() {
    log INFO "同步调度到crontab..."
    # 保留腾讯云原有条目
    local BASE="*/5 * * * * flock -xn /tmp/stargate.lock -c '/usr/local/qcloud/stargate/admin/start.sh > /dev/null 2>&1 &'"
    local CRON_JOBS="$BASE"$'\n'

    for f in "$SCHEDULE_DIR"/*.json; do
        [ -f "$f" ] || continue
        local ENABLED=$(jq -r '.enabled // true' "$f")
        [ "$ENABLED" = "false" ] && continue
        local SCHED=$(jq -r '.schedule' "$f")
        local SKILL=$(jq -r '.skill_id' "$f")
        local CMD=$(jq -r '.command' "$f")
        local NAME=$(basename "$f" .json)
        CRON_JOBS+="$SCHED $HERMES_DIR/hermes.sh exec $NAME >> $LOG_DIR/${NAME}.log 2>&1"$'\n'
    done

    echo "$CRON_JOBS" | crontab -
    log INFO "crontab同步完成, 任务数: $(echo "$CRON_JOBS" | wc -l)"
}

# ===== 执行单个调度任务 =====
exec_schedule() {
    local NAME="$1"
    local SCHED_FILE="$SCHEDULE_DIR/${NAME}.json"
    [ ! -f "$SCHED_FILE" ] && { log ERROR "调度不存在: $NAME"; exit 1; }

    local SKILL_ID=$(jq -r '.skill_id' "$SCHED_FILE")
    local CMD=$(jq -r '.command' "$SCHED_FILE")

    log INFO "执行: $NAME → skill $SKILL_ID $CMD"

    # 调用Skill系统
    local OUTPUT
    OUTPUT=$(bash "$SKILL_SH" "$SKILL_ID" $CMD 2>&1) || true

    # 记录到数据库
    sqlite3 "$DB" "INSERT INTO skill_executions (skill_id, command, params, status, output_summary, duration_ms)
        VALUES ('$SKILL_ID', '$CMD', '$NAME', 'success', substr('$OUTPUT',1,500), 0);" 2>/dev/null || true

    echo "$OUTPUT"
}

# ===== 执行+飞书推送 =====
exec_and_notify() {
    local NAME="$1"
    local NOTIFY="${2:-true}"

    local OUTPUT
    OUTPUT=$(exec_schedule "$NAME" 2>&1)

    if [ "$NOTIFY" = "true" ]; then
        local HEADER="🤖 Hermes调度报告"
        local SKILL_ID=$(jq -r '.skill_id' "$SCHEDULE_DIR/${NAME}.json")
        local MSG="$HEADER\n━━━━━━━━━━\n📋 任务: $NAME\n⚡ Skill: $SKILL_ID\n🕐 时间: $(date '+%Y-%m-%d %H:%M')\n\n$OUTPUT"
        local R=$(send_feishu "$MSG")
        log INFO "飞书推送: $R"
    fi

    echo "$OUTPUT"
}

# ===== 状态检查 =====
health_check() {
    echo "=== Hermes健康检查 ==="
    echo "📋 调度任务: $(ls "$SCHEDULE_DIR"/*.json 2>/dev/null | wc -l)个"
    echo "📊 Skill注册: $(jq '.skills | length' "$REGISTRY" 2>/dev/null || echo '?')个"
    echo "🗄️ 数据库: $([ -f "$DB" ] && echo '✅' || echo '❌')"
    echo "📝 日志: $(ls "$LOG_DIR"/*.log 2>/dev/null | wc -l)个"
    echo ""
    echo "--- 最近执行 ---"
    sqlite3 -header -column "$DB" "SELECT skill_id,command,status,created_at FROM skill_executions ORDER BY id DESC LIMIT 5;" 2>/dev/null || echo "无执行记录"
}

# ===== 初始化默认调度 =====
init_defaults() {
    log INFO "初始化默认调度任务..."

    # 每天早上9点系统状态推送
    register_schedule "daily-sysmon" "0 9 * * *" "sysmon" "status" "每日系统状态巡检"

    # 每小时新闻推送
    register_schedule "hourly-news" "0 * * * *" "data-pipeline" "hourly-news" "每小时新闻热点推送"

    # 每天收盘后A股行情推送 (15:05)
    register_schedule "daily-astock" "5 15 * * 1-5" "astock_feishu" "report" "A股收盘行情推送(工作日)"

    log INFO "默认调度初始化完成"
}

# ===== 主入口 =====
case "${1:-help}" in
    register)  register_schedule "$2" "$3" "$4" "$5" "$6" ;;
    remove)    remove_schedule "$2" ;;
    list)      list_schedules ;;
    exec)      exec_schedule "$2" ;;
    notify)    exec_and_notify "$2" "${3:-true}" ;;
    sync)      sync_to_crontab ;;
    health)    health_check ;;
    init)      init_defaults ;;
    *)
        echo "Hermes Scheduler v$VERSION - Skill系统联动调度器"
        echo ""
        echo "用法: hermes <命令> [参数]"
        echo ""
        echo "调度管理:"
        echo "  init                    初始化默认调度"
        echo "  register <名> <cron> <skill> <cmd> [desc]  注册调度"
        echo "  remove <名>             移除调度"
        echo "  list                    列出所有调度"
        echo "  sync                    同步到系统crontab"
        echo ""
        echo "执行:"
        echo "  exec <名>               执行调度(仅运行)"
        echo "  notify <名> [true|false] 执行+飞书推送"
        echo ""
        echo "诊断:"
        echo "  health                  健康检查"
        ;;
esac