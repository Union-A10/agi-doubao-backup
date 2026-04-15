#!/bin/bash
# 修复skill.sh缺少日志调用的问题

SCRIPT_FILE="skill.sh"

# 备份原文件
cp "$SCRIPT_FILE" "${SCRIPT_FILE}.v2.1.bak"

# 在route_skill函数的末尾添加日志记录
# 使用awk找到route_skill函数并在fi前插入日志代码
awk '
/^route_skill\(\)/ { in_route=1; print; next }
in_route && /^}$/ { 
    # 在函数结束前插入日志记录逻辑
    print "    # 记录结束时间和计算耗时"
    print "    local end_time=$(date +%s%N)"
    print "    local duration=$(( (end_time - start_time) / 1000000 ))"
    print "    "
    print "    # 记录状态"
    print "    local status=\"success\""
    print "    if [ $exit_code -ne 0 ]; then"
    print "        status=\"failed\""
    print "    fi"
    print "    "
    print "    # 写入数据库"
    print "    log_to_db \"$skill_id\" \"${params%% *}\" \"$params\" \"$status\" \"$duration\""
    print "}"
    in_route=0
    next
}
in_route && /if \[ "\$use_docker" = true \]/ {
    # 在if语句前添加开始时间记录
    print "    # 记录开始时间"
    print "    local start_time=$(date +%s%N)"
    print "    local params=\"$*\""
    print "    local exit_code=0"
    print ""
    print $0
    next
}
in_route { print }
!in_route { print }
' "${SCRIPT_FILE}.v2.1.bak" > "$SCRIPT_FILE"

echo "✅ 已修复日志记录功能"
echo "原文件备份: ${SCRIPT_FILE}.v2.1.bak"
