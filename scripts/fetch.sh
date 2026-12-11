#!/usr/bin/env bash
set -uo pipefail
REPO="$1"; JOB="$2"
for n in $(curl -sS "https://api.github.com/repos/$REPO/releases/tags/$JOB" -H "User-Agent: shekoo-e2e" | jq -r '.assets[].name'); do
  curl -sSL -o "/downloads/$n" "https://github.com/$REPO/releases/download/$JOB/$n"
  echo "$n $(stat -c%s "/downloads/$n") bytes"
done
