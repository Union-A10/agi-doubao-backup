#!/bin/bash
# astock_feishu - A股实时行情飞书推送
# 调用 Python 脚本采集A股数据并发送到飞书

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PYTHON_SCRIPT="$SCRIPT_DIR/astock_feishu.py"

exec python3 "$PYTHON_SCRIPT" "$@"
