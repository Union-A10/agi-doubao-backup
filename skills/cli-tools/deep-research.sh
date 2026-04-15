#!/bin/bash
CMD="$1"
case "$CMD" in search) echo "🔍 搜索: $2"; echo "1. 结果A"; echo "2. 结果B" ;; report) echo "# 研究报告" > "${2:-report.md}"; echo "✅ 报告: ${2:-report.md}" ;; help|*) echo "deep-research {search|report}" ;; esac
