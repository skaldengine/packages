#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
wanted=$(cat tools/engine.txt)

sudo apt-get update -qq
sudo apt-get install -y -qq --no-install-recommends build-essential pkg-config libasound2-dev libudev-dev >/dev/null
if [ "$(cat engine/COMMIT 2>/dev/null)" = "$wanted" ]; then
    engine/skald --version
    exit
fi

source=$(mktemp -d)
trap 'rm -rf "$source"' EXIT
git init -q "$source"
git -C "$source" fetch -q --depth 1 https://github.com/skaldengine/skald "$wanted"
git -C "$source" checkout -q FETCH_HEAD
rustup toolchain install stable --profile minimal
(cd "$source" && cargo +stable build --locked --profile fast -p skald-cli)
rm -rf engine
mkdir engine
cp -r "$source/target/fast/skald" "$source/shaders" "$source/assets" "$source/LICENSE" engine/
echo "$wanted" > engine/COMMIT
engine/skald --version
