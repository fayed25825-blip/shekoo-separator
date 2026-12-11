#!/usr/bin/env bash
# One-time setup: create the public repo and push the workflow. Run by the agent, not the app.
# usage: provision.sh OWNER TOKEN [REPO]
set -euo pipefail
OWNER="$1"; TOKEN="$2"; REPO_NAME="${3:-shekoo-separator}"
API="https://api.github.com"
AUTH=(-H "Authorization: Bearer $TOKEN" -H "Accept: application/vnd.github+json" -H "X-GitHub-Api-Version: 2022-11-28" -H "User-Agent: shekoo-provision")

code=$(curl -sS -o /tmp/repo.json -w '%{http_code}' -X POST "$API/user/repos" "${AUTH[@]}" \
  -d "{\"name\":\"$REPO_NAME\",\"description\":\"Free 2-stem vocal separation for the Shekoo DJ app (GitHub Actions runner)\",\"private\":false,\"has_issues\":false,\"has_wiki\":false,\"auto_init\":true}")
echo "create repo http=$code $(jq -r '.full_name // .message' /tmp/repo.json)"
[ "$code" != "201" ] && [ "$code" != "422" ] && exit 1

cd "$(dirname "$0")/.."
rm -rf .git
git init -q -b main
git config user.email "shekoo@users.noreply.github.com"
git config user.name "shekoo"
git add -A
git commit -qm "separator workflow + contract"
git remote add origin "https://x-access-token:$TOKEN@github.com/$OWNER/$REPO_NAME.git"
git push -q -u origin main
echo "pushed to https://github.com/$OWNER/$REPO_NAME"
curl -sS "$API/repos/$OWNER/$REPO_NAME/actions/permissions" "${AUTH[@]}" | jq -c .
