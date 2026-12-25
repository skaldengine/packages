import io
import json
import os
import subprocess
import unittest
import zipfile

from support import ROOT, Case

import content
from content import Wrong


class Sum(Case):
    def test_the_sum_of_the_vector(self):
        for case in json.loads((ROOT / "tests/files/sum.json").read_text("utf-8")):
            files = {path: bytes.fromhex(data) for path, data in case["files"].items()}
            self.assertEqual(content.content_sum(files), case["sum"])
            shuffled = dict(reversed(files.items()))
            self.assertEqual(content.content_sum(shuffled), case["sum"])

    def test_folder_and_archive_have_the_same_sum(self):
        (self.root / "packages/lamp/.git").mkdir()
        (self.root / "packages/lamp/.git/config").write_bytes(b"x")
        files = self.repository.files("lamp")
        self.assertNotIn(".git/config", files)
        self.assertEqual(content.unpack(content.pack(files)), files)
        self.assertEqual(content.pack(files), content.pack(dict(reversed(files.items()))))

    def test_a_folder_that_leads_away_is_refused(self):
        (self.root / "other").mkdir()
        there = self.root / "packages/lamp/models"
        if os.name == "nt":
            subprocess.run(["cmd", "/C", "mklink", "/J", there, self.root / "other"], check=True, capture_output=True)
        else:
            there.symlink_to(self.root / "other")
        with self.assertRaisesRegex(Wrong, "is a link"):
            self.repository.files("lamp")

    def test_a_folder_that_is_missing_is_no_empty_one(self):
        with self.assertRaisesRegex(Wrong, "cannot be read"):
            content.read_folder(self.root / "nowhere")

    @unittest.skipIf(os.name == "nt", "Windows has none of these")
    def test_what_is_no_plain_file_is_refused(self):
        os.mkfifo(self.root / "packages/lamp/a.md")
        with self.assertRaisesRegex(Wrong, "not a plain file"):
            self.repository.files("lamp")
        (self.root / "packages/lamp/a.md").unlink()
        (self.root / os.fsdecode(b"packages/lamp/\xff.md")).write_bytes(b"")
        with self.assertRaisesRegex(Wrong, "cannot be shown"):
            self.repository.files("lamp")

    def test_line_ends_count(self):
        self.assertNotEqual(content.content_sum({"a.md": b"a\n"}), content.content_sum({"a.md": b"a\r\n"}))


class Archives(unittest.TestCase):
    def zip(self, *entries):
        data = io.BytesIO()
        with zipfile.ZipFile(data, "w") as archive:
            for entry, text in entries:
                archive.writestr(entry, text)
        return data.getvalue()

    def test_bad_archives_are_refused(self):
        link = zipfile.ZipInfo("a.md")
        link.create_system, link.external_attr = 3, 0o120777 << 16
        twice = self.zip(("a.md", "1"), ("b.md", "2")).replace(b"b.md", b"a.md")
        entries = [(link, "/etc/passwd"), ("../a.md", ""), ("d/", ""), (".a.md", "")]
        for data in [b"no zip", twice, *map(self.zip, entries)]:
            with self.assertRaises(Wrong):
                content.unpack(data)

    def test_an_archive_says_why(self):
        good = self.zip(("package.toml", ""), ("a.md", "x" * 99))
        self.assertEqual(sorted(content.unpack(good)), ["a.md", "package.toml"])
        for data, why in [
            (self.zip(("a.md", "")), "package.toml is missing"),
            (good.replace(b"a.md", b"a\0md"), "cannot be a name"),
            (good.replace(b"xxxx", b"xxxy", 1), "cannot be read"),
        ]:
            with self.assertRaisesRegex(Wrong, why):
                content.unpack(data)

    def test_an_archive_that_grows_too_far_is_refused(self):
        largest, content.LARGEST = content.LARGEST, 100
        self.addCleanup(setattr, content, "LARGEST", largest)
        with self.assertRaisesRegex(Wrong, "too large"):
            content.unpack(self.zip(("a.md", "x" * 101)))


if __name__ == "__main__":
    unittest.main()
