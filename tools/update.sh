#!/usr/bin/env bash
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
skald=$root/engine/skald
cd "$(mktemp -d)"
"$skald" new trial --kind empty > /dev/null
cd trial
printf '\n[packages]\neffects = "0.1"\n' >> game.toml
cat > packages.lock <<'L'
format = 1

[[package]]
name = "effects"
version = "0.1.0"
from = "skald"
sum = "h1:8fda1aef24fd375b21eb71f5a234e7063176d4d924d64dd5e498bdb054c10b0f"
L
echo "--- a game that has 0.1.0 in its lock keeps it"
"$skald" package fetch
grep -q '"0.1.0"' packages.lock
echo "--- and gets 0.1.1 when it asks for it"
"$skald" package update
cat packages.lock
grep -q '"0.1.1"' packages.lock
"$skald" check 2>&1 | tail -1
