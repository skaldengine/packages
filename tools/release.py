import argparse
import hashlib
import shutil
import sys
from pathlib import Path

import listing
from check import changes
from content import Wrong, content_sum, pack
from releases import Releases, address, tag
from repository import ROOT, Repository


def entries(records):
    return {tag(name, e.version): (name, e) for name, record in records.items() for e in record.versions}


def pending(records, releases):
    found = []
    for t, (name, entry) in entries(records).items():
        if entry.usable and (t not in releases or releases[t].draft):
            found.append((name, entry))
    return found


def made(repository, name, entry):
    if name in repository.packages():
        files = repository.files(name)
        if content_sum(files) == entry.sum:
            return files, repository.git("rev-parse", "HEAD").decode().strip()
    return repository.find(name, entry.sum)


def released(records, releases, source):
    known, archives = entries(records), {}
    for t, release in releases.items():
        if release.draft:
            continue
        if t not in known:
            raise Wrong(f"the release {t} is not in the registry, put its block back")
        name, entry = known[t]
        data = source.archive(name, entry.version, release)
        digest = "sha256:" + hashlib.sha256(data).hexdigest()
        if len(data) != release.size or release.digest not in (None, digest):
            raise Wrong(f"{t}.zip did not arrive as GitHub describes it, start the run again")
        archives[name, entry.version] = listing.Archive(address(name, entry.version), data)
    return archives


def write(folder, index):
    (folder / "v1").mkdir(parents=True, exist_ok=True)
    (folder / "v1/index.json").write_bytes(listing.text(index).encode())


def release(repository, source, out, publish):
    records, works = repository.records(), repository.works()
    releases = source.all()
    trial, lines = {}, []
    (out / "trial").mkdir(parents=True)
    for name, entry in pending(records, releases):
        files, commit = made(repository, name, entry)
        t = tag(name, entry.version)
        archive = listing.Archive(address(name, entry.version), pack(files))
        listing.opened(name, entry, archive)
        file = out / "trial" / f"{t}.zip"
        file.write_bytes(archive.data)
        trial[name, entry.version] = archive
        if publish:
            notes = changes(files["CHANGELOG.md"].decode(), entry.version) or ""
            source.publish(name, entry.version, file, notes, commit, t in releases)
        lines.append(f"{'published' if publish else 'would publish'} {t}, {len(archive.data)} bytes, from {commit}")
    if publish and trial:
        releases = source.all()
        left = [tag(name, entry.version) for name, entry in pending(records, releases)]
        if left:
            raise Wrong(f"GitHub does not show these releases yet, start the run again: {', '.join(left)}")
    archives = released(records, releases, source)
    shutil.copytree(repository.root / "site", out / "site")
    index = listing.listing(records, archives, works)
    write(out / "site", index)
    write(out / "trial", listing.listing(records, trial | archives, works))
    lines.append(f"the list has {len(archives)} versions of {len(index['packages'])} packages")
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
