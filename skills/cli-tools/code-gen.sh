#!/bin/bash
CMD="$1"
case "$CMD" in init) mkdir -p "${2:-my-project}"/src; echo "# ${2:-my-project}" > "${2:-my-project}"/README.md; echo "✅ 初始化: ${2:-my-project}" ;; web) mkdir -p "${2:-output}"; echo "<h1>Hello</h1>" > "${2:-output}/index.html"; echo "✅ Web模板" ;; help|*) echo "code-gen {init|web|help}" ;; esac
