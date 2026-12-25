import json
import unittest

from support import ROOT

import content
import forms
import listing
from luau import without_comments

RULES = json.loads((ROOT / "tests/files/rules.json").read_text("utf-8"))


def problems(*paths):
    return content.problems({"package.toml": b""} | {path: b"" for path in paths})


class Rules(unittest.TestCase):
    def each(self, group, wrong):
        for good, answer in [("fine", False), ("refused", True)]:
            for case in RULES[group][good]:
                with self.subTest(case=case):
                    self.assertEqual(bool(wrong(case)), answer)

    def test_names_of_files(self):
        self.each("names", problems)

    def test_names_that_do_not_go_together(self):
        self.each("together", lambda paths: problems(*paths))

    def test_names_of_packages(self):
        self.each("packages", lambda name: not forms.valid_name(name))

    def test_scripts_that_use_the_network(self):
        for kind, answer in [("network", ["network"]), ("quiet", [])]:
            for script in RULES["scripts"][kind]:
                with self.subTest(script=script):
                    self.assertEqual(listing.uses({"scripts/a.luau": script.encode()}), answer)

    def test_files_that_use_the_network(self):
        for kind, answer in [("network", ["network"]), ("quiet", [])]:
            for files in RULES["files"][kind]:
                with self.subTest(files=files):
                    self.assertEqual(listing.uses({path: text.encode() for path, text in files.items()}), answer)

    def test_broken_scripts_come_to_an_end(self):
        for script in ["--[[ a", "[==[", "'a", '"\\', "[", "--", "`", "`{", "`{`{", "}", "`\\u{", "'\\z"]:
            self.assertNotIn("_net", without_comments(script), script)
        without_comments("`{" * 5000 + "'\\z   " * 5000 + "--[" * 5000)


if __name__ == "__main__":
    unittest.main()
