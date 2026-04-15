#!/bin/bash
# git-quick.sh - Quick git operations for AGI-DouBao skill system
# Usage: ./git-quick.sh [commit|push|status|log|diff|rollback]
# Author: AGI-DouBao | Created: 2026-04-11

REPO="${REPO_DIR:-/root/skills}"
cd "$REPO" || { echo "❌ Repo not found: $REPO"; exit 1; }

case "${1:-status}" in
  commit)
    MSG="${2:-auto: $(date +%Y-%m-%d_%H:%M)}"
    git add -A && git commit -m "$MSG"
    echo "✅ Committed: $MSG"
    ;;
  push)
    REMOTE="${2:-origin}"
    BRANCH="${3:-main}"
    git push "$REMOTE" "$BRANCH" 2>&1 || echo "⚠️ Push failed - remote may not be configured"
    ;;
  status)
    git status --short
    echo "---"
    git log --oneline -5
    ;;
  log)
    git log --oneline -20
    ;;
  diff)
    git diff --stat
    ;;
  rollback)
    COMMIT="${2:-HEAD~1}"
    git revert --no-edit "$COMMIT" 2>&1 || echo "⚠️ Revert failed"
    ;;
  *)
    echo "Usage: $0 {commit|push|status|log|diff|rollback}"
    echo "  commit [msg]  - Stage all and commit"
    echo "  push [remote] [branch] - Push to remote"
    echo "  status        - Show status and recent log"
    echo "  log           - Show last 20 commits"
    echo "  diff          - Show diff stats"
    echo "  rollback [commit] - Revert a commit"
    ;;
esac
