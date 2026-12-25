#!/usr/bin/env bash
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
skald=$root/engine/skald
sum=$(sed -n 's/^sum = "\(.*\)"/\1/p' "$root/registry/effects.toml")
store=$HOME/.cache/skald/packages
work=$(mktemp -d)
cd "$work"
run() {
    echo "\$ skald $*"
    "$skald" "$@"
}

test ! -e "$store"
run --version
run new trial --kind thirdperson
cd trial
run package search effects --all
run package show effects
if ! run package add effects; then
    echo "--- not without --untested, as long as works does not name this Skald"
    run package add effects --untested
fi
grep -A3 '^\[packages\]' game.toml
cat packages.lock
grep -qF "$sum" packages.lock
run package list
run package why effects

echo "--- a second computer: the shared folder is empty, only the lock is there"
find "$store" -maxdepth 3
chmod -R u+w "$store"
rm -rf "$store"
if run check > missing.txt 2>&1; then
    echo "the check does not notice that the package is missing"
    cat missing.txt
fi
run package fetch
run check
test -n "$(find "$store" -name slash_sword.toml)"
