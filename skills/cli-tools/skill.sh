#!/bin/bash
# Skill 统一入口 v3.0 - 容器化版本
# 所有skill统一在skill-sandbox容器内执行

SKILL_SANDBOX="skill-sandbox"
SKILLS_RUNNER="/opt/skills/run-skill.sh"
HOST_CLI_DIR="$HOME/skills/cli-tools"
CONTAINER_CLI_DIR="/opt/skills/cli-tools"

# 参数解析
case "$1" in
    list)
        docker exec "$SKILL_SANDBOX" "$SKILLS_RUNNER" --help 2>&1 | grep -A 100 "可用的skill"
        ;;
    stats|log|logs|sync)
        # 这些命令在宿主机执行
        DB_FILE="$HOME/skills/db/skill_memory.db"
        REGISTRY="$HOME/skills/registry/skill_registry.json"
        "$HOST_CLI_DIR/skill_stats.sh" "$@"
        ;;
    -h|--help|"")
        echo "Skill系统 v3.0 - 容器化统一入口"
        echo ""
        echo "用法: skill <skill_id> [args...]"
        echo "     skill list     - 列出所有skill"
        echo "     skill stats    - 显示统计"
        echo ""
        docker exec "$SKILL_SANDBOX" "$SKILLS_RUNNER" --help 2>&1 | grep -A 100 "可用的skill" | tail -n +2
        ;;
    *)
        # 其他skill在容器内执行
        docker exec -i "$SKILL_SANDBOX" "$SKILLS_RUNNER" "$@"
        ;;
esac
