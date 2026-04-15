#!/bin/bash
# 验证重试修复
echo "=== 重试机制验证报告 ==="
echo ""

echo "1. 检查skill.sh版本"
grep "^# Skill统一入口" /root/skills/cli-tools/skill.sh

echo ""
echo "2. 查询retry_count>0的记录"
sqlite3 /root/skills/db/skill_memory.db "SELECT skill_id, status, retry_count FROM skill_executions WHERE retry_count > 0 ORDER BY rowid DESC LIMIT 5;"

echo ""
echo "3. 查询最近10条记录的retry_count"
sqlite3 /root/skills/db/skill_memory.db "SELECT skill_id, command, status, retry_count, exit_code FROM skill_executions ORDER BY rowid DESC LIMIT 10;"

echo ""
echo "4. 统计各状态retry_count"
sqlite3 /root/skills/db/skill_memory.db "SELECT status, SUM(retry_count) as total_retries, COUNT(*) as cnt FROM skill_executions GROUP BY status;"

echo ""
echo "✅ 验证完成"
