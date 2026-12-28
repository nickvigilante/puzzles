#!/usr/bin/env bash
# Point the sgt-puzzles cask in the Homebrew tap at a published release.
# Usage: update-tap.sh [--dry-run] <version> <dmg-sha256>
#
# Writing to the tap needs GH_TOKEN (or a `gh auth login`) with contents write
# access to it. The commit goes through the GraphQL API because GitHub signs
# those commits, and the tap rejects unsigned ones.
set -euo pipefail

dry_run=0
if [[ "${1:-}" == "--dry-run" ]]; then
  dry_run=1
  shift
fi
version="${1:?usage: update-tap.sh [--dry-run] <version> <dmg-sha256>}"
sha256="${2:?usage: update-tap.sh [--dry-run] <version> <dmg-sha256>}"

if [[ ! "$version" =~ ^[0-9]+(\.[0-9]+)+$ ]]; then
  echo "error: unexpected version: $version" >&2
  exit 1
fi
if [[ ! "$sha256" =~ ^[0-9a-f]{64}$ ]]; then
  echo "error: not a SHA-256 digest: $sha256" >&2
  exit 1
fi

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TAP="${TAP:-nickvigilante/homebrew-tap}"
CASK_PATH="Casks/sgt-puzzles.rb"

cask=$(sed -E \
  -e "s/^(  version )\".*\"/\1\"$version\"/" \
  -e "s/^(  sha256 )\".*\"/\1\"$sha256\"/" \
  "$REPO_ROOT/$CASK_PATH")

if (( dry_run )); then
  printf '%s\n' "$cask"
  exit 0
fi

head_oid=$(gh api "repos/$TAP/git/ref/heads/main" --jq .object.sha)
current=$(gh api "repos/$TAP/contents/$CASK_PATH?ref=$head_oid" \
  -H 'Accept: application/vnd.github.raw' 2>/dev/null) || current=""
if [[ "$current" == "$cask" ]]; then
  echo "$TAP already has $version"
  exit 0
fi

contents=$(printf '%s\n' "$cask" | base64 | tr -d '\n')
gh api graphql \
  -f query='mutation($repo: String!, $head: GitObjectID!, $path: String!, $contents: Base64String!, $headline: String!) {
    createCommitOnBranch(input: {
      branch: { repositoryNameWithOwner: $repo, branchName: "main" }
      expectedHeadOid: $head
      message: { headline: $headline }
      fileChanges: { additions: [{ path: $path, contents: $contents }] }
    }) { commit { url } }
  }' \
  -f repo="$TAP" \
  -f head="$head_oid" \
  -f path="$CASK_PATH" \
  -f contents="$contents" \
  -f headline="sgt-puzzles $version" \
  --jq .data.createCommitOnBranch.commit.url
