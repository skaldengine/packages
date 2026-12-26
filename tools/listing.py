import hashlib
import json
from dataclasses import dataclass

import forms
from content import Wrong, content_sum, ending, unpack
from luau import asks_for_network
from shelf import PACKAGES, SITE

FORMAT = 1
KINDS = {
    "scripts": {"luau"},
    "shaders": {"slang"},
    "models": {"glb", "skraw"},
    "textures": {"png", "jpg", "webp", "ktx2"},
    "sounds": {"wav", "ogg", "flac"},
}


@dataclass
class Archive:
    url: str
    data: bytes


def brings(files):
    counted = [path for path in files if not path.startswith("bots/")]
    return {kind: sum(ending(p) in endings for p in counted) for kind, endings in KINDS.items()}


def uses(files):
    shared = any(path.lower() == "net.toml" or path.lower().startswith("net/") for path in files)
    network = shared or any(asks_for_network(path, data) for path, data in files.items())
    return ["network"] if network else []


def opened(name, entry, archive, kind="package"):
    try:
        files = unpack(archive.data)
        total = content_sum(files)
        if total != entry.sum:
            raise Wrong(f"the archive has the sum {total}, the registry says {entry.sum}")
        m = forms.manifest(files.get("package.toml", b"").decode("utf-8"), kind)
        if (m["name"], m["version"]) != (name, entry.version):
            raise Wrong(f"the archive contains {m['name']} {m['version']}")
        return files, m
    except (Wrong, UnicodeDecodeError) as e:
        raise Wrong(f"{name} {entry.version}: {e}") from e


def version(entry, m, files, archive):
    v = {
        "version": entry.version,
        "sum": entry.sum,
        "archive": {
            "url": archive.url,
            "size": len(archive.data),
            "sha256": hashlib.sha256(archive.data).hexdigest(),
        },
        "official": entry.source == "official",
        "needs": m["needs"],
        "works": entry.works,
        "native": m.get("native", []),
        "brings": brings(files),
        "uses": sorted({*uses(files), *m.get("uses", [])}),
    }
    for key in ["withdrawn", "blocked"]:
        if getattr(entry, key) is not None:
            v[key] = getattr(entry, key)
    return v


def listing(records, archives, shelf=PACKAGES):
    packages = []
    for name, record in sorted(records.items()):
        entries = [entry for entry in record.versions if (name, entry.version) in archives]
        entries.sort(key=lambda entry: forms.numbers(entry.version), reverse=True)
        versions, newest = [], None
        for entry in entries:
            archive = archives[name, entry.version]
            files, m = opened(name, entry, archive, shelf.kind)
            newest = newest or m
            versions.append(version(entry, m, files, archive))
        if versions:
            packages.append(head(record, newest, shelf) | {"versions": versions})
    return {"format": FORMAT, "packages": packages}


def head(record, m, shelf):
    texts = {key: m.get(key, "") for key in ["title", "about", "licence"]}
    lists = {key: m.get(key, []) for key in ["authors", "tags"]}
    names = {"name": record.name, "owner": record.owner, "kind": shelf.kind}
    more = {"picture": f"{SITE}/{shelf.picture(record.name, m['version'])}"} if shelf.kind == "example" else {}
    return names | texts | lists | {"home": m.get("home", "")} | more


def text(index):
    return json.dumps(index, ensure_ascii=False, indent=2) + "\n"
