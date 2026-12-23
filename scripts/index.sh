#!/usr/bin/env bash
# index.sh <site-dir>: <site-dir> holds pool/ (from collect.sh). Generates dists/stable (Packages, Release) and, when
# SIGN_FPR is set (a key in the current GNUPGHOME), InRelease and Release.gpg. Copies the static files of static/.
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
site="$1"; cd "$site"
suite=stable; comp=main; archs="amd64 arm64"
for a in $archs; do
  mkdir -p "dists/$suite/$comp/binary-$a"
  apt-ftparchive --arch "$a" packages pool > "dists/$suite/$comp/binary-$a/Packages"
  gzip -9nk "dists/$suite/$comp/binary-$a/Packages"
  xz -9ek "dists/$suite/$comp/binary-$a/Packages"
done
apt-ftparchive \
  -o APT::FTPArchive::Release::Origin="baby-zzz-apt" \
  -o APT::FTPArchive::Release::Label="Baby Zzz APT" \
  -o APT::FTPArchive::Release::Suite="$suite" \
  -o APT::FTPArchive::Release::Codename="$suite" \
  -o APT::FTPArchive::Release::Architectures="$archs" \
  -o APT::FTPArchive::Release::Components="$comp" \
  -o APT::FTPArchive::Release::Description="Baby Zzz's packages: ffmpeg-babyzzz, nodejs, keycloak and prometheus" \
  release "dists/$suite" > "dists/$suite/Release.new"
mv "dists/$suite/Release.new" "dists/$suite/Release"
if [ -n "${SIGN_FPR:-}" ]; then
  gpg --batch --yes --pinentry-mode loopback --passphrase '' -u "$SIGN_FPR" --clearsign -o "dists/$suite/InRelease" "dists/$suite/Release"
  gpg --batch --yes --pinentry-mode loopback --passphrase '' -u "$SIGN_FPR" --armor --detach-sign -o "dists/$suite/Release.gpg" "dists/$suite/Release"
fi
cp "$root"/static/* "$site"/
touch "$site/.nojekyll"
