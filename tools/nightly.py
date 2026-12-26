import sys

import listing
from content import Wrong
from release import pending, released
from releases import Releases, load
from repository import Repository
from shelf import SHELVES, SITE


def verify(repository, source, live, publishing):
    releases = source.all()
    return "\n".join(verify_shelf(repository.on(shelf), source, releases, live, publishing) for shelf in SHELVES)


def verify_shelf(repository, source, releases, live, publishing):
    shelf, records = repository.shelf, repository.records()
    waiting = [shelf.tag(name, entry.version) for name, entry in pending(records, releases, shelf)]
    if publishing and waiting:
        raise Wrong(f"in the registry, but not released: {', '.join(waiting)}")
    archives = released(records, releases, source, shelf)
    index = listing.listing(records, archives, shelf)
    if live(f"{SITE}/{shelf.list}").decode() != listing.text(index):
        raise Wrong(f"{shelf.list} on the website is not the one of the registry, start the workflow release again")
    for example in index["packages"]:
        if "picture" in example and not live(example["picture"]).startswith(b"\xff\xd8"):
            raise Wrong(f"{example['picture']} is no picture, start the workflow release again")
    return f"{len(archives)} archives and {shelf.list} are as the registry says"


def main():
    try:
        print(verify(Repository(), Releases(), load, sys.argv[1:] == ["--publish"]))
    except Wrong as e:
        sys.exit(f"WRONG  {e}")


if __name__ == "__main__":
    main()
