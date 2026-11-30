#!/bin/sh
# Path: .jj-hooks/pre-push.sh

cd "$(dirname "$0")/.." || exit 1

# 1. CI parity: every PR head needs at least one pending changeset anywhere in
# .changeset/, including development directly on the fork's main branch.
echo "🔍 Checking for a pending changeset (CI parity)..."
changeset_count=$(find .changeset -maxdepth 1 -name "*.md" ! -name "README.md" | wc -l | tr -d ' ')
if [ "$changeset_count" -eq 0 ]; then
  echo "🛑 HALT: No pending changeset found!"
  echo "CI requires at least one .changeset/*.md on non-bot PR heads."
  echo "Run 'bunx changeset' to generate release metadata before pushing."
  exit 1
fi
echo "✅ Pending changeset found ($changeset_count total)."

# 2. Stronger package-facing rule: when theme/ or root package.json changes,
# the pushed diff itself must add or modify a changeset.
echo "🔍 Checking for theme and package.json changes in this push..."
push_diff=$(jj --no-pager diff -r "remote_bookmarks(remote=origin)..@" --summary 2>/dev/null)

if echo "$push_diff" | grep -E '^(M|A|D|R) (theme/|package\.json)' >/dev/null 2>&1; then
  if ! echo "$push_diff" | grep -E '^(M|A) \.changeset/[^/]*\.md$' >/dev/null 2>&1; then
    echo "🛑 HALT: No changeset found in the pushed diff for theme/package.json changes!"
    echo "Run 'bunx changeset' and include the resulting file in this push."
    exit 1
  fi
  echo "✅ Changeset found in the pushed diff."
else
  echo "ℹ️ No theme or package.json changes detected in this push."
fi

# 3. Check for secrets using Betterleaks
if ! command -v betterleaks >/dev/null 2>&1; then
  echo "🛑 HALT: 'betterleaks' command not found in your PATH!"
  echo "Secrets scan is mandatory before pushing code. Please install Betterleaks (https://github.com/betterleaks/betterleaks) or add it to your PATH."
  exit 1
else
  echo "🔍 Running Betterleaks scanner..."
  if ! betterleaks detect -v; then
    echo "🛑 HALT: Secrets detected by Betterleaks!"
    exit 1
  fi
  echo "✅ No secrets detected."
fi

# 4. Proceed with native jj git push
echo "🚀 Pre-push checks passed. Forwarding to jj git push..."
jj git push "$@"
