#!/bin/bash
# 重试机制测试脚本
echo "测试1: 正常成功"
/root/skills/cli-tools/skill.sh sysmon status
echo "退出码: $?"

echo ""
echo "测试2: 首次失败，第2次成功（模拟）"
# 创建一个会失败的test技能
cat > /root/skills/cli-tools/test-fail-once.sh << 'SCRIPT'
#!/bin/bash
if [ -f "/tmp/test_fail_counter" ]; then
    count=$(cat /tmp/test_fail_counter)
    count=$((count + 1))
else
    count=1
fi
echo "$count" > /tmp/test_fail_counter

if [ $count -eq 1 ]; then
    echo "第1次：故意失败"
    exit 1
else
    echo "第${count}次：成功"
    exit 0
fi
SCRIPT
chmod +x /root/skills/cli-tools/test-fail-once.sh

# 注册到registry
jq '.skills += [{"id":"test-fail-once","name":"测试重试","type":"test","entry":"test-fail-once.sh","description":"测试重试机制","health_score":100,"status":"active","permissions":"read"}]' /root/skills/registry/skill_registry.json > /tmp/registry_tmp.json && mv /tmp/registry_tmp.json /root/skills/registry/skill_registry.json

/root/skills/cli-tools/skill.sh test-fail-once run
echo "退出码: $?"

echo ""
echo "测试3: 检查数据库记录"
sqlite3 /root/skills/db/skill_memory.db "SELECT skill_id, status, retry_count, duration_ms FROM skill_executions WHERE skill_id='test-fail-once' ORDER BY rowid DESC LIMIT 2;"

# 清理
rm -f /root/skills/cli-tools/test-fail-once.sh /tmp/test_fail_counter
