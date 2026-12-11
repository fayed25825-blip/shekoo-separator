#!/usr/bin/env bash
# Reference implementation of the app-side flow. Proves the whole path and times it.
# usage: e2e.sh OWNER/REPO TOKEN SONG.mp3 [MODEL] [FMT]
set -uo pipefail
REPO="$1"; TOKEN="$2"; SONG="$3"; MODEL="${4:-UVR-MDX-NET-Inst_HQ_5.onnx}"; FMT="${5:-MP3}"
API="https://api.github.com"
JOB="j$(date +%s)$(printf '%04x' $RANDOM)"
AUTH=(-H "Authorization: Bearer $TOKEN" -H "Accept: application/vnd.github+json" -H "X-GitHub-Api-Version: 2022-11-28" -H "User-Agent: shekoo-e2e")
T0=$(date +%s)
log(){ printf '[%4ds] %s\n' "$(( $(date +%s) - T0 ))" "$*"; }

log "job=$JOB song=$SONG model=$MODEL fmt=$FMT"

# 1. draft release
R=$(curl -sS -X POST "$API/repos/$REPO/releases" "${AUTH[@]}" \
  -d "{\"tag_name\":\"$JOB\",\"name\":\"$JOB\",\"draft\":true,\"prerelease\":false,\"target_commitish\":\"main\",\"body\":\"{\\\"status\\\":\\\"queued\\\",\\\"model\\\":\\\"$MODEL\\\",\\\"fmt\\\":\\\"$FMT\\\"}\"}")
RID=$(echo "$R" | jq -r '.id'); UP=$(echo "$R" | jq -r '.upload_url' | sed 's/{?name,label}//')
[ "$RID" = "null" ] && { echo "release create failed: $R"; exit 1; }
log "release id=$RID"

# 2. upload song
CODE=$(curl -sS -o /tmp/up.json -w '%{http_code}' -X POST "$UP?name=input.${SONG##*.}" \
  -H "Authorization: Bearer $TOKEN" -H "Content-Type: application/octet-stream" --data-binary "@$SONG")
log "upload http=$CODE $(jq -r '.state // .message' /tmp/up.json)"
[ "$CODE" != "201" ] && { echo "upload failed"; exit 1; }

# 3. publish -> triggers the workflow
CODE=$(curl -sS -o /tmp/pub.json -w '%{http_code}' -X PATCH "$API/repos/$REPO/releases/$RID" "${AUTH[@]}" -d '{"draft":false}')
log "published http=$CODE"
TTRIG=$(date +%s)

# 4. poll
while :; do
  S=$(curl -sS "$API/repos/$REPO/releases/tags/$JOB" -H "Accept: application/vnd.github+json" -H "User-Agent: shekoo-e2e")
  ST=$(echo "$S" | jq -r '.body' | jq -r '.status? // "?"' 2>/dev/null)
  ASSETS=$(echo "$S" | jq -r '[.assets[].name] | join(",")')
  log "status=$ST assets=[$ASSETS]"
  echo "$ST" | grep -q '^done$' && break
  echo "$ST" | grep -q '^error' && { echo "FAILED"; exit 2; }
  [ $(( $(date +%s) - TTRIG )) -gt 1500 ] && { echo "timeout"; exit 3; }
  sleep 10
done

# 5. download (public URLs, no token - this is what the app does)
for n in $(echo "$S" | jq -r '.assets[].name'); do
  curl -sSL -o "/downloads/$n" "https://github.com/$REPO/releases/download/$JOB/$n"
  log "downloaded $n $(stat -c%s "/downloads/$n") bytes"
done
log "TOTAL trigger->stems-ready: $(( $(date +%s) - TTRIG ))s ; whole flow: $(( $(date +%s) - T0 ))s"
