import json
import subprocess
import time
import urllib.error
import urllib.request
from dataclasses import dataclass

from content import LARGEST, Wrong

REPOSITORY = "skaldengine/packages"
TRIES = 4


@dataclass
class Published:
    tag: str
    draft: bool
    immutable: bool
    size: int | None
    digest: str | None


def tag(name, version):
    return f"{name}-{version}"


def address(name, version):
    return f"https://github.com/{REPOSITORY}/releases/download/{tag(name, version)}/{tag(name, version)}.zip"


def run(*args):
    done = subprocess.run(["gh", *args], capture_output=True, encoding="utf-8")
    if done.returncode:
        raise Wrong(f"gh {' '.join(args[:3])} failed: {done.stderr.strip()}")
    return done.stdout


def load(url):
    for left in reversed(range(TRIES)):
        try:
            with urllib.request.urlopen(url, timeout=60) as answer:
                data = answer.read(LARGEST + 1)
                if len(data) > LARGEST:
                    raise Wrong(f"{url} is too large")
                return data
        except (urllib.error.URLError, TimeoutError, ConnectionError) as e:
            if not left:
                raise Wrong(f"{url} cannot be loaded: {e}") from e
            time.sleep(5 * (TRIES - left))


class Releases:
    def __init__(self, gh=run, load=load):
        self.gh, self.load = gh, load

    def all(self):
        pages = json.loads(self.gh("api", "--paginate", "--slurp", f"repos/{REPOSITORY}/releases?per_page=100"))
        return {r["tag_name"]: self.read(r) for page in pages for r in page}

    def read(self, r):
        asset = next((a for a in r["assets"] if a["name"] == f"{r['tag_name']}.zip"), {})
        immutable = bool(r.get("immutable"))
        return Published(r["tag_name"], r["draft"], immutable, asset.get("size"), asset.get("digest"))

    def archive(self, name, version, release):
        if not release.immutable:
            raise Wrong(f"the release {release.tag} can be changed, switch on immutable releases in the settings")
        if release.size is None:
            raise Wrong(f"the release {release.tag} has no {release.tag}.zip")
        return self.load(address(name, version))

    def publish(self, name, version, file, notes, commit, draft):
        t = tag(name, version)
        if not draft:
            title = f"{name} {version}"
            target = ["--repo", REPOSITORY, "--target", commit]
            self.gh("release", "create", t, "--draft", "--title", title, "--notes", notes, *target)
        self.gh("release", "upload", t, str(file), "--clobber", "--repo", REPOSITORY)
        self.gh("release", "edit", t, "--draft=false", "--latest=false", "--repo", REPOSITORY)
