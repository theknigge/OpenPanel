#!/usr/bin/env bash
# merges upstream OpenPanel into a sync branch and drops again what this fork removed
# prints status=uptodate|merged|conflict (also to $GITHUB_OUTPUT), exit 0 unless the merge can't be done
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

UP_URL=${UPSTREAM_URL:-https://github.com/stefanpejcic/OpenPanel.git}
UP_REF=${UPSTREAM_REF:-main}
BASE_REF=${BASE_REF:-origin/main}
SYNC=${SYNC_BRANCH:-upstream-sync}

out() { echo "$1"; [ -n "${GITHUB_OUTPUT:-}" ] && echo "$1" >> "$GITHUB_OUTPUT"; return 0; }

git remote get-url upstream >/dev/null 2>&1 || git remote add upstream "$UP_URL"
git fetch -q upstream "$UP_REF"
UP_SHA=$(git rev-parse FETCH_HEAD)
SHORT=$(git rev-parse --short "$UP_SHA")

behind=$(git rev-list --count "$BASE_REF..$UP_SHA")
if [ "$behind" -eq 0 ]; then out "status=uptodate"; exit 0; fi

git checkout -q -B "$SYNC" "$BASE_REF"
git merge --no-ff --no-commit "$UP_SHA" >/tmp/sync-merge.log 2>&1 || true

# what the fork deleted stays deleted, also files upstream added there
while IFS= read -r p; do
  p=${p%$'\r'}
  case "$p" in ''|'#'*) continue ;; esac
  git rm -r -q -f --ignore-unmatch -- "$p" >/dev/null 2>&1 || true
done < .github/fork-removed-paths.txt

# the fork keeps its own workflows, upstream ones need secrets and services that are not here
git rm -r -q -f --ignore-unmatch -- .github/workflows >/dev/null 2>&1 || true
git checkout HEAD -- .github/workflows

conflicts=$(git diff --name-only --diff-filter=U || true)
if [ -n "$conflicts" ]; then
  git merge --abort
  out "status=conflict"
  { echo "conflicts<<EOF"; echo "$conflicts"; echo "EOF"; } >> "${GITHUB_OUTPUT:-/dev/null}"
  echo "$conflicts"
  exit 0
fi

git commit -q -m "Merge upstream OpenPanel $SHORT ($behind commits)"
out "status=merged"
out "behind=$behind"
out "upstream_sha=$SHORT"
