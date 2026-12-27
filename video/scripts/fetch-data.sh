#!/bin/sh
# Fetches what the video needs from the deployed gallery, which is main's CI render:
#   ../site/data/<id>/{controls,runtime}.json  for scripts/capture.mjs
#   public/loops/index.json, <id>.mp4 (animated) or <id>.png (static)  for the wall
set -eu
cd "$(dirname "$0")/.."
base=https://blshaders.khimani.dev/data
mkdir -p public/loops ../site/data
curl -sSf "$base/index.json" -o public/loops/index.json
cp public/loops/index.json ../site/data/index.json
jq -r '.shaders[] | "\(.id) \(.period != null)"' public/loops/index.json | while read -r id animated; do
  mkdir -p "../site/data/$id"
  for f in controls.json runtime.json; do curl -sSf "$base/$id/$f" -o "../site/data/$id/$f"; done
  if [ "$animated" = true ]; then
    curl -sSf "$base/$id/loop.mp4" -o "public/loops/$id.mp4"
  else
    curl -sSf "$base/$id/still.png" -o "public/loops/$id.png"
  fi
done
echo "fetched $(jq '.shaders | length' public/loops/index.json) shaders"
