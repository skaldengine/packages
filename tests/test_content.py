import io
import json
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

    def test_line_ends_count(self):
        self.assertNotEqual(content.content_sum({"a.md": b"a\n"}), content.content_sum({"a.md": b"a\r\n"}))


class Names(unittest.TestCase):
    def test_bad_names_are_refused(self):
        for path in ["../a.md", "/a.md", "a//b.md", "C:/a.md", "a\\b.md", "con.md", "a/NUL/b.md", "a./b.md", "a b.md"]:
            self.assertTrue(content.problems({path: b""}), path)
        for path in ["a.exe", "a.dll", "a.so", "a.py", "a.ps1", "a.bat", "Makefile", "a.md.sh", ".hidden.md"]:
            self.assertTrue(content.problems({path: b""}), path)

    def test_two_names_that_differ_in_capitals_are_refused(self):
        self.assertTrue(content.problems({"a.md": b"", "A.md": b""}))
        self.assertTrue(content.problems({"docs/a.md": b"", "Docs/b.md": b""}))
        self.assertTrue(content.problems({"a.md": b"", "a.md/b.md": b""}))
        self.assertEqual(content.problems({"docs/a.md": b"", "docs/b.md": b"", "LICENSE": b""}), [])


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

    def test_an_archive_that_grows_too_far_is_refused(self):
        largest, content.LARGEST = content.LARGEST, 100
        self.addCleanup(setattr, content, "LARGEST", largest)
        with self.assertRaisesRegex(Wrong, "too large"):
            content.unpack(self.zip(("a.md", "x" * 101)))


if __name__ == "__main__":
    unittest.main()
