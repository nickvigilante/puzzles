#!/usr/bin/env bash
# Merge upstream's new commits into main.
# Usage: sync-upstream.sh [--dry-run] [--yes]
#
#   --dry-run  merge and build only; push nothing and change no settings
#   --yes      do not ask before changing repository settings
#
# Upstream's commits are unsigned and must keep their hashes, so this turns off
# the signed-commits ruleset and allows merge commits for as long as the merge
# takes. Both are restored on the way out, even if a step fails. It needs
# `gh auth login` as an administrator of the repository.
set -euo pipefail

REPO="${REPO:-nickvigilante/puzzles}"
RULESET_NAME="${RULESET_NAME:-signed-commits}"
UPSTREAM_URL="https://git.tartarus.org/simon/puzzles.git"

dry_run=0
assume_yes=0
for arg in "$@"; do
  case "$arg" in
    --dry-run) dry_run=1 ;;
    --yes) assume_yes=1 ;;
    *) echo "usage: sync-upstream.sh [--dry-run] [--yes]" >&2; exit 2 ;;
  esac
done

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
git -C "$REPO_ROOT" remote get-url upstream >/dev/null 2>&1 ||
  git -C "$REPO_ROOT" remote add upstream "$UPSTREAM_URL"
git -C "$REPO_ROOT" fetch --quiet origin
git -C "$REPO_ROOT" fetch --quiet upstream

new=$(git -C "$REPO_ROOT" rev-list --count origin/main..upstream/main)
if (( new == 0 )); then
  echo "Already up to date with upstream."
  exit 0
fi
echo "==> $new new upstream commits"
git -C "$REPO_ROOT" log --oneline origin/main..upstream/main

# Work in a throwaway worktree with no local branch, so that whatever is
# checked out here is left alone.
work=$(mktemp -d)/sync
ruleset_id=""
restore_ruleset=""
restore_merge_commits=""
keep_work=0
unmerged=""

cleanup() {
  local status=$?
  trap - EXIT INT TERM
  if [[ -n "$restore_ruleset" ]]; then
    gh api -X PUT "repos/$REPO/rulesets/$ruleset_id" \
      -f enforcement="$restore_ruleset" >/dev/null &&
      echo "==> Restored the $RULESET_NAME ruleset to $restore_ruleset" ||
      { echo "WARNING: re-enable the $RULESET_NAME ruleset by hand: https://github.com/$REPO/rules" >&2; status=1; }
  fi
  if [[ -n "$restore_merge_commits" ]]; then
    gh api -X PATCH "repos/$REPO" -F allow_merge_commit="$restore_merge_commits" >/dev/null &&
      echo "==> Restored allow_merge_commit to $restore_merge_commits" ||
      { echo "WARNING: turn merge commits off by hand: https://github.com/$REPO/settings" >&2; status=1; }
  fi
  if [[ -n "$unmerged" ]]; then
    echo "note: the $unmerged branch was pushed but not merged; close its pull request and delete it before retrying." >&2
  fi
  if (( keep_work )); then
    echo "The merge is in $work" >&2
    echo "When finished with it: git worktree remove --force $work" >&2
  elif [[ -d "$work" ]]; then
    git -C "$REPO_ROOT" worktree remove --force "$work" || true
  fi
  exit "$status"
}
trap cleanup EXIT
trap 'exit 130' INT TERM

git -C "$REPO_ROOT" worktree add --quiet --detach "$work" origin/main
if ! git -C "$work" merge --no-ff --no-edit -m "chore: merge upstream puzzles changes" upstream/main; then
  keep_work=1
  echo "error: the merge has conflicts, so nothing was pushed." >&2
  exit 1
fi

echo "==> Building the merged source"
"$work/build.sh"

if (( dry_run )); then
  echo "Dry run: the merge applies and builds. Nothing was pushed."
  exit 0
fi

if (( ! assume_yes )); then
  read -r -p "Turn off $RULESET_NAME briefly and merge into $REPO? [y/N] " answer
  [[ "$answer" == [yY] ]] || { echo "Stopped. Nothing was pushed."; exit 1; }
fi

ruleset_id=$(gh api "repos/$REPO/rulesets" --jq ".[] | select(.name == \"$RULESET_NAME\") | .id")
[[ -n "$ruleset_id" ]] || { echo "error: no ruleset named $RULESET_NAME" >&2; exit 1; }
enforcement=$(gh api "repos/$REPO/rulesets/$ruleset_id" --jq .enforcement)
merge_commits=$(gh api "repos/$REPO" --jq .allow_merge_commit)
branch="upstream-sync-$(date +%Y%m%d-%H%M%S)"
head=$(git -C "$work" rev-parse HEAD)

# Recorded before each change, so an interrupted request is still undone.
restore_ruleset="$enforcement"
gh api -X PUT "repos/$REPO/rulesets/$ruleset_id" -f enforcement=disabled >/dev/null
restore_merge_commits="$merge_commits"
gh api -X PATCH "repos/$REPO" -F allow_merge_commit=true >/dev/null

git -C "$work" push --quiet origin "HEAD:refs/heads/$branch"
unmerged="$branch"
pr=$(gh pr create -R "$REPO" --base main --head "$branch" \
  --title "chore: merge upstream puzzles changes" \
  --body "Merges $new upstream commits. Merge with a merge commit, not squash or rebase.")
# --admin, because the main ruleset lists only squash and rebase.
gh pr merge "$pr" --merge --admin --match-head-commit "$head"
unmerged=""
gh api -X DELETE "repos/$REPO/git/refs/heads/$branch" >/dev/null ||
  echo "note: delete the $branch branch by hand" >&2
echo "==> Merged: $pr"
echo "Run 'git pull' on main, then tag a release when ready."
