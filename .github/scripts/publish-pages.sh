#!/usr/bin/env bash
set -euo pipefail

endpoint="repos/$GITHUB_REPOSITORY/pages/builds"
commit=$(git rev-parse HEAD)
latest=$(gh api "$endpoint/latest")
if [[ $(jq -r '.status' <<< "$latest") == 'built' && $(jq -r '.commit' <<< "$latest") == "$commit" ]]; then
  echo 'GitHub Pages already serves the current commit.' >> "$GITHUB_STEP_SUMMARY"
  exit 0
fi

gh api --method POST "$endpoint" > /dev/null
for attempt in {1..90}; do
  sleep 5
  latest=$(gh api "$endpoint/latest")
  if [[ $(jq -r '.commit' <<< "$latest") != "$commit" ]]; then
    continue
  fi
  case $(jq -r '.status' <<< "$latest") in
    built)
      echo 'Selected publications published successfully through main /docs.' >> "$GITHUB_STEP_SUMMARY"
      exit 0
      ;;
    errored)
      jq -r '.error.message // "GitHub Pages build failed"' <<< "$latest" >&2
      exit 1
      ;;
  esac
done
echo 'GitHub Pages did not confirm publication within 7.5 minutes; the next scheduled check will retry.' >&2
exit 1
