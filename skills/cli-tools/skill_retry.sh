#!/bin/bash
# Skill重试决策库 v2.0 - 智能判断是否需要重试

# 可重试的错误码（临时错误，重试可能成功）
RETRYABLE_CODES=(40 70)  # ERR_TIMEOUT=40, ERR_REGISTRY_ERROR=70
# 加上特定的系统退出码：124(timeout), 1(一般错误但可能临时失败)
RETRYABLE_EXIT_CODES=(1 124)

# 检查错误是否可重试
is_retryable() {
    local exit_code=$1
    local error_msg="$2"
    
    # 检查退出码
    for code in "${RETRYABLE_EXIT_CODES[@]}"; do
        [ "$exit_code" -eq "$code" ] && return 0
    done
    
    # 检查错误消息关键词
    local retry_keywords=("locked" "timeout" "connection" "temporary" "busy" "try again" "resource temporarily unavailable")
    for keyword in "${retry_keywords[@]}"; do
        if echo "$error_msg" | grep -qi "$keyword"; then
            return 0
        fi
    done
    
    return 1
}

# 计算退避时间（指数退避）
calculate_backoff() {
    local attempt=$1
    local base_delay=${SKILL_RETRY_BASE_DELAY:-1}  # 默认1秒起
    local max_delay=${SKILL_RETRY_MAX_DELAY:-30}   # 最大30秒
    
    local delay=$(( base_delay * (2 ** (attempt - 1)) ))
    [ $delay -gt $max_delay ] && delay=$max_delay
    
    echo $delay
}

# 导出函数
export -f is_retryable calculate_backoff
