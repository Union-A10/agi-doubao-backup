#!/bin/bash
# exp_save.sh - 对话经验存储工具 v1.0
# 用法: exp_save.sh "分类" "触发场景" "核心经验" "行动" "结果" "IF...THEN规则" "重要性1-10" "会话日期"
# 分类: 踩坑解法/决策记录/用户偏好/失败教训/能力发现

DB="/root/skills/db/skill_memory.db"
CATEGORY="${1:-能力发现}"
TRIGGER="${2:-未指定}"
INSIGHT="${3:-未指定}"
ACTION="${4:-}"
RESULT="${5:-}"
RULE="${6:-}"
IMPORTANCE="${7:-5}"
SESSION="${8:-$(date +%Y-%m-%d)}"

# 转义单引号
INSIGHT_ESC="${INSIGHT//\'/\'\'}"
TRIGGER_ESC="${TRIGGER//\'/\'\'}"
ACTION_ESC="${ACTION//\'/\'\'}"
RESULT_ESC="${RESULT//\'/\'\'}"
RULE_ESC="${RULE//\'/\'\'}"

ID=$(sqlite3 "$DB" "INSERT INTO dialog_experiences (category, trigger_context, insight, action_taken, result, reusable_rule, importance, source_session) VALUES ('$CATEGORY', '$TRIGGER_ESC', '$INSIGHT_ESC', '$ACTION_ESC', '$RESULT_ESC', '$RULE_ESC', $IMPORTANCE, '$SESSION'); SELECT last_insert_rowid();")

echo "✅ 经验已存储 | ID: $ID | 分类: $CATEGORY | 重要度: $IMPORTANCE"
