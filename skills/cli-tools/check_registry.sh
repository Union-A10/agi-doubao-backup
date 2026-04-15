#!/bin/bash
# Skill Registry 检查工具 v1.1
# 修复：指向正确的registry文件

REGISTRY="$HOME/skills/registry/skill_registry.json"

if [ ! -f "$REGISTRY" ]; then
    echo "错误: 找不到 registry 文件: $REGISTRY"
    exit 1
fi

echo "=== Skill Registry 状态 ==="
echo ""

# 使用Python解析（更可靠）
python3 -c "
import json
with open('$REGISTRY') as f:
    data = json.load(f)
    print(f'注册总数: {len(data[\"skills\"])}')
    print(f'版本: {data.get(\"version\", \"未知\")}')
    print(f'更新时间: {data.get(\"last_updated\", \"未知\")}')
    print()
    print('Skill列表:')
    for s in data['skills']:
        status = '✓' if s['status'] == 'active' else '○'
        health = s.get('health_score', 0)
        print(f\"  {status} {s['name']} ({s['id']}) [{s['type']}] - 健康{health}%\")
"

echo ""
echo "Registry路径: $REGISTRY"
