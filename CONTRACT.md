# App <-> backend contract (Shekoo DJ)

Backend = this public repo. Nothing else runs anywhere.
`OWNER/REPO` is the repo. Token: one fine-grained PAT, **this repo only**,
permission **Contents: Read and write**. No Actions permission needed.

Base `https://api.github.com`
Headers on authenticated calls: `Authorization: Bearer <TOKEN>`,
`Accept: application/vnd.github+json`, `X-GitHub-Api-Version: 2022-11-28`,
`User-Agent: shekoo-dj`.

## 0. job id
Unique per song, e.g. `j1754880000a1b2` (lowercase alnum, no dashes needed,
<= 60 chars). It becomes the release tag, so it must never repeat.

## 1. Create a DRAFT release  (Contents: write)
POST /repos/OWNER/REPO/releases
{"tag_name":"<job>","name":"<job>","draft":true,"prerelease":false,
 "target_commitish":"main",
 "body":"{\"status\":\"queued\",\"model\":\"UVR-MDX-NET-Inst_HQ_5.onnx\",\"fmt\":\"MP3\"}"}
-> 201. Keep `id` and `upload_url`.
`body` is JSON as a string: `model` optional (default UVR-MDX-NET-Inst_HQ_5.onnx),
`fmt` optional (MP3, WAV or FLAC).

## 2. Upload the song  (Contents: write)
POST <upload_url without {?name,label}>?name=input.mp3
Authorization + `Content-Type: application/octet-stream`, raw bytes, no base64.
-> 201 {"state":"uploaded"}. Up to 2 GB; keep the app <= 100 MB.

## 3. Publish it - this is what starts the job  (Contents: write)
PATCH /repos/OWNER/REPO/releases/<id>   {"draft":false}
-> 200. Publishing fires the workflow (event: release published).
No separate "start" call, and no Actions scope on the token.

## 4. Poll (no token needed - public repo)
GET /repos/OWNER/REPO/releases/tags/<job>
Every 10-15 s. Read `body` (a JSON string) and `assets[]`:
  body.status: queued -> running -> done | error
  done  => assets contain `vocals.*` and `instrumental.*`
  error => body.message has a short reason; stop and show it
Give up at 20 min. First run of the day is slow (cold install + model download);
later runs reuse the Actions caches.

## 5. Download the stems (no token needed)
https://github.com/OWNER/REPO/releases/download/<job>/vocals.mp3
https://github.com/OWNER/REPO/releases/download/<job>/instrumental.mp3
(extension follows `fmt`; also in `assets[].browser_download_url`)

## 6. Cleanup (optional, Contents: write)
DELETE /repos/OWNER/REPO/releases/<id>
Each job leaves ~40 MB in the repo's release storage; deleting keeps it small.

## Why this shape
- One token, one permission. A leaked token can only touch this repo.
- Results are public assets, so the download needs no credentials at all.
- Draft-then-publish removes the race where a run starts before the song is up.
- GitHub blocks workflow runs triggered by its own GITHUB_TOKEN, which is why the
  app must publish with the PAT (the reference script does).
