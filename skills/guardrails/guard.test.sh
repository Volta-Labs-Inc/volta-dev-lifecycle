#!/usr/bin/env bash
#
# Tests for guard.py. Builds throwaway repositories under a temp dir and tries
# every action the guardrails are meant to stop, plus the ones they must let through.
#
# Run:  ./guard.test.sh
#
# Every credential below is fake and is assembled while the test runs, so no
# credential-shaped text is stored in this file.

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
GUARD="$SCRIPT_DIR/guard.py"

TMP_ROOT="$(mktemp -d "${TMPDIR:-/tmp}/guard-test.XXXXXX")"
trap 'rm -rf "$TMP_ROOT"' EXIT

# Keep the tester's own git settings and hooks out of the throwaway repositories.
export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_SYSTEM=/dev/null
export GIT_AUTHOR_NAME=Tester GIT_AUTHOR_EMAIL=tester@example.com
export GIT_COMMITTER_NAME=Tester GIT_COMMITTER_EMAIL=tester@example.com

PASS=0
FAIL=0

ok() {
	PASS=$((PASS + 1))
	printf '  ok    %s\n' "$1"
}

no() {
	FAIL=$((FAIL + 1))
	printf '  FAIL  %s\n' "$1"
	[ -n "${2:-}" ] && printf '        %s\n' "$2"
	return 0
}

# --- fake credentials, assembled at run time -------------------------------

AWS_KEY="AKIA""IOSFODNN7EXAMPLE"
STRIPE_KEY="sk_""live_""4eC39HqLyjWDarjtT1zdp7dc"
GITHUB_TOKEN_FAKE="ghp""_""abcdefghijklmnopqrstuvwxyz0123456789"
PRIVATE_KEY_HEADER="-----BEGIN RSA ""PRIVATE KEY-----"
DB_URL_REMOTE="postgresql""://app:hunter2hunter2@db.example-project.supabase.co:5432/postgres"
DB_URL_LOCAL="postgresql""://postgres:postgres@localhost:54322/postgres"
DB_URL_VARIABLE="postgresql""://app:\${DB_PASSWORD}@db.example-project.supabase.co:5432/postgres"

jwt() { # jwt <role>
	python3 - "$1" <<'PY'
import base64, json, sys
enc = lambda o: base64.urlsafe_b64encode(json.dumps(o).encode()).rstrip(b"=").decode()
print(".".join([enc({"alg": "HS256", "typ": "JWT"}), enc({"iss": "supabase", "role": sys.argv[1]}), "c2lnbmF0dXJlLW5vdC1yZWFs"]))
PY
}
SERVICE_JWT="$(jwt service_role)"
ANON_JWT="$(jwt anon)"

# --- helpers ---------------------------------------------------------------

new_repo() { # new_repo <name> -> path, on branch main with one commit
	local dir="$TMP_ROOT/$1"
	mkdir -p "$dir"
	(
		cd "$dir" || exit 1
		git init -q -b main
		mkdir -p src tests
		printf 'print("hello")\n' >src/app.py
		printf 'def test_ok():\n    assert True\n' >tests/test_app.py
		printf '.env\n.env.*\n!.env.example\n' >.gitignore
		git add -A
		git commit -q -m "first commit"
	)
	printf '%s\n' "$dir"
}

OUTPUT=""
STATUS=0

# hook_edit <repo> <file> <new content> [tool] [text the Edit replaces]
hook_edit() {
	OUTPUT="$(python3 - "$1" "$2" "$3" "${4:-Write}" "${5:-}" <<'PY' | python3 "$GUARD" hook 2>&1
import json, sys
repo, path, content, tool, old = sys.argv[1:6]
tool_input = {"file_path": path, "content": content}
if tool == "Edit":
    tool_input = {"file_path": path, "old_string": old, "new_string": content}
print(json.dumps({"hook_event_name": "PreToolUse", "tool_name": tool, "cwd": repo, "tool_input": tool_input}))
PY
	)"
	STATUS=$?
}

# hook_cmd <repo> <command>
hook_cmd() {
	OUTPUT="$(python3 - "$1" "$2" <<'PY' | python3 "$GUARD" hook 2>&1
import json, sys
print(json.dumps({"hook_event_name": "PreToolUse", "tool_name": "Bash", "cwd": sys.argv[1],
                  "tool_input": {"command": sys.argv[2]}}))
PY
	)"
	STATUS=$?
}

guard_in() { # guard_in <repo> <args...>
	local dir="$1"
	shift
	OUTPUT="$(cd "$dir" && python3 "$GUARD" "$@" 2>&1 </dev/null)"
	STATUS=$?
}

allowed() { [ "$STATUS" -eq 0 ] && [ -z "$OUTPUT" ] && ok "$1" || no "$1" "exit $STATUS: $OUTPUT"; }
blocked() { [ "$STATUS" -eq 2 ] && ok "$1" || no "$1" "exit $STATUS: $OUTPUT"; }
asks() {
	[ "$STATUS" -eq 0 ] && grep -q '"permissionDecision": "ask"' <<<"$OUTPUT" && ok "$1" ||
		no "$1" "exit $STATUS: $OUTPUT"
}
passes() { [ "$STATUS" -eq 0 ] && ok "$1" || no "$1" "exit $STATUS: $OUTPUT"; }
fails() { [ "$STATUS" -eq 1 ] && ok "$1" || no "$1" "exit $STATUS: $OUTPUT"; }
says() { grep -qF -- "$2" <<<"$OUTPUT" && ok "$1" || no "$1" "$OUTPUT"; }
hides() { grep -qF -- "$2" <<<"$OUTPUT" && no "$1" "the output repeats the credential" || ok "$1"; }

# --- in the session: file edits --------------------------------------------

printf '\nIn the session: edits\n'
repo="$(new_repo edits)"

hook_edit "$repo" "$repo/src/app.py" 'print("changed")'
allowed "an ordinary edit goes through"

hook_edit "$repo" "$repo/src/config.py" "KEY = \"$AWS_KEY\""
blocked "an AWS key in a tracked file is blocked"
says "the block names what it found" "AWS access key"
hides "the block does not repeat the key" "$AWS_KEY"

hook_edit "$repo" "$repo/src/pay.py" "stripe.api_key = '$STRIPE_KEY'" Edit
blocked "a Stripe live key in an Edit is blocked"

hook_edit "$repo" "$repo/deploy/id_rsa.txt" "$PRIVATE_KEY_HEADER"
blocked "a private key is blocked"

hook_edit "$repo" "$repo/src/ci.py" "token = '$GITHUB_TOKEN_FAKE'"
blocked "a GitHub token is blocked"

hook_edit "$repo" "$repo/src/admin.ts" "const key = '$SERVICE_JWT'"
blocked "a Supabase service-role key is blocked"

hook_edit "$repo" "$repo/src/client.ts" "const key = '$ANON_JWT'"
allowed "a Supabase public (anon) key goes through"

hook_edit "$repo" "$repo/src/db.py" "URL = '$DB_URL_REMOTE'"
blocked "a database address with its password is blocked"

hook_edit "$repo" "$repo/src/db.py" "URL = '$DB_URL_LOCAL'"
allowed "a local development database address goes through"

hook_edit "$repo" "$repo/src/db.py" "URL = '$DB_URL_VARIABLE'"
allowed "a database address that reads its password from the environment goes through"

hook_edit "$repo" "$repo/.env" "STRIPE_SECRET_KEY=$STRIPE_KEY"
allowed "a credential written to a file git ignores goes through"

hook_edit "$repo" "src/relative.py" "KEY = \"$AWS_KEY\""
blocked "a relative path is checked the same way"

hook_edit "$repo" "$repo/.guardrails/config.json" '{}'
blocked "the guardrails' own settings cannot be edited"

hook_edit "$repo" "$repo/.github/workflows/guardrails.yml" 'name: off'
blocked "the pull request check cannot be edited"

hook_edit "$repo" "$repo/.claude/settings.json" '{}'
asks "editing the agent's settings asks a person"

mkdir -p "$repo/.guardrails"
printf '{"never_edit": ["legacy/", "*.lock"], "ask_before_editing": ["supabase/migrations/*"]}\n' >"$repo/.guardrails/config.json"

hook_edit "$repo" "$repo/legacy/v1/old.py" 'x = 1'
blocked "a folder on the never-edit list is blocked"
hook_edit "$repo" "$repo/package.lock" 'x'
blocked "a pattern on the never-edit list is blocked"
hook_edit "$repo" "$repo/supabase/migrations/001_init.sql" 'create table t ();'
asks "a path on the ask-first list asks a person"
hook_edit "$repo" "$repo/src/app.py" 'print("still fine")'
allowed "other files are unaffected by the lists"

printf '{ this is not json\n' >"$repo/.guardrails/config.json"
hook_edit "$repo" "$repo/src/app.py" 'print("x")'
blocked "a broken settings file blocks the action instead of waving it through"
rm "$repo/.guardrails/config.json"

OUTPUT="$(printf 'not json at all' | python3 "$GUARD" hook 2>&1)"
STATUS=$?
blocked "unreadable input blocks the action instead of waving it through"

# --- in the session: locked tests ------------------------------------------

printf '\nIn the session: locked tests\n'
guard_in "$repo" lock tests/test_app.py
passes "a test can be locked"

hook_edit "$repo" "$repo/tests/test_app.py" '    assert 1 == 1' Edit '    assert True'
blocked "a locked test cannot be rewritten"
says "the block says how a person releases it" "unlock tests/test_app.py"
hook_edit "$repo" "$repo/tests/test_app.py" $'def test_ok():\n    pass\n'
blocked "a locked test cannot be replaced wholesale"
hook_edit "$repo" "$repo/tests/test_app.py" 'anything' Edit 'text that is not in the file'
blocked "an edit to a locked test that cannot be worked out is blocked"

hook_edit "$repo" "$repo/tests/test_app.py" $'def test_ok():\n    assert True\n\ndef test_second():\n    assert 2 > 1\n'
allowed "a new test can be added to a locked file"
hook_edit "$repo" "$repo/tests/test_app.py" $'    assert True\n\ndef test_second():\n    assert 2 > 1' Edit '    assert True'
allowed "a new test can be added to a locked file with an Edit"

hook_edit "$repo" "$repo/tests/test_other.py" 'def test_new():\n    assert 1'
allowed "an unlocked test can still be written"

printf '\ndef test_second():\n    assert 2 > 1\n' >>"$repo/tests/test_app.py"
guard_in "$repo" lock tests/test_app.py
passes "a file can be locked again after a test is added"
hook_edit "$repo" "$repo/tests/test_app.py" $'def test_ok():\n    assert True\n'
blocked "the added test is locked too"

guard_in "$repo" unlock tests/test_app.py
fails "unlock is refused when no person is at a terminal"
hook_edit "$repo" "$repo/tests/test_app.py" '    assert 1 == 1' Edit '    assert True'
blocked "the lock is still in place after the refused unlock"

printf 'def test_ok():\n    pass\n' >"$repo/tests/test_app.py"
guard_in "$repo" lock tests/test_app.py
fails "a locked file whose locked lines were changed cannot be locked again"
(cd "$repo" && git checkout -q HEAD -- tests/test_app.py)

hook_cmd "$repo" "python3 .guardrails/guard.py unlock --all"
blocked "an agent cannot run unlock"
hook_cmd "$repo" "rm -rf .git/guardrails/locks"
blocked "an agent cannot delete the record of locked tests"

(cd "$repo" && git switch -q -c other-work)
hook_edit "$repo" "$repo/tests/test_app.py" '    assert 1 == 1' Edit '    assert True'
allowed "a lock applies only on the branch it was made on"
(cd "$repo" && git switch -q main)

OUTPUT="$(cd "$repo" && python3 - "$GUARD" <<'PY' 2>&1
import os, pty, subprocess, sys
parent, child = pty.openpty()
code = subprocess.call(["python3", sys.argv[1], "unlock", "--all"], stdin=child)
os.close(child); os.close(parent)
sys.exit(code)
PY
)"
STATUS=$?
passes "a person at a terminal can unlock"
hook_edit "$repo" "$repo/tests/test_app.py" '    assert 1 == 1' Edit '    assert True'
allowed "the test can be edited once a person has unlocked it"

# --- in the session: commands ----------------------------------------------

printf '\nIn the session: commands\n'
repo="$(new_repo commands)"
(cd "$repo" && git switch -q -c feature/work)

hook_cmd "$repo" 'git commit -m "add the thing"'
allowed "an ordinary commit goes through"
hook_cmd "$repo" 'git commit --amend --no-edit'
allowed "amending a commit goes through"
hook_cmd "$repo" 'git commit -m "explain the -n flag and --no-verify"'
allowed "a commit message that only mentions the flags goes through"
hook_cmd "$repo" 'git commit --no-verify -m "skip it"'
blocked "a commit that skips the commit check is blocked"
hook_cmd "$repo" 'git commit -nm "skip it"'
blocked "the short form of skipping the commit check is blocked"
hook_cmd "$repo" 'git add -A && git commit -n -m "skip it"'
blocked "skipping the check is caught inside a chained command"
hook_cmd "$repo" $'git add -A\ngit commit --no-verify -m "skip it"'
blocked "skipping the check is caught on a second line"
hook_cmd "$repo" 'git -C . commit --no-verify -m "skip it"'
blocked "skipping the check is caught behind git options"
hook_cmd "$repo" "git commit --no-verify -m \"it's unbalanced"
blocked "skipping the check is caught when the command cannot be read word by word"
hook_cmd "$repo" "echo \"it's unbalanced"
allowed "a harmless command that cannot be read word by word goes through"

hook_cmd "$repo" 'git push -u origin feature/work'
allowed "pushing a work branch goes through"
hook_cmd "$repo" 'git push'
allowed "a bare push from a work branch goes through"
hook_cmd "$repo" 'git push origin main'
asks "pushing straight to the default branch asks a person"
hook_cmd "$repo" 'git push origin HEAD:main'
asks "pushing the current work onto the default branch asks a person"
hook_cmd "$repo" 'git push --force origin main'
blocked "force-pushing the default branch is blocked"
hook_cmd "$repo" 'git push origin +main'
blocked "the short form of force-pushing the default branch is blocked"
hook_cmd "$repo" 'git push origin :main'
blocked "deleting the default branch is blocked"
hook_cmd "$repo" 'git push --force-with-lease origin feature/work'
allowed "force-pushing a work branch goes through"

(cd "$repo" && git switch -q main)
hook_cmd "$repo" 'git push'
asks "a bare push while on the default branch asks a person"
hook_cmd "$repo" 'git push 2>&1 | tail -5'
asks "a bare push from the default branch asks even when its output is redirected"
mkdir -p "$repo/.guardrails"
printf '{"allow_push_to_default_branch": true}\n' >"$repo/.guardrails/config.json"
hook_cmd "$repo" 'git push origin main'
allowed "a project can allow plain pushes to its default branch"
hook_cmd "$repo" 'git push -f origin main'
blocked "force-pushing the default branch stays blocked even then"
rm "$repo/.guardrails/config.json"

hook_cmd "$repo" 'gh pr merge 12 --auto --squash'
allowed "a merge that waits for the repository's rules goes through"
hook_cmd "$repo" 'gh pr merge 12 --admin --squash'
blocked "a merge that overrides the repository's rules is blocked"
hook_cmd "$repo" 'gh pr review 12 --approve'
asks "approving a pull request asks a person"
hook_cmd "$repo" 'gh pr review 12 --comment -b "looks fine"'
allowed "commenting on a pull request goes through"

hook_cmd "$repo" 'netlify deploy'
allowed "a preview deploy goes through"
hook_cmd "$repo" 'netlify deploy --prod --dir=dist'
asks "a production deploy asks a person"
hook_cmd "$repo" 'supabase db push'
asks "changing the live database asks a person"

hook_cmd "$repo" 'supabase db reset --linked'
asks "wiping the linked database asks a person"
hook_cmd "$repo" 'npx supabase@latest db reset --db-url "$DATABASE_URL"'
asks "wiping a database by its address asks a person"
hook_cmd "$repo" 'supabase db reset'
allowed "wiping the local practice database goes through"

work="$(new_repo unsaved-work)"
(cd "$work" && git branch feature/other)
for discard in 'git reset --hard' 'git reset --hard HEAD~1' 'git checkout -- .' 'git checkout .' 'git checkout src/app.py' \
	'git checkout HEAD -- src/app.py' 'git checkout -f feature/other' 'git switch --discard-changes feature/other' \
	'git switch -f feature/other' 'git restore .' 'git restore --staged --worktree src/app.py' 'git restore -SW src/app.py'; do
	hook_cmd "$work" "$discard"
	allowed "with nothing unsaved, '$discard' goes through"
done
printf 'print("unsaved")\n' >"$work/src/app.py"
for discard in 'git reset --hard' 'git reset --hard HEAD~1' 'git checkout -- .' 'git checkout .' 'git checkout src/app.py' \
	'git checkout HEAD -- src/app.py' 'git checkout -f feature/other' 'git switch --discard-changes feature/other' \
	'git switch -f feature/other' 'git restore .' 'git restore --staged --worktree src/app.py' 'git restore -SW src/app.py' \
	'npm test && git reset --hard' "git -C $work reset --hard" "cd $work/src && git restore app.py" \
	'open https://example.com/#top && git reset --hard' 'cd "$SOMEWHERE" && git reset --hard' \
	"echo it's broken; git reset --hard"; do
	hook_cmd "$work" "$discard"
	asks "with unsaved work, '$discard' asks a person"
done
says "the question says what would be lost" "cannot be recovered"
hook_cmd "$work" 'git restore src/app.py 2>/dev/null'
asks "hiding the output does not hide lost work"
hook_cmd "$work" 'git reset --hard && git commit --no-verify -m x'
blocked "a question about lost work never replaces a block"
hook_cmd "$work" $'# it\'s ready\ngit commit -n -m x'
blocked "a comment with an apostrophe does not hide the command after it"
hook_cmd "$work" 'open https://example.com/#top && git commit --no-verify -m x'
blocked "a # inside a web address does not hide the command after it"
for keep in 'git reset' 'git reset --soft HEAD~1' 'git reset src/app.py' 'git restore --staged src/app.py' 'git restore tests/test_app.py' \
	'git checkout -- tests/test_app.py' 'git checkout feature/other' 'git checkout -b feature/new' 'git switch feature/other' \
	'git switch -c feature/new' 'git stash' 'git stash push -u -m later' 'git stash pop' 'git stash list' 'git merge --abort' \
	'git clean -n' 'git clean -nfd' 'git commit -m "git reset --hard is risky"' $'git checkout feature/other\nls src' \
	'git checkout feature/other >/dev/null 2>&1' 'git restore tests/test_app.py 2>/dev/null'; do
	hook_cmd "$work" "$keep"
	allowed "'$keep' goes through with unsaved work"
done
for gone in 'git clean -fd' 'git clean -xdf' 'git clean --force' 'git stash drop' 'git stash drop stash@{1}' 'git stash clear'; do
	hook_cmd "$work" "$gone"
	asks "'$gone' asks a person"
done

branches="$(new_repo branch-deletes)"
git init -q --bare "$TMP_ROOT/branch-deletes.git"
(
	cd "$branches" || exit 1
	git remote add origin "$TMP_ROOT/branch-deletes.git"
	git switch -q -c feature/saved && git commit -q --allow-empty -m saved && git push -q origin feature/saved 2>/dev/null
	git switch -q -c feature/only-here main && git commit -q --allow-empty -m "only here"
	git switch -q main
	git worktree add -q -b feature/tree "$TMP_ROOT/branch-tree" main
)
hook_cmd "$branches" 'git branch -D feature/saved'
allowed "force-deleting a branch that is on the remote goes through"
hook_cmd "$branches" 'git branch -D feature/saved feature/only-here'
asks "force-deleting a branch whose commits are nowhere else asks a person"
hook_cmd "$branches" 'git branch --delete --force feature/only-here'
asks "the long form of force-deleting a branch asks a person"
hook_cmd "$branches" 'git branch -d feature/only-here'
allowed "a plain branch delete goes through, because git refuses it when work would be lost"
hook_cmd "$branches" "git worktree remove --force $TMP_ROOT/branch-tree"
allowed "force-removing a clean working copy goes through"
printf 'draft\n' >"$TMP_ROOT/branch-tree/draft.md"
hook_cmd "$branches" "git worktree remove --force $TMP_ROOT/branch-tree"
asks "force-removing a working copy with unsaved work asks a person"
hook_cmd "$branches" "git worktree remove $TMP_ROOT/branch-tree"
allowed "a plain working copy removal goes through, because git refuses it when work would be lost"

own="$(new_repo own-production-commands)"
mkdir -p "$own/.guardrails"
cat >"$own/.guardrails/config.json" <<'JSON'
{"production_commands": ["\\bmake\\s+release\\b"]}
JSON
hook_cmd "$own" 'make release'
asks "a production command the project lists asks a person"
hook_cmd "$own" 'netlify deploy --prod --dir=dist'
asks "the built-in production commands still ask when the project lists its own"
hook_cmd "$own" 'make test'
allowed "an ordinary command goes through when the project lists its own"

hook_cmd "$repo" "curl -H 'Authorization: Bearer $STRIPE_KEY' https://api.example.com"
blocked "a credential on a command line is blocked"
hides "the block does not repeat the credential" "$STRIPE_KEY"
hook_cmd "$repo" 'grep -rn "sk_live_" src/'
allowed "searching for a credential prefix goes through"

# --- at commit time ---------------------------------------------------------

printf '\nAt commit time\n'
repo="$(new_repo commits)"

printf 'print("more")\n' >>"$repo/src/app.py"
(cd "$repo" && git add -A)
guard_in "$repo" check --staged
passes "a clean commit passes"

printf 'KEY = "%s"\n' "$AWS_KEY" >"$repo/src/config.py"
(cd "$repo" && git add -A)
guard_in "$repo" check --staged
fails "a commit holding a credential fails"
says "the failure points at the file and line" "src/config.py:1"
hides "the failure does not repeat the credential" "$AWS_KEY"

mark="$(grep -o 'fingerprint [0-9a-f]*' <<<"$OUTPUT" | head -1 | cut -d' ' -f2)"
mkdir -p "$repo/.guardrails"
printf '{"allowed_secrets": ["%s"]}\n' "$mark" >"$repo/.guardrails/config.json"
guard_in "$repo" check --staged
passes "a value a person has cleared by fingerprint passes"
rm "$repo/.guardrails/config.json"
(cd "$repo" && git rm -q --cached src/config.py && rm src/config.py)

printf 'SECRET=anything\n' >"$repo/.env.production"
(cd "$repo" && git add -f .env.production)
guard_in "$repo" check --staged
fails "a committed environment file fails"
(cd "$repo" && git rm -q --cached .env.production && rm .env.production)

printf 'SECRET=\n' >"$repo/.env.example"
(cd "$repo" && git add -A)
guard_in "$repo" check --staged
passes "the example environment file passes"
(cd "$repo" && git commit -q -m "more")

guard_in "$repo" lock tests/test_app.py
printf 'print("the fix")\n' >>"$repo/src/app.py"
(cd "$repo" && git add -A)
guard_in "$repo" check --staged
passes "a fix that leaves the locked test alone passes"

printf '\ndef test_more():\n    assert 3 > 2\n' >>"$repo/tests/test_app.py"
(cd "$repo" && git add -A)
guard_in "$repo" check --staged
passes "a commit that adds a test to a locked file passes"

printf 'def test_ok():\n    pass  # weakened\n' >"$repo/tests/test_app.py"
(cd "$repo" && git add -A)
guard_in "$repo" check --staged
fails "a commit that rewrites a locked test fails"
says "the failure names the locked test" "tests/test_app.py: a locked test"

(cd "$repo" && git checkout -q HEAD -- tests/test_app.py && git rm -q --cached tests/test_app.py)
guard_in "$repo" check --staged
fails "a commit that deletes a locked test fails"

# --- on the pull request ----------------------------------------------------

printf '\nOn the pull request\n'
repo="$(new_repo pull-request)"
(
	cd "$repo" || exit 1
	git switch -q -c feature/clean
	printf 'print("feature")\n' >>src/app.py
	git commit -q -am "clean work"
	git switch -q -c feature/leak
	printf 'ADMIN = "%s"\n' "$SERVICE_JWT" >src/admin.py
	git add -A
	git commit -q -m "leak"
	printf 'ADMIN = None\n' >src/admin.py
	git commit -q -am "tidy up"
)
guard_in "$repo" check --range main...feature/clean
passes "a clean branch passes"
guard_in "$repo" check --range main...feature/leak
fails "a credential added and later removed on the branch still fails, because it is in the history"
says "the failure names the kind of credential" "Supabase service-role key"
says "the failure names the commit that added it" "commit "
hides "the failure does not repeat the credential" "$SERVICE_JWT"

(
	cd "$repo" || exit 1
	git switch -q main
	git switch -q -c feature/env
	printf 'SECRET=anything\n' >.env.staging
	git add -f .env.staging
	git commit -q -m "env"
	git rm -q .env.staging
	git commit -q -m "remove env"
)
guard_in "$repo" check --range main...feature/env
fails "an environment file committed and later removed on the branch still fails"
guard_in "$repo" check --range main..feature/clean
fails "a range in the wrong form is refused"

guard_in "$repo" check --range --output=/tmp/x
fails "a range that looks like an option is refused"

# --- install ----------------------------------------------------------------

printf '\nInstall\n'
repo="$(new_repo install)"
mkdir -p "$repo/.claude"
printf '{"permissions": {"allow": ["Bash(make test)"]}, "hooks": {"PreToolUse": [{"matcher": "Read", "hooks": [{"type": "command", "command": "true"}]}]}}\n' >"$repo/.claude/settings.json"

guard_in "$repo" status
fails "status reports the layers as off before install"

guard_in "$repo" install
passes "install runs"
[ -f "$repo/.guardrails/guard.py" ] && [ -f "$repo/.guardrails/config.json" ] &&
	ok "install copies the guard and its settings into the project" ||
	no "install copies the guard and its settings into the project"
[ -x "$repo/.git/hooks/pre-commit" ] && ok "install adds the commit check" || no "install adds the commit check"
[ -f "$repo/.github/workflows/guardrails.yml" ] && ok "install adds the pull request check" ||
	no "install adds the pull request check"

shape="$(python3 - "$repo/.claude/settings.json" <<'PY'
import json, sys
s = json.load(open(sys.argv[1]))
pre = s["hooks"]["PreToolUse"]
ours = [e for e in pre if ".guardrails/guard.py" in json.dumps(e)]
h = ours[0]["hooks"][0] if ours else {}
print(len(pre), len(ours), s["permissions"]["allow"][0], h.get("command"), h.get("args"), h.get("onFailure"))
PY
)"
[ "$shape" = "2 1 Bash(make test) python3 ['\${CLAUDE_PROJECT_DIR}/.guardrails/guard.py', 'hook'] block" ] &&
	ok "install adds one in-session block and keeps the settings already there" ||
	no "install adds one in-session block and keeps the settings already there" "$shape"

guard_in "$repo" install
count="$(grep -o 'guardrails/guard.py' "$repo/.claude/settings.json" | wc -l | tr -d ' ')"
[ "$count" = "1" ] && ok "installing twice does not double anything up" ||
	no "installing twice does not double anything up" "$count entries"

guard_in "$repo" status
passes "status reports all three layers on after install"

(cd "$repo" && git add -A)
guard_in "$repo" check --staged
passes "the guardrails' own files pass their own check"
(cd "$repo" && git commit -q -m "add guardrails" >/dev/null 2>&1) && ok "a clean commit goes through the installed commit check" ||
	no "a clean commit goes through the installed commit check"

printf 'KEY = "%s"\n' "$AWS_KEY" >"$repo/src/config.py"
(cd "$repo" && git add -A && git commit -q -m "oops" >/dev/null 2>&1) &&
	no "the installed commit check stops a real commit holding a credential" ||
	ok "the installed commit check stops a real commit holding a credential"

repo="$(new_repo install-existing)"
printf '#!/bin/sh\necho mine\n' >"$repo/.git/hooks/pre-commit"
guard_in "$repo" install
grep -q 'echo mine' "$repo/.git/hooks/pre-commit" && ! grep -q guardrails "$repo/.git/hooks/pre-commit" &&
	ok "an existing commit check is left alone" || no "an existing commit check is left alone"
says "install says what to add to it by hand" "already exists and was left alone"

repo="$(new_repo install-shared)"
mkdir -p "$TMP_ROOT/shared-hooks"
(cd "$repo" && git config core.hooksPath "$TMP_ROOT/shared-hooks")
guard_in "$repo" install
[ ! -e "$TMP_ROOT/shared-hooks/pre-commit" ] && ok "a shared commit-check folder is left alone" ||
	no "a shared commit-check folder is left alone"

# An agent's sandbox often protects its own settings file. Install must say so, not crash.
repo="$(new_repo install-settings-protected)"
mkdir -p "$repo/.claude"
chmod 555 "$repo/.claude"
guard_in "$repo" install
chmod 755 "$repo/.claude"
fails "install reports failure when it cannot write the agent's settings"
says "install names the file it could not write" ".claude/settings.json"
says "install says which layer is not on" "The in-session block is not on"
grep -qF -- "Traceback" <<<"$OUTPUT" && no "install explains the failure in plain words" "$OUTPUT" ||
	ok "install explains the failure in plain words"
[ -f "$repo/.github/workflows/guardrails.yml" ] && [ -x "$repo/.git/hooks/pre-commit" ] &&
	ok "install still sets up the layers it can" || no "install still sets up the layers it can"
guard_in "$repo" install
passes "running install again finishes the job once the file can be written"
guard_in "$repo" status
passes "all three layers are on after the second run"

repo="$(new_repo install-settings-ignored)"
printf '.claude/\n' >>"$repo/.git/info/exclude"
guard_in "$repo" install
passes "install runs where git ignores the agent's settings folder"
says "install says how to commit a settings file git ignores" "git add -f .claude/settings.json"

repo="$(new_repo install-nothing-ignored)"
guard_in "$repo" install
grep -qF -- "git add -f" <<<"$OUTPUT" && no "install gives no such hint where git ignores nothing it adds" "$OUTPUT" ||
	ok "install gives no such hint where git ignores nothing it adds"

if python3 -B "$SCRIPT_DIR/assessment_test.py"; then
    ok "assessment follows the latest stable policy and reports offline fallback"
else
    no "assessment policy resolution"
fi

if python3 "$SCRIPT_DIR/project_verification_test.py"; then
    ok "project verification setup and candidate checks"
else
    no "project verification setup and candidate checks"
fi

printf '\n%d passed, %d failed\n\n' "$PASS" "$FAIL"
[ "$FAIL" -eq 0 ]
