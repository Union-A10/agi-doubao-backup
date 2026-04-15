#!/bin/bash
LOG_DIR="/root/hermes-scheduler/logs"
LOG_FILE="${LOG_DIR}/container-watchdog.log"
LOCK_FILE="/tmp/container-watchdog.lock"
CONTAINERS="lhms-c0gj0fiw:COS-MCP lhms-jx87unzw:Tavily-MCP lhms-0qoy2isw:Lighthouse-MCP skill-sandbox:Skill容器"
log() { echo "[$(date +%Y-%m-%d\ %H:%M:%S)] $*" >> "$LOG_FILE"; }
send_feishu() { true; }
restart_container() {
    local name="$1" desc="$2"
    if ! docker inspect --format="{{.State.Running}}" "$name" 2>/dev/null | grep -q true; then
        log "WARN: $name 未运行，尝试启动"
        docker start "$name" >> "$LOG_FILE" 2>&1 && log "INFO: $name 启动成功" || log "ERROR: $name 启动失败"
        return
    fi
    log "INFO: 重启容器 $name ($desc)"
    docker restart "$name" >> "$LOG_FILE" 2>&1 && log "INFO: $name 重启成功" || log "ERROR: $name 重启失败"
}
main() {
    mkdir -p "$LOG_DIR"
    mkdir "$LOCK_FILE" 2>/dev/null || exit 0
    trap "rm -rf $LOCK_FILE" EXIT
    log "========================================"
    log "容器定时重启开始"
    for entry in $CONTAINERS; do
        restart_container "${entry%%:*}" "${entry##*:}"
        sleep 2
    done
    log "容器定时重启完成"
    log "========================================"
}
main "$@"
