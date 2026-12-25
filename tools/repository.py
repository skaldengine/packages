import subprocess
import tempfile
import zipfile
from io import BytesIO
from pathlib import Path

import forms
from content import Wrong, content_sum, read_folder

ROOT = Path(__file__).resolve().parent.parent


class Repository:
    def __init__(self, root=ROOT):
        self.root = Path(root)

    def packages(self):
        return sorted(p.name for p in (self.root / "packages").glob("*") if p.is_dir())

    def files(self, name):
        return read_folder(self.root / "packages" / name)

    def records(self):
        found = {}
        for path in sorted((self.root / "registry").glob("*.toml")):
            found[path.stem] = self.named(path.stem, path.read_text("utf-8"))
        return found

    def named(self, stem, text):
        try:
            r = forms.record(text)
            if r.name != stem:
                raise Wrong(f"the name is '{r.name}', but the file is '{stem}.toml'")
            return r
        except Wrong as e:
            raise Wrong(f"registry/{stem}.toml: {e}") from e

    def works(self):
        path = self.root / "works.toml"
        return forms.table(path.read_text("utf-8")) if path.exists() else {}

    def git(self, *args):
        done = subprocess.run(["git", "-C", str(self.root), *args], capture_output=True)
        if done.returncode:
            raise Wrong(f"git {' '.join(args[:2])} failed: {done.stderr.decode('utf-8', 'replace').strip()}")
        return done.stdout

    def records_at(self, commit):
        names = self.git("ls-tree", "-r", "--name-only", commit, "registry/").decode().splitlines()
        texts = {Path(n).stem: self.git("show", f"{commit}:{n}").decode() for n in names if n.endswith(".toml")}
        return {stem: self.named(stem, text) for stem, text in texts.items()}

    def find(self, name, wanted):
        folder = f"packages/{name}"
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
