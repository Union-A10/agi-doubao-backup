#!/bin/bash
# OfficeCLI Skill 封装
# 用法: skill officecli "officecli 命令参数"
# 或直接调用: officecli [命令]

if [ -z "$1" ]; then
    echo "Usage: skill officecli [officecli 命令]"
    exit 1
fi

# 调用 OfficeCLI
/usr/local/bin/officecli "$@"
