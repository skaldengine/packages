#!/usr/bin/env bash
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
skald=$root/engine/skald
name=$1
kind=$2
store=$HOME/.cache/skald/packages
work=$(mktemp -d)
cd "$work"
run() {
    echo "\$ skald $*"
    "$skald" "$@" 2>&1 | grep -v "] Model "
}
refused() {
    echo "\$ skald $*   (has to be refused)"
    if "$skald" "$@" > refused.txt 2>&1; then
        cat refused.txt
        echo "that was not refused"
        exit 1
    fi
    tail -5 refused.txt
    rm refused.txt
}

run new trial --kind "$kind"
cd trial
cp -r . ../before
run package add "$name"
cat packages.lock
folder=$(find "$store" -maxdepth 1 -name "$name-*")
sum=$(sed -n 's/^sum = "\(.*\)"/\1/p' packages.lock)
curl -fsSL https://skaldengine.github.io/packages/v1/index.json | grep -F "$sum"

echo "--- play the package in this game"
if [ -e "$root/tools/try/$name.luau" ]; then
    cp "$root/tools/try/$name.luau" bots/of_package.luau
else
    sed 's#^-- scene: demo#-- scene: '"$name"'/demo#' "$folder/bots/demo.luau" > bots/of_package.luau
fi
head -2 bots/of_package.luau
run test of_package

if [ "$name" = platformer ]; then
    echo "--- the game itself runs on the package"
    grep -rl 'skald/platformer' scripts | xargs sed -i 's#require("skald/platformer")#require("@platformer")#'
    grep -rn '@platformer' scripts
fi
echo "--- the bots of the game play with the package"
run check
run test

echo "--- a second computer has only the lock"
chmod -R u+w "$store"
rm -rf "$store"
refused check
run package fetch
run check

if [ "$name" = platformer ]; then
    refused package remove "$name"
    cp -r ../before/scripts .
fi
rm bots/of_package.luau
echo "--- take it out again"
run package remove "$name"
ls -a
diff -r ../before . --exclude=cache --exclude=packages.lock && echo "the game is as before"
test ! -e packages.lock || cat packages.lock
rm -rf "$store"
run check
run test
