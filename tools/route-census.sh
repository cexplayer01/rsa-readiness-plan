#!/usr/bin/env bash
# route-census.sh — full-depth route census for a static site tree.
# Probes every page file at every depth, in both URL forms (with and
# without trailing slash), plus every directory index. Run it on the
# host that serves the tree (it probes a local base URL, so results
# reflect the server's real routing, not a CDN's).
#
# Usage: ./route-census.sh <site_root_dir> <base_url>
#   e.g. ./route-census.sh /data/sites/mysite http://172.20.0.2
# Output: OK count, NOTE lines (redirects — often by design), ANOM lines
# (anything else: these are your defects).
set -u
ROOT=$1; BASE=$2
cd "$ROOT" || exit 1
find . -name '*.html' -not -path './_next/*' | sed 's|^\./||' | while read -r f; do
  case $f in 404.html|_not-found*) continue;; esac
  if [ "$(basename "$f")" = "index.html" ]; then
    r=$(dirname "$f"); [ "$r" = "." ] && continue
    code=$(curl -s -o /dev/null -w '%{http_code}' "$BASE/$r/")
    if   [ "$code" = "200" ]; then echo OK
    elif [ "$code" = "301" ]; then echo "NOTE dir /$r/ -> 301"
    else echo "ANOM dir /$r/ -> $code"; fi
  else
    n=${f%.html}
    for u in "/$n/" "/$n"; do
      code=$(curl -s -o /dev/null -w '%{http_code}' "$BASE$u")
      if   [ "$code" = "200" ]; then echo OK
      elif [ "$code" = "301" ]; then echo "NOTE page $u -> 301"
      else echo "ANOM page $u -> $code"; fi
    done
  fi
done | sort | uniq -c | sort -rn
