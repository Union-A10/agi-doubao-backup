#!/bin/bash
# Skill跨会话学习 v1.0 - 基于执行历史优化推荐
# 用法: skill_learn [recommend|update|stats]

DB_FILE="$HOME/skills/db/skill_memory.db"
SKILL_REGISTRY="$HOME/skills/registry/skill_registry.json"

learn_from_history() {
  echo "🧠 分析执行历史..."
  local history
  history=$(sqlite3 "$DB_FILE" "SELECT skill_id, COUNT(*), AVG(CASE WHEN exit_code=0 THEN 1.0 ELSE 0 END) FROM skill_executions GROUP BY skill_id;" 2>/dev/null)
  echo "$history"
}

recommend_by_success() {
  local tag="$1"
  echo "🔍 基于成功率推荐 (标签: $tag):"
  sqlite3 "$DB_FILE" "
    SELECT e.skill_id, COUNT(*) as calls, 
           ROUND(AVG(CASE WHEN e.exit_code=0 THEN 100.0 ELSE 0 END), 1) as rate
    FROM skill_executions e
    JOIN skill_stats s ON e.skill_id = s.skill_id
    WHERE s.tags LIKE '%$tag%'
    GROUP BY e.skill_id
    ORDER BY rate DESC, calls DESC
    LIMIT 3;
  " 2>/dev/null | while read -r row; do
    echo "  ✓ $row"
  done
}

update_skill_weights() {
  echo "⚖️  更新Skill权重..."
  sqlite3 "$DB_FILE" "
    INSERT OR REPLACE INTO skill_stats (skill_id, total_calls, success_rate, last_used)
    SELECT skill_id, COUNT(*), 
           ROUND(AVG(CASE WHEN exit_code=0 THEN 100.0 ELSE 0 END), 1),
           MAX(end_time)
    FROM skill_executions
    GROUP BY skill_id;
  "
  echo "✅ 权重更新完成"
}

show_learning_stats() {
  echo "📊 学习统计:"
  echo ""
  sqlite3 "$DB_FILE" "SELECT * FROM skill_stats ORDER BY success_rate DESC;" 2>/dev/null | head -10
}

case "${1:-recommend}" in
  recommend) recommend_by_success "${2:-system}" ;;
  update) update_skill_weights ;;
  stats) show_learning_stats ;;
  *) echo "用法: skill_learn [recommend|update|stats]" ;;
esac
