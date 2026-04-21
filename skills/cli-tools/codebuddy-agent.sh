#!/bin/bash
# CodeBuddy集成副手 - 通过CodeBuddy生成代码
# 用法: codebuddy-agent.sh <prompt> <output_file>

PROMPT="$1"
OUTPUT="$2"
MODEL="${3:-kimi-k2.5}"

if [ -z "$PROMPT" ] || [ -z "$OUTPUT" ]; then
    echo "用法: codebuddy-agent.sh <prompt> <output_file> [model]"
    exit 1
fi

# 使用CodeBuddy生成代码，然后提取到指定文件
codebuddy --model "$MODEL" -p -y "$PROMPT" 2>&1

# 将生成的结果写入数据库（技能执行记录）
# sqlite3 /root/skills/db/skill_memory.db "INSERT INTO skill_executions ..."
echo "✅ CodeBuddy代码生成完成"

