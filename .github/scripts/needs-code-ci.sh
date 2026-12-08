#!/usr/bin/env bash
# Decide whether a run needs the package CI (tests, wheels, hook checks).
#
# Writes `code=true|false` to $GITHUB_OUTPUT. Only pull requests that touch
# nothing but paths in SKIP_PREFIXES get `false`; every other event (push,
# tag, release) and every PR with any other change gets `true`.
#
# Expects GH_TOKEN, GITHUB_REPOSITORY, GITHUB_EVENT_NAME and PR_NUMBER.
set -euo pipefail

# Paths that cannot affect the package: .vibepod/ is the dev-container
# tooling, neither shipped in the wheels/sdist nor used by the tests.
SKIP_PREFIXES=(.vibepod/)

decide() {
  echo "code=$1" >>"$GITHUB_OUTPUT"
  echo "code=$1 ($2)"
}

if [ "$GITHUB_EVENT_NAME" != pull_request ]; then
  decide true "event $GITHUB_EVENT_NAME always runs full CI"
  exit 0
fi

files="$(gh api --paginate "repos/$GITHUB_REPOSITORY/pulls/$PR_NUMBER/files" --jq '.[].filename')"
if [ -z "$files" ]; then
  decide true "no changed files reported; not risking a skip"
  exit 0
fi

while IFS= read -r f; do
  skip=false
  for p in "${SKIP_PREFIXES[@]}"; do
    case "$f" in "$p"*) skip=true ;; esac
  done
  if [ "$skip" = false ]; then
    decide true "$f needs CI"
    exit 0
  fi
done <<<"$files"

decide false "only ${SKIP_PREFIXES[*]} changed"
