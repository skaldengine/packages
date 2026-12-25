import hashlib
import json
import re
from dataclasses import dataclass

import forms
from content import Wrong, content_sum, unpack

FORMAT = 1
KINDS = {
    "scripts": {"luau"},
    "shaders": {"slang"},
    "models": {"glb", "skraw"},
    "textures": {"png", "jpg", "webp", "ktx2"},
    "sounds": {"wav", "ogg", "flac"},
}
COMMENT = re.compile(r"--\[(=*)\[.*?\]\1\]|--[^\n]*", re.DOTALL)
NETWORK = re.compile(r"@?skald/net\b|\b_net\b")


@dataclass
class Archive:
    url: str
    data: bytes


def brings(files):
    counted = [path for path in files if not path.startswith("bots/")]
    return {kind: sum(p.rpartition(".")[2] in endings for p in counted) for kind, endings in KINDS.items()}


def uses(files):
    scripts = (data.decode("utf-8", "replace") for path, data in files.items() if path.endswith(".luau"))
    shared = any(path == "net.toml" or path.startswith("net/") for path in files)
    network = shared or any(NETWORK.search(COMMENT.sub(" ", text)) for text in scripts)
    return ["network"] if network else []


def opened(name, entry, archive):
    try:
        files = unpack(archive.data)
        total = content_sum(files)
        if total != entry.sum:
            raise Wrong(f"the archive has the sum {total}, the registry says {entry.sum}")
        m = forms.manifest(files.get("package.toml", b"").decode("utf-8"))
        if (m["name"], m["version"]) != (name, entry.version):
            raise Wrong(f"the archive contains {m['name']} {m['version']}")
        return files, m
    except (Wrong, UnicodeDecodeError) as e:
        raise Wrong(f"{name} {entry.version}: {e}") from e


def version(entry, m, files, archive, works):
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
        "works": works,
        "native": m.get("native", []),
        "brings": brings(files),
        "uses": uses(files),
    }
    for key in ["withdrawn", "blocked"]:
        if getattr(entry, key) is not None:
            v[key] = getattr(entry, key)
    return v


def listing(records, archives, works):
    packages = []
    for name, record in sorted(records.items()):
        entries = [entry for entry in record.versions if (name, entry.version) in archives]
        entries.sort(key=lambda entry: forms.numbers(entry.version), reverse=True)
        versions, newest = [], None
        for entry in entries:
            archive = archives[name, entry.version]
            files, m = opened(name, entry, archive)
            newest = newest or m
            versions.append(version(entry, m, files, archive, works.get(name, {}).get(entry.version, [])))
        if versions:
            packages.append(head(record, newest) | {"versions": versions})
    return {"format": FORMAT, "packages": packages}


def head(record, m):
    texts = {key: m.get(key, "") for key in ["title", "about", "licence"]}
    lists = {key: m.get(key, []) for key in ["authors", "tags"]}
    return {"name": record.name, "owner": record.owner, "kind": "package"} | texts | lists | {"home": m.get("home", "")}


def text(index):
    return json.dumps(index, ensure_ascii=False, indent=2) + "\n"
