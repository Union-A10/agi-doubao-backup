#!/bin/bash
# ohmo-watchdog.sh — 守护 ohmo gateway 进程
# 原理: 每分钟检查，如果没有运行就拉起
# 部署: crontab * * * * *

LOG="/var/log/skills/ohmo-watchdog.log"
mkdir -p /var/log/skills

# 确保 API Key 在环境变量中
export OPENROUTER_API_KEY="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"

# 加锁防止重复执行
LOCK="/tmp/ohmo-watchdog.lock"
exec 9>"$LOCK"
flock -xn 9 || exit 0

# 检查 ohmo gateway 是否运行
STATUS=$(ohmo gateway status 2>/dev/null)
RUNNING=$(echo "$STATUS" | python3 -c "import sys,json; print(json.load(sys.stdin).get('running', False))" 2>/dev/null)

if [ "$RUNNING" != "True" ]; then
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] ohmo gateway 未运行，正在拉起..." >> "$LOG"
    ohmo gateway start >> "$LOG" 2>&1
    sleep 5
    # 验证是否启动成功
    NEW_STATUS=$(ohmo gateway status 2>/dev/null)
    NEW_RUNNING=$(echo "$NEW_STATUS" | python3 -c "import sys,json; print(json.load(sys.stdin).get('running', False))" 2>/dev/null)
    if [ "$NEW_RUNNING" = "True" ]; then
        echo "[$(date '+%Y-%m-%d %H:%M:%S')] ✅ ohmo gateway 拉起成功" >> "$LOG"
    else
        echo "[$(date '+%Y-%m-%d %H:%M:%S')] ❌ ohmo gateway 拉起失败" >> "$LOG"
    fi
else
    # 已运行，只记录一次每5分钟的检查
    MINUTE=$(date +%M)
    if [ "$((10#$MINUTE % 5))" -eq 0 ]; then
        PID=$(echo "$STATUS" | python3 -c "import sys,json; print(json.load(sys.stdin).get('pid', 'unknown'))" 2>/dev/null)
        CH=$(echo "$STATUS" | python3 -c "import sys,json; print(json.load(sys.stdin).get('enabled_channels', []))" 2>/dev/null)
        echo "[$(date '+%Y-%m-%d %H:%M:%S')] ✅ ohmo gateway 正常 PID=$PID channels=$CH" >> "$LOG"
    fi
fi
