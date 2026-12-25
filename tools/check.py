import argparse
import re
import sys

import forms
from content import Wrong, content_sum, problems
from listing import brings, uses
from repository import Repository

HOW = "python tools/register.py"


def folder(name, files):
    found = problems(files)
    for needed in ["package.toml", "README.md", "CHANGELOG.md", "LICENSE"]:
        if needed not in files:
            found.append(f"{needed} is missing")
    if "package.toml" not in files:
        return found, None
    try:
        m = forms.manifest(files["package.toml"].decode("utf-8"))
    except (Wrong, UnicodeDecodeError) as e:
        return [*found, f"package.toml: {e}"], None
    if m["name"] != name:
        found.append(f"package.toml: the name is '{m['name']}', but the folder is '{name}'")
    log = files.get("CHANGELOG.md", b"").decode("utf-8", "replace")
    if log and changes(log, m["version"]) is None:
        found.append(f"CHANGELOG.md has no part '## {m['version']}' that says what is new")
    return found, m


def changes(log, version):
    part = re.search(rf"^## {re.escape(version)}[ \t]*\r?$\n(.*?)(?=^## |\Z)", log, re.MULTILINE | re.DOTALL)
    text = part.group(1).strip() if part else ""
    return text or None


def against_registry(m, total, record):
    entry = record.get(m["version"]) if record else None
    if entry and entry.sum != total:
        return [
            f"the files do not have the sum that registry/{m['name']}.toml has for {m['version']}. If this version is "
            f"new, run {HOW} {m['name']} again. If it is on main already, raise the version first: "
            "a published version never changes"
        ]
    return []


def needs(m, records, manifests, fresh):
    found = []
    released = m["name"] in records and records[m["name"]].get(m["version"])
    for name, wish in m["needs"].items():
        if name == "skald":
            continue
        entries = records[name].versions if name in records else []
        there = [r.version for r in entries if r.usable or not fresh]
        if not released and name in manifests:
            there.append(manifests[name]["version"])
        if not any(forms.takes(wish, version) for version in there):
            found.append(f"it needs {name} {wish}, which is not here")
    return found


def history(before, now, manifests):
    found = []
    for name, old in before.items():
        if name not in now:
            found.append(f"registry/{name}.toml is gone, a name is never given out again")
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
                found.append(f"{name} {entry.version} is new in the registry, but packages/{name} is not this version")
    return found


def works(table, records):
    found = []
    for name, versions in table.items():
        for version, wishes in versions.items() if isinstance(versions, dict) else [("", None)]:
            if name not in records or not records[name].get(version):
                found.append(f"works.toml names {name} {version}, which is not in the registry")
            good = isinstance(wishes, list) and all(isinstance(w, str) and forms.WISH.fullmatch(w) for w in wishes)
            if not good:
                found.append(f'works.toml: {name} {version} has to be a list of versions of Skald: ["0.3", "0.4"]')
    return found


def check(repository, base=None):
    found, lines, manifests, sums = [], [], {}, {}
    records = repository.records()
    before = repository.records_at(base) if base else None
    for name in repository.packages():
        try:
            files = repository.files(name)
        except Wrong as e:
            found.append(f"packages/{name}: {e}")
            continue
        wrong, m = folder(name, files)
        found += [f"packages/{name}: {w}" for w in wrong]
        if not forms.valid_name(name) or m is None:
            continue
        manifests[name], sums[name] = m, content_sum(files)
        lines.append(described(m, files, records.get(name)))
    for name, m in manifests.items():
        fresh = before is not None and not (name in before and before[name].get(m["version"]))
        wrong = against_registry(m, sums[name], records.get(name)) + needs(m, records, manifests, fresh)
        found += [f"packages/{name}: {w}" for w in wrong]
    if before is not None:
        found += history(before, records, manifests)
    found += works(repository.works(), records)
    return found, lines


def described(m, files, record):
    has = ", ".join(f"{count} {kind}" for kind, count in brings(files).items() if count) or "nothing counted"
    size = sum(map(len, files.values())) / 1024
    state = "in the registry" if record and record.get(m["version"]) else f"not in the registry, see {HOW} {m['name']}"
    used = ", ".join(uses(files)) or "nothing special"
    return f"{m['name']} {m['version']}: brings {has}, {size:.0f} KB. Uses {used}. Licence {m['licence']}. {state}"


def main():
    options = argparse.ArgumentParser(description="Check all packages, the registry and works.toml")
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
