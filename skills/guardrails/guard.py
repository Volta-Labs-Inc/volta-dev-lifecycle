#!/usr/bin/env python3
"""Guardrails: blocks that hold whatever an agent was told.

A skill asks an agent to follow a rule. This script stops the action when the rule is
broken. One file, Python 3 standard library only, used in three places:

  hook               Claude Code calls this before every edit and shell command.
  check --staged     git calls this before every commit, whatever tool made the change.
  check --range A...B  the pull request check calls this on GitHub.

Other commands:

  install            set the three layers up in the current repository
  install --help     add project verification using reviewed project checks
  verify [--base SHA] [--plan FILE]  run project checks on the clean candidate
  status             say which layers are in place and which tests are locked
  lock <file>...     lock a failing test so the fix cannot rewrite it
  unlock <file>...   release a lock (a person runs this in their own terminal)
  unlock --all

Exit codes: 0 allowed, 1 a check found a problem, 2 a hook blocked the action.
"""

import argparse
import base64
import fnmatch
import hashlib
import json
import os
import re
import shlex
import shutil
import subprocess
import sys
from pathlib import Path

GUARD_DIR = ".guardrails"
GUARD_FILE = f"{GUARD_DIR}/guard.py"
CONFIG_FILE = f"{GUARD_DIR}/config.json"
WORKFLOW_FILE = ".github/workflows/guardrails.yml"
SETTINGS_FILE = ".claude/settings.json"

# Always asked about. A project's own production_commands are added to these, never
# swapped for them: listing one command must not quietly drop the rest.
BUILT_IN_PRODUCTION_COMMANDS = [
    r"\bnetlify\s+deploy\b.*--prod",
    r"\bvercel\b.*--prod",
    r"\brailway\s+up\b",
    r"\bfly\s+deploy\b",
    r"\bsupabase\s+db\s+push\b",
    r"\bsupabase\s+functions\s+deploy\b",
    r"\bsupabase(?:@\S+)?\s+db\s+reset\b[^;&|\n]*--(?:linked|db-url)\b",
]

# Used only when a command cannot be read word by word.
DISCARD_TEXT = re.compile(
    r"\bgit\b[^;&|\n]*\b(?:reset\b[^;&|\n]*--hard|clean\s+-(?!n)|stash\s+(?:drop|clear)|checkout\s+(?:--\s|\.|-f)"
    r"|restore\s|switch\b[^;&|\n]*--discard-changes|branch\s+-D|worktree\s+remove\b[^;&|\n]*(?:-f|--force))"
)

DEFAULT_CONFIG = {
    "never_edit": [],
    "ask_before_editing": [],
    "production_commands": [],
    "allow_push_to_default_branch": False,
    "env_files_allowed": [".env.example", ".env.sample", ".env.template"],
    "allowed_secrets": [],
}

HOOK_ENTRY = {
    "matcher": "Bash|PowerShell|Write|Edit|MultiEdit|NotebookEdit",
    "hooks": [
        {
            "type": "command",
            "command": "python3",
            "args": ["${CLAUDE_PROJECT_DIR}/" + GUARD_FILE, "hook"],
            "timeout": 15,
            "onFailure": "block",
        }
    ],
}

PRE_COMMIT = """#!/bin/sh
# guardrails: checks every commit for secrets, .env files and rewritten locked tests.
# Installed by .guardrails/guard.py install. Remove this file to turn the check off.
root=$(git rev-parse --show-toplevel) || exit 1
[ -f "$root/.guardrails/guard.py" ] || exit 0
exec python3 "$root/.guardrails/guard.py" check --staged
"""

WORKFLOW = """name: guardrails

# Checks every pull request for secrets and committed .env files.
# Make this check required on the default branch so no change can merge without it.

on:
  pull_request:

permissions:
  contents: read

jobs:
  guardrails:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v7
        with:
          fetch-depth: 0
      - name: Check the change
        env:
          BASE_REF: ${{ github.base_ref }}
        run: python3 .guardrails/guard.py check --range "origin/$BASE_REF...HEAD"
"""


# ---------------------------------------------------------------- secrets

SECRET_RULES = [
    ("private key", re.compile(r"-----BEGIN (?:[A-Z]+ )*PRIVATE KEY-----")),
    ("AWS access key", re.compile(r"\b(?:AKIA|ASIA)[0-9A-Z]{16}\b")),
    ("GitHub token", re.compile(r"\b(?:gh[pousr]_[A-Za-z0-9]{36,}|github_pat_[A-Za-z0-9_]{50,})")),
    ("Anthropic API key", re.compile(r"\bsk-ant-[A-Za-z0-9_-]{24,}")),
    ("OpenAI API key", re.compile(r"\bsk-(?:proj|svcacct|admin)-[A-Za-z0-9_-]{24,}")),
    ("Stripe live key", re.compile(r"\b(?:sk|rk)_live_[A-Za-z0-9]{20,}")),
    ("Slack token", re.compile(r"\bxox[abprs]-[A-Za-z0-9-]{20,}")),
    ("Google API key", re.compile(r"\bAIza[0-9A-Za-z_-]{35}\b")),
    ("Supabase secret key", re.compile(r"\bsb_secret_[A-Za-z0-9_-]{20,}")),
]
JWT = re.compile(r"\beyJ[A-Za-z0-9_-]{8,}\.(eyJ[A-Za-z0-9_-]{8,})\.[A-Za-z0-9_-]{8,}")
DB_URL = re.compile(
    r"\b(?:postgres(?:ql)?|mysql|mongodb(?:\+srv)?|rediss?|amqps?)://"
    r"([^\s:/@]+):([^\s@/]+)@([^\s/:?#]+)"
)
LOCAL_HOSTS = {"localhost", "127.0.0.1", "0.0.0.0", "::1", "host.docker.internal", "db", "postgres"}
PLACEHOLDER_PASSWORDS = {"password", "postgres", "pass", "secret", "example", "changeme", "root", "user", "test"}


def fingerprint(value):
    return hashlib.sha256(value.encode()).hexdigest()[:16]


def mask(value):
    return f"{value[:4]}… ({len(value)} characters)"


def find_secrets(text, allowed=()):
    """Return [(rule name, masked value, fingerprint)] for every credential in text."""
    found = []

    def add(rule, value):
        mark = fingerprint(value)
        if mark not in allowed:
            found.append((rule, mask(value), mark))

    for rule, pattern in SECRET_RULES:
        for m in pattern.finditer(text):
            add(rule, m.group(0))
    for m in JWT.finditer(text):
        payload = m.group(1)
        try:
            claims = json.loads(base64.urlsafe_b64decode(payload + "=" * (-len(payload) % 4)))
        except Exception:
            continue
        if isinstance(claims, dict) and claims.get("role") == "service_role":
            add("Supabase service-role key", m.group(0))
    for m in DB_URL.finditer(text):
        password, host = m.group(2), m.group(3).lower()
        if host in LOCAL_HOSTS or any(c in password for c in "$<{*["):
            continue
        if password.lower() in PLACEHOLDER_PASSWORDS or password.lower().startswith("your"):
            continue
        add("database address with its password", m.group(0))
    return found


def is_env_file(path, allowed):
    name = path.replace("\\", "/").rsplit("/", 1)[-1]
    return (name == ".env" or name.startswith(".env.")) and name not in allowed


# ---------------------------------------------------------------- git

def git(args, cwd, check=False):
    proc = subprocess.run(["git", *args], cwd=str(cwd), capture_output=True, text=True)
    if check and proc.returncode != 0:
        raise RuntimeError(proc.stderr.strip() or f"git {' '.join(args)} failed")
    return proc.stdout.strip() if proc.returncode == 0 else None


def repo_root(start):
    """The repository holding `start`, or None. `start` may not exist yet."""
    path = Path(start)
    while not path.is_dir():
        if path.parent == path:
            return None
        path = path.parent
    top = git(["rev-parse", "--show-toplevel"], path)
    return Path(top) if top else None


def current_branch(root):
    return git(["rev-parse", "--abbrev-ref", "HEAD"], root) or "HEAD"


def default_branches(root):
    head = git(["symbolic-ref", "--short", "refs/remotes/origin/HEAD"], root)
    return {head.split("/", 1)[1]} if head and "/" in head else {"main", "master"}


def load_config(root):
    config = dict(DEFAULT_CONFIG)
    path = Path(root) / CONFIG_FILE if root else None
    if path and path.is_file():
        try:
            loaded = json.loads(path.read_text())
        except ValueError as err:
            raise RuntimeError(f"{CONFIG_FILE} is not valid JSON: {err}")
        if not isinstance(loaded, dict):
            raise RuntimeError(f"{CONFIG_FILE} must hold one JSON object")
        config.update(loaded)
    return config


def relative(path, root):
    try:
        return Path(os.path.realpath(path)).relative_to(os.path.realpath(root)).as_posix()
    except ValueError:
        return None


def matches(rel, patterns):
    for pattern in patterns:
        folder = pattern.rstrip("/")
        if fnmatch.fnmatch(rel, pattern) or rel == folder or rel.startswith(folder + "/"):
            return pattern
    return None


# ---------------------------------------------------------------- test locks

def lock_file(root):
    git_dir = git(["rev-parse", "--absolute-git-dir"], root, check=True)
    slug = re.sub(r"[^A-Za-z0-9._-]", "__", current_branch(root))
    return Path(git_dir) / "guardrails" / "locks" / f"{slug}.json"


def read_locks(root):
    try:
        path = lock_file(root)
        return json.loads(path.read_text()) if path.is_file() else {}
    except (RuntimeError, ValueError):
        return {}


def blob_text(root, ref):
    """The exact text git holds under `ref`, or None."""
    proc = subprocess.run(["git", "cat-file", "-p", ref], cwd=str(root), capture_output=True)
    return proc.stdout.decode("utf-8", "replace") if proc.returncode == 0 else None


def keeps_locked_lines(locked, new):
    """True when every line of the locked test is still there, in order. Adding is fine."""
    remaining = iter(line.rstrip() for line in new.splitlines())
    return all(any(line == other for other in remaining)
               for line in (l.rstrip() for l in locked.splitlines()) if line)


def write_locks(root, locks):
    path = lock_file(root)
    if locks:
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(json.dumps(locks, indent=2, sort_keys=True) + "\n")
    elif path.exists():
        path.unlink()


# ---------------------------------------------------------------- hook (Claude Code)

class Block(Exception):
    """Stop the action. The message goes to the agent."""


class Ask(Exception):
    """Pause the action until a person approves it."""


def check_file_edit(tool_input, cwd):
    target = tool_input.get("file_path") or tool_input.get("notebook_path")
    if not target:
        return
    if not os.path.isabs(target):
        target = os.path.join(cwd, target)
    root = repo_root(target) or repo_root(cwd)
    if not root:
        return
    rel = relative(target, root)
    if rel is None:
        return
    config = load_config(root)

    if rel.startswith(GUARD_DIR + "/") or rel in (WORKFLOW_FILE, VERIFY_WORKFLOW):
        raise Block(
            f"{rel} is part of the guardrails, and an agent may not change them. "
            "If a rule is wrong, tell the person you are working for; they edit it themselves."
        )
    hit = matches(rel, config["never_edit"])
    if hit:
        raise Block(
            f"{rel} is on this project's never-edit list ({hit} in {CONFIG_FILE}). "
            "Leave it alone and tell the person you are working for what you needed to change."
        )
    locks = read_locks(root)
    if rel in locks:
        locked = blob_text(root, locks[rel])
        after = text_after_edit(target, tool_input)
        if locked is None or after is None or not keeps_locked_lines(locked, after):
            raise Block(
                f"{rel} is a locked test. It was written to fail before the fix, so the fix has to "
                "change the code, not the test. You may add new tests to this file, but its locked "
                "lines stay exactly as they are. If the test itself is wrong, stop and say why; a "
                f"person releases it with: python3 {GUARD_FILE} unlock {rel}"
            )

    ignored = subprocess.run(
        ["git", "check-ignore", "-q", "--", rel], cwd=str(root), capture_output=True
    ).returncode == 0
    if not ignored:
        parts = [tool_input.get(k) for k in ("content", "new_string", "new_source")]
        parts += [e.get("new_string") for e in tool_input.get("edits") or [] if isinstance(e, dict)]
        text = "\n".join(p for p in parts if isinstance(p, str))
        found = find_secrets(text, config["allowed_secrets"])
        if found:
            rule, shown, _ = found[0]
            raise Block(
                f"This edit would write a credential ({rule}, {shown}) into {rel}, a file git tracks. "
                "Credentials stay in the project's secret manager or a file git ignores. "
                "Read the value from the environment instead."
            )

    if rel in (SETTINGS_FILE, ".claude/settings.local.json"):
        raise Ask(f"{rel} holds the settings that switch the guardrails on. A person approves changes to it.")
    hit = matches(rel, config["ask_before_editing"])
    if hit:
        raise Ask(f"{rel} is on this project's ask-first list ({hit} in {CONFIG_FILE}). A person approves each edit.")


def text_after_edit(target, tool_input):
    """What the file would hold after this edit, or None when that cannot be worked out."""
    if isinstance(tool_input.get("content"), str):
        return tool_input["content"]
    try:
        text = Path(target).read_text()
    except (OSError, UnicodeDecodeError):
        return None
    edits = tool_input.get("edits") or [tool_input]
    for edit in edits:
        old, new = edit.get("old_string"), edit.get("new_string")
        if not isinstance(old, str) or not isinstance(new, str) or old not in text:
            return None
        text = text.replace(old, new) if edit.get("replace_all") else text.replace(old, new, 1)
    return text


def tokens_of(command):
    # First with # as an ordinary character, because one inside a web address would hide the
    # rest of the line. Then with # starting a comment, because a comment may hold an apostrophe.
    for commenters in ("", "#"):
        try:
            lexer = shlex.shlex(command.replace("\\\n", " "), posix=True, punctuation_chars="();<>|&\n")
            lexer.whitespace_split = True
            lexer.whitespace = " \t\r"
            lexer.commenters = commenters
            return list(lexer)
        except ValueError:
            continue
    return None


def is_operator(token):
    return bool(token) and all(c in ";&|()\n" for c in token)


def invocations(tokens, program):
    """Yield the argument list of every call to `program`, up to the next shell operator."""
    for i, token in enumerate(tokens):
        if token == program or token.endswith("/" + program):
            args = []
            for nxt in tokens[i + 1:]:
                if is_operator(nxt):
                    break
                args.append(nxt)
            yield args


def split_git(args, cwd):
    """Return (subcommand, its arguments, the directory git runs in)."""
    i, where = 0, cwd
    while i < len(args) and args[i].startswith("-"):
        if args[i] == "-C" and i + 1 < len(args):
            where = os.path.join(where, args[i + 1])
        i += 2 if args[i] in ("-C", "-c", "--git-dir", "--work-tree", "--namespace") else 1
    return (args[i] if i < len(args) else None), args[i + 1:], where


def folder_after_cd(tokens, cwd):
    """Where the command runs once a leading `cd` is done, or None when that cannot be read."""
    if tokens[:1] != ["cd"] or len(tokens) < 2 or is_operator(tokens[1]):
        return cwd
    folder = os.path.join(cwd, os.path.expanduser(tokens[1]))
    return folder if os.path.isdir(folder) else None


def has_flag(args, letters, *names):
    """True when a long flag in `names`, or a short one in `letters` (alone or grouped), is present."""
    return any(a in names or (re.fullmatch(r"-[A-Za-z]+", a) and set(a[1:]) & set(letters)) for a in args)


def without_redirects(args):
    """Drop `>file`, `2>/dev/null` and the like, which are not arguments of the command."""
    kept, skip = [], False
    for arg in args:
        if skip:
            skip = False
        elif arg and set(arg) <= set("<>&"):
            skip = True
            if kept and kept[-1].isdigit():
                kept.pop()
        else:
            kept.append(arg)
    return kept


def has_unsaved_edits(where, paths=(), untracked=False):
    """True when git holds edits here that no commit has. Unknown counts as yes."""
    if where is None or not os.path.isdir(where):
        return True
    listing = "--untracked-files=" + ("all" if untracked else "no")
    return git(["status", "--porcelain", listing, "--", *paths], where) != ""


def is_commit(name, where):
    return where is not None and git(["rev-parse", "--verify", "--quiet", name + "^{commit}"], where) is not None


def is_only_here(branch, where):
    """True when a branch has commits that are on no remote and not in the current branch."""
    return where is None or git(["rev-list", "--max-count=1", branch, "--not", "--remotes", "HEAD"], where) != ""


def loses_work(sub, rest, where):
    """What a git command would throw away for good, or None. Commits git can still find do not count."""
    flags = rest[: rest.index("--")] if "--" in rest else rest
    after = rest[rest.index("--") + 1:] if "--" in rest else []
    words = [a for a in flags if not a.startswith("-")]
    edits = "edits that were never committed"

    if sub == "reset" and "--hard" in flags:
        return edits if has_unsaved_edits(where) else None
    if sub == "clean" and has_flag(flags, "f", "--force") and not has_flag(flags, "n", "--dry-run"):
        return "files git has no copy of"
    if sub == "stash" and words[:1] in (["drop"], ["clear"]):
        return "stashed work"
    if sub == "restore":
        if has_flag(flags, "S", "--staged") and not has_flag(flags, "W", "--worktree"):
            return None
        return edits if has_unsaved_edits(where, words + after) else None
    if sub == "switch" and has_flag(flags, "f", "--force", "--discard-changes"):
        return edits if has_unsaved_edits(where) else None
    if sub == "checkout":
        if has_flag(flags, "f", "--force"):
            return edits if has_unsaved_edits(where) else None
        if has_flag(flags, "bBt", "--orphan", "--track"):
            return None
        paths = after or (words[1:] if words and (where is None or is_commit(words[0], where)) else words)
        return edits if paths and has_unsaved_edits(where, paths) else None
    if sub == "branch" and (has_flag(flags, "D") or (
            has_flag(flags, "d", "--delete") and has_flag(flags, "f", "--force"))):
        return "commits that exist only on this branch" if any(is_only_here(b, where) for b in words + after) else None
    if sub == "worktree" and words[:1] == ["remove"] and has_flag(flags, "f", "--force"):
        trees = [None if where is None else os.path.join(where, os.path.expanduser(w)) for w in words[1:] + after]
        return edits if any(has_unsaved_edits(tree, untracked=True) for tree in trees) else None
    return None


def ask_before_losing(lost):
    raise Ask(
        f"This throws away {lost}, and it cannot be recovered. "
        "A person approves it, or the work is committed or stashed first."
    )


def check_push(rest, where, config):
    root = repo_root(where)
    if not root:
        return
    defaults = default_branches(root)
    flags = [a for a in rest if a.startswith("-")]
    positional = [a for a in rest if not a.startswith("-")]
    refspecs = positional[1:]
    force = any(f in ("-f", "--force") or f.startswith("--force-with-lease") for f in flags)
    deleting = any(f in ("-d", "--delete") for f in flags)
    everything = any(f in ("--all", "--mirror") for f in flags)

    targets = set()
    if not refspecs:
        targets.add(current_branch(root))
    for spec in refspecs:
        if spec.startswith("+"):
            force, spec = True, spec[1:]
        if spec.startswith(":"):
            deleting = True
        dest = spec.split(":", 1)[1] if ":" in spec else spec
        if dest in ("HEAD", "@"):
            dest = current_branch(root)
        targets.add(dest.replace("refs/heads/", "", 1))

    hit = sorted(targets & defaults)
    if not hit and not everything:
        return
    name = hit[0] if hit else "every branch"
    if force or deleting:
        raise Block(
            f"This would rewrite or delete {name}, the branch production is built from. "
            "That is never done from an agent session. Open a pull request instead."
        )
    if not config["allow_push_to_default_branch"]:
        raise Ask(
            f"This pushes straight to {name} with no pull request, so no check or reviewer sees it "
            "first. A person approves it, or the change goes up on a branch instead."
        )


def check_command(tool_input, cwd):
    command = tool_input.get("command") or ""
    if not command.strip():
        return
    root = repo_root(cwd)
    config = load_config(root)

    found = find_secrets(command, config["allowed_secrets"])
    if found:
        rule, shown, _ = found[0]
        raise Block(
            f"This command contains a credential ({rule}, {shown}). Credentials never go on a command line, "
            "where they land in logs and history. Read the value from the environment instead."
        )
    if "guardrails/locks" in command:
        raise Block("The record of locked tests is not for agents to change. A person runs unlock in their own terminal.")

    tokens = tokens_of(command)
    if tokens is None:
        # The command could not be read word by word, so fall back to plain text matching.
        if re.search(r"\bgit\b", command) and "--no-verify" in command:
            raise Block("--no-verify skips the commit check. Fix what the check found instead.")
        if re.search(r"\bgh\b.*\bmerge\b", command, re.S) and "--admin" in command:
            raise Block("--admin overrides the repository's review and check rules. Wait for them instead.")
        if re.search(r"\bgit\b.*\bpush\b", command, re.S):
            check_push([], cwd, config)
        if DISCARD_TEXT.search(command):
            ask_before_losing("work that may never have been committed")
        tokens = []

    start = folder_after_cd(tokens, cwd)
    lost = None
    for args in invocations(tokens, "git"):
        sub, rest, where = split_git(without_redirects(args), start or cwd)
        if sub == "commit":
            before_paths = rest[: rest.index("--")] if "--" in rest else rest
            short = [a for a in before_paths if re.fullmatch(r"-[A-Za-z]+", a) and not a.startswith("-u")]
            if "--no-verify" in before_paths or any("n" in a for a in short):
                raise Block(
                    "This commit skips the commit check (--no-verify). The check is what keeps "
                    "secrets and rewritten tests out of the history. Fix what it found instead."
                )
        elif sub == "push":
            if "--no-verify" in rest:
                raise Block("--no-verify skips the push checks. Fix what they found instead.")
            check_push(rest, where, config)
        lost = lost or loses_work(sub, rest, where if start else None)

    for args in invocations(tokens, "gh"):
        words = [a for a in args if not a.startswith("-")]
        if words[:2] == ["pr", "review"] and any(a in ("--approve", "-a") for a in args):
            raise Ask(
                "This approves a pull request in a person's name. An agent's review is not a "
                "sign-off, so a person confirms the approval."
            )
        if words[:2] == ["pr", "merge"] and "--admin" in args:
            raise Block(
                "--admin merges over the repository's review and check rules. Those rules are the "
                "customer's decision. Wait for the review or the check, or ask the person you work for."
            )

    for i, token in enumerate(tokens):
        if token.endswith("guard.py") and "unlock" in tokens[i + 1: i + 3]:
            raise Block(
                "Releasing a locked test is a person's decision. Say why the test is wrong; "
                "they run unlock in their own terminal."
            )

    if lost:  # asked last, so a question never replaces a block
        ask_before_losing(lost)

    for pattern in BUILT_IN_PRODUCTION_COMMANDS + list(config["production_commands"]):
        if re.search(pattern, command, re.S):
            raise Ask(
                "This command changes production directly. A person approves it here, "
                "or the change goes out through a merged pull request instead."
            )


def run_hook():
    try:
        event = json.load(sys.stdin)
        tool = event.get("tool_name", "")
        tool_input = event.get("tool_input") or {}
        cwd = event.get("cwd") or os.getcwd()
        if tool in ("Bash", "PowerShell"):
            check_command(tool_input, cwd)
        else:
            check_file_edit(tool_input, cwd)
    except Block as stop:
        print(f"Guardrail: {stop}", file=sys.stderr)
        return 2
    except Ask as pause:
        print(json.dumps({
            "hookSpecificOutput": {
                "hookEventName": "PreToolUse",
                "permissionDecision": "ask",
                "permissionDecisionReason": f"Guardrail: {pause}",
            }
        }))
        return 0
    except Exception as err:  # a guard that cannot run must not wave the action through
        print(
            f"Guardrail: the check itself failed ({type(err).__name__}: {err}), so the action is "
            f"blocked. A person fixes {GUARD_DIR}/ or removes its entry from {SETTINGS_FILE}.",
            file=sys.stderr,
        )
        return 2
    return 0


# ---------------------------------------------------------------- check (commit and pull request)

def added_lines(diff):
    """Yield (commit label, file, line number, text) for every line a diff adds."""
    where, path, line = "", None, 0
    for raw in diff.splitlines():
        if re.fullmatch(r"commit [0-9a-f]{4,40}", raw):
            where, path = raw + " ", None
        elif raw.startswith("+++ "):
            path = raw[6:] if raw.startswith("+++ b/") else None
        elif raw.startswith("@@"):
            m = re.match(r"@@ -\S+ \+(\d+)", raw)
            line = int(m.group(1)) if m else 0
        elif raw.startswith("+") and path:
            yield where, path, line, raw[1:]
            line += 1


def run_check(argv):
    root = repo_root(os.getcwd())
    if not root:
        print("guardrails: not inside a git repository", file=sys.stderr)
        return 1
    config = load_config(root)

    history = None
    if argv[:1] == ["--staged"]:
        selector, label = ["--cached"], "this commit"
    elif len(argv) == 2 and argv[0] == "--range" and not argv[1].startswith("-") and argv[1].count("...") == 1:
        selector, label = [argv[1]], f"the change {argv[1]}"
        history = argv[1].replace("...", "..")
    else:
        print("usage: guard.py check --staged | --range <base>...<head>", file=sys.stderr)
        return 1

    try:
        if history:
            # Every commit on the branch, not only where it ends up: a credential that was
            # added and later removed is still in the history that gets merged.
            names = git(["log", "--format=", "--name-only", "--diff-filter=ACMR", history], root, check=True)
            diff = git(["log", "-p", "-U0", "--no-color", "--no-ext-diff", "--format=commit %h", history], root, check=True)
        else:
            names = git(["diff", *selector, "--name-only", "--diff-filter=ACMR"], root, check=True)
            diff = git(["diff", *selector, "-U0", "--no-color", "--no-ext-diff"], root, check=True)
    except RuntimeError as err:
        print(f"guardrails: could not read {label}: {err}", file=sys.stderr)
        return 1

    problems = []
    for name in sorted(set(names.splitlines()) - {""}):
        if is_env_file(name, config["env_files_allowed"]):
            problems.append(f"{name}: an environment file. These hold credentials and stay out of git.")
    for where, path, line, text in added_lines(diff):
        for rule, shown, mark in find_secrets(text, config["allowed_secrets"]):
            problems.append(f"{where}{path}:{line}: {rule} {shown} [fingerprint {mark}]")

    if selector == ["--cached"]:
        touched = set((git(["diff", "--cached", "--name-only"], root) or "").splitlines())
        for rel, sha in sorted(read_locks(root).items()):
            if rel not in touched:
                continue
            locked, staged = blob_text(root, sha), blob_text(root, f":{rel}")
            if locked is None or staged is None or not keeps_locked_lines(locked, staged):
                problems.append(
                    f"{rel}: a locked test was changed or removed. The fix changes the code, not "
                    f"the test. A person releases it with: python3 {GUARD_FILE} unlock {rel}"
                )

    if not problems:
        print(f"guardrails: {label} is clear")
        return 0
    print(f"guardrails: {label} is blocked\n", file=sys.stderr)
    for problem in problems:
        print(f"  {problem}", file=sys.stderr)
    print(
        "\nRemove the credential, and replace it at its provider if it was real. One named with a "
        "commit is in the branch's history even if a later commit took it out: replace it, then "
        "squash or rebuild the branch. A value that is "
        f"safe to publish can be cleared by a person adding its fingerprint to allowed_secrets in {CONFIG_FILE}.",
        file=sys.stderr,
    )
    return 1


# ---------------------------------------------------------------- lock, unlock, status, install

def run_lock(paths):
    root = repo_root(os.getcwd())
    if not root or not paths:
        print("usage: guard.py lock <test file>...  (inside a git repository)", file=sys.stderr)
        return 1
    locks = read_locks(root)
    for given in paths:
        rel = relative(os.path.abspath(given), root)
        if rel is None or not (root / rel).is_file():
            print(f"guardrails: {given} is not a file in this repository", file=sys.stderr)
            return 1
        if rel in locks:
            locked = blob_text(root, locks[rel])
            if locked is None or not keeps_locked_lines(locked, (root / rel).read_text()):
                print(
                    f"guardrails: {rel} is already locked and its locked lines have changed. "
                    "A person unlocks it before it can be locked again.",
                    file=sys.stderr,
                )
                return 1
        locks[rel] = git(["hash-object", "-w", "--", rel], root, check=True)
        print(f"locked {rel}")
    write_locks(root, locks)
    return 0


def run_unlock(paths):
    root = repo_root(os.getcwd())
    if not root or not paths:
        print("usage: guard.py unlock <test file>... | --all", file=sys.stderr)
        return 1
    if not sys.stdin.isatty():
        print(
            "guardrails: unlock is a person's decision. Run it yourself, in your own terminal.",
            file=sys.stderr,
        )
        return 1
    locks = read_locks(root)
    if paths == ["--all"]:
        released, locks = sorted(locks), {}
    else:
        released = []
        for given in paths:
            rel = relative(os.path.abspath(given), root)
            if rel in locks:
                del locks[rel]
                released.append(rel)
    write_locks(root, locks)
    for rel in released:
        print(f"unlocked {rel}")
    if not released:
        print("nothing was locked under that name")
    return 0


def pre_commit_path(root):
    """Where this repository's commit check lives, and whether that folder is shared."""
    shared = git(["config", "--get", "core.hooksPath"], root)
    hooks_dir = git(["rev-parse", "--git-path", "hooks"], root) or ".git/hooks"
    folder = Path(hooks_dir) if os.path.isabs(hooks_dir) else Path(root) / hooks_dir
    return folder / "pre-commit", bool(shared)


def layers(root):
    """Which of the three layers are in place: [(name, in place?, detail)]."""
    settings = root / SETTINGS_FILE
    hooked = settings.is_file() and GUARD_FILE in settings.read_text()
    pre_commit, _ = pre_commit_path(root)
    committing = pre_commit.is_file() and GUARD_FILE in pre_commit.read_text()
    return [
        ("In the session (Claude Code)", hooked, SETTINGS_FILE),
        ("At every commit (any tool, this copy of the repository only)", committing, str(pre_commit)),
        ("On every pull request (GitHub)", (root / WORKFLOW_FILE).is_file(), WORKFLOW_FILE),
    ]



# ---------------------------------------------------------------- project verification

VERIFY_FILE = ".guardrails/verification.json"
VERIFY_WORKFLOW = ".github/workflows/verification.yml"
LEVELS = ("Standard", "Enhanced", "Formal")
VERIFY_JOB = """name: Project verification

on:
  pull_request:
  merge_group:

permissions:
  contents: read

jobs:
  verification:
    name: Project verification
    runs-on: ubuntu-24.04
    timeout-minutes: 35
    steps:
      - uses: actions/checkout@3d3c42e5aac5ba805825da76410c181273ba90b1  # v7
        with:
          fetch-depth: 0
          persist-credentials: false
      - name: Verify the proposed merge
        env:
          BASE_SHA: ${{ github.event.pull_request.base.sha || github.event.merge_group.base_sha }}
        run: python3 -I .guardrails/guard.py verify --base "$BASE_SHA"
"""


def local_path(root, name):
    """Do not follow links into another checkout, even through a parent directory."""
    if not isinstance(name, str) or not re.fullmatch(r"[A-Za-z0-9_.-]+(?:/[A-Za-z0-9_.-]+)*", name):
        raise RuntimeError("use a repository-relative path without spaces")
    path = root
    for part in name.split("/"):
        path = path / part
        if part in {".", "..", ".git"} or path.is_symlink():
            raise RuntimeError(f"unsafe path {name}")
    return path


def check_policy(policy):
    if not isinstance(policy, dict) or set(policy) != {"level", "financial", "test", "challenge", "proof_runner", "targets"}:
        raise RuntimeError(f"invalid project settings in {VERIFY_FILE}")
    level = policy["level"]
    if level not in LEVELS or type(policy["financial"]) is not bool:
        raise RuntimeError("choose Standard, Enhanced or Formal")
    if policy["financial"] and level != "Formal":
        raise RuntimeError("deterministic financial calculations require Formal")
    if not policy["test"] or (level != "Standard" and not policy["challenge"]):
        raise RuntimeError("provide --test for all levels and --challenge for Enhanced and Formal")
    targets = policy["targets"]
    if not isinstance(targets, list) or any(not isinstance(t, str) or len(t.split()) < 2 for t in targets):
        raise RuntimeError("each proof target must name the verifier and its input")
    if level == "Formal" and (not policy["proof_runner"] or not targets):
        raise RuntimeError("Formal requires --proof-runner and at least one --target or a Formal plan")
    if level != "Formal" and (policy["proof_runner"] is not None or targets):
        raise RuntimeError("proof targets require Formal")
    if level == "Standard" and policy["challenge"] is not None:
        raise RuntimeError("use Enhanced or Formal for a challenge")
    paths = [policy[k] for k in ("test", "challenge", "proof_runner") if policy[k] is not None]
    if any(not isinstance(s, str) or not s for s in paths) or len(set(paths)) != len(paths):
        raise RuntimeError("each check needs its own executable path")
    return paths


def plan_requirements(filename):
    data = json.loads(Path(filename).read_text())
    if not isinstance(data, dict) or data.get("status") not in ("IN_SYNC", "NO_PRODUCT"):
        raise RuntimeError("resolve contract drift before project setup")
    if (data.get("code_drift") or {}).get("changed"):
        raise RuntimeError("resolve code drift before project setup")
    rows = data["verification"]["rows"]
    if not isinstance(rows, list) or not rows:
        raise RuntimeError("a checked delivery plan needs verification rows")
    level, financial, targets = "Standard", False, set()
    for row in rows:
        value = row["level"]
        if value not in LEVELS or not (row["verification"] == value + " / Other" or
                                       (row["verification"] == "Formal / Financial" and value == "Formal")):
            raise RuntimeError("invalid verification row")
        financial |= row["verification"] == "Formal / Financial"
        if LEVELS.index(value) > LEVELS.index(level):
            level = value
        if value == "Formal":
            target = row["proof"]["Verifier"]
            if not isinstance(target, str) or len(target.split()) < 2:
                raise RuntimeError("incomplete Formal target")
            targets.add(target)
    if financial and level != "Formal":
        raise RuntimeError("financial work requires Formal")
    return level, financial, targets


def validate_checks(root, policy, tracked=False):
    paths = check_policy(policy)
    for name in paths:
        path = local_path(root, name)
        if not path.is_file() or not os.access(path, os.X_OK):
            raise RuntimeError(f"missing executable project check {name}")
    files = [GUARD_FILE, VERIFY_FILE, VERIFY_WORKFLOW, *paths]
    for name in files:
        local_path(root, name)
    if tracked:
        for name in files:
            mode = git(["ls-tree", "HEAD", "--", name], root, check=True)
            if not mode or (name in paths and not mode.startswith("100755 ")):
                raise RuntimeError(f"candidate must include {name} with its required permissions")
    return files


def setup_verification(root, args):
    parser = argparse.ArgumentParser(prog="guard.py install")
    parser.add_argument("--plan", help="local output of contract.py check --json")
    parser.add_argument("--level", choices=LEVELS)
    parser.add_argument("--financial", action="store_true")
    parser.add_argument("--test", help="executable for behavior and runtime checks")
    parser.add_argument("--challenge", help="executable for generated or adversarial cases")
    parser.add_argument("--proof-runner", help="reviewed executable following the Formal release protocol")
    parser.add_argument("--target", action="append", default=[], help="proof identifier, never executed")
    opts = parser.parse_args(args)
    if not (opts.plan or opts.level):
        parser.error("supply --plan or --level")
    level, financial, targets = plan_requirements(opts.plan) if opts.plan else ("Standard", False, set())
    desired = opts.level or level
    if LEVELS.index(desired) < LEVELS.index(level):
        raise RuntimeError("cannot lower the approved verification level")
    config = local_path(root, VERIFY_FILE)
    workflow = local_path(root, VERIFY_WORKFLOW)
    if workflow.exists() and workflow.read_text() != VERIFY_JOB:
        raise RuntimeError(f"existing {VERIFY_WORKFLOW} differs, left untouched")
    if local_path(root, VERIFY_WORKFLOW[:-3] + "yaml").exists():
        raise RuntimeError("existing verification.yaml needs review")
    old = json.loads(config.read_text()) if config.exists() else None
    if config.exists():
        check_policy(old)
        if LEVELS.index(desired) < LEVELS.index(old["level"]):
            raise RuntimeError("keep the stronger installed level")
        targets.update(old["targets"])
        financial |= old["financial"]
    policy = dict(level=desired, financial=opts.financial or financial,
                  targets=sorted(targets.union(opts.target)))
    for key in ("test", "challenge", "proof_runner"):
        prior = (old or {}).get(key)
        path = getattr(opts, key) or prior
        if prior and path != prior:
            raise RuntimeError(f"review changes to the existing {key} before replacing it")
        policy[key] = path
    files = validate_checks(root, policy)
    ignored = ignored_by_git(root, files)
    if ignored:
        raise RuntimeError(f"git ignores required verification files: {', '.join(ignored)}")
    return policy, old


def installed_verification(root):
    if not local_path(root, GUARD_FILE).is_file():
        raise RuntimeError("missing installed guard")
    policy = json.loads(local_path(root, VERIFY_FILE).read_text())
    validate_checks(root, policy)
    if local_path(root, VERIFY_WORKFLOW).read_text() != VERIFY_JOB:
        raise RuntimeError("project verification workflow is missing or changed")
    return policy


def clean_head(root):
    sha = git(["rev-parse", "HEAD"], root, check=True)
    if git(["status", "--porcelain", "--untracked-files=normal"], root, check=True):
        raise RuntimeError("verification requires a clean candidate checkout")
    return sha


def run_verification(args):
    parser = argparse.ArgumentParser(prog="guard.py verify")
    parser.add_argument("--plan", help="report an issue after verifying the whole project")
    parser.add_argument("--base", help="full approved base commit to check for downgrades")
    opts = parser.parse_args(args)
    root = repo_root(os.getcwd())
    if not root:
        raise RuntimeError("run verify in the candidate repository")
    head = clean_head(root)
    policy = installed_verification(root)
    validate_checks(root, policy, tracked=True)
    if opts.plan:
        level, financial, targets = plan_requirements(opts.plan)
        if (LEVELS.index(policy["level"]) < LEVELS.index(level) or
                (financial and not policy["financial"]) or not targets.issubset(policy["targets"])):
            raise RuntimeError("installed checks do not cover the issue plan")
    if opts.base is not None:
        if not re.fullmatch(r"[0-9a-f]{40}", opts.base):
            raise RuntimeError("missing or invalid base revision")
        git(["merge-base", "--is-ancestor", opts.base, head], root, check=True)
        if git(["ls-tree", opts.base, "--", VERIFY_FILE], root, check=True):
            base = json.loads(git(["show", opts.base + ":" + VERIFY_FILE], root, check=True))
            check_policy(base)
            if (LEVELS.index(policy["level"]) < LEVELS.index(base["level"]) or
                    (base["financial"] and not policy["financial"]) or
                    not set(base["targets"]).issubset(policy["targets"])):
                raise RuntimeError("candidate weakens the base verification policy")
            for key in ("test", "challenge", "proof_runner"):
                if base[key] and base[key] != policy[key]:
                    raise RuntimeError(f"candidate redirects the approved {key}")
    result = {"revision": head, "level": policy["level"], "financial": policy["financial"]}
    for key in ("test", "challenge", "proof_runner"):
        name = policy[key]
        if name is None:
            continue
        proof = key == "proof_runner"
        proc = subprocess.run([str(local_path(root, name))], cwd=root, stdin=subprocess.DEVNULL,
                              stdout=subprocess.PIPE if proof else sys.stderr,
                              env=dict(os.environ, PYTHONDONTWRITEBYTECODE="1"),
                              text=True, timeout=900)
        if proc.returncode:
            raise RuntimeError(f"{key} failed (exit {proc.returncode})")
        if clean_head(root) != head or installed_verification(root) != policy:
            raise RuntimeError("the candidate changed during verification")
        if proof:
            report = json.loads(proc.stdout)
            if (not isinstance(report, dict) or report.get("verified") != policy["targets"] or
                    report.get("binding") != "passed" or report.get("negative_control") != "rejected"):
                raise RuntimeError("proof must cover planned targets, match the application and reject a bad case")
            result.update({k: report[k] for k in ("verified", "binding", "negative_control")})
        result[key] = "passed"
    # Project proof must match the entire policy above. An individual release needs
    # the exact subset it planned, even if another issue added unrelated targets.
    if opts.plan:
        result["project_targets"] = policy["targets"]
        result["verified"] = sorted(targets)
    print(json.dumps(result, sort_keys=True))
    return 0


def run_status():
    root = repo_root(os.getcwd())
    if not root:
        print("guardrails: not inside a git repository", file=sys.stderr)
        return 1
    state = layers(root)
    for name, ok, detail in state:
        print(f"  {'on ' if ok else 'OFF'}  {name}: {detail}")
    locks = read_locks(root)
    print(f"  locked tests on {current_branch(root)}: {', '.join(sorted(locks)) or 'none'}")
    if os.path.lexists(root / VERIFY_FILE) or (root / VERIFY_WORKFLOW).is_file() and (root / VERIFY_WORKFLOW).read_text() == VERIFY_JOB:
        policy = installed_verification(root)
        print(f"  Project verification: {policy['level']} configured locally. Hosted status and merge rules not checked.")
    else:
        print("  Project verification: not configured")
    return 0 if all(ok for _, ok, _ in state) else 1


def reason(err):
    return err.strerror or str(err)


def put_file(path, text, shown, lost, failed, executable=False):
    """Write a file install owns. A refusal is reported in plain words, not as a crash:
    an agent's sandbox often protects the settings file, and a traceback hides that."""
    try:
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(text)
        if executable:
            path.chmod(0o755)
    except OSError as err:
        failed.append(f"{shown}: {reason(err)}. {lost}")
        return False
    return True


def ignored_by_git(root, paths):
    """Those of `paths` a plain 'git add' would skip. Files git already tracks are not listed."""
    return [
        path for path in paths
        if subprocess.run(["git", "check-ignore", "-q", path], cwd=str(root), capture_output=True).returncode == 0
    ]


def run_install(args):
    root = repo_root(os.getcwd())
    if not root:
        print("guardrails: run install inside the project's git repository", file=sys.stderr)
        return 1
    done, todo, failed = [], [], []
    for name in (GUARD_FILE, CONFIG_FILE, WORKFLOW_FILE, SETTINGS_FILE):
        local_path(root, name)
    if not args and os.path.lexists(root / VERIFY_FILE):
        old = json.loads(local_path(root, VERIFY_FILE).read_text())
        check_policy(old)
        args = ["--level", old["level"]]
    setup = setup_verification(root, args) if args else None

    target = root / GUARD_FILE
    source = Path(__file__).resolve()
    try:
        target.parent.mkdir(parents=True, exist_ok=True)
        if source != target.resolve():
            shutil.copyfile(source, target)
    except OSError as err:
        raise RuntimeError(f"could not write {GUARD_FILE}: {reason(err)}. Nothing was set up.")
    done.append(GUARD_FILE)

    config = root / CONFIG_FILE
    if not config.exists() and put_file(
        config, json.dumps(DEFAULT_CONFIG, indent=2) + "\n", CONFIG_FILE,
        "The built-in settings apply until it is there.", failed,
    ):
        done.append(CONFIG_FILE)

    settings_path = root / SETTINGS_FILE
    in_session_off = "The in-session block is not on."
    try:
        settings = json.loads(settings_path.read_text()) if settings_path.is_file() else {}
    except ValueError:
        settings = None
        todo.append(f"{SETTINGS_FILE} is not valid JSON, so the in-session block was not added. Fix the file and run install again.")
    except OSError as err:
        settings = None
        failed.append(f"{SETTINGS_FILE}: {reason(err)}. {in_session_off}")
    if settings is not None and not isinstance(settings, dict):
        todo.append(f"{SETTINGS_FILE} is not valid JSON, so the in-session block was not added. Fix the file and run install again.")
    elif settings is not None and GUARD_FILE not in json.dumps(settings):
        settings.setdefault("hooks", {}).setdefault("PreToolUse", []).append(HOOK_ENTRY)
        if put_file(settings_path, json.dumps(settings, indent=2) + "\n", SETTINGS_FILE, in_session_off, failed):
            done.append(SETTINGS_FILE)

    pre_commit, shared = pre_commit_path(root)
    add_line = f'python3 "$(git rev-parse --show-toplevel)/{GUARD_FILE}" check --staged || exit 1'
    if pre_commit.exists() and GUARD_FILE in pre_commit.read_text():
        pass
    elif shared:
        todo.append(
            f"This repository takes its commit checks from a shared folder ({pre_commit.parent}), "
            f"which was left alone. Add this line to its pre-commit file: {add_line}"
        )
    elif pre_commit.exists():
        todo.append(f"{pre_commit} already exists and was left alone. Add this line to it: {add_line}")
    elif put_file(pre_commit, PRE_COMMIT, str(pre_commit), "The commit check is not on.", failed, executable=True):
        done.append(f"{pre_commit} (this copy of the repository only)")

    workflow = root / WORKFLOW_FILE
    if not workflow.exists() and put_file(
        workflow, WORKFLOW, WORKFLOW_FILE, "The pull request check is not on.", failed
    ):
        done.append(WORKFLOW_FILE)

    if setup and not failed:
        policy, old = setup
        if not (root / VERIFY_WORKFLOW).exists():
            with (root / VERIFY_WORKFLOW).open("x") as out:
                out.write(VERIFY_JOB)
        if old != policy:
            (root / VERIFY_FILE).write_text(json.dumps(policy, indent=2) + "\n")
        installed_verification(root)
        done.append(f"{policy['level']} project verification in {VERIFY_FILE} and {VERIFY_WORKFLOW}")
        todo.append("Commit the verification files and reviewed checks. Run python3 -I .guardrails/guard.py verify on a clean candidate.")
        todo.append("Confirm Project verification passes on GitHub and require it on the default branch.")
    print("Set up:")
    for item in done:
        print(f"  {item}")
    if failed:
        print("\nCould not set up:")
        for item in failed:
            print(f"  {item}")
        print(
            "\n  Nothing was removed. Once the file can be written, run install again: it only adds\n"
            "  what is missing. An agent's sandbox often protects the agent's own settings file. If\n"
            "  that is what stopped this, the person you work for runs install themselves, or\n"
            "  approves running it outside the sandbox."
        )
    skipped = ignored_by_git(root, [GUARD_FILE, CONFIG_FILE, SETTINGS_FILE, WORKFLOW_FILE])
    if skipped:
        it = "it" if len(skipped) == 1 else "them"
        todo.append(
            f"git ignores {', '.join(skipped)} in this repository, so a plain 'git add' skips {it}. "
            f"Add {it} with: git add -f {' '.join(skipped)}"
        )
    todo += [
        f"Commit {GUARD_DIR}/, {SETTINGS_FILE} and {WORKFLOW_FILE} through a pull request before any build starts.",
        "Ask whoever administers the repository to make the 'guardrails' check required on the default branch.",
        "Everyone else who works in this repository runs install once, for the commit check in their own copy.",
    ]
    print("\nStill for a person to do:")
    for item in todo:
        print(f"  {item}")
    return 1 if failed else 0


def main(argv):
    if not argv or argv[0] in ("-h", "--help"):
        print(__doc__)
        return 0
    command, rest = argv[0], argv[1:]
    if command == "hook":
        return run_hook()
    try:
        if command == "check":
            return run_check(rest)
        if command == "lock":
            return run_lock(rest)
        if command == "unlock":
            return run_unlock(rest)
        if command == "status":
            return run_status()
        if command == "install":
            return run_install(rest)
        if command == "verify":
            return run_verification(rest)
    except (RuntimeError, OSError, ValueError, AttributeError, KeyError, TypeError, subprocess.TimeoutExpired) as err:
        print(f"guardrails: {err}", file=sys.stderr)
        return 1
    print(f"guardrails: unknown command '{command}'. Run guard.py --help.", file=sys.stderr)
    return 1


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
