#!/bin/bash
# Skill热更新 v1.0 - 不重启刷新注册表
# 用法: skill_reload [--force|--check|--watch]

REGISTRY="$HOME/skills/registry/skill_registry.json"
CLI_DIR="$HOME/skills/cli-tools"

show_version() {
  echo "📋 当前注册表版本:"
  jq -r '.version' "$REGISTRY" 2>/dev/null || echo "unknown"
  echo ""
  echo "🔧 Skill列表:"
  jq -r '.skills[] | "  • \(.name) v\(.version) (\(.id)) [\(.status)]"' "$REGISTRY"
}

check_registry() {
  if jq empty "$REGISTRY" 2>/dev/null; then
    echo "✅ 注册表JSON格式有效"
    return 0
  else
    echo "❌ 注册表JSON格式错误"
    return 1
  fi
}

reload_registry() {
  echo "🔄 重新加载注册表..."
  if ! check_registry; then
    echo "❌ 加载失败: JSON格式错误"
    return 1
  fi
  
  local new_count
  new_count=$(jq '.skills | length' "$REGISTRY")
  echo "✅ 注册表已加载，共 $new_count 个Skill"
  
  # 可选: 自动清理无效脚本引用
  for skill_id in $(jq -r '.skills[].id' "$REGISTRY"); do
    if [[ ! -f "$CLI_DIR/${skill_id}.sh" && "$skill_id" != "sysmon" && "$skill_id" != "hunyuan3d" && "$skill_id" != "media_tool" ]]; then
      echo "⚠️  Warning: Skill '$skill_id' 在注册表中但脚本不存在于 $CLI_DIR"
    fi
  done
}

case "${1:---show}" in
  --show) show_version ;;
  --check) check_registry ;;
  --reload|--force) reload_registry ;;
  *) echo "用法: skill_reload [--show|--check|--reload]" ;;
esac
