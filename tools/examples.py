import argparse
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor

import forms
from content import Wrong
from repository import ROOT, Repository

SKALD = ROOT / "engine/skald"
LONGEST = 900


def skald(root, *args):
    try:
        done = subprocess.run(
            [str(SKALD), *args], cwd=root, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=LONGEST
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
    before = repository.records_at(base) if base else {}
    records = repository.records()
    chosen, lines, found = [], [], []
    for name in repository.packages():
        m = forms.manifest(repository.files(name).get("package.toml", b"").decode("utf-8", "replace"))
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


def play(repository, version, base=None, run=skald):
    chosen, lines, found = suits(repository, version, base)
    with ThreadPoolExecutor(2) as pool:
        done = list(pool.map(lambda name: run(repository.root, "package", "check", name), chosen))
    for name, (good, said) in zip(chosen, done):
        lines.append(f"{name}\n{said}\n")
        if not good:
            found.append(f"{name}: the example does not run, see above")
    return found, lines


def main():
    options = argparse.ArgumentParser(description="Check every package with Skald and let its bots play its example")
    options.add_argument("--base", help="commit to compare with: a version that is new since then has to be tried")
    chosen = options.parse_args()
    try:
        good, said = skald(ROOT, "--version")
        if not good:
            raise Wrong(said)
        found, lines = play(Repository(), number(said), chosen.base)
    except (Wrong, OSError) as e:
        found, lines = [str(e)], []
    print("\n".join(lines))
    print("\n".join(f"WRONG  {f}" for f in found) if found else "all fine")
    sys.exit(bool(found))


if __name__ == "__main__":
    main()
