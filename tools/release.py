import argparse
import hashlib
import shutil
import sys
from pathlib import Path

import listing
from check import changes
from content import Wrong, content_sum, pack, unpack
from game import PICTURE
from releases import Releases
from repository import ROOT, Repository
from shelf import EXAMPLES, PACKAGES, SHELVES, address


def entries(records, shelf=PACKAGES):
    return {shelf.tag(name, e.version): (name, e) for name, record in records.items() for e in record.versions}


def pending(records, releases, shelf=PACKAGES):
    found = []
    for t, (name, entry) in entries(records, shelf).items():
        if entry.usable and (t not in releases or releases[t].draft):
            found.append((name, entry))
    return found


def made(repository, name, entry):
    if name in repository.names():
        files = repository.files(name)
        if content_sum(files) == entry.sum:
            return files, repository.git("rev-parse", "HEAD").decode().strip()
    return repository.find(name, entry.sum)


def released(records, releases, source, shelf=PACKAGES):
    known, archives = entries(records, shelf), {}
    for t, release in releases.items():
        if release.draft or not shelf.has(t):
            continue
        if t not in known:
            raise Wrong(f"the release {t} is not in the registry, put its block back")
        name, entry = known[t]
        data = source.archive(release)
        digest = "sha256:" + hashlib.sha256(data).hexdigest()
        if len(data) != release.size or release.digest not in (None, digest):
            raise Wrong(f"{t}.zip did not arrive as GitHub describes it, start the run again")
        archives[name, entry.version] = listing.Archive(address(t), data)
    return archives


def write(folder, shelf, index, archives):
    file = folder / shelf.list
    file.parent.mkdir(parents=True, exist_ok=True)
    file.write_bytes(listing.text(index).encode())
    if shelf is EXAMPLES:
        pictures(folder, index, archives)


def pictures(folder, index, archives):
    for example in index["packages"]:
        name, version = example["name"], example["versions"][0]["version"]
        file = folder / EXAMPLES.picture(name, version)
        file.parent.mkdir(exist_ok=True)
        file.write_bytes(unpack(archives[name, version].data)[PICTURE])


def release(repository, source, out, publish):
    shutil.copytree(repository.root / "site", out / "site")
    releases, lines = source.all(), []
    for shelf in SHELVES:
        lines += release_shelf(repository.on(shelf), source, releases, out, publish)
    return lines


def release_shelf(repository, source, releases, out, publish):
    shelf, records = repository.shelf, repository.records()
    trial, lines = {}, []
    (out / "trial").mkdir(exist_ok=True)
    for name, entry in pending(records, releases, shelf):
        files, commit = made(repository, name, entry)
        t = shelf.tag(name, entry.version)
        archive = listing.Archive(address(t), pack(files))
        listing.opened(name, entry, archive, shelf.kind)
        file = out / "trial" / f"{t}.zip"
        file.write_bytes(archive.data)
        trial[name, entry.version] = archive
        if publish:
            notes = changes(files["CHANGELOG.md"].decode(), entry.version) or ""
            source.publish(t, f"{name} {entry.version}", file, notes, commit, t in releases)
        lines.append(f"{'published' if publish else 'would publish'} {t}, {len(archive.data)} bytes, from {commit}")
    if publish and trial:
        releases = source.all()
        left = [shelf.tag(name, entry.version) for name, entry in pending(records, releases, shelf)]
        if left:
            raise Wrong(f"GitHub does not show these releases yet, start the run again: {', '.join(left)}")
    archives = released(records, releases, source, shelf)
    index = listing.listing(records, archives, shelf)
    write(out / "site", shelf, index, archives)
    write(out / "trial", shelf, listing.listing(records, trial | archives, shelf), trial | archives)
    lines.append(f"{shelf.list} has {len(archives)} versions of {len(index['packages'])} {shelf.folder}")
    return lines


def main():
    options = argparse.ArgumentParser(description="Release what is in the registry and build the list")
    mode = options.add_mutually_exclusive_group(required=True)
    mode.add_argument("--dry", action="store_true", help="publish nothing, put archives and list into out/trial")
    mode.add_argument("--publish", action="store_true", help="publish for good, this cannot be taken back")
    options.add_argument("--out", type=Path, default=ROOT / "out")
    chosen = options.parse_args()
    if chosen.out.exists():
        sys.exit(f"{chosen.out} exists already, remove it first")
    try:
        print("\n".join(release(Repository(), Releases(), chosen.out, chosen.publish)))
    except Wrong as e:
        sys.exit(f"WRONG  {e}")


if __name__ == "__main__":
    main()
