# shekoo-separator

Free 2-stem vocal separation for the Shekoo DJ Android app, on GitHub Actions.

A public repo, so Actions minutes are free and unlimited. No card, no paid plan,
no server of our own. The phone uploads a song to a release, publishes it, the
runner separates it with `audio-separator` (UVR MDX-Net), and the phone downloads
`vocals` + `instrumental` from the same release.

- `CONTRACT.md` - the exact HTTP calls the app implements
- `.github/workflows/separate.yml` - the runner job
- `scripts/e2e.sh` - reference implementation of the app side, with timings
- `scripts/provision.sh` - one-time repo setup

Cost: 0. A 3.5 minute stereo song takes a few minutes of runner time, mostly the
first-run install and model download; pip and models are cached after that.
