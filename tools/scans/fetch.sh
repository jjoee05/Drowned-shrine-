#!/bin/bash
# Fetches the CC0 scans that tools/scans/sheets.py and tools/scans/meshes.mjs bake from, into /tmp/src. Owner: ground chat. Usage: tools/scans/fetch.sh
# They are Poly Haven scans (CC0) from the copies at github.com/zuujis-cc0. Only the files named here are downloaded.
HERE="$(dirname "$(readlink -f "$0")")"; set -e; mkdir -p /tmp/cc0 /tmp/src; cd /tmp/cc0
while read -r repo name res; do
  [ -z "$repo" ] && continue
  d=polyhaven-$repo
  [ -d $d ] || { git -c gc.auto=0 -c maintenance.auto=false clone -q --filter=blob:none --no-checkout --depth 1 https://github.com/zuujis-cc0/$d; git -C $d config gc.auto 0; git -C $d config maintenance.auto false; }
  git -C $d ls-tree -r --name-only HEAD | grep "^$name/$res/" | while read -r f; do mkdir -p "/tmp/src/$(dirname "$f")"; [ -s "/tmp/src/$f" ] || git -C $d show "HEAD:$f" > "/tmp/src/$f"; done
done < "$HERE/list.txt"
