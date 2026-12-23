#!/usr/bin/env bash
# packages.sh <site-dir>: <site-dir> holds pool/ and hosted.txt (from collect.sh). Writes the Packages files, which list every
# release, then deletes the .deb files that are not in hosted.txt: GitHub Pages stores only the newest ones (1 GB site limit), and
# https://apt.babyzzz.app redirects every .deb to its GitHub release, so apt can install any listed version from there.
set -euo pipefail
cd "$1"
for a in amd64 arm64; do
  d="dists/stable/main/binary-$a"; mkdir -p "$d"
  apt-ftparchive --arch "$a" packages pool > "$d/Packages"
  gzip -9nk "$d/Packages"
  xz -9ek "$d/Packages"
done
find pool -name '*.deb' | while read -r f; do grep -qxF "$f" hosted.txt || rm "$f"; done
while read -r f; do [ -f "$f" ] || { echo "$f is in hosted.txt but not in the pool" >&2; exit 1; }; done < hosted.txt
rm hosted.txt
