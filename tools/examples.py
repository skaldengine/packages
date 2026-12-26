import argparse
import shutil
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor
from functools import partial
from pathlib import Path

import forms
from content import Wrong
from repository import ROOT, Repository
from shelf import EXAMPLES, PACKAGES, SHELVES

SKALD = ROOT / "engine/skald"
LONGEST = 900


def skald(program, root, *args):
    try:
        done = subprocess.run(
            [str(program), *args], cwd=root, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=LONGEST
        )
    except subprocess.TimeoutExpired:
        return False, f"it was not done after {LONGEST} seconds"
    return done.returncode == 0, done.stdout.decode("utf-8", "replace").strip()


def number(said):
    word = said.split()[-1] if said.split() else ""
    if not forms.VERSION.fullmatch(word):
        raise Wrong(f"skald --version does not say a version, but '{said}'")
    return word


def suits(repository, version, base):
    kind = repository.shelf.kind
    before = repository.records_at(base) if base else {}
    records = repository.records()
    chosen, lines, found = [], [], []
    for name in repository.names():
        m = forms.manifest(repository.files(name).get("package.toml", b"").decode("utf-8", "replace"), kind)
        wish = m["needs"]["skald"]
        entry = records[name].get(m["version"]) if name in records else None
        works = entry.works if entry else []
        if any(forms.takes(w, version) for w in [wish, *works]):
            chosen.append(name)
            continue
        text = f"{name} {m['version']} needs Skald {wish}, this is {version}"
        released = name in before and before[name].get(m["version"])
        if base and not released:
            found.append(f"{text}. A new version has to be tried: change needs.skald or tools/engine.txt")
        else:
            lines.append(f"{text}, not tried")
    return chosen, lines, found


def package(root, name, run):
    return run(root, "package", "check", name)


def example(root, name, run):
    said, game = [], root / "games" / f"try_{name}"
    shutil.rmtree(game, ignore_errors=True)
    for step in [["new", game.name, "--example", f"./examples/{name}"], ["check"], ["test"]]:
        where = [] if step[0] == "new" else ["--game", game.name]
        good, words = run(root, *where, *step)
        said.append(f"{' '.join(step)}\n{words}")
        if not good:
            return False, "\n".join(said)
    shutil.rmtree(game, ignore_errors=True)
    return True, "\n".join(said)


def play(repository, version, base, run):
    done = [play_shelf(repository.on(shelf), version, base, run) for shelf in SHELVES]
    return [f for found, _ in done for f in found], [line for _, lines in done for line in lines]


def play_shelf(repository, version, base, run, every=False):
    chosen, lines, found = (repository.names(), [], []) if every else suits(repository, version, base)
    way = package if repository.shelf is PACKAGES else example
    with ThreadPoolExecutor(2) as pool:
        done = list(pool.map(lambda name: way(repository.root, name, run), chosen))
    for name, (good, said) in zip(chosen, done):
        lines.append(f"{name}\n{said}\n")
        if not good:
            found.append(f"{name}: the example does not run, see above")
    return found, lines


def main():
    options = argparse.ArgumentParser(description="Check all packages and examples with Skald and let their bots play")
    options.add_argument("--base", help="commit to compare with: a version that is new since then has to be tried")
    options.add_argument("--skald", type=Path, default=SKALD, help="the program")
    options.add_argument("--examples", action="store_true", help="only the examples, whatever Skald they need")
    chosen = options.parse_args()
    run = partial(skald, chosen.skald.resolve())
    try:
        good, said = run(ROOT, "--version")
        if not good:
            raise Wrong(said)
        if chosen.examples:
            found, lines = play_shelf(Repository(shelf=EXAMPLES), number(said), None, run, every=True)
        else:
            found, lines = play(Repository(), number(said), chosen.base, run)
    except (Wrong, OSError) as e:
        found, lines = [str(e)], []
    print("\n".join(lines))
    print("\n".join(f"WRONG  {f}" for f in found) if found else "all fine")
    sys.exit(bool(found))


if __name__ == "__main__":
    main()
