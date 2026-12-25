import unittest

from support import Case

from check import check
from content import Wrong


class Check(Case):
    def released(self):
        self.commit()
        base = self.git("rev-parse", "HEAD")
        self.register()
        self.commit()
        return base

    def found(self, base=None):
        return check(self.repository, base)[0]

    def test_a_new_package_is_fine(self):
        base = self.released()
        self.assertEqual(self.found(base), [])
        self.assertEqual(self.found(), [])

    def test_a_package_may_wait_with_its_release(self):
        self.assertEqual(self.found(), [])
        self.says(check(self.repository)[1], "not in the registry")

    def test_a_wrong_sum_is_refused(self):
        base = self.released()
        self.edit("registry/lamp.toml", "h1:", "h1:0000")
        with self.assertRaisesRegex(Wrong, "64 digits"):
            self.found(base)
        text = (self.root / "registry/lamp.toml").read_text()
        digits = text.split("h1:0000")[1].split('"')[0]
        self.edit("registry/lamp.toml", "0000" + digits, "0" * 64)
        self.says(self.found(base), "do not have the sum")

    def test_other_files_in_an_old_version_are_refused(self):
        self.released()
        self.edit("packages/lamp/README.md", "Lamp", "Light")
        self.says(self.found("HEAD"), "raise the version first")

    def test_a_changed_old_version_is_refused_with_its_new_sum_too(self):
        self.released()
        self.edit("packages/lamp/README.md", "Lamp", "Light")
        self.register()
        self.assertEqual(self.found(), [])
        self.says(self.found("HEAD"), "a published version never changes")

    def test_a_removed_version_is_refused(self):
        self.released()
        self.raise_version("1.0.0", "1.1.0")
        self.register()
        self.commit()
        text = (self.root / "registry/lamp.toml").read_text()
        head, new, old = text.split("[[version]]")
        (self.root / "registry/lamp.toml").write_text(head + "[[version]]" + new)
        self.says(self.found("HEAD"), "1.0.0 is gone")
        (self.root / "registry/lamp.toml").unlink()
        self.says(self.found("HEAD"), "never given out again")

    def test_withdrawing_is_allowed(self):
        self.released()
        self.edit("registry/lamp.toml", 'source = "official"', 'source = "official"\nwithdrawn = "It is dark"')
        self.assertEqual(self.found("HEAD"), [])

    def test_a_block_without_its_files_is_refused(self):
        base = self.released()
        sum_line = f'sum = "h1:{"a" * 64}"'
        more = f'\n[[version]]\nversion = "9.0.0"\n{sum_line}\nsource = "official"\n'
        with (self.root / "registry/lamp.toml").open("a") as file:
            file.write(more)
        self.says(self.found(base), "9.0.0 is new in the registry")

    def test_what_is_missing_is_named(self):
        for file in ["LICENSE", "README.md", "CHANGELOG.md", "package.toml"]:
            path = self.root / "packages/lamp" / file
            text = path.read_bytes()
            path.unlink()
            self.says(self.found(), f"{file} is missing")
            path.write_bytes(text)
        self.edit("packages/lamp/CHANGELOG.md", "## 1.0.0", "## 0.9.0")
        self.says(self.found(), "no part '## 1.0.0'")

    def test_the_network_has_to_be_named(self):
        (self.root / "packages/lamp/scripts/far.luau").write_text('return require("skald/net")\n')
        self.says(self.found(), 'write uses = ["network"]')
        self.edit("packages/lamp/package.toml", "[needs]", 'uses = ["network"]\n[needs]')
        self.assertEqual(self.found(), [])

    def test_a_missing_or_unknown_licence_is_refused(self):
        self.edit("packages/lamp/package.toml", 'licence = "MIT"\n', "")
        self.says(self.found(), "licence is missing")
        self.edit("packages/lamp/package.toml", "[needs]", 'licence = "mine"\n[needs]')
        self.says(self.found(), "is not one of")

    def test_mistakes_in_package_toml(self):
        path = self.root / "packages/lamp/package.toml"
        good = path.read_bytes()
        for old, new, why in [
            ("format = 2\n", "", "write format = 2"),
            ('title = "Lamp"', 'titel = "Lamp"', "unknown keys: titel"),
            ('"1.0.0"', '"1.0"', "three numbers"),
            ('"lamp"', '"lantern"', "but the folder is 'lamp'"),
            ('"lamp"', '"Lamp"', "only a-z"),
            ('skald = "0.3"', "", "which Skald"),
            ('skald = "0.3"', 'skald = "0.3"\nlamp = "1"', "cannot be a package it needs"),
            ('skald = "0.3"', 'skald = "0.3"\ncars = "1.2"', "it needs cars 1.2, which is not here"),
            ("[needs]", 'native = ["ai"]\n[needs]', "native = 'ai' does not exist"),
            ("[needs]", 'uses = ["disk"]\n[needs]', "uses = 'disk' does not exist"),
            ("format = 2", "format = 2\nformat = 2", "not TOML"),
        ]:
            self.edit("packages/lamp/package.toml", old, new)
            self.says(self.found(), why)
            path.write_bytes(good)

    def test_a_record_of_somebody_else_is_refused(self):
        base = self.released()
        self.edit("registry/lamp.toml", '"skaldengine"', '"mira"')
        with self.assertRaisesRegex(Wrong, "packages of others"):
            self.found(base)

    def test_works_may_be_added_later(self):
        self.released()
        source = 'source = "official"'
        self.edit("registry/lamp.toml", source, source + '\nworks = ["0.3", "0.4"]')
        self.assertEqual(self.found("HEAD"), [])
        self.assertEqual(self.repository.records()["lamp"].versions[0].works, ["0.3", "0.4"])
        for bad in ['"0.4"', '["0.x"]', "[0.4]", '["04"]']:
            self.edit("registry/lamp.toml", '["0.3", "0.4"]', bad)
            with self.assertRaisesRegex(Wrong, "works is a list"):
                self.found("HEAD")
            self.edit("registry/lamp.toml", f"works = {bad}", 'works = ["0.3", "0.4"]')


class Register(Case):
    def test_it_writes_the_block_once(self):
        self.assertIn("h1:", self.register())
        text = (self.root / "registry/lamp.toml").read_bytes()
        self.assertIn("already", self.register())
        self.assertEqual((self.root / "registry/lamp.toml").read_bytes(), text)

    def test_the_newest_version_stands_first(self):
        self.register()
        self.raise_version("1.0.0", "1.10.0")
        self.register()
        versions = [r.version for r in self.repository.records()["lamp"].versions]
        self.assertEqual(versions, ["1.10.0", "1.0.0"])

    def test_it_keeps_what_the_other_versions_say(self):
        self.register()
        source = 'source = "official"'
        self.edit("registry/lamp.toml", source, source + '\nworks = ["0.4"]\nwithdrawn = "It is \\"dark\\""')
        before = self.repository.records()["lamp"].versions[0]
        self.raise_version("1.0.0", "1.1.0")
        self.register()
        self.assertEqual(self.repository.records()["lamp"].versions[1], before)


if __name__ == "__main__":
    unittest.main()
