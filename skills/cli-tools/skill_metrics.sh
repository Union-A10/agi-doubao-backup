#!/bin/bash
DB_FILE="$HOME/skills/db/skill_memory.db"
get_metrics() {
  if [[ ! -f "$DB_FILE" ]]; then echo "DB_NOT_FOUND"; return 1; fi
  total=$(sqlite3 "$DB_FILE" "SELECT COUNT(*) FROM skill_executions;" 2>/dev/null || echo "0")
  success=$(sqlite3 "$DB_FILE" "SELECT COUNT(*) FROM skill_executions WHERE exit_code=0;" 2>/dev/null || echo "0")
  echo "TOTAL:$total SUCCESS:$success"
}
case "${1:---summary}" in
  --prometheus)
    metrics=$(get_metrics)
    total=$(echo "$metrics" | grep -o 'TOTAL:[0-9]*' | cut -d: -f2)
    success=$(echo "$metrics" | grep -o 'SUCCESS:[0-9]*' | cut -d: -f2)
    failed=$((total-success))
    echo "# HELP skill_total Total calls"
    echo "skill_total $total"
    echo "skill_success $success"
    echo "skill_failed $failed"
    ;;
  --json)
    metrics=$(get_metrics)
    total=$(echo "$metrics" | grep -o 'TOTAL:[0-9]*' | cut -d: -f2)
    success=$(echo "$metrics" | grep -o 'SUCCESS:[0-9]*' | cut -d: -f2)
    failed=$((total-success))
    rate=0; [[ $total -gt 0 ]] && rate=$((success*100/total))
    echo "{\"total\":$total,\"success\":$success,\"failed\":$failed,\"rate\":$rate}"
    ;;
  *)
    metrics=$(get_metrics)
    total=$(echo "$metrics" | grep -o 'TOTAL:[0-9]*' | cut -d: -f2)
    success=$(echo "$metrics" | grep -o 'SUCCESS:[0-9]*' | cut -d: -f2)
    failed=$((total-success))
    rate=0; [[ $total -gt 0 ]] && rate=$((success*100/total))
    echo "Skill系统指标: 总调用=$total 成功=$success 失败=$failed 成功率=${rate}%"
    ;;
esac
