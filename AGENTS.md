# Notes for working on the packages

Everything here is public. English names and texts, no comments in new code, no file over 300 lines, no line over 120 characters.

## Release a version

```sh
# change packages/lamp/, raise version in package.toml, add '## 1.1.0' to CHANGELOG.md
python tools/register.py lamp                # writes version and sum into registry/lamp.toml
python tools/check.py --base origin/main     # what the pull request checks
python -m unittest discover -s tests         # only after changes to tools/ or workflows
```

Then open a pull request. After the merge the workflow `Release` does the rest. If it breaks off, start it again, it continues.

- A package needs `package.toml` with `format = 2`, `README.md`, `CHANGELOG.md` and `LICENSE`, and an example in `scenes/` with a bot.
- Once a version is in the registry on `main`, its files and its sum never change. Raise the version, also for a corrected README.
- To collect changes, raise the version and leave out `register.py` until the release.
- Raise the third number for a repair, the second for something new, the first when games have to change something. While the first is 0, the second counts like the first.
- Something is broken: write `withdrawn = "why, and which version to take"` below the `source` of that version. Something is malicious: `blocked = "why"`. Never delete a block.
- Names have `a-z 0-9 _` and are never given out twice.

## Nothing is published yet

`Release` runs dry until the variable `PUBLISH` of this repository is `true` (*Settings, Secrets and variables, Actions, Variables*). A dry run puts the archives and the list that would come out into the artifact `trial` of the run. The list on the website has only what is really released.

From then on every version in `registry/` is released with the next run, for good. So look into `trial` first. *Immutable releases* in the settings has to stay on, `Release` refuses to list a release that can be changed.

## The tools

| File in `tools/` | |
|---|---|
| `content.py` | Which files count, their names, the sum, packing and unpacking |
| `forms.py` | `package.toml` and `registry/*.toml` |
| `repository.py` | Folders and history of this repository |
| `check.py` | All rules of a pull request |
| `register.py` | Writes a version into the registry, until `skald package publish` does it |
| `releases.py` | GitHub, through `gh` |
| `listing.py` | Builds the list: what a package brings and uses is read from its files |
| `release.py` | Releases what is missing, then builds the list from the released archives |
| `nightly.py` | Compares releases, registry and the list on the website |

The forms of the files belong to the engine, `crates/skald-packages/src/{manifest,index}.rs`. The list may get new keys at any time. If a key changes its meaning, the list needs a new address with `v2/`.

## What is missing

- `skald package check` does not run here, because no released Skald reads `format = 2`, and none for Linux has this command. In a trial, Skald 0.2.1 checked the test package on a Windows runner of GitHub in seconds, with `format` and the keys that came with it taken out.
- Packages of others (`source = "https://…"`) and examples (`kind = "example"`) are refused or not known.
- Nobody fills `works.toml` by itself.

A workflow that listens to pull requests gets no secrets and no right to write. Name foreign actions by commit.
