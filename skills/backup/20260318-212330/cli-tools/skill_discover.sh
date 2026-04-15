#!/bin/bash
# Skill自动发现系统 v1.1

REGISTRY="$HOME/skills/registry/skill_registry.json"
CLI_DIR="$HOME/skills/cli-tools"

is_system_script() {
    case "$1" in
        skill_*) return 0 ;;
    esac
    return 1
}

is_registered() {
    if grep -q "\"id\": \"$1\"" "$REGISTRY" 2>/dev/null; then
        return 0
    fi
    return 1
}

scan_command() {
    echo "=== 扫描 $CLI_DIR ==="
    local found=0
    for script in "$CLI_DIR"/*.sh; do
        [ -e "$script" ] || continue
        local name=$(basename "$script" .sh)
        if is_system_script "$name"; then
            continue
        fi
        if is_registered "$name"; then
            continue
        fi
        echo "[NEW] $name"
        found=$((found + 1))
    done
    echo ""
    echo "发现 $found 个新Skill"
}

if [ $# -lt 1 ]; then
    echo "Skill自动发现 v1.1"
    echo "用法: skill_discover <command>"
    echo "  scan   - 扫描cli-tools目录"
    exit 0
fi

case "$1" in
    scan) scan_command ;;
    *) 
        echo "用法: skill_discover scan"
        exit 1
        ;;
esac
