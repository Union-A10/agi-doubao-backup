#!/bin/bash
# Skill版本管理器 v1.0
# 用途：清理旧版本，保留最新统一入口

CLI_DIR=~/skills/cli-tools
BACKUP_DIR=~/skills/backup

echo "=== Skill版本清理报告 ==="
echo "执行时间: $(date '+%Y-%m-%d %H:%M:%S')"
echo

# 1. 当前活跃版本
echo "【当前活跃版本】"
ls -lh $CLI_DIR/skill_caller*.sh 2>/dev/null | awk '{print $9, $5}'
echo

# 2. 备份版本统计
echo "【备份版本统计】"
BACKUP_COUNT=$(find $BACKUP_DIR -name "skill_caller*" 2>/dev/null | wc -l)
echo "总计: $BACKUP_COUNT个备份版本"
echo

# 3. 清理建议
echo "【清理建议】"
echo "✅ 保留: skill_caller.sh (v1.6 - 最新主入口)"
echo "✅ 保留: skill_caller_v1.3.sh (v1.3 - 特殊命令入口)"
echo "⚠️  可删除: $BACKUP_COUNT个旧备份版本"
echo

# 4. 执行清理（需要确认）
read -p "是否清理旧备份？(y/N): " CONFIRM
if [ "$CONFIRM" = "y" ] || [ "$CONFIRM" = "Y" ]; then
    echo "正在清理..."
    find $BACKUP_DIR -name "skill_caller*" -type f -delete
    echo "✅ 已删除 $BACKUP_COUNT个旧备份版本"
else
    echo "已取消清理"
fi
