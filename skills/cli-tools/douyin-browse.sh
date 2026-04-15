#!/bin/bash
# 抖音网页浏览任务

LOG="/root/hermes-scheduler/logs/douyin-browse.log"
URL="https://www.douyin.com"

echo "=== $(date '+%Y-%m-%d %H:%M:%S') 抖音浏览任务 ===" >> $LOG

# 进入容器执行
OUTPUT=$(docker exec skill-sandbox bash -c '
# 打开抖音
agent-browser open "https://www.douyin.com" --engine lightpanda 2>&1 || exit 1
sleep 3

# 截图保存
agent-browser screenshot /tmp/douyin.png 2>&1

# 获取页面标题
TITLE=$(agent-browser get title 2>&1)
echo "页面标题: $TITLE"

# 获取URL
URL=$(agent-browser get url 2>&1)
echo "当前URL: $URL"

# 关闭浏览器
agent-browser close 2>&1

# 输出截图路径
echo "截图: /tmp/douyin.png"
' 2>&1)

echo "$OUTPUT" >> $LOG
echo "$OUTPUT"
