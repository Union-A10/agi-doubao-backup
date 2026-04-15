#!/bin/bash
CMD="$1"
case "$CMD" in analyze) echo "分析文档: $2"; mkdir -p "${3:-./output}"; echo "# 文档分析报告" > "${3:-./output}/report.md"; echo "✅ 报告已生成" ;; help|*) echo "doc-research {analyze|help}" ;; esac
