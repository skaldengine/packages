import argparse
import sys

import forms
from check import folder
from content import Wrong, content_sum
from repository import Repository
from shelf import SHELVES, shelf


def register(repository, name, base=None):
    here = repository.shelf
    if name not in repository.names():
        raise Wrong(f"there is no {here.folder}/{name}")
    files = repository.files(name)
    wrong, m = folder(name, files, here.kind)
    if wrong:
        raise Wrong("\n       ".join(wrong))
    total, version = content_sum(files), m["version"]
    record = repository.records().get(name) or forms.Record(name, forms.OWNER)
    entry = record.get(version)
    if entry and entry.sum == total:
        return f"{name} {version} is in the registry already"
    if entry and base and name in base and base[name].get(version):
        raise Wrong(f"{name} {version} is on main with other files, raise version in package.toml")
    if entry:
        entry.sum = total
    else:
        record.versions.append(forms.Release(version, total))
        record.versions.sort(key=lambda r: forms.numbers(r.version), reverse=True)
    path = repository.root / here.registry / f"{name}.toml"
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(forms.record_text(record).encode())
    return f"{name} {version} is in {here.registry}/{name}.toml with the sum {total}"


def main():
    options = argparse.ArgumentParser(description="Write a version and its sum into the registry")
    options.add_argument("name")
    options.add_argument("--kind", default="package", choices=[s.kind for s in SHELVES])
    options.add_argument("--base", default="origin/main", help="versions that are there already never change")
    chosen = options.parse_args()
    repository = Repository(shelf=shelf(chosen.kind))
    try:
        print(register(repository, chosen.name, repository.records_at(chosen.base)))
    except Wrong as e:
        sys.exit(f"WRONG  {e}")


if __name__ == "__main__":
    main()
