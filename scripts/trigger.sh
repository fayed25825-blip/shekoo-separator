#!/usr/bin/env bash
set -uo pipefail
REPO="$1"; TOKEN="$2"; SONG="$3"; MODEL="${4:-UVR-MDX-NET-Inst_HQ_5.onnx}"; FMT="${5:-MP3}"
API="https://api.github.com"
JOB="j$(date +%s)$(printf '%04x' $RANDOM)"
AUTH=(-H "Authorization: Bearer $TOKEN" -H "Accept: application/vnd.github+json" -H "X-GitHub-Api-Version: 2022-11-28" -H "User-Agent: shekoo-e2e")
R=$(curl -sS -X POST "$API/repos/$REPO/releases" "${AUTH[@]}" -d "{\"tag_name\":\"$JOB\",\"name\":\"$JOB\",\"draft\":true,\"prerelease\":false,\"target_commitish\":\"main\",\"body\":\"{\\\"status\\\":\\\"queued\\\",\\\"model\\\":\\\"$MODEL\\\",\\\"fmt\\\":\\\"$FMT\\\"}\"}")
RID=$(echo "$R" | jq -r '.id'); UP=$(echo "$R" | jq -r '.upload_url' | sed 's/{?name,label}//')
[ "$RID" = "null" ] && { echo "RELEASE_FAIL $R"; exit 1; }
CODE=$(curl -sS -o /tmp/up.json -w '%{http_code}' -X POST "$UP?name=input.${SONG##*.}" -H "Authorization: Bearer $TOKEN" -H "Content-Type: application/octet-stream" --data-binary "@$SONG")
echo "upload http=$CODE $(jq -r '.state // .message' /tmp/up.json)"
T0=$(date +%s)
CODE=$(curl -sS -o /tmp/pub.json -w '%{http_code}' -X PATCH "$API/repos/$REPO/releases/$RID" "${AUTH[@]}" -d '{"draft":false}')
echo "publish http=$CODE"
echo "JOB=$JOB RID=$RID T0=$T0"
