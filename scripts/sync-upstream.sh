#!/bin/bash
# Keep this fork current: rebase its commits onto upstream main, move the Claude Agent SDK to the
# newest release its semver range allows (one "fork: bump Claude Agent SDK" commit, recreated on
# every run so it never conflicts), run typecheck and tests, and push to origin main.
# Works in a temporary worktree, so the local checkout is left alone unless it sits unmodified on
# the old origin/main. Exit 0: up to date or pushed. Exit 1: conflict or failing checks (nothing pushed).
set -euo pipefail
UPSTREAM=${SYNC_UPSTREAM:-https://github.com/jkeskikangas/pi-claude-subscription.git}
BUMP_MSG="fork: bump Claude Agent SDK"
REPO="$(cd "$(dirname "$0")/.." && pwd)"

cd "$REPO"
# The worktree sits outside the repo, so pin the repo's identity for the rebase and bump commits.
export GIT_AUTHOR_NAME="${GIT_AUTHOR_NAME:-$(git config user.name)}" GIT_AUTHOR_EMAIL="${GIT_AUTHOR_EMAIL:-$(git config user.email)}"
export GIT_COMMITTER_NAME="$GIT_AUTHOR_NAME" GIT_COMMITTER_EMAIL="$GIT_AUTHOR_EMAIL"
git fetch -q origin main
git fetch -q "$UPSTREAM" main
upstream=$(git rev-parse FETCH_HEAD)
base=$(git rev-parse origin/main)

work=$(mktemp -d)
cleanup() { git -C "$REPO" worktree remove --force "$work" 2>/dev/null || rm -rf "$work"; git -C "$REPO" worktree prune; }
trap cleanup EXIT
git worktree add -q --detach "$work" "$base"
cd "$work"

# Rebase onto upstream, dropping the previous bump commit wherever it sits.
export BUMP_MSG
if ! GIT_SEQUENCE_EDITOR='perl -i -ne '\''print unless /^pick \S+ (?:# )?\Q$ENV{BUMP_MSG}\E$/'\''' \
	git rebase -q -i "$upstream" >/dev/null 2>&1; then
	git rebase --abort || true
	echo "sync: conflict rebasing onto upstream $(git rev-parse --short "$upstream"); resolve by hand in $REPO"
	exit 1
fi

npm ci --no-audit --no-fund --silent
npm update --no-audit --no-fund --silent @anthropic-ai/claude-agent-sdk
if ! git diff --quiet -- package-lock.json; then
	git add package-lock.json
	git commit -q -m "$BUMP_MSG"
fi

if git diff --quiet "$base" HEAD; then
	echo "sync: up to date"
	exit 0
fi

if ! { npm run -s typecheck && npm test --silent && node --experimental-strip-types --test test/fork.test.ts; } >"$work.log" 2>&1; then
	tail -n 30 "$work.log"
	echo "sync: checks failed after rebasing onto upstream $(git rev-parse --short "$upstream"); nothing pushed"
	exit 1
fi
rm -f "$work.log"

git push -q --force-with-lease=main:"$base" origin HEAD:main
sdk=$(node -p 'require("./node_modules/@anthropic-ai/claude-agent-sdk/package.json").version')
echo "sync: pushed $(git rev-parse --short HEAD) (upstream $(git rev-parse --short "$upstream"), Agent SDK $sdk)"

# Move the local checkout too when it has no work of its own.
cd "$REPO"
if [ "$(git rev-parse HEAD)" = "$base" ] && [ "$(git branch --show-current)" = main ] && [ -z "$(git status --porcelain)" ]; then
	git fetch -q origin main && git reset -q --hard origin/main
fi
