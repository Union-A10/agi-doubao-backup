#!/bin/bash
# Skill工作流编排系统 v1.1
# 支持Skill链式调用

CLI_DIR="$HOME/skills/cli-tools"
WORKFLOW_DIR="$HOME/skills/workflows"

show_help() {
    echo "Skill工作流 v1.1"
    echo "用法: skill_workflow <command>"
    echo "  list    列出所有工作流"
    echo "  steps   显示可用步骤"
}

list_workflows() {
    echo "=== 工作流列表 ==="
    mkdir -p "$WORKFLOW_DIR"
    local found=0
    for wf in "$WORKFLOW_DIR"/*.json; do
        [ -e "$wf" ] || continue
        local name=$(basename "$wf" .json)
        echo "  $name"
        found=$((found + 1))
    done
    if [ $found -eq 0 ]; then
        echo "  (无工作流)"
        echo ""
        echo "提示: 工作流目录: $WORKFLOW_DIR"
    fi
}

show_steps() {
    echo "=== 可用Skill步骤 ==="
    echo ""
    echo "系统监控:"
    echo "  sysmon status"
    echo ""
    echo "3D生成:"
    echo "  hunyuan3d submit <Prompt> [3.0|3.1]"
    echo "  hunyuan3d query <JobId>"
    echo ""
    echo "媒体处理:"
    echo "  media-tool info <file>"
    echo "  media-tool resize <file> <width>"
}

if [ $# -lt 1 ]; then
    show_help
    exit 0
fi

case "$1" in
    list) list_workflows ;;
    steps) show_steps ;;
    *) show_help ;;
esac
