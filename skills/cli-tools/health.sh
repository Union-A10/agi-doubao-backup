#!/bin/bash
# Skill系统健康检查脚本 v1.0

SKILL_REGISTRY="/root/skills/registry/skill_registry.sh"
DB_PATH="/root/skills/db/skill_memory.db"
CLI_TOOLS="/root/skills/cli-tools"

echo "═══════════════════════════════════════════════════"
echo "🔍 Skill系统健康检查报告"
echo "═══════════════════════════════════════════════════"
echo "检查时间: $(date '+%Y-%m-%d %H:%M:%S')"
echo ""

echo "📋 基础环境检查"
echo "───────────────────────────────────────────────────"

if [ -f "$SKILL_REGISTRY" ]; then
    TOTAL_SKILLS=$(grep -c "SKILL_.*_ID=" "$SKILL_REGISTRY" 2>/dev/null || echo "0")
    echo "✅ 注册表文件: 存在 ($TOTAL_SKILLS 个Skill注册)"
else
    echo "❌ 注册表文件: 缺失"
fi

if [ -f "$DB_PATH" ]; then
    DB_SIZE=$(ls -lh "$DB_PATH" | awk '{print $5}')
    echo "✅ 数据库文件: 存在 (大小: $DB_SIZE)"
else
    echo "❌ 数据库文件: 缺失"
fi

SCRIPT_COUNT=$(ls -1 "$CLI_TOOLS"/*.sh 2>/dev/null | wc -l)
echo "✅ CLI脚本目录: $SCRIPT_COUNT 个脚本文件"
echo ""

echo "📊 Skill脚本状态检查"
echo "───────────────────────────────────────────────────"
for script in "$CLI_TOOLS"/*.sh; do
    if [ -f "$script" ]; then
        name=$(basename "$script")
        if [ -x "$script" ]; then
            echo "✅ $name"
        else
            echo "⚠️  $name (无执行权限)"
        fi
    fi
done
echo ""

echo "🔄 Agent调度器状态"
echo "───────────────────────────────────────────────────"
SCHEDULER_PID=$(pgrep -f "scheduler_v3" | head -1)
if [ -n "$SCHEDULER_PID" ]; then
    echo "✅ 调度器运行中 (PID: $SCHEDULER_PID)"
else
    echo "❌ 调度器未运行"
fi
echo ""

echo "═══════════════════════════════════════════════════"
echo "✅ 健康检查完成 | 如需要详细报告请运行: skill.sh query all"
echo "═══════════════════════════════════════════════════"
