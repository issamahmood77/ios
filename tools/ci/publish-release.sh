#!/bin/bash
# Puts the built IPA on the repository's GitHub Releases (Codemagic: GITHUB_TOKEN in the "github" variable group).
set -euo pipefail
[ -n "${GITHUB_TOKEN:-}" ] || { echo "no GITHUB_TOKEN: not published to GitHub Releases"; exit 0; }
REPO="${GH_REPO:-issamahmood77/ios}"; IPA=$(ls dist/*.ipa | head -1); SHA=$(git rev-parse --short=7 HEAD); TAG="ipa-$SHA"
API=https://api.github.com/repos/$REPO; H=(-H "Authorization: Bearer $GITHUB_TOKEN" -H "Accept: application/vnd.github+json")
ID=$(curl -fsS "${H[@]}" "$API/releases/tags/$TAG" 2>/dev/null | python3 -c 'import sys,json; print(json.load(sys.stdin)["id"])' || true)
[ -n "$ID" ] || ID=$(curl -fsS "${H[@]}" -X POST "$API/releases" -d "{\"tag_name\":\"$TAG\",\"target_commitish\":\"$(git rev-parse HEAD)\",\"name\":\"Stremio Origin ($SHA)\",\"body\":\"Unsigned IPA built on Codemagic from $SHA.\",\"prerelease\":true}" | python3 -c 'import sys,json; print(json.load(sys.stdin)["id"])')
curl -fsS "${H[@]}" -H "Content-Type: application/octet-stream" --data-binary @"$IPA" "https://uploads.github.com/repos/$REPO/releases/$ID/assets?name=$(basename "$IPA")" >/dev/null
echo "published: https://github.com/$REPO/releases/tag/$TAG"
