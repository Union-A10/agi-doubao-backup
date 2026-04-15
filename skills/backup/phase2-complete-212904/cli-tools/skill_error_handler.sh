#!/bin/bash
# Skill系统错误处理标准库 v1.0

# 错误码定义
ERR_SUCCESS=0
ERR_GENERAL=1
ERR_INVALID_PARAM=10
ERR_EXECUTION_FAILED=20
ERR_DEPENDENCY_MISSING=30
ERR_TIMEOUT=40
ERR_PERMISSION_DENIED=50
ERR_NOT_FOUND=60
ERR_REGISTRY_ERROR=70

# 日志函数
log() { echo "[$(date '+%Y-%m-%d %H:%M:%S')] $*" >&2; }
log_info() { log "[INFO] $*"; }
log_warn() { log "[WARN] $*"; }
log_error() { log "[ERROR] $*"; }

# 错误处理
die() {
    local code=$1
    shift
    log_error "FATAL ($code): $*"
    exit $code
}

error_code_to_string() {
    case $1 in
        $ERR_SUCCESS) echo "成功" ;;
        $ERR_GENERAL) echo "一般错误" ;;
        $ERR_INVALID_PARAM) echo "参数错误" ;;
        $ERR_EXECUTION_FAILED) echo "执行失败" ;;
        $ERR_DEPENDENCY_MISSING) echo "依赖缺失" ;;
        $ERR_TIMEOUT) echo "执行超时" ;;
        $ERR_PERMISSION_DENIED) echo "权限不足" ;;
        $ERR_NOT_FOUND) echo "Skill未找到" ;;
        $ERR_REGISTRY_ERROR) echo "注册表错误" ;;
        *) echo "未知错误($1)" ;;
    esac
}

# 依赖检查
check_dependency() {
    local dep=$1
    if ! command -v "$dep" >/dev/null 2>&1; then
        log_error "依赖缺失: $dep"
        return $ERR_DEPENDENCY_MISSING
    fi
    return $ERR_SUCCESS
}

# 导出变量和函数
export ERR_SUCCESS ERR_GENERAL ERR_INVALID_PARAM ERR_EXECUTION_FAILED
export ERR_DEPENDENCY_MISSING ERR_TIMEOUT ERR_PERMISSION_DENIED ERR_NOT_FOUND ERR_REGISTRY_ERROR
export -f log log_info log_warn log_error die error_code_to_string check_dependency
