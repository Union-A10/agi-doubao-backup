#!/bin/bash
# Lightpanda Web Fetcher
# Usage: lightpanda-fetch <url> [--format markdown|html] [--strip full|js|css|ui] [--wait networkidle|done|load] [--wait-ms 5000]
# Updated: 2026-04-12 - 修复容器内嵌套docker exec问题

url=""
fmt="markdown"
stm="full"
wt="done"
wm="5000"

while [[ $# -gt 0 ]]; do
  case $1 in
    --format) fmt=$2; shift 2 ;;
    --strip) stm=$2; shift 2 ;;
    --wait) wt=$2; shift 2 ;;
    --wait-ms) wm=$2; shift 2 ;;
    --help|-h) echo "Usage: lightpanda-fetch <url> [--format markdown|html] [--strip full|js|css|ui] [--wait done|networkidle|load] [--wait-ms N]"; exit 0 ;;
    *) [ -z "$url" ] && url=$1; shift ;;
  esac
done

[ -z "$url" ] && { echo "Need URL. Usage: lightpanda-fetch <url>"; exit 1; }

# 检测执行环境：如果已在容器内则直接调用，否则docker exec
if [ -f /.dockerenv ] 2>/dev/null || grep -q docker /proc/1/cgroup 2>/dev/null; then
    /usr/local/bin/lightpanda fetch --dump "$fmt" --strip-mode "$stm" --wait-until "$wt" --wait-ms "$wm" "$url"
else
    docker exec skill-sandbox /usr/local/bin/lightpanda fetch --dump "$fmt" --strip-mode "$stm" --wait-until "$wt" --wait-ms "$wm" "$url"
fi
