#!/usr/bin/env bash
# collect.sh <outdir>: downloads the .deb assets of every release of every source repository
# into <outdir>/pool/main/<prefix>/<package>/, checking each asset against the release's SHA256SUMS and its
# package name and architecture. Writes <outdir>/manifest.txt (sha256 and pool path of every package, sorted)
# and <outdir>/hosted.txt (pool paths of the newest KEEP_RELEASES releases, the only files GitHub Pages stores; packages.sh).
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/config.env"
out="$1"; mkdir -p "$out/pool/main" "$out/dl"; out=$(cd "$out" && pwd); : > "$out/hosted.txt"
for repo in $SOURCES; do
  keep=$KEEP_RELEASES
  for o in ${KEEP_OVERRIDES:-}; do [ "${o%%=*}" = "$repo" ] && keep=${o##*=}; done
  tags=$(gh api "repos/$repo/releases?per_page=100" --paginate --jq '.[]|select(.draft==false and .prerelease==false)|.tag_name')
  [ -n "$tags" ] || { echo "no releases in $repo" >&2; exit 1; }
  i=0
  for tag in $tags; do
    i=$((i + 1))
    d="$out/dl/$repo/$tag"; mkdir -p "$d"
    gh release download "$tag" -R "$repo" -p SHA256SUMS -p '*.deb' -D "$d" --clobber
    shopt -s nullglob; debs=("$d"/*.deb); shopt -u nullglob
    [ ${#debs[@]} -gt 0 ] || { echo "$repo $tag has no .deb" >&2; exit 1; }
    for f in "${debs[@]}"; do
      n=$(basename "$f")
      want=$(awk -v n="$n" '$2==n{print $1}' "$d/SHA256SUMS")
      [ -n "$want" ] || { echo "$n is not listed in $repo $tag SHA256SUMS" >&2; exit 1; }
      have=$(sha256sum "$f" | cut -d' ' -f1)
      [ "$want" = "$have" ] || { echo "sha256 mismatch for $n in $repo $tag" >&2; exit 1; }
      pkg=$(dpkg-deb -f "$f" Package); arch=$(dpkg-deb -f "$f" Architecture)
      case " $ALLOWED_PACKAGES " in *" $pkg "*) ;; *) echo "unexpected package $pkg in $n" >&2; exit 1;; esac
      case "$arch" in amd64|arm64|all) ;; *) echo "unexpected architecture $arch in $n" >&2; exit 1;; esac
      dest="$out/pool/main/${pkg:0:1}/$pkg"; mkdir -p "$dest"; mv "$f" "$dest/$n"
      if [ "$i" -le "$keep" ]; then echo "${dest#"$out"/}/$n" >> "$out/hosted.txt"; fi
      echo "ok  $repo $tag $n"
    done
  done
done
rm -rf "$out/dl"
(cd "$out" && find pool -name '*.deb' -print0 | sort -z | xargs -0 sha256sum | sort -k2) > "$out/manifest.txt"
cat "$out/manifest.txt"
