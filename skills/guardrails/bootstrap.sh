#!/bin/sh
# Run from the trusted skill folder before using guard.py on a new machine.
# These are the only two packages needed to start the installer.
set -eu
has_python() {
  python3 -I -c 'import sys; sys.exit(sys.version_info < (3,9))' >/dev/null 2>&1
}
has_git() {
  git --version >/dev/null 2>&1
}
if has_python && has_git; then exit 0; fi
set --
case "$(uname -s)" in
  Darwin)
    if ! command -v brew >/dev/null 2>&1; then
      echo "Install the macOS developer tools or Homebrew to provide Git and Python 3.9+." >&2
      exit 1
    fi
    has_git || set -- "$@" git
    has_python || set -- "$@" python
    brew install "$@"
    ;;
  Linux)
    if ! command -v apt-get >/dev/null 2>&1 || [ "$(id -u)" != 0 ]; then
      echo "The runner needs Git and Python 3.9+. No privileged installation attempted." >&2
      exit 1
    fi
    has_git || set -- "$@" git
    has_python || set -- "$@" python3
    apt-get update
    DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends "$@" ca-certificates
    ;;
  *) echo "Provide Git and Python 3.9+ on this platform." >&2; exit 1 ;;
esac
if ! has_python || ! has_git; then
  echo "Ensure the installed Git and Python 3.9+ are on PATH before continuing." >&2
  exit 1
fi
