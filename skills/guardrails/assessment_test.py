"""Offline tests for the source of assessment criteria. Run with Python -B."""
import hashlib
import io
import json
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch
from zipfile import ZipFile

import assessment


def release(tag, guide):
    buf = io.BytesIO()
    with ZipFile(buf, "w") as z:
        z.writestr(assessment.GUIDE, guide)
        z.writestr("scope/scripts/example.py", "raise AssertionError")
    data = buf.getvalue()
    info = {"tag_name": tag, "draft": False, "prerelease": False,
            "assets": [{"name": "scope-1.1.1.zip", "digest": "sha256:" + hashlib.sha256(data).hexdigest()}]}
    return json.dumps(info).encode(), data


class Assessment(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.local = Path(tmp.name) / "guide.md"
        self.local.write_text("installed rules")
        local = patch.object(assessment, "LOCAL", self.local)
        local.start()
        self.addCleanup(local.stop)

    def test_new_publication_without_changing_the_skill(self):
        first = release("v20.1.0", "first rules")
        second = release("v21.0.0", "later rules")
        with patch.object(assessment, "fetch", side_effect=[*first, *second]) as fetch:
            self.assertEqual(assessment.resolve()[1], "first rules")
            source, guide = assessment.resolve()
            self.assertIn("v21.0.0", source)
            self.assertEqual(guide, "later rules")
            self.assertEqual([c.args[0] for c in fetch.call_args_list][::2], [assessment.LATEST] * 2)
        self.assertEqual(self.local.read_text(), "installed rules")

    def test_offline_never_contacts_github(self):
        with patch.object(assessment, "fetch", side_effect=AssertionError):
            source, guide = assessment.resolve(offline=True)
        self.assertIn("unconfirmed", source)
        self.assertEqual(guide, "installed rules")

    def test_invalid_or_unavailable_release_keeps_local_policy(self):
        info, body = release("v30.1.0", "untrusted")
        for response in ([info, body + b"tamper"], [OSError()], [b"{}"],
                         [info.replace(b'"prerelease": false', b'"prerelease": true')],
                         release("v30.1.0", "  ")):
            with self.subTest(response_length=len(response)), patch.object(assessment, "fetch", side_effect=response):
                source, guide = assessment.resolve()
                self.assertIn("unconfirmed", source)
                self.assertEqual(guide, "installed rules")

    def test_no_policy_available(self):
        self.local.unlink()
        with self.assertRaises(FileNotFoundError):
            assessment.resolve(offline=True)


if __name__ == "__main__":
    unittest.main()
