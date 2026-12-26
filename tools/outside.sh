#!/usr/bin/env bash
set -euo pipefail
at=$(mktemp -d)
cp -r engine "$at/engine"
skald=$at/engine/skald
mkdir "$at/games"
cd "$at/games"
export XDG_DATA_HOME=$at/user XDG_CACHE_HOME=$at/user HOME=$at/home
mkdir -p "$HOME"
play() { (cd "$1" && "$skald" check && "$skald" test); }
echo "== the public list"
"$skald" new --list > "$at/list.json"
python3 -c "import json,sys; a=json.load(open(sys.argv[1])); print(json.dumps({k: a.get(k) for k in ('examples', 'warnings')}, indent=1))" "$at/list.json"
echo "== loaded from the internet"
"$skald" new x --example puzzle
play x
export ALL_PROXY=http://127.0.0.1:9 HTTPS_PROXY=http://127.0.0.1:9 https_proxy=http://127.0.0.1:9 HTTP_PROXY=http://127.0.0.1:9
echo "== without a network, from the store"
"$skald" new again --example puzzle
play again
diff -r x again | head -20 || true
echo "== without a network and without a store"
export XDG_DATA_HOME=$at/other XDG_CACHE_HOME=$at/other
if "$skald" new never --example puzzle; then exit 1; fi
[ ! -e never ]
echo "== all as it should be"
