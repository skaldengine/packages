import json
import re
import tomllib
from dataclasses import dataclass, field

from content import Wrong, is_device

OWNER = "skaldengine"
FORMAT = 2
NATIVE = {"cars", "climbing", "simulation"}
USES = {"network"}
NAME = re.compile(r"[a-z0-9_]+")
TAKEN = {"skald", "engine", "game"}
SUM = re.compile(r"h1:[0-9a-f]{64}")
NUMBER = r"(0|[1-9][0-9]{0,8})"
VERSION = re.compile(rf"{NUMBER}\.{NUMBER}\.{NUMBER}")
WISH = re.compile(rf"{NUMBER}(\.{NUMBER}){{0,2}}")
LICENCES = set(
    "0BSD Apache-2.0 BSD-2-Clause BSD-3-Clause BSL-1.0 CC-BY-4.0 CC0-1.0 ISC MIT MPL-2.0 OFL-1.1 Unlicense Zlib".split()
)
TEXTS = ["name", "version", "title", "about", "licence", "home", "kind"]
LISTS = ["authors", "tags", "native", "uses"]
RECORD = {"name", "owner", "version"}
BLOCK = {"version", "sum", "source", "works", "withdrawn", "blocked"}


@dataclass
class Release:
    version: str
    sum: str
    source: str = "official"
    works: list[str] = field(default_factory=list)
    withdrawn: str | None = None
    blocked: str | None = None

    @property
    def usable(self):
        return self.withdrawn is None and self.blocked is None


@dataclass
class Record:
    name: str
    owner: str
    versions: list[Release] = field(default_factory=list)

    def get(self, version):
        return next((r for r in self.versions if r.version == version), None)


def valid_name(name):
    return isinstance(name, str) and NAME.fullmatch(name) is not None and name not in TAKEN and not is_device(name)


def numbers(version):
    return tuple(int(n) for n in version.split("."))


def takes(wish, version):
    want, have = numbers(wish), numbers(version)
    fixed = 2 if want[0] == 0 and len(want) > 1 else 1
    want = (want + (0, 0))[:3]
    return want[:fixed] == have[:fixed] and have >= want


def table(text):
    try:
        return tomllib.loads(text)
    except tomllib.TOMLDecodeError as e:
        raise Wrong(f"this is not TOML: {e}") from e


def manifest(text, kind="package"):
    m = table(text)
    if m.get("format") != FORMAT:
        raise Wrong(f"write format = {FORMAT} at the top")
    unknown = sorted(set(m) - {"format", "needs", *TEXTS, *LISTS})
    if unknown:
        raise Wrong(f"unknown keys: {', '.join(unknown)}")
    if not all(isinstance(m.get(key, ""), str) for key in TEXTS):
        raise Wrong(f"these are texts: {', '.join(TEXTS)}")
    for key in LISTS:
        value = m.get(key, [])
        if not isinstance(value, list) or not all(isinstance(v, str) for v in value):
            raise Wrong(f"{key} is a list of texts")
    if not valid_name(m.get("name")):
        raise Wrong("name has only a-z, 0-9 and _, and is not 'skald', 'engine', 'game' or a name like 'con'")
    if not VERSION.fullmatch(m.get("version", "")):
        raise Wrong('version has three numbers: "1.2.0"')
    if m.get("kind", "package") != kind:
        only = "leave kind out, an example belongs into examples/"
        raise Wrong(only if kind == "package" else f'write kind = "{kind}"')
    for key in ["title", "about", "licence"]:
        if not m.get(key, "").strip():
            raise Wrong(f"{key} is missing")
    for part in re.split(r" (?:OR|AND) ", m["licence"]):
        if part not in LICENCES:
            raise Wrong(f"licence = '{m['licence']}' is not one of {', '.join(sorted(LICENCES))}")
    for name in m.get("native", []):
        if name not in NATIVE:
            raise Wrong(f"native = '{name}' does not exist, there are {', '.join(sorted(NATIVE))}")
    for name in m.get("uses", []):
        if name not in USES:
            raise Wrong(f"uses = '{name}' does not exist, there are {', '.join(sorted(USES))}")
    needs = m.get("needs", {})
    if not isinstance(needs, dict) or "skald" not in needs:
        raise Wrong('say which Skald it needs: [needs] skald = "0.3"')
    for name, wish in needs.items():
        if name != "skald" and not valid_name(name) or name == m["name"]:
            raise Wrong(f"needs names '{name}', which cannot be a package it needs")
        if not isinstance(wish, str) or not WISH.fullmatch(wish):
            raise Wrong(f"needs.{name} is not a version, write one to three numbers: \"1.2\"")
    if kind == "example" and set(needs) != {"skald"}:
        raise Wrong("needs of an example names only skald, its packages are in game.toml")
    return m


def record(text):
    t = table(text)
    if set(t) - RECORD:
        raise Wrong(f"unknown keys: {', '.join(sorted(set(t) - RECORD))}")
    if not valid_name(t.get("name")):
        raise Wrong("name has only a-z, 0-9 and _, and is not 'skald', 'engine', 'game' or a name like 'con'")
    if t.get("owner") != OWNER:
        raise Wrong(f"owner is '{OWNER}', packages of others are not in the list yet")
    blocks = t.get("version", [])
    if not isinstance(blocks, list) or not all(isinstance(b, dict) for b in blocks):
        raise Wrong("each version is a block that begins with [[version]]")
    versions = [release(b) for b in blocks]
    if len({r.version for r in versions}) < len(versions):
        raise Wrong("a version is there twice")
    return Record(t["name"], t["owner"], versions)


def release(block):
    if set(block) - BLOCK:
        raise Wrong(f"unknown keys in a version: {', '.join(sorted(set(block) - BLOCK))}")
    if not all(isinstance(value, str) for key, value in block.items() if key != "works"):
        raise Wrong("all values of a version except works are texts")
    version = block.get("version", "")
    if not VERSION.fullmatch(version):
        raise Wrong(f"'{version}' is not a version, write three numbers: \"1.2.0\"")
    if not SUM.fullmatch(block.get("sum", "")):
        raise Wrong(f"{version}: sum is h1: and 64 digits of 0-9 and a-f")
    if block.get("source") != "official":
        raise Wrong(f"{version}: source is 'official', packages of others are not in the list yet")
    works = block.get("works", [])
    if not isinstance(works, list) or not all(isinstance(w, str) and WISH.fullmatch(w) for w in works):
        raise Wrong(f'{version}: works is a list of versions of Skald: ["0.3", "0.4"]')
    for key in ["withdrawn", "blocked"]:
        if key in block and not block[key].strip():
            raise Wrong(f"{version}: {key} says why in one sentence")
    return Release(**block)


def record_text(r):
    lines = [f"name = {quoted(r.name)}", f"owner = {quoted(r.owner)}"]
    for v in r.versions:
        lines += ["", "[[version]]"]
        for key in ["version", "sum", "source", "works", "withdrawn", "blocked"]:
            if getattr(v, key):
                lines.append(f"{key} = {quoted(getattr(v, key))}")
    return "\n".join(lines) + "\n"


def quoted(text):
    return json.dumps(text, ensure_ascii=False)
