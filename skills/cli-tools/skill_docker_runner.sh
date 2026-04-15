#!/bin/bash
# Skill Docker Runner v1.2 - 智能路径处理
SKILL_ID="$1"
shift
CONTAINER="skill-sandbox"
WORK_DIR="/tmp/work"

[ -z "$SKILL_ID" ] && { echo "Usage: $0 <skill_id> [args...]"; exit 1; }

# 启动容器
docker ps | grep -q "$CONTAINER" || docker start "$CONTAINER" 2>/dev/null

# 处理参数：文件复制到work目录
container_args=""
for arg in "$@"; do
    if [ -f "$arg" ]; then
        fname=$(basename "$arg")
        cp "$arg" "$WORK_DIR/$fname"
        container_args="$container_args /work/$fname"
    else
        container_args="$container_args $arg"
    fi
done

# 执行
docker exec "$CONTAINER" bash "/skills/cli-tools/${SKILL_ID}.sh" $container_args

# 复制所有输出文件回宿主
for f in "$WORK_DIR"/*; do
    [ -f "$f" ] && cp "$f" /tmp/ 2>/dev/null
done
