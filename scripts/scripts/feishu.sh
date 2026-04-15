#!/bin/bash
if [ -f /tmp/feishu_token.time ]; then
  age=$(( $(date +%%s) - $(cat /tmp/feishu_token.time) ))
