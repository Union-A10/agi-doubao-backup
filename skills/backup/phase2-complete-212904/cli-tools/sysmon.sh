#!/bin/bash
case "$1" in
    status)
        echo "=== 系统状态 ==="
        echo "CPU: $(top -bn1 | grep "Cpu(s)" | awk '{print $2}' | cut -d'%' -f1)%"
        echo "内存: $(free -h | awk '/^Mem:/ {print $3 "/" $2}')"
        echo "磁盘: $(df -h / | awk 'NR==2 {print $3 "/" $2 " (" $5 ")"}')"
        echo "负载: $(uptime | awk -F'load average:' '{print $2}')"
        ;;
    top)
        ps aux --sort=-%cpu | head -10
        ;;
    *)
        echo "用法: $0 status|top"
        ;;
esac
