"""Read the current public verification guide without installing or running release code."""
import argparse
import hashlib
import io
import json
from pathlib import Path
import re
import sys
from http.client import HTTPException
from zlib import error as CompressionError
from urllib.request import urlopen
from zipfile import BadZipFile, ZipFile

REPO = "Volta-Labs-Inc/volta-dev-lifecycle"
LATEST = f"https://api.github.com/repos/{REPO}/releases/latest"
GUIDE = "scope/references/verification.md"
LOCAL = Path(__file__).resolve().parent.parent / GUIDE
MAX_GUIDE = 256 * 1024


def fetch(url, limit):
    with urlopen(url, timeout=8) as response:
        data = response.read(limit + 1)
    if len(data) > limit:
        raise ValueError("public release response exceeded the size limit")
    return data


def published():
    release = json.loads(fetch(LATEST, 1024 * 1024))
    tag = release["tag_name"]
    if release["draft"] or release["prerelease"] or not re.fullmatch(r"v?[0-9]+(?:\.[0-9]+){2}", tag):
        raise ValueError("expected a published stable release")
    # A skill has its own version. Discover the asset instead of inferring its name from the set.
    asset, = [a for a in release["assets"] if re.fullmatch(r"scope-[0-9]+(?:\.[0-9]+){2}\.zip", a["name"])]
    url = f"https://github.com/{REPO}/releases/download/{tag}/{asset['name']}"
    archive = fetch(url, 8 * 1024 * 1024)
    if asset.get("digest") != "sha256:" + hashlib.sha256(archive).hexdigest():
        raise ValueError("could not verify the public archive digest")
    with ZipFile(io.BytesIO(archive)) as package:
        member, = [m for m in package.infolist() if m.filename == GUIDE]
        if not 0 < member.file_size <= MAX_GUIDE:
            raise ValueError("unexpected guide size")
        text = package.read(member).decode("utf-8")
        if not text.strip():
            raise ValueError("empty verification guide")
    return tag, text


def resolve(offline=False):
    reason = "offline mode"
    if not offline:
        try:
            tag, guide = published()
        except (OSError, ValueError, TypeError, KeyError, AttributeError, BadZipFile, RuntimeError, EOFError, HTTPException, CompressionError) as exc:
            reason = f"public release unavailable or invalid ({type(exc).__name__})"
        else:
            return f"Latest published guide · https://github.com/{REPO}/releases/tag/{tag}", guide
    text = LOCAL.read_text(encoding="utf-8")
    if not text.strip():
        raise ValueError("empty installed guide")
    return f"Installed guide · freshness unconfirmed ({reason})", text


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--offline", action="store_true", help="use the adjacent scope guide without contacting GitHub")
    try:
        source, guide = resolve(parser.parse_args().offline)
    except (OSError, ValueError) as exc:
        sys.exit(f"No usable verification guide ({type(exc).__name__}). Report the policy gap.")
    print(source)
    print(guide)
