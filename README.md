# Packages for Skald

A package is a folder with things that several games can use: scripts, models, effects, whole scenes. This repository will hold the packages of the game engine [Skald](https://github.com/skaldengine/skald), and it builds the [list](https://skaldengine.github.io/packages/v1/index.json) that Skald will install them from.

**There is nothing to install yet.** No released Skald reads this list, and so far there is only a package for testing. How packages work today is in the [documentation of Skald](https://skaldengine.github.io/skald/docs/packages.html).

## How a package gets into the list

1. A pull request brings the files in `packages/<name>/`, and the version with a checksum in `registry/<name>.toml`.
2. The workflow `Check` looks at names, licence and checksum, and a Skald built from its newest source plays the example of every package. It has no secrets and may only read.
3. After the merge, the workflow `Release` packs the files into a release and puts the new list online.

A published version never changes. A broken one is marked as withdrawn, and games that already use it go on working.

| Folder | |
|---|---|
| `packages/<name>/` | The files of a package |
| `registry/<name>.toml` | Its versions, their checksums and the versions of Skald they were tried with |
| `tools/`, `tests/` | Checking, releasing, building the list. Python 3.11 or newer, nothing to install |

[AGENTS.md](AGENTS.md) says how to change or release a package, [docs/sum.md](docs/sum.md) how the checksum is made.

## Taking part

Packages by other people are not in the list yet. Mistakes and wishes are welcome as an [issue](https://github.com/skaldengine/packages/issues).

## License

[Apache License 2.0](LICENSE). A package can have another licence, it stands in its folder.
