#!/bin/bash
# ============================================================
# strix-scan - AI编排安全扫描Skill v1.0
# 豆包直接当大脑编排，不需要额外LLM API
# 工具链: nmap/httpx/nikto/whatweb/dirb/sqlmap/wpscan
# ============================================================

CONTAINER="skill-sandbox"
TOOL="$1"
TARGET="$2"
EXTRA="${@:3}"

usage() {
    echo "╔══════════════════════════════════════════════════╗"
    echo "║  strix-scan v1.0 | AI编排安全扫描Skill         ║"
    echo "╠══════════════════════════════════════════════════╣"
    echo "║  可用工具:                                       ║"
    echo "║    nmap      - 端口扫描与服务识别                 ║"
    echo "║    httpx     - HTTP探针与技术指纹识别             ║"
    echo "║    nikto     - Web服务器漏洞扫描                  ║"
    echo "║    whatweb   - Web技术栈识别                      ║"
    echo "║    dirb      - 目录暴破                          ║"
    echo "║    sqlmap    - SQL注入检测与利用                  ║"
    echo "║    wpscan    - WordPress安全扫描                  ║"
    echo "║    recon     - 综合侦察(自动编排)                  ║"
    echo "║    full      - 全量扫描(所有工具)                  ║"
    echo "║    status    - 检查工具安装状态                    ║"
    echo "╚══════════════════════════════════════════════════╝"
    exit 1
}

run_in_container() {
    docker exec "$CONTAINER" bash -c "$1"
}

cmd_status() {
    echo "🔍 Strix-Scan 工具状态检查"
    echo "================================"
    for tool in nmap httpx nikto whatweb dirb sqlmap wpscan; do
        if run_in_container "which $tool 2>/dev/null" | grep -q "/"; then
            echo "  ✅ $tool"
        else
            echo "  ❌ $tool"
        fi
    done
}

cmd_nmap() {
    echo "🎯 [Nmap] 端口扫描: $TARGET"
    run_in_container "nmap -sV -T4 --top-ports 1000 $TARGET 2>&1"
}

cmd_httpx() {
    echo "🌐 [Httpx] HTTP探针: $TARGET"
    run_in_container "echo '$TARGET' | httpx -status-code -content-length -title -tech-detect -follow-redirects 2>&1"
}

cmd_nikto() {
    echo "🛡️ [Nikto] Web漏洞扫描: $TARGET"
    run_in_container "nikto -h $TARGET -Tuning 1234567890 $EXTRA 2>&1 | head -100"
}

cmd_whatweb() {
    echo "🔎 [WhatWeb] 技术栈识别: $TARGET"
    run_in_container "whatweb -v $TARGET 2>&1"
}

cmd_dirb() {
    echo "📂 [Dirb] 目录暴破: $TARGET"
    WORDLIST="${EXTRA:-/usr/share/dirb/wordlists/common.txt}"
    run_in_container "dirb $TARGET $WORDLIST 2>&1 | head -80"
}

cmd_sqlmap() {
    echo "💉 [SQLMap] SQL注入检测: $TARGET"
    run_in_container "sqlmap -u '$TARGET' --batch --random-agent --level 3 $EXTRA 2>&1 | tail -50"
}

cmd_wpscan() {
    echo "🏛️ [WPScan] WordPress安全扫描: $TARGET"
    run_in_container "wpscan --url $TARGET --enumerate vp,vt,u $EXTRA 2>&1 | head -80"
}

cmd_recon() {
    echo "🚀 [Recon] 综合侦察: $TARGET"
    echo "═══════════════════════════════════"
    echo "📌 Phase 1: 端口与服务发现"
    cmd_nmap "$TARGET"
    echo "📌 Phase 2: Web技术指纹"
    cmd_whatweb "$TARGET"
    echo "📌 Phase 3: HTTP探针"
    cmd_httpx "$TARGET"
    echo "✅ 侦察完成 | 可继续执行 nikto/dirb/sqlmap 深入扫描"
}

cmd_full() {
    echo "🔥 [Full] 全量安全扫描: $TARGET"
    cmd_nmap "$TARGET"
    cmd_whatweb "$TARGET"
    cmd_httpx "$TARGET"
    cmd_nikto "$TARGET"
    cmd_dirb "$TARGET"
    echo "⚠️ sqlmap和wpscan需指定具体URL，请单独调用"
}

case "$TOOL" in
    status)  cmd_status ;;
    nmap)    [ -z "$TARGET" ] && usage; cmd_nmap ;;
    httpx)   [ -z "$TARGET" ] && usage; cmd_httpx ;;
    nikto)   [ -z "$TARGET" ] && usage; cmd_nikto ;;
    whatweb) [ -z "$TARGET" ] && usage; cmd_whatweb ;;
    dirb)    [ -z "$TARGET" ] && usage; cmd_dirb ;;
    sqlmap)  [ -z "$TARGET" ] && usage; cmd_sqlmap ;;
    wpscan)  [ -z "$TARGET" ] && usage; cmd_wpscan ;;
    recon)   [ -z "$TARGET" ] && usage; cmd_recon ;;
    full)    [ -z "$TARGET" ] && usage; cmd_full ;;
    "")      usage ;;
    *)       echo "❌ 未知工具: $TOOL"; usage ;;
esac