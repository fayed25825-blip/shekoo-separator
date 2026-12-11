#!/usr/bin/env bash
set -uo pipefail
REPO="$1"; JOB="$2"
S=$(curl -sS "https://api.github.com/repos/$REPO/releases/tags/$JOB" -H "Accept: application/vnd.github+json" -H "User-Agent: shekoo-e2e")
echo "body=$(echo "$S" | jq -r '.body' | tr -d '\n' | cut -c1-120) assets=$(echo "$S" | jq -r '[.assets[].name] | join(",")')"
