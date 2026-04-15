#!/bin/bash
# Skill自动触发器 v1.0
SKILL_REGISTRY="$HOME/skills/registry/skill_registry.json"

smart_match() {
    local input="$1"
    case "$input" in
        *3d*|*模型*|*生成3D*) echo "3d" ;;
        *监控*|*状态*|*CPU*|*内存*|*磁盘*) echo "monitoring" ;;
        *图片*|*视频*|*转换*|*格式*) echo "media" ;;
        *) echo "" ;;
    esac
}

main() {
    local user_input="${1:-}"
    if [[ -z "$user_input" ]]; then
        echo "用法: skill_auto_trigger \"用户输入\""
        exit 1
    fi
    echo "🎯 分析: $user_input"
    local tag
    tag=$(smart_match "$user_input")
    if [[ -n "$tag" ]]; then
        echo "📊 匹配标签: $tag"
        echo "🔧 推荐Skill:"
        jq -r --arg tag "$tag" '.skills[] | select(.status == "active") | select(.tags[] | contains($tag)) | "✓ \(.name) (\(.id)) - \(.description)"' "$SKILL_REGISTRY"
    else
        echo "显示全部可用Skill:"
        jq -r '.skills[] | select(.status == "active") | ". \(.name) (\(.id))"' "$SKILL_REGISTRY"
    fi
}

main "$@"
