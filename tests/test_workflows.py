import re
import unittest

from support import ROOT

WORKFLOWS = {path.name: path.read_text("utf-8") for path in (ROOT / ".github/workflows").glob("*.yml")}


class Workflows(unittest.TestCase):
    def test_actions_are_named_by_commit(self):
        for name, text in WORKFLOWS.items():
            for used in re.findall(r"uses: *(\S+)", text):
                self.assertRegex(used, r"^[\w./-]+@[0-9a-f]{40}$", name)

    def test_a_pull_request_only_reads(self):
        text = WORKFLOWS["check.yml"]
        self.assertIn("permissions:\n  contents: read\n", text)
        for word in ["write", "secrets", "github.token", "GH_TOKEN", "environment:"]:
            self.assertNotIn(word, text)

    def test_nothing_with_more_rights_listens_to_pull_requests(self):
        for name, text in WORKFLOWS.items():
            self.assertNotRegex(text, r"pull_request_target|workflow_run|issue_comment", name)
            if name != "check.yml":
                self.assertNotIn("pull_request", text, name)

    def test_only_one_line_decides_about_publishing(self):
        text = WORKFLOWS["release.yml"]
        self.assertEqual(text.count("--publish"), 1)
        self.assertIn("vars.PUBLISH == 'true' && '--publish' || '--dry'", text)


if __name__ == "__main__":
    unittest.main()
