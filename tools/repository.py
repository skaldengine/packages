import subprocess
import tempfile
import zipfile
from io import BytesIO
from pathlib import Path

import forms
from content import Wrong, content_sum, read_folder
from shelf import PACKAGES

ROOT = Path(__file__).resolve().parent.parent


class Repository:
    def __init__(self, root=ROOT, shelf=PACKAGES):
        self.root, self.shelf = Path(root), shelf

    def on(self, shelf):
        return Repository(self.root, shelf)

    def names(self):
        return sorted(p.name for p in (self.root / self.shelf.folder).glob("*") if p.is_dir())

    def files(self, name):
        return read_folder(self.root / self.shelf.folder / name)

    def records(self):
        found = {}
        for path in sorted((self.root / self.shelf.registry).glob("*.toml")):
            found[path.stem] = self.named(path.stem, path.read_text("utf-8"))
        return found

    def named(self, stem, text):
        try:
            r = forms.record(text)
            if r.name != stem:
                raise Wrong(f"the name is '{r.name}', but the file is '{stem}.toml'")
            return r
        except Wrong as e:
            raise Wrong(f"{self.shelf.registry}/{stem}.toml: {e}") from e

    def git(self, *args):
        done = subprocess.run(["git", "-C", str(self.root), *args], capture_output=True)
        if done.returncode:
            raise Wrong(f"git {' '.join(args[:2])} failed: {done.stderr.decode('utf-8', 'replace').strip()}")
        return done.stdout

    def records_at(self, commit):
        names = self.git("ls-tree", "--name-only", commit, f"{self.shelf.registry}/").decode().splitlines()
        texts = {Path(n).stem: self.git("show", f"{commit}:{n}").decode() for n in names if n.endswith(".toml")}
        return {stem: self.named(stem, text) for stem, text in texts.items()}

    def find(self, name, wanted):
        folder = f"{self.shelf.folder}/{name}"
        for commit in self.git("log", "--format=%H", "HEAD", "--", folder).decode().split():
            if not self.git("ls-tree", commit, folder):
                continue
            data = self.git("archive", "--format=zip", commit, folder)
            with tempfile.TemporaryDirectory() as there:
                zipfile.ZipFile(BytesIO(data)).extractall(there)
                files = read_folder(Path(there, folder))
            if content_sum(files) == wanted:
                return files, commit
        raise Wrong(f"{name}: no commit has the files with the sum {wanted}, so it cannot be released")
