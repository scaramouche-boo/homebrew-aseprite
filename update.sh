#!/bin/bash
# This Source Code Form is subject to the terms of the Mozilla Public
# License, v. 2.0. If a copy of the MPL was not distributed with this
# file, You can obtain one at https://mozilla.org/MPL/2.0/.
#
# Points the formula at the newest stable Aseprite release, then prints what to run next.
set -euo pipefail
cd "$(dirname "$0")"
formula=Formula/aseprite.rb
api=https://api.github.com/repos/aseprite/aseprite/releases?per_page=100

# The token is only set in the GitHub job, where anonymous requests are often refused.
tag=$(curl -fsSL ${GITHUB_TOKEN:+-H "Authorization: Bearer $GITHUB_TOKEN"} "$api" | python3 -c '
import json, re, sys
# Go by the name: Aseprite does not always mark its betas as pre-releases.
stable = [r["tag_name"] for r in json.load(sys.stdin)
          if not r["prerelease"] and not r["draft"] and re.fullmatch(r"v\d+(\.\d+)+", r["tag_name"])]
print(max(stable, key=lambda tag: [int(n) for n in tag[1:].split(".")]))')
plain='^[A-Za-z0-9._-]+$'
[[ $tag =~ $plain ]] || { echo "Unexpected release name: $tag" >&2; exit 1; }
url="https://github.com/aseprite/aseprite/releases/download/$tag/Aseprite-$tag-Source.zip"
if grep -qF "$url" "$formula"; then echo "Already at $tag."; exit; fi

tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
echo "Downloading $tag..."
curl -fsSL -o "$tmp/source.zip" "$url"
skia=$(unzip -p "$tmp/source.zip" laf/misc/skia-tag.txt | tr -d '[:space:]')
[[ $skia =~ $plain ]] || { echo "Unexpected Skia name: $skia" >&2; exit 1; }
skia_url="https://github.com/aseprite/skia/releases/download/$skia/Skia-macOS-Release-arm64.zip"
curl -fsSL -o "$tmp/skia.zip" "$skia_url"

python3 - "$formula" "$url" "$tmp/source.zip" "$skia_url" "$tmp/skia.zip" <<'PY'
import hashlib, re, sys
path, *pairs = sys.argv[1:]
text = open(path).read()
new = iter([(pairs[0], pairs[1]), (pairs[2], pairs[3])])
def swap(match):
    url, file = next(new)
    return f'{match[1]}url "{url}"\n{match[1]}sha256 "{hashlib.sha256(open(file, "rb").read()).hexdigest()}"'
text, count = re.subn(r'^( +)url "[^"]+"\n +sha256 "[0-9a-f]{64}"', swap, text, flags=re.M)
assert count == 2, "the formula no longer looks as expected"
open(path, "w").write(text)
PY
echo "Formula now at $tag."
