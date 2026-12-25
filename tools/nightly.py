import sys

import listing
from content import Wrong
from release import pending, released
from releases import Releases, load, tag
from repository import Repository

LIST = "https://skaldengine.github.io/packages/v1/index.json"


def verify(repository, source, live, publishing):
    records, releases = repository.records(), source.all()
    waiting = [tag(name, entry.version) for name, entry in pending(records, releases)]
    if publishing and waiting:
        raise Wrong(f"in the registry, but not released: {', '.join(waiting)}")
    archives = released(records, releases, source)
    index = listing.listing(records, archives, repository.works())
    if live.decode() != listing.text(index):
        raise Wrong("the list on the website is not the one of the registry, start the workflow release again")
    return f"{len(archives)} archives and the list are as the registry says"


def main():
    try:
        print(verify(Repository(), Releases(), load(LIST), sys.argv[1:] == ["--publish"]))
    except Wrong as e:
        sys.exit(f"WRONG  {e}")


if __name__ == "__main__":
    main()
