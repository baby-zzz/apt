# Baby Zzz's APT repository

Signed APT repository for the packages Baby Zzz's servers run, served at **https://apt.babyzzz.app/**.

Made by [Baby Zzz's](https://babyzzz.app), a baby monitor app. Why we package these ourselves: [Security fixes, straight from the source](https://babyzzz.app/blog/security-fixes-from-the-source).

| Package | From | What |
|---|---|---|
| `nodejs` | https://github.com/baby-zzz/nodejs-deb | official Node.js 22.x binaries (npm, npx, corepack), signature-verified |
| `ffmpeg-babyzzz` | https://github.com/baby-zzz/ffmpeg-deb | minimal static LGPL ffmpeg/ffprobe built from signature-verified source (`Provides/Conflicts/Replaces: ffmpeg`) |
| `keycloak` | https://github.com/baby-zzz/keycloak-deb | official Keycloak 26.8.x release (`Architecture: all`, installs `/opt/keycloak`, never builds or starts Keycloak; **hold it back from unattended upgrades**, see that repository's README) |
| `prometheus` | https://github.com/baby-zzz/prometheus-deb | official Prometheus 3.13.x (LTS) binaries, `amd64` and `arm64`, checksum and GitHub release attestation verified; restarts a running Prometheus on upgrade |

Suite `stable`, component `main`, architectures `amd64` and `arm64`. Every released version stays installable, so a host can downgrade with `apt-get install nodejs=<version>`.

## Signing key

`Baby Zzz's APT Repository <apt@babyzzz.app>`, ed25519, created 2026-12-21, expires 2028-12-20.

Fingerprint: **`AC49 0EE9 3076 5B46 1DBD  4C57 271C 00CE 2525 55EA`** (`AC490EE930765B461DBD4C57271C00CE252555EA`)

Files: [`baby-zzz-apt.gpg`](https://apt.babyzzz.app/baby-zzz-apt.gpg) (binary, for `Signed-By`), [`baby-zzz-apt.asc`](https://apt.babyzzz.app/baby-zzz-apt.asc) (armored).

## Use it on a host

```
sudo install -d -m 0755 /etc/apt/keyrings
curl -fsSL https://apt.babyzzz.app/baby-zzz-apt.gpg | sudo tee /etc/apt/keyrings/baby-zzz-apt.gpg >/dev/null
gpg --show-keys --with-fingerprint /etc/apt/keyrings/baby-zzz-apt.gpg     # must show the fingerprint above
```

`/etc/apt/sources.list.d/baby-zzz.sources`:

```
Types: deb
URIs: https://apt.babyzzz.app
Suites: stable
Components: main
Architectures: amd64
Signed-By: /etc/apt/keyrings/baby-zzz-apt.gpg
```

(Use `arm64` on ARM hosts.) `/etc/apt/preferences.d/baby-zzz`, so our `nodejs` wins over Ubuntu's and nothing else is taken from this repository:

```
Package: nodejs ffmpeg-babyzzz
Pin: origin apt.babyzzz.app
Pin-Priority: 1001

Package: *
Pin: origin apt.babyzzz.app
Pin-Priority: -1
```

For unattended-upgrades (`Allowed-Origins`; only if the owner decides these packages may update unattended):

```
"origin=baby-zzz-apt,codename=stable";
```

Then `apt-get update && apt-get install nodejs ffmpeg-babyzzz`. On a host that runs Prometheus, add `prometheus` to the first stanza's `Package:` line; without that it is refused like every other package of this repository.

## How it is built

- The package repositories check upstream daily (ffmpeg.org releases at 01:17 UTC, nodejs.org at 01:41 UTC), verify the upstream signature with a key pinned in the repository, build and test the packages, and publish a GitHub release with the `.deb` files and `SHA256SUMS`. They hold no secrets.
- Workflow `publish` here (every 6 hours, on a push to main, on `repository_dispatch` `package-released`, or by hand) downloads every release, **checks every `.deb` against the release's `SHA256SUMS`** (and its package name and architecture), compares the result with the published `manifest.txt` and, only if it changed, builds the index with `apt-ftparchive`, signs `InRelease` and `Release.gpg` and deploys Pages. The index lists every release; Pages stores only the newest `.deb` files (its limit is 1 GB). https://apt.babyzzz.app redirects `.deb` requests to the packages' GitHub releases and everything else to Pages, so older versions install only through that address. Three jobs: `collect` (no secrets), `sign` (the only job that sees the Actions secret `APT_SIGNING_KEY`, only in the key-import step) and `deploy` (Pages). All actions are pinned to commit SHAs.
- A package repo cannot start this workflow with the default token; the 6-hourly schedule is the trigger. To make it immediate, the package repos would need a fine-grained token (Contents: write on this repository) to send `repository_dispatch`; not set up.

## Licences

- ffmpeg-babyzzz: FFmpeg built **without** `--enable-gpl` and `--enable-nonfree`: **LGPL 2.1 or later**, statically linked with zlib and glibc. The corresponding source (the verified upstream tarball and its `.asc`) is attached to every release of https://github.com/baby-zzz/ffmpeg-deb, e.g. https://github.com/baby-zzz/ffmpeg-deb/releases, and is on https://ffmpeg.org/releases/. The build script is in that repository.
- prometheus: **Apache License 2.0** (`/usr/share/doc/prometheus/copyright`); source https://github.com/prometheus/prometheus.
- nodejs: **MIT** (bundled components under their own licences, see `/usr/share/doc/nodejs/copyright`); source https://github.com/nodejs/node.
- The scripts in these repositories: MIT.
