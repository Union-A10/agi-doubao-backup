#!/bin/bash
# 副手守护进程：轮询 agent_tasks 表，执行任务，结果写回
#
# 【主副协作架构】
# 主控（豆包）→ DB写入任务 → 副手抢任务 → 执行 → 结果写回DB → 主控读取

export OPENAI_API_KEY="sk-xGHVxoUJvTzupcZ792E5437aA78040958849BbD2951145F9"

DB_TOOL="/root/skills/scripts/collab/db_tool.py"
LOG="/root/hermes-scheduler/logs/assistant-daemon.log"

# 副手架构说明（每次调用注入）
SUBORDINATE_CONTEXT='【副手执行任务】
你是豆包AI助手系统的副手（执行节点）。
主控（豆包）通过数据库任务队列派发任务给你。
处理完成后，结果会自动保存到数据库供主控读取。

【你的职责】
- 理解任务目标
- 使用工具执行任务
- 返回清晰的执行结果

【安全规则】
- 禁止删除系统文件
- 禁止修改系统配置
- 只在 /root 或 /tmp 目录操作文件
- 禁止执行危险命令'

log() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $*" >> "$LOG"
}

while true; do
    TASK=$(python3 "$DB_TOOL" claim)
    
    if [ -n "$TASK" ] && [ "$TASK" != "{}" ]; then
        TASK_ID=$(echo "$TASK" | jq -r '.task_id')
        COMMAND=$(echo "$TASK" | jq -r '.command')
        ARGS=$(echo "$TASK" | jq -r '.args')
        TIMEOUT=$(echo "$TASK" | jq -r '.timeout')
        
        log "抢到任务: $TASK_ID | 命令: $COMMAND"
        
        # 构建带架构说明的完整任务
        FULL_TASK="【任务ID】$TASK_ID
【任务类型】$COMMAND
【任务内容】
$ARGS

$SUBORDINATE_CONTEXT"
        
        # 调用副手执行
        RESULT=$(timeout "$TIMEOUT" oh -p "$FULL_TASK" --output-format text --dangerously-skip-permissions 2>&1)
        EXITCODE=$?
        
        if [ $EXITCODE -eq 0 ]; then
            log "任务完成: $TASK_ID"
            python3 "$DB_TOOL" complete "$TASK_ID" "$RESULT"
        else
            log "任务失败: $TASK_ID"
            python3 "$DB_TOOL" complete "$TASK_ID" "" "$RESULT"
        fi
    fi
    
    sleep 5
done
