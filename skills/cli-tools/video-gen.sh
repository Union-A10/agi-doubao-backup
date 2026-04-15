#!/bin/bash
CMD="$1"
case "$CMD" in script) echo "🎬 台本: $2"; echo "1. 开场"; echo "2. 内容"; echo "3. 结尾" ;; storyboard) echo "📝 分镜已生成" ;; help|*) echo "video-gen {script|storyboard} [topic]" ;; esac
