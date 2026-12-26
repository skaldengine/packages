import json
import re
import unittest

from support import Case, Website

import game
from check import check
from content import Wrong
from examples import play, play_shelf
from nightly import verify
from register import register
from release import release
from shelf import EXAMPLES, SITE


class Games(Case):
    def setUp(self):
        super().setUp()
        self.bring_maze()

    def found(self, base=None):
        return check(self.repository, base)[0]


class Check(Games):
    def test_an_example_is_checked_beside_the_packages(self):
        found, lines = check(self.repository)
        self.assertEqual(found, [])
        self.says(lines, "example maze 0.1.0: brings 1 scripts, 1 textures")
        self.says(lines, "tools/register.py maze --kind example")

    def test_its_version_goes_into_a_folder_of_its_own(self):
        self.commit()
        self.assertIn("registry/examples/maze.toml", register(self.examples, "maze"))
        self.says(self.found("HEAD"), "examples/maze: it needs lamp 1, which is not here")
        self.register()
        self.assertEqual(self.found("HEAD"), [])
        self.assertEqual((list(self.repository.records()), list(self.examples.records())), (["lamp"], ["maze"]))
        self.commit()
        self.assertEqual(list(self.repository.records_at("HEAD")), ["lamp"])
        self.edit("examples/maze/scripts/start.luau", "banner", "print")
        self.says(self.found("HEAD"), "do not have the sum that registry/examples/maze.toml has")
        (self.root / "registry/examples/maze.toml").unlink()
        self.says(self.found("HEAD"), "registry/examples/maze.toml is gone")

    def test_the_two_kinds_stay_apart(self):
        self.edit("examples/maze/package.toml", 'kind = "example"\n', "")
        self.says(self.found(), 'examples/maze: package.toml: write kind = "example"')
        self.edit("packages/lamp/package.toml", "[needs]", 'kind = "example"\n[needs]')
        self.says(self.found(), "packages/lamp: package.toml: leave kind out")

    def test_mistakes_in_a_game(self):
        for file, old, new, why in [
            ("game.toml", 'title = "The Maze"\n', "", "the title is missing"),
            ("game.toml", 'start = "start"', 'id = "maze-1"', "take id out"),
            ("game.toml", 'start = "start"', 'engine = "0.3.0"', "take engine out"),
            ("game.toml", 'lamp = "1"', 'lamp = "2"', "it needs lamp 2, which is not here"),
            ("game.toml", 'lamp = "1"', "lamp = 1", "packages.lamp is not a version"),
            ("game.toml", 'start = "start"', "start", "game.toml: this is not TOML"),
            ("README.md", "# The Maze", "# Maze", "has to begin with '# The Maze'"),
            ("package.toml", 'skald = "0.3"', 'skald = "0.3"\nlamp = "1"', "names only skald"),
        ]:
            path = self.root / "examples/maze" / file
            good = path.read_bytes()
            self.edit(f"examples/maze/{file}", old, new)
            self.says(self.found(), why)
            path.write_bytes(good)
        for file in ["game.toml", "picture.jpg", "bots/out.luau"]:
            path = self.root / "examples/maze" / file
            good = path.read_bytes()
            path.unlink()
            self.says(self.found(), f"{file.split('/')[0]}")
            path.write_bytes(good)
        self.assertEqual(self.found(), [])

    def test_the_size_of_a_picture_is_read(self):
        data = (self.root / "examples/maze/picture.jpg").read_bytes()
        self.assertEqual(game.size(data), (480, 270))
        for bad in [b"", b"\x89PNG", b"\xff\xd8\xff", data[:20]]:
            self.assertIsNone(game.size(bad))


class Play(Games):
    def played(self, bad=None):
        self.calls = []

        def run(root, *args):
            self.calls.append(" ".join(args))
            return bad not in args, "what Skald says"

        return play(self.repository, "0.3.0", None, run)

    def test_a_game_is_made_from_an_example_and_played(self):
        self.assertEqual(self.played()[0], [])
        made = "new try_maze --example ./examples/maze"
        self.assertEqual(
            self.calls, ["package check lamp", made, "--game try_maze check", "--game try_maze test"]
        )

    def test_the_engine_plays_all_whatever_skald_they_need(self):
        self.edit("examples/maze/package.toml", '"0.3"', '"0.2"')
        calls = []

        def run(root, *args):
            calls.append(args)
            return True, ""

        self.assertEqual(play_shelf(self.examples, "0.9.0", None, run, every=True)[0], [])
        self.assertEqual(len(calls), 3)
        self.says(play_shelf(self.examples, "0.9.0", None, run)[1], "maze 0.1.0 needs Skald 0.2, this is 0.9.0, not tried")
        self.assertEqual(len(calls), 3)

    def test_a_bot_that_does_not_win_is_seen(self):
        for bad in ["new", "check", "test"]:
            found = self.played(bad)[0]
            self.says(found, "maze: the example does not run")


class Release(Games):
    def setUp(self):
        super().setUp()
        self.register()
        register(self.examples, "maze")
        self.commit()
        self.website, self.run_number = Website(), 0

    def release(self, publish=True):
        self.run_number += 1
        self.out = self.root / f"out/{self.run_number}"
        return release(self.repository, self.website.source(), self.out, publish)

    def index(self, name="examples", folder="site"):
        return json.loads((self.out / folder / f"v1/{name}.json").read_text("utf-8"))

    def live(self, url):
        self.assertTrue(url.startswith(f"{SITE}/"))
        return (self.out / "site" / url.removeprefix(f"{SITE}/")).read_bytes()

    def test_an_example_has_a_list_and_a_picture_of_its_own(self):
        self.says(self.release(), "published example-maze-0.1.0")
        self.assertEqual(sorted(self.website.releases), ["example-maze-0.1.0", "lamp-1.0.0"])
        self.assertEqual([p["name"] for p in self.index("index")["packages"]], ["lamp"])
        maze = self.index()["packages"][0]
        self.assertEqual((maze["name"], maze["kind"]), ("maze", "example"))
        self.assertEqual(maze["picture"], f"{SITE}/v1/pictures/maze-0.1.0.jpg")
        self.assertEqual(self.live(maze["picture"]), (self.root / "examples/maze/picture.jpg").read_bytes())
        self.assertRegex(maze["versions"][0]["archive"]["url"], r"/example-maze-0\.1\.0/example-maze-0\.1\.0\.zip$")
        writes = self.website.writes()
        self.release()
        self.assertEqual(self.website.writes(), writes)

    def test_a_package_and_an_example_may_have_the_same_name(self):
        (self.root / "examples/maze").rename(self.root / "examples/lamp")
        (self.root / "registry/examples/maze.toml").unlink()
        self.edit("examples/lamp/package.toml", 'name = "maze"', 'name = "lamp"')
        register(self.examples, "lamp")
        self.commit()
        self.release()
        self.assertEqual(sorted(self.website.releases), ["example-lamp-0.1.0", "lamp-1.0.0"])
        sums = {self.index(name)["packages"][0]["versions"][0]["sum"] for name in ["index", "examples"]}
        self.assertEqual(len(sums), 2)

    def test_a_dry_run_shows_the_examples(self):
        self.says(self.release(publish=False), "would publish example-maze-0.1.0")
        self.assertEqual(self.index(), {"format": 1, "packages": []})
        self.assertEqual(self.index(folder="trial")["packages"][0]["name"], "maze")
        self.assertTrue((self.out / "trial/v1/pictures/maze-0.1.0.jpg").exists())
        self.assertEqual(self.website.writes(), [])

    def test_the_night_looks_at_both_lists_and_the_pictures(self):
        self.release()
        source = self.website.source()
        self.assertIn("v1/examples.json are as", verify(self.repository, source, self.live, True))
        picture = self.out / "site" / EXAMPLES.picture("maze", "0.1.0")
        picture.write_bytes(b"<html>")
        with self.assertRaisesRegex(Wrong, re.escape("maze-0.1.0.jpg is no picture")):
            verify(self.repository, source, self.live, True)
        (self.out / "site/v1/examples.json").write_bytes(b"{}")
        with self.assertRaisesRegex(Wrong, "v1/examples.json on the website"):
            verify(self.repository, source, self.live, True)


if __name__ == "__main__":
    unittest.main()
