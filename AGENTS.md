# Notes for working on the packages and examples

Everything here is public. English names and texts, no comments in new code, no file over 300 lines, no line over 120 characters.

## Release a version

```sh
# change packages/lamp/, raise version in package.toml, add '## 1.1.0' to CHANGELOG.md
python tools/register.py lamp                # writes version and sum into registry/lamp.toml
python tools/check.py --base origin/main     # what the pull request checks
python -m unittest discover -s tests         # only after changes to tools/ or workflows
```

Then open a pull request. It also lets Skald check every package alone and the bots play its example. Merge it only after a yes, see [A merge publishes for good](#a-merge-publishes-for-good). After the merge the workflow `Release` does the rest. If it breaks off, start it again, it continues.

- A package needs `package.toml` with `format = 2`, `README.md`, `CHANGELOG.md` and `LICENSE`, and an example in `scenes/` with a bot.
- A package that uses the network says so: `uses = ["network"]` above `[needs]`.
- Whatever somebody else made is named in the README of the package with its licence.
- Once a version is in the registry on `main`, its files and its sum never change. Raise the version, also for a corrected README.
- To collect changes, raise the version and leave out `register.py` until the release.
- Raise the third number for a repair, the second for something new, the first when games have to change something. While the first is 0, the second counts like the first.
- Something is broken: write `withdrawn = "why, and which version to take"` below the `source` of that version. Something is malicious: `blocked = "why"`. Never delete a block.
- A version also works with a newer Skald: write `works = ["0.3", "0.4"]` below its `source`. This is allowed later too, it changes no file of the package.
- Names have `a-z 0-9 _`, are never given out twice and are none of those Windows keeps for itself, such as `con`, and not `skald`, `engine` or `game`.

## Examples

An example is a whole small game in `examples/<name>/`, fetched with `skald new mygame --example <name>`. It is released like a package, only with `--kind example`:

```sh
python tools/register.py puzzle --kind example   # writes into registry/examples/puzzle.toml
skald new try_puzzle --example ./examples/puzzle # a copy in games/, as others get it
```

- Besides the files of a package it has `game.toml` with a `title`, `picture.jpg` with 480 × 270 pixels, and a bot in `bots/` that plays the game to its end. `README.md` begins with `# ` and the title.
- `package.toml` says `kind = "example"`, and `[needs]` names only `skald`. Its packages are in `game.toml`, with versions that are in `registry/`.
- `engine` and `id` are not in `game.toml`, each copy gets its own.
- All models, pictures and sounds are finished files. `skald model`, `skald material` and `skald sound` make them, and so does `skald new` for what it knows.
- An example may be called like a package. The two have lists, folders in `registry/` and releases of their own: `racing-0.1.0` is the package, `example-racing-0.1.0` the example.

## The Skald that tries the packages

`tools/engine.txt` names one commit of [skald](https://github.com/skaldengine/skald). `tools/engine.sh` builds it into `engine/`, on GitHub it is kept for the next run. The first run with a new commit takes about a quarter of an hour, the others a minute or two. `tools/examples.py` then calls `skald package check` for every package: files, scripts, scenes, and the bots, without a graphics card. From every example it makes a new game in `games/`, and calls `skald check` and `skald test` there. A package that needs another Skald, and whose entry in `registry/` does not name this one under `works`, is left out, unless this version of it is new.

To raise it, write the commit from `main` of Skald into the file and open a pull request. If a package breaks with it, repair the package in the same one.

On your own computer it takes a Skald of that age: `skald package check lamp` in this folder. The empty `skald.toml` makes it a folder that Skald knows, with the packages in `packages/`.

The workflow `Full` of Skald plays all examples of this repository with every new state of the engine: `python tools/examples.py --examples --skald <program>`. If a branch of Skald changes something that an example has to follow, give the branch here the same name without `ci-` or `full-`, then `Full` takes the examples from it: `ci-new-doors` there, `new-doors` here.

## A merge publishes for good

The variable `PUBLISH` of this repository is `true` (*Settings, Secrets and variables, Actions, Variables*). After every merge `Release` releases each version in `registry/` that is neither withdrawn nor blocked and has no release yet. That cannot be taken back: the files of a released version stay as they are, and its number is used up. `test_package` is withdrawn, so it is never released.

Who may merge what adds a version:

- A pull request that adds a version to `registry/`, or takes `withdrawn` or `blocked` away from one that was never released, is merged only after the maintainer of Skald, or the agent who coordinates the work for them, has said yes to this very pull request. Green checks are not a yes, and neither is a yes to another one.
- If the files of the package change after the yes, ask again.
- Whoever wrote the package does not give the yes. So open the pull request, say what it would publish, and wait.
- To merge work that is not to be published yet, leave out `register.py`: without a block in `registry/` nothing is released.
- Afterwards look at the run of `Release`: it names what it has published.

*Immutable releases* in the settings has to stay on, `Release` refuses to list a release that can be changed. With another value of `PUBLISH` it runs dry: it publishes nothing and puts the archives and the list that would come out into the artifact `trial` of the run.

## The tools

| File in `tools/` | |
|---|---|
| `content.py` | Which files count, their names, the sum, packing and unpacking |
| `forms.py` | `package.toml` and `registry/*.toml` |
| `repository.py` | Folders and history of this repository |
| `check.py` | All rules of a pull request |
| `examples.py`, `engine.sh` | Lets Skald check the packages, make a game from every example, and play all of them |
| `game.py` | What an example has besides the files of a package |
| `shelf.py` | Where packages and examples have their files, versions, lists and releases |
| `register.py` | Writes a version into the registry, until `skald package publish` does it |
| `releases.py` | GitHub, through `gh` |
| `luau.py` | Reads scripts as Luau does, to find out whether they use the network |
| `listing.py` | Builds the list: what a package brings and uses is read from its files |
| `release.py` | Releases what is missing, then builds the list from the released archives |
| `nightly.py` | Compares releases, registry and the list on the website |

`tests/files/rules.json` has names and scripts with the expected answer. The engine reads packages with its own code, `crates/skald-packages/src/contents.rs`, and has to give the same answers.

The forms of the files belong to the engine, `crates/skald-packages/src/{manifest,index}.rs`. The list may get new keys at any time. If a key changes its meaning, the list needs a new address with `v2/`.

## What is missing

- Nobody looks at the pictures: the examples run without a graphics card.
- Packages of others (`source = "https://…"`) are refused.
- Nobody fills in `works` by itself.
- Whether a package uses the network is read from its scripts and from the texts in `.toml` and `.talk` files. A name that is put together while the game runs (`"skald/" .. "net"`) is not found, and neither is a module of the engine that uses the network itself, such as `skald/match`.

A workflow that listens to pull requests gets no secrets and no right to write. Name foreign actions by commit.
