import json
import unittest

from support import ROOT, Case, Website

import listing
from content import Wrong
from nightly import verify
from release import release


class Release(Case):
    def setUp(self):
        super().setUp()
        self.register()
        self.first = self.commit()
        self.website = Website()
        self.run_number = 0

    def release(self, publish=True):
        self.run_number += 1
        self.out = self.root / f"out/{self.run_number}"
        return release(self.repository, self.website.source(), self.out, publish)

    def index(self, folder="site"):
        return json.loads((self.out / folder / "v1/index.json").read_text("utf-8"))

    def test_a_dry_run_publishes_nothing_and_shows_the_list(self):
        self.says(self.release(publish=False), "would publish lamp-1.0.0")
        self.assertEqual(self.website.writes(), [])
        self.assertEqual(self.index(), {"format": 1, "packages": []})
        self.assertEqual(self.index("trial")["packages"][0]["name"], "lamp")
        self.assertTrue((self.out / "trial/lamp-1.0.0.zip").exists())
        self.assertTrue((self.out / "site/index.html").exists())

    def test_a_release_brings_the_package_into_the_list(self):
        self.release()
        version = self.index()["packages"][0]["versions"][0]
        self.assertEqual(self.website.releases["lamp-1.0.0"]["target"], self.first)
        self.assertEqual(version["archive"]["size"], len(self.website.releases["lamp-1.0.0"]["data"]))
        self.assertEqual((version["official"], version["needs"], version["uses"]), (True, {"skald": "0.3"}, []))
        self.assertEqual(version["brings"]["scripts"], 1)
        notes = next(call for call in self.website.calls if call[1] == "create")
        self.assertIn("The first one.", notes)

    def test_a_second_run_changes_nothing(self):
        self.release()
        list_before, writes = (self.out / "site/v1/index.json").read_bytes(), self.website.writes()
        self.release()
        self.assertEqual((self.out / "site/v1/index.json").read_bytes(), list_before)
        self.assertEqual(self.website.writes(), writes)
        self.assertIn("1 archives", verify(self.repository, self.website.source(), list_before, True))

    def test_a_run_that_broke_off_is_continued(self):
        for step in ["upload", "edit"]:
            self.website = Website()
            self.website.breaks_at = step
            with self.assertRaises(ConnectionError):
                self.release()
            self.assertTrue(self.website.releases["lamp-1.0.0"]["draft"])
            self.website.breaks_at = None
            self.release()
            self.assertEqual(len(self.index()["packages"]), 1)

    def test_a_version_that_main_has_passed_is_found_in_the_history(self):
        self.raise_version("1.0.0", "1.1.0")
        self.register()
        second = self.commit()
        self.release()
        self.assertEqual([v["version"] for v in self.index()["packages"][0]["versions"]], ["1.1.0", "1.0.0"])
        targets = {tag: r["target"] for tag, r in self.website.releases.items()}
        self.assertEqual(targets, {"lamp-1.0.0": self.first, "lamp-1.1.0": second})

    def test_a_sum_without_files_is_not_released(self):
        text = (self.root / "registry/lamp.toml").read_text()
        digits = text.split("h1:")[1].split('"')[0]
        self.edit("registry/lamp.toml", digits, "0" * 64)
        with self.assertRaisesRegex(Wrong, "no commit has the files"):
            self.release()
        self.assertEqual(self.website.writes(), [])

    def test_a_withdrawn_version_stays_in_the_list_with_its_reason(self):
        self.release()
        self.edit("registry/lamp.toml", 'source = "official"', 'source = "official"\nwithdrawn = "It is dark"')
        (self.root / "works.toml").write_text('[lamp]\n"1.0.0" = ["0.4"]\n')
        self.release()
        version = self.index()["packages"][0]["versions"][0]
        self.assertEqual((version["withdrawn"], version["works"]), ("It is dark", ["0.4"]))

    def test_a_blocked_version_is_not_released_any_more(self):
        self.edit("registry/lamp.toml", 'source = "official"', 'source = "official"\nblocked = "It burns"')
        self.release()
        self.assertEqual((self.website.writes(), self.index()["packages"]), ([], []))

    def test_another_archive_than_registered_stops_the_list(self):
        self.release()
        text = (self.root / "registry/lamp.toml").read_text()
        digits = text.split("h1:")[1].split('"')[0]
        self.edit("registry/lamp.toml", digits, "0" * 64)
        with self.assertRaisesRegex(Wrong, "the registry says"):
            self.release()

    def test_a_release_that_can_be_changed_stops_the_list(self):
        self.website = Website(immutable=False)
        with self.assertRaisesRegex(Wrong, "switch on immutable releases"):
            self.release()

    def test_a_release_without_a_block_stops_the_list(self):
        self.release()
        (self.root / "registry/lamp.toml").unlink()
        with self.assertRaisesRegex(Wrong, "not in the registry"):
            self.release()

    def test_the_night_finds_an_old_list(self):
        self.release()
        with self.assertRaisesRegex(Wrong, "the list on the website"):
            verify(self.repository, self.website.source(), b'{"format": 1}', True)


class Listing(unittest.TestCase):
    def test_what_uses_the_network(self):
        for text in ['require("skald/net")', "require('@skald/net')", "_net.x()"]:
            self.assertEqual(listing.uses({"scripts/a.luau": text.encode()}), ["network"], text)
        for text in ['-- require("skald/net")', '--[[\nrequire("skald/net")]]', 'require("skald/network")']:
            self.assertEqual(listing.uses({"scripts/a.luau": text.encode()}), [], text)
        self.assertEqual(listing.uses({"net/match.toml": b""}), ["network"])

    def test_the_keys_are_those_of_the_engine(self):
        example = json.loads((ROOT / "tests/files/index.json").read_text("utf-8"))["packages"][0]
        case = Release("test_a_second_run_changes_nothing")
        case.setUp()
        self.addCleanup(case.doCleanups)
        case.release()
        ours = case.index()["packages"][0]
        self.assertEqual(list(ours), list(example))
        self.assertEqual([k for k in ours["versions"][0] if k != "native"], list(example["versions"][0]))
        self.assertEqual(list(ours["versions"][0]["archive"]), list(example["versions"][0]["archive"]))


if __name__ == "__main__":
    unittest.main()
