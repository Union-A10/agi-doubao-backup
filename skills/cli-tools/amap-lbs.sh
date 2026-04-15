#!/bin/bash
# 高德地图 LBS Skill 封装
# 用法: skill.sh amap-lbs <command> [args]

SKILL_DIR="/opt/skills/amap-lbs-skill"
CONFIG_FILE="$SKILL_DIR/config.json"

# 获取 API Key
get_amap_key() {
  # 优先从环境变量
  local key="${AMAP_KEY:-${AMAP_WEBSERVICE_KEY:-}}"
  if [ -z "$key" ]; then
    # 从配置文件读取
    key=$(docker exec skill-sandbox cat "$CONFIG_FILE" 2>/dev/null | grep -o '"webServiceKey": *"[^"]*"' | cut -d'"' -f4)
  fi
  echo "$key"
}

# 执行高德命令
case "$1" in
  poi|search)
    AMAP_KEY=$(get_amap_key) docker exec skill-sandbox node "$SKILL_DIR/index.js" --action searchPOI --keywords "$2" --city "${3:-}" 2>&1
    ;;
  route|driving|walking)
    type="${1}"
    if [ "$1" = "route" ]; then type="driving"; fi
    AMAP_KEY=$(get_amap_key) docker exec skill-sandbox node "$SKILL_DIR/scripts/route-planning.js" --type="$type" --origin="$2" --destination="$3" 2>&1
    ;;
  around)
    AMAP_KEY=$(get_amap_key) docker exec skill-sandbox node "$SKILL_DIR/scripts/poi-search.js" --action=aroundSearch --location="$2" --radius="${3:-1000}" --types="$4" 2>&1
    ;;
  config)
    docker exec skill-sandbox cat "$CONFIG_FILE" 2>&1
    ;;
  test)
    AMAP_KEY=$(get_amap_key) docker exec skill-sandbox node "$SKILL_DIR/index.js" --action searchPOI --keywords "天安门" --city "北京" 2>&1
    ;;
  *)
    echo "高德地图 LBS Skill"
    echo "用法: amap-lbs <command> [args]"
    echo ""
    echo "命令:"
    echo "  poi <关键词> [城市]     - POI搜索"
    echo "  route <起点> <终点>    - 驾车路线规划"
    echo "  driving <起点> <终点>  - 驾车路线规划"
    echo "  walking <起点> <终点>   - 步行路线规划"
    echo "  around <坐标> [半径] [类型] - 周边搜索"
    echo "  config                 - 查看配置"
    echo "  test                   - 测试连接"
    ;;
esac
