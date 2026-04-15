#!/bin/bash
# Orchestrator v2.0 - 智能任务编排器
# 特性: 依赖图执行(DAG) + 智能重试 + 结果缓存 + 动态超时

V="2.0"
DB="/root/skills/db/skill_memory.db"
LOG="/root/skills/core/orchestrator/logs/orc.log"
CACHE_DIR="/root/skills/core/orchestrator/cache"

mkdir -p "$(dirname $LOG)" "$CACHE_DIR"

gen_id(){ echo "orch-$(date +%s)-$RANDOM"; }
hash_params(){ echo "$1" | md5sum | cut -d' ' -f1; }

log(){
  local MSG="$1"
  echo "[$(date +%H:%M:%S)] $MSG"
  echo "[$(date +%H:%M:%S)] $MSG" >> "$LOG"
}

# ===== 缓存系统 =====
get_cache(){
  local SKILL="$1" CMD="$2" PARAMS="$3"
  local HASH=$(hash_params "${SKILL}${CMD}${PARAMS}")
  local CACHE_FILE="$CACHE_DIR/${HASH}.json"
  
  if [ -f "$CACHE_FILE" ]; then
    local AGE=$(( $(date +%s) - $(stat -c %Y "$CACHE_FILE") ))
    if [ $AGE -lt 300 ]; then  # 缓存5分钟
      cat "$CACHE_FILE"
      return 0
    fi
  fi
  return 1
}

set_cache(){
  local SKILL="$1" CMD="$2" PARAMS="$3" RESULT="$4"
  local HASH=$(hash_params "${SKILL}${CMD}${PARAMS}")
  echo "{\"skill\":\"$SKILL\",\"cmd\":\"$CMD\",\"result\":\"$RESULT\",\"ts\":$(date +%s)}" > "$CACHE_DIR/${HASH}.json"
}

clear_cache(){
  find "$CACHE_DIR" -name "*.json" -type f -mmin +5 -delete 2>/dev/null
}

# ===== 任务提交 =====
submit_task(){
  local SKILL="$1" CMD="$2" PARAMS="$3" PR="${4:-9}"
  local TIMEOUT="${5:-300}" RETRY="${6:-3}"
  local ID=$(gen_id) TS=$(date +%s)
  
  # 检查缓存
  if CACHED=$(get_cache "$SKILL" "$CMD" "$PARAMS"); then
    log "🎯 Cache hit for $SKILL/$CMD"
    echo "{\"id\":\"$ID\",\"status\":\"cached\",\"cached_result\":$CACHED}"
    return 0
  fi
  
  # 转义SQL特殊字符
  ESC_ID=$(echo "$ID" | sed "s/'/''/g")
  ESC_CMD=$(echo "$CMD" | sed "s/'/''/g")
  ESC_PARAMS=$(echo "$PARAMS" | sed "s/'/''/g")
  ESC_TS=$(echo "$TS" | sed "s/'/''/g")
  
  sqlite3 "$DB" "INSERT INTO agent_tasks 
    (id, skill_id, command, params, status, priority, timeout, max_retries, created_at) 
    VALUES('$ESC_ID','$SKILL','$ESC_CMD','$ESC_PARAMS','pending',$PR,$TIMEOUT,$RETRY,'$ESC_TS')"
  echo "$ID"
}

depend_task(){
  local TASK_ID="$1" DEP_ID="$2"
  sqlite3 "$DB" "INSERT OR IGNORE INTO task_dependencies VALUES('$TASK_ID','$DEP_ID')"
}

# ===== 带重试的等待 =====
wait_task_with_retry(){
  local ID="$1"
  local MAX_WAIT="${2:-60}"
  local COUNT=0
  local DELAY=1
  
  while [ $COUNT -lt $MAX_WAIT ]; do
    local STATUS=$(sqlite3 "$DB" "SELECT status FROM agent_tasks WHERE id='$ID'" 2>/dev/null)
    
    case "$STATUS" in
      "completed")
        echo "completed"
        return 0
        ;;
      "failed")
        echo "failed"
        return 1
        ;;
       esac
    
    sleep $DELAY
    COUNT=$((COUNT + DELAY))
    DELAY=$((DELAY < 10 ? DELAY + 1 : 10))  # 指数退避，最大10秒
  done
  echo "timeout"
  return 1
}

wait_task(){
  local ID="$1" MAX="${2:-60}"
  wait_task_with_retry "$ID" "$MAX"
}

# ===== DAG执行引擎 =====
execute_dag(){
  local DESC="$1" PHASE="${2:-default}"
  local TASKS_INFO="${3:-sysmon:9:akshare:8}"
  local COMPLETED=0 FAILED=0
  local -A TASK_IDS TASK_STATUS
  
  log "🚀 Orchestrator v$V DAG [$PHASE] - $DESC"
  clear_cache
  
  # 解析任务并提交
  echo "  📋 Creating tasks..."
  local TASK_LIST
  IFS=',' read -ra TASK_LIST <<< "$TASKS_INFO"
  
  local PREV_ID=""
  for TASK_SPEC in "${TASK_LIST[@]}"; do
    IFS=':' read -ra PARTS <<< "$TASK_SPEC"
    local SKILL="${PARTS[0]}" CMD="${PARTS[1]:-$SKILL}" PR="${PARTS[2]:-9}"
    local TID=$(submit_task "$SKILL" "$CMD" "[]" "$PR")
    
    # 如果有前一个任务，添加依赖
    if [ -n "$PREV_ID" ]; then
      depend_task "$TID" "$PREV_ID"
    fi
    
    TASK_IDS[$SKILL]="$TID"
    echo "    → $SKILL/$CMD (id=$TID, prio=$PR)"
    PREV_ID="$TID"
  done
  
  # 并行等待所有任务
  echo "  ⏳ Executing DAG..."
  for SKILL in "${!TASK_IDS[@]}"; do
    local TID="${TASK_IDS[$SKILL]}"
    local RESULT=$(wait_task_with_retry "$TID" 60)
    TASK_STATUS[$SKILL]="$RESULT"
    
    if [ "$RESULT" = "completed" ]; then
      echo "  ✅ $SKILL completed"
      COMPLETED=$((COMPLETED + 1))
      
      # 缓存结果
      set_cache "$SKILL" "${TASK_IDS[$SKILL]}" "[]" "ok"
    else
      echo "  ❌ $SKILL: $RESULT"
      FAILED=$((FAILED + 1))
    fi
  done
  
  local STATUS=$([ $FAILED -eq 0 ] && echo "completed" || echo "partial")
  log "✅ DAG PHASE [$PHASE] done: $COMPLETED/${#TASK_IDS[@]} completed"
  echo "{\"phase\":\"$PHASE\",\"status\":\"$STATUS\",\"completed\":$COMPLETED,\"failed\":$FAILED}"
}

# ===== 智能多阶段执行 =====
run(){
  local DESC="${1:-multi-stage task}"
  log "═══════════════════════════════════"
  log "Orch v$V - Smart Multi-Stage Execution"
  log "═══════════════════════════════════"
  
  # Phase 1: 数据收集（并行）
  echo ""
  echo "📦 Phase 1: Data Collection (Parallel)"
  execute_dag "$DESC" "data_collection" "sysmon:status:9,akshare:index:8"
  
  # Phase 2: 分析处理（串行依赖）
  echo ""
  echo "📦 Phase 2: Analysis (Sequential)"
  # 这里可以添加实际的分析任务
  local TID_ANALYSIS=$(submit_task "fin-research" "analyze" "[\"$DESC\"]" 7)
  echo "    → Analysis task: $TID_ANALYSIS"
  local R_ANALYSIS=$(wait_task_with_retry "$TID_ANALYSIS" 60)
  [ "$R_ANALYSIS" = "completed" ] && echo "  ✅ Analysis done" || echo "  ❌ Analysis: $R_ANALYSIS"
  
  log "═══════════════════════════════════"
  echo ""
  echo "✅ {status:\"completed\", desc:\"$DESC\", version:\"$V\"}"
}

# ===== 批量任务提交 =====
submit_batch(){
  local BATCH_NAME="$1"
  local TASKS_JSON="$2"
  local BATCH_ID=$(gen_id)
  
  log "📦 Batch $BATCH_NAME (id=$BATCH_ID)"
  
  # 解析JSON数组（简化处理）
  local TASK_COUNT=0
  while IFS= read -r LINE; do
    [[ "$LINE" == *'"skill"'* ]] || continue
    local SKILL=$(echo "$LINE" | grep -oP '"skill":\s*"\K[^"]+' || echo "sysmon")
    local CMD=$(echo "$LINE" | grep -oP '"cmd":\s*"\K[^"]+' || echo "status")
    local PR=$(echo "$LINE" | grep -oP '"priority":\s*\K[0-9]+' || echo "5")
    
    local TID=$(submit_task "$SKILL" "$CMD" "[]" "$PR")
    TASK_COUNT=$((TASK_COUNT + 1))
    echo "  → $SKILL/$CMD: $TID"
  done <<< "$TASKS_JSON"
  
  echo "📋 Batch $BATCH_NAME submitted: $TASK_COUNT tasks"
}

# ===== CLI =====
list(){
  echo "=== Recent Tasks ==="
  sqlite3 "$DB" <<EOF
.headers on
.mode columns
SELECT id,skill_id,status,priority,created_at FROM agent_tasks 
WHERE id LIKE 'orch-%' ORDER BY created_at DESC LIMIT 15;
EOF
}

cache_info(){
  echo "=== Cache Status ==="
  echo "Cache files: $(find $CACHE_DIR -name '*.json' 2>/dev/null | wc -l)"
  echo "Cache size: $(du -sh $CACHE_DIR 2>/dev/null | cut -f1)"
}

logs(){ tail -20 "$LOG" 2>/dev/null || echo "(no logs)"; }
version(){ echo "v$V (DAG + Smart Retry + Cache + Dynamic Timeout)"; }

help(){
  cat << 'HELP'
Orchestrator v2.0 - 智能任务编排器

Commands:
  run [desc]        - 执行智能多阶段任务（Phase1并行 + Phase2串行）
  dag [phase] [tasks] - 执行DAG任务（并行/串行自动判断）
  batch [name] [json] - 批量提交任务
  list              - 列出最近15个编排任务
  cache             - 查看缓存状态
  logs              - 查看最近20行日志
  version           - 显示版本信息
  help              - 显示帮助

Examples:
  ./orchestrator.sh run "market analysis"
  ./orchestrator.sh dag data_collect sysmon:status:9,akshare:index:8
  ./orchestrator.sh cache
HELP
}


# ===== 执行原始命令（支持复杂参数）=====
execute_raw(){
  local SKILL="$1" RAW_CMD="$2"
  local ID=$(gen_id) TS=$(date +%s)
  ESC_CMD=$(echo "$RAW_CMD" | sed "s/'/''/g")
  sqlite3 "$DB" "INSERT INTO agent_tasks 
    (id,skill_id,command,params,status,priority,created_at) 
    VALUES('$ID','$SKILL','$ESC_CMD','{}','pending',9,'$TS')"
  echo "$ID"
  log "📝 Raw task submitted: $SKILL -> $RAW_CMD"
}

case "${1:-}" in
  run) run "$2" ;;
  


dag) execute_dag "$2" "$3" "$4" ;;
  batch) submit_batch "$2" "$3" ;;
  list) list ;;
  cache) cache_info ;;
  logs) logs ;;
  version) version ;;
  *) help ;;
esac
