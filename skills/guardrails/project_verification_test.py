"""Black-box project setup and release checks. Runs only in throwaway repositories."""
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest


GUARD = Path(__file__).resolve().with_name("guard.py")
WORKFLOW = ".github/workflows/verification.yml"
POLICY = ".guardrails/verification.json"
TARGET = "dafny verify Balance.dfy"


class Setup(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.home = Path(tmp.name)
        self.repo = self.home / "project"
        self.repo.mkdir()
        self.git("init", "-q")
        self.git("config", "user.name", "Tester")
        self.git("config", "user.email", "test@example.invalid")
        self.write("test", "#!/bin/sh\nexit 0\n")
        self.write("challenge", "#!/bin/sh\nexit 0\n")
        self.proof([TARGET])
        self.standard = ["--level", "Standard", "--test", "test"]
        self.formal = ["--level", "Formal", "--financial", "--test", "test", "--challenge", "challenge",
                       "--proof-runner", "proof", "--target", TARGET]

    def call(self, *cmd, ok=True):
        p = subprocess.run(cmd, cwd=self.repo, text=True, capture_output=True,
                           env=dict(os.environ, GIT_CONFIG_GLOBAL=os.devnull, GIT_CONFIG_SYSTEM=os.devnull))
        self.assertEqual(p.returncode, 0 if ok else 1, (cmd, p.stderr, p.stdout))
        return p.stdout if ok else p.stderr

    def git(self, *args):
        return self.call("git", *args).strip()

    def write(self, name, text):
        p = self.repo / name
        p.parent.mkdir(parents=True, exist_ok=True)
        p.write_text(text)
        p.chmod(0o755)

    def proof(self, targets, **override):
        record = dict(verified=targets, binding="passed", negative_control="rejected")
        record.update(override)
        self.write("proof", "#!/bin/sh\necho '" + json.dumps(record) + "'\n")

    def commit(self):
        self.git("add", ".")
        self.git("commit", "-qm", "candidate")
        return self.git("rev-parse", "HEAD")

    def install(self, *args, ok=True):
        return self.call(sys.executable, GUARD, "install", *args, ok=ok)

    def verify(self, *args, ok=True):
        return self.call(sys.executable, "-I", ".guardrails/guard.py", "verify", *args, ok=ok)

    def test_levels_and_repeat_install(self):
        self.install(*self.standard)
        sha = self.commit()
        self.install()
        self.assertEqual(self.git("status", "--porcelain"), "")
        self.assertEqual(json.loads(self.verify())["revision"], sha)
        self.install("--level", "Enhanced", "--challenge", "challenge")
        self.commit()
        self.assertEqual(json.loads(self.verify("--base", sha))["level"], "Enhanced")
        self.assertIn("stronger", self.install(*self.standard, ok=False))
        self.write("challenge", "#!/bin/sh\nexit 1\n")
        self.assertIn("clean", self.verify(ok=False))
        self.commit()
        self.assertIn("challenge failed", self.verify(ok=False))

    def test_reject_missing_or_invalid_proof(self):
        for args in (self.standard + ["--financial"], self.formal[:-2], ["--level", "Enhanced", "--test", "test"]):
            self.install(*args, ok=False)
            self.assertFalse((self.repo / ".guardrails").exists())
        self.install(*self.formal)
        sha = self.commit()
        self.assertEqual(json.loads(self.verify())["verified"], [TARGET])
        for changes in ({"binding": "failed"}, {"negative_control": "accepted"}, {"verified": ["other"]}):
            self.proof([TARGET], **changes)
            self.commit()
            self.assertIn("proof must cover", self.verify("--base", sha, ok=False))
        self.write("proof", "#!/bin/sh\nexit 0\n")
        self.commit()
        self.verify(ok=False)

    def test_approved_checks_cannot_be_redirected(self):
        self.install(*self.formal)
        sha = self.commit()
        path = self.repo / POLICY
        policy = json.loads(path.read_text())
        self.write("replacement", (self.repo / "proof").read_text())
        self.assertIn("replacing", self.install("--level", "Formal", "--proof-runner", "replacement", ok=False))
        path.write_text(json.dumps(dict(policy, proof_runner="replacement")))
        self.commit()
        self.assertIn("redirects", self.verify("--base", sha, ok=False))
        path.write_text(json.dumps(dict(policy, financial=False)))
        self.commit()
        self.assertIn("weakens", self.verify("--base", sha, ok=False))

    def test_conflicts_and_repair(self):
        self.write(WORKFLOW, "name: existing")
        self.install(*self.standard, ok=False)
        self.assertEqual((self.repo / WORKFLOW).read_text(), "name: existing")
        self.assertFalse((self.repo / ".guardrails").exists())
        (self.repo / WORKFLOW).unlink()
        (self.repo / "copy").symlink_to("test")
        self.install("--level", "Standard", "--test", "copy", ok=False)
        self.install("--level", "Standard", "--test", "../test", ok=False)
        self.install(*self.standard)
        job = (self.repo / WORKFLOW).read_text()
        self.assertIn("persist-credentials: false", job)
        self.assertNotIn("pull_request_target", job)
        (self.repo / WORKFLOW).unlink()
        self.call(sys.executable, GUARD, "status", ok=False)
        self.assertFalse((self.repo / WORKFLOW).exists())
        self.install()
        self.assertEqual((self.repo / WORKFLOW).read_text(), job)

    def test_project_and_issue_targets(self):
        f = self.home / "plan.json"
        def plan(*rows):
            f.write_text(json.dumps({"status": "IN_SYNC", "verification": {"rows": rows}}))
        row = {"level": "Formal", "verification": "Formal / Financial", "proof": {"Verifier": TARGET}}
        plan(row, dict(row, level="Enhanced"))
        self.assertIn("invalid verification row", self.install("--plan", f, ok=False))
        plan(row)
        self.install("--plan", f, "--test", "test", "--challenge", "challenge", "--proof-runner", "proof")
        self.commit()
        other = "dafny verify Tax.dfy"
        plan(dict(row, proof={"Verifier": other}))
        self.assertIn("do not cover", self.verify("--plan", f, ok=False))
        self.install("--plan", f)
        self.commit()
        self.verify("--plan", f, ok=False)
        self.proof([TARGET, other])
        self.commit()
        result = json.loads(self.verify("--plan", f))
        self.assertEqual(result["verified"], [other])
        self.assertEqual(result["project_targets"], [TARGET, other])

    def test_changes_during_checks_fail(self):
        self.write("test", "#!/bin/sh\ntouch changed\n")
        self.install(*self.standard)
        self.commit()
        self.assertIn("clean", self.verify(ok=False))


if __name__ == "__main__":
    unittest.main()
