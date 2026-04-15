#!/bin/bash
# Skill 调用封装 v1.0
# 修复：自动路径检测 + 兼容旧调用方式

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SKILL_SH="$SCRIPT_DIR/skill.sh"

if [ ! -f "$SKILL_SH" ]; then
    echo "错误: 找不到 skill.sh"
    echo "预期路径: $SKILL_SH"
    exit 1
fi

# 显示帮助
if [ "$1" = "help" ] || [ "$1" = "--help" ]; then
    echo "Skill 调用工具 v1.0"
    echo ""
    echo "用法:"
    echo "  skill <skill_id> <command> [args]"
    echo "  skill list              # 列出所有Skill"
    echo "  skill stats              # 显示统计"
    echo "  skill search <关键词>    # FTS5搜索"
    echo ""
    echo "注册路径: $SKILL_SH"
    exit 0
fi

# 转发调用
exec "$SKILL_SH" "$@"
