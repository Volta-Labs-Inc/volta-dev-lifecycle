#!/usr/bin/env bash
# Run after build.py. Only synthetic data goes into this temporary repository.
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
cd "$root"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_SYSTEM=/dev/null
python3 -I - "$tmp" <<'PY'
from pathlib import Path
import sys, zipfile
out = Path(sys.argv[1])
version = Path("VERSION").read_text().strip()
bundle = Path(f"dist/volta-dev-lifecycle-{version}.zip")
individual = set(Path("dist").glob("*.zip")) - {bundle}
with zipfile.ZipFile(bundle) as all_skills:
    files = set()
    for archive in individual:
        with zipfile.ZipFile(archive) as skill:
            for name in skill.namelist():
                if name in files or skill.read(name) != all_skills.read(name) or skill.read(name) != (Path("skills") / name).read_bytes():
                    sys.exit(f"Unexpected or mismatched file in {archive}: {name}")
                files.add(name)
    if files != set(all_skills.namelist()) or len(individual) != 11:
        sys.exit("Unexpected package contents")
    all_skills.extractall(out)
print(f"Validated {len(files)} files in the bundle and 11 individual archives")
PY

mkdir "$tmp/project"
cd "$tmp/project"
git init -q -b main
git config user.email test@example.invalid
git config user.name "Release test"
cat > Example.dfy <<'DFY'
method Next(x: int) returns (y: int)
  ensures y == x + 1
{ y := x + 1; }
method Main() {
  var n := Next(41);
  print n, "\n";
}
DFY
git add Example.dfy
git commit -qm "Example project"
base=$(git rev-parse HEAD)
cat > prepare <<'PREP'
#!/bin/sh
set -eu
uv venv --python "$(command -v python3)" "$GUARDRAILS_ENV"
echo 'six==1.17.0 --hash=sha256:4721f391ed90541fddacab5acf947aa0d3dc7d27b2e1e8eda2be8970586c3274' |
    uv pip install --python "$GUARDRAILS_ENV/bin/python" --require-hashes --only-binary :all: -r -
PREP
cat > behavior <<'CHECK'
#!/bin/sh
set -eu
python3 -c 'import six; assert six.__version__ == "1.17.0"'
node -e 'if (41 + 1 !== 42) process.exit(1)'
deno eval 'if (-1 + 1 !== 0) Deno.exit(1)'
gh --version
CHECK
cat > challenge <<'CHECK'
#!/bin/sh
set -eu
test "$(node -p 'BigInt(2)**100n + 1n + ""')" = "$(python3 -c 'print(2**100+1)')"
CHECK
cat > proof <<'PROOF'
#!/bin/sh
set -eu
cp Example.dfy "$GUARDRAILS_ENV/"
cd "$GUARDRAILS_ENV"
dafny run --target:py Example.dfy > result
grep -q '0 errors' result
grep -qx '42' result
sed 's/y := x + 1/y := x - 1/' Example.dfy > Broken.dfy
code=0
dafny verify Broken.dfy > failure 2>&1 || code=$?
test "$code" = 4
grep -qi postcondition failure
echo '{"verified":["dafny run --target:py Example.dfy"],"binding":"passed","negative_control":"rejected"}'
PROOF
chmod +x prepare behavior challenge proof
sh "$tmp/guardrails/bootstrap.sh"
python3 -I "$tmp/guardrails/guard.py" install --no-install --level Formal \
  --prepare prepare --test behavior --challenge challenge --proof-runner proof \
  --target 'dafny run --target:py Example.dfy' --require 'python3>=3.13' \
  --require uv --require gh --require node --require deno
git add .
git commit -qm "Install project checks"
# Expose only the bootstrap tools to the installer, even on provisioned runners.
mkdir "$tmp/base"
for tool in git python3 sh bash dirname uname readlink sed grep cp; do
  ln -s "$(command -v "$tool")" "$tmp/base/$tool"
done
verify() {
  PATH="$tmp/base" python3 -I .guardrails/guard.py verify --base "$base" --prefix "$tmp/tools" "$@"
}
if verify --no-install > "$tmp/before" 2>&1; then
  echo "Unexpected success without tools" >&2
  exit 1
fi
grep -q 'dafny.*missing' "$tmp/before"
verify
verify --no-install
