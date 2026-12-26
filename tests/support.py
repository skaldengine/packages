import hashlib
import json
import shutil
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))

from register import register
from releases import Releases
from repository import Repository
from shelf import EXAMPLES, address

LAMP = ROOT / "tests/files/lamp"
MAZE = ROOT / "tests/files/maze"


class Case(unittest.TestCase):
    def setUp(self):
        there = tempfile.TemporaryDirectory(ignore_cleanup_errors=True)
        self.addCleanup(there.cleanup)
        self.root = Path(there.name)
        shutil.copytree(LAMP, self.root / "packages/lamp")
        shutil.copytree(ROOT / "site", self.root / "site")
        (self.root / ".gitattributes").write_bytes(b"* -text\n")
        self.repository = Repository(self.root)
        self.git("init", "-q", "-b", "main")
        self.git("config", "user.name", "Test")
        self.git("config", "user.email", "test@example.org")
        self.git("config", "commit.gpgsign", "false")

    def git(self, *args):
        done = subprocess.run(["git", "-C", str(self.root), *args], check=True, capture_output=True)
        return done.stdout.decode().strip()

    def commit(self):
        self.git("add", "-A")
        self.git("commit", "-q", "-m", "x")
        return self.git("rev-parse", "HEAD")

    def edit(self, path, old, new):
        file = self.root / path
        text = file.read_bytes().decode()
        self.assertIn(old, text)
        file.write_bytes(text.replace(old, new).encode())

    def raise_version(self, old, new):
        self.edit("packages/lamp/package.toml", f'version = "{old}"', f'version = "{new}"')
        self.edit("packages/lamp/CHANGELOG.md", f"## {old}", f"## {new}\n\nMore.\n\n## {old}")

    def register(self, name="lamp"):
        return register(self.repository, name)

    def bring_maze(self):
        shutil.copytree(MAZE, self.root / "examples/maze")
        self.examples = self.repository.on(EXAMPLES)

    def says(self, found, part):
        self.assertTrue(any(part in f for f in found), f"{part!r} is not in {found}")


class Website:
    def __init__(self, immutable=True):
        self.releases, self.stored, self.calls, self.immutable = {}, {}, [], immutable
        self.breaks_at = None

    def source(self):
        return Releases(self.gh, self.load)

    def load(self, url):
        return self.stored[url]

    def gh(self, *args):
        self.calls.append(args)
        if args[0] == "api":
            return json.dumps([[self.shown(t, r) for t, r in self.releases.items()]])
        step, t = args[1], args[2]
        if step == self.breaks_at:
            raise ConnectionError(step)
        if step == "create":
            assert t not in self.releases and "--draft" in args
            self.releases[t] = {"draft": True, "target": args[args.index("--target") + 1], "data": None}
        elif step == "upload":
            assert self.releases[t]["draft"]
            self.releases[t]["data"] = Path(args[3]).read_bytes()
        elif step == "edit":
            assert self.releases[t]["draft"] and "--draft=false" in args
            self.releases[t]["draft"] = False
            self.stored[address(t)] = self.releases[t]["data"]
        return ""

    def shown(self, t, r):
        assets = []
        if r["data"] is not None:
            digest = "sha256:" + hashlib.sha256(r["data"]).hexdigest()
            assets = [{"name": f"{t}.zip", "size": len(r["data"]), "digest": digest}]
        immutable = self.immutable and not r["draft"]
        return {"tag_name": t, "draft": r["draft"], "immutable": immutable, "assets": assets}

    def writes(self):
        return [call for call in self.calls if call[0] != "api"]
