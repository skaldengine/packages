import argparse
import re
import sys

import forms
import game
from content import Wrong, content_sum, problems
from listing import brings, uses
from repository import Repository
from shelf import PACKAGES, SHELVES



def how(shelf, name):
    return f"python tools/register.py {name}{'' if shelf is PACKAGES else ' --kind example'}"


def folder(name, files, kind="package"):
    found = problems(files)
    for needed in ["README.md", "CHANGELOG.md", "LICENSE"]:
        if needed not in files:
            found.append(f"{needed} is missing")
    if kind == "example":
        found += game.problems(files)
    if "package.toml" not in files:
        return found, None
    try:
        m = forms.manifest(files["package.toml"].decode("utf-8"), kind)
    except (Wrong, UnicodeDecodeError) as e:
        return [*found, f"package.toml: {e}"], None
    if m["name"] != name:
        found.append(f"package.toml: the name is '{m['name']}', but the folder is '{name}'")
    for name in uses(files):
        if name not in m.get("uses", []):
            found.append(f'package.toml: it uses the {name}, write uses = ["{name}"] above [needs]')
    log = files.get("CHANGELOG.md", b"").decode("utf-8", "replace")
    if log and changes(log, m["version"]) is None:
        found.append(f"CHANGELOG.md has no part '## {m['version']}' that says what is new")
    return found, m


def changes(log, version):
    part = re.search(rf"^## {re.escape(version)}[ \t]*\r?$\n(.*?)(?=^## |\Z)", log, re.MULTILINE | re.DOTALL)
    text = part.group(1).strip() if part else ""
    return text or None


def against_registry(m, total, record, shelf):
    entry = record.get(m["version"]) if record else None
    if entry and entry.sum != total:
        return [
            f"the files do not have the sum that {shelf.registry}/{m['name']}.toml has for {m['version']}. "
            f"If this version is new, run {how(shelf, m['name'])} again. If it is on main already, "
            "raise the version first: a published version never changes"
        ]
    return []


def needs(wishes, released, records, manifests, fresh):
    found = []
    for name, wish in wishes.items():
        if name == "skald":
            continue
        entries = records[name].versions if name in records else []
        there = [r.version for r in entries if r.usable or not fresh]
        if not released and name in manifests:
            there.append(manifests[name]["version"])
        if not any(forms.takes(wish, version) for version in there):
            found.append(f"it needs {name} {wish}, which is not here")
    return found


def history(before, now, manifests, shelf):
    found = []
    for name, old in before.items():
        if name not in now:
            found.append(f"{shelf.registry}/{name}.toml is gone, a name is never given out again")
            continue
        for was in old.versions:
            entry = now[name].get(was.version)
            if entry is None:
                found.append(f"{name} {was.version} is gone from the registry, write withdrawn = \"why\" instead")
            elif (entry.sum, entry.source) != (was.sum, was.source):
                found.append(f"{name} {was.version} was changed. Raise the version, a published version never changes")
    for name, record in now.items():
        for entry in record.versions:
            known = name in before and before[name].get(entry.version)
            if not known and (name not in manifests or manifests[name]["version"] != entry.version):
                where = f"{shelf.folder}/{name}"
                found.append(f"{name} {entry.version} is new in the registry, but {where} is not this version")
    return found


def check(repository, base=None):
    done = [check_shelf(repository.on(shelf), base) for shelf in SHELVES]
    return [f for found, _ in done for f in found], [line for _, lines in done for line in lines]


def check_shelf(repository, base):
    shelf = repository.shelf
    found, lines, manifests, sums, wishes = [], [], {}, {}, {}
    records = repository.records()
    before = repository.records_at(base) if base else None
    for name in repository.names():
        try:
            files = repository.files(name)
        except Wrong as e:
            found.append(f"{shelf.folder}/{name}: {e}")
            continue
        wrong, m = folder(name, files, shelf.kind)
        found += [f"{shelf.folder}/{name}: {w}" for w in wrong]
        if not forms.valid_name(name) or m is None:
            continue
        manifests[name], sums[name] = m, content_sum(files)
        lines.append(described(m, files, records.get(name), shelf))
        try:
            wishes[name] = m["needs"] if shelf is PACKAGES else game.packages(files)
        except Wrong as e:
            wishes[name] = {}
            found.append(f"{shelf.folder}/{name}: {e}")
    shared, there = (records, manifests) if shelf is PACKAGES else packages(repository.on(PACKAGES))
    for name, m in manifests.items():
        fresh = before is not None and not (name in before and before[name].get(m["version"]))
        released = name in records and records[name].get(m["version"])
        wrong = against_registry(m, sums[name], records.get(name), shelf)
        wrong += needs(wishes[name], released, shared, there, fresh)
        found += [f"{shelf.folder}/{name}: {w}" for w in wrong]
    if before is not None:
        found += history(before, records, manifests, shelf)
    return found, lines


def packages(repository):
    manifests = {}
    for name in repository.names():
        try:
            manifests[name] = forms.manifest(repository.files(name).get("package.toml", b"").decode("utf-8"))
        except (Wrong, UnicodeDecodeError):
            continue
    return repository.records(), manifests


def described(m, files, record, shelf):
    has = ", ".join(f"{count} {kind}" for kind, count in brings(files).items() if count) or "nothing counted"
    size = sum(map(len, files.values())) / 1024
    there = record and record.get(m["version"])
    state = "in the registry" if there else f"not in the registry, see {how(shelf, m['name'])}"
    used = ", ".join(sorted({*uses(files), *m.get("uses", [])})) or "nothing special"
    name = m["name"] if shelf is PACKAGES else f"{shelf.kind} {m['name']}"
    return f"{name} {m['version']}: brings {has}, {size:.0f} KB. Uses {used}. Licence {m['licence']}. {state}"


def main():
    options = argparse.ArgumentParser(description="Check all packages, all examples and the registry")
    options.add_argument("--base", help="commit to compare with: what was in the registry there may not change")
    try:
        found, lines = check(Repository(), options.parse_args().base)
    except Wrong as e:
        found, lines = [str(e)], []
    print("\n".join(lines))
    print("\n".join(f"WRONG  {f}" for f in found) if found else "all fine")
    sys.exit(bool(found))


if __name__ == "__main__":
    main()
