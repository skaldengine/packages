import unittest

from support import Case

from content import Wrong
from examples import number, play


class Examples(Case):
    def played(self, version="0.3.0", base=None, good=True):
        self.calls = []

        def run(root, *args):
            self.calls.append(args)
            return good, "what Skald says"

        return play(self.repository, version, base, run)

    def test_every_package_is_played(self):
        found, lines = self.played()
        self.assertEqual((found, self.calls), ([], [("package", "check", "lamp")]))
        self.says(lines, "what Skald says")

    def test_an_example_that_fails_is_named(self):
        self.says(self.played(good=False)[0], "lamp: the example does not run")

    def test_a_new_version_for_another_skald_is_refused(self):
        self.commit()
        found, _ = self.played("0.2.1", "HEAD")
        self.says(found, "lamp 1.0.0 needs Skald 0.3, this is 0.2.1. A new version has to be tried")
        self.assertEqual(self.calls, [])

    def test_a_released_version_for_another_skald_is_left_out(self):
        self.register()
        self.commit()
        found, lines = self.played("0.2.1", "HEAD")
        self.assertEqual((found, self.calls), ([], []))
        self.says(lines, "not tried")

    def test_a_version_that_says_it_works_is_played(self):
        self.register()
        source = 'source = "official"'
        self.edit("registry/lamp.toml", source, source + '\nworks = ["0.4"]')
        self.commit()
        found, _ = self.played("0.4.2", "HEAD")
        self.assertEqual((found, self.calls), ([], [("package", "check", "lamp")]))
        self.played("0.5.0", "HEAD")
        self.assertEqual(self.calls, [])

    def test_the_version_is_read_from_what_skald_says(self):
        self.assertEqual(number("skald 0.2.1"), "0.2.1")
        with self.assertRaisesRegex(Wrong, "does not say a version"):
            number("")


if __name__ == "__main__":
    unittest.main()
