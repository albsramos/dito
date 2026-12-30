#!/bin/bash
# Prints the CI run that already tested a commit and still has its finished app. Prints nothing if there is none.
# Usage: scripts/tested-run.sh <commit>. Needs GH_TOKEN and GITHUB_REPOSITORY.
set -euo pipefail
api="repos/$GITHUB_REPOSITORY/actions"
# Only pushes to this repository count. A pull request from someone else's copy never does.
runs="$(gh api "$api/workflows/ci.yml/runs?head_sha=$1&event=push&status=success" --jq '.workflow_runs[].id')"
for run in $runs; do
  apps="$(gh api "$api/runs/$run/artifacts" --jq '[.artifacts[] | select(.name == "Dito" and (.expired | not))] | length')"
  if [ "$apps" -gt 0 ]; then echo "$run"; exit; fi
done
