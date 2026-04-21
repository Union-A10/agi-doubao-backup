#!/bin/bash
# CodeBuddy副手 v1.0
case "$1" in
  models) echo "可用: glm-5.1,glm-5.0,glm-5.0-turbo,glm-4.7,minimax-m2.7,minimax-m2.5,kimi-k2.5,deepseek-v3-2-volc,hunyuan-2.0-thinking";;
  code|gen) shift; codebuddy --model "${CB_MODEL:-kimi-k2.5}" -p -y "$*";;
  help|*) echo "CodeBuddy副手 - 命令: code <prompt>, models";;
esac
