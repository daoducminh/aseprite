#!/usr/bin/env bash

# Synchronizes the fork with upstream Aseprite:
# 1. Checks out main branch
# 2. Pulls latest changes in main and new tags from upstream
# 3. Pushes updated main to origin
# 4. Pushes all tags to origin
# 5. Checks out release branch, rebases onto main, and force pushes it
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
cd "$REPO_ROOT"

if [ -n "$(git status --porcelain)" ]; then
  echo "Error: Working tree is not clean. Please commit or stash changes before running update.sh." >&2
  exit 1
fi

echo "==> Checking out main branch"
git fetch origin main
if git show-ref --verify --quiet refs/heads/main; then
  git checkout main
else
  git checkout --track -b main origin/main
fi

UPSTREAM_URL="https://github.com/aseprite/aseprite.git"
git remote add root "$UPSTREAM_URL" 2>/dev/null || git remote set-url root "$UPSTREAM_URL"

echo "==> Syncing main with upstream"
if command -v gh >/dev/null 2>&1 && gh repo sync --branch main; then
  git pull --ff-only origin main
else
  echo "==> GitHub CLI sync failed or is unavailable; pulling main from root"
  git pull root main
fi

echo "==> Fetching new tags from upstream"
git fetch --tags root

echo "==> Pushing main branch to origin"
git push origin main

echo "==> Pushing all tags to origin"
git push origin --tags

echo "==> Checking out release branch"
git checkout release

echo "==> Rebasing release from main"
git rebase main

echo "==> Force pushing release branch to origin"
git push --force origin release

echo "==> Update complete! Successfully pushed main, tags, and the rebased release branch."
