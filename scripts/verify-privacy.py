"""Check the signed candidate and scan newly written files for an in-memory canary."""
import os
import plistlib
import re
import subprocess
import sys
import time
from pathlib import Path


def entitlements(path):
    result = subprocess.run(["codesign", "-d", "--entitlements", ":-", str(path)],
                            capture_output=True, check=True)
    return plistlib.loads(result.stdout)


def contains(path, needles):
    overlap = max(map(len, needles)) - 1
    with path.open("rb") as stream:
        tail = b""
        while block := stream.read(1024 * 1024):
            chunk = tail + block
            if any(needle in chunk for needle in needles):
                return True
            tail = chunk[-overlap:]
    return False


app = Path(sys.argv[1]).resolve()
python = app / "Contents/Resources/Runtime/bin/python3.11"
helper = app / "Contents/Helpers/JuanonymizerCLIHelper"
for path in (app, python, helper):
    policy = entitlements(path)
    assert policy.get("com.apple.security.app-sandbox") is True
    assert bool(policy.get("com.apple.security.inherit")) == (path != app)
    assert not any(policy.get("com.apple.security.files.user-selected." + access)
                   for access in ("read-only", "read-write"))
    assert not any(policy.get("com.apple.security.network." + name) for name in ("client", "server"))
start = time.time() - 2
canary = subprocess.check_output([app / "Contents/MacOS/Juanonymizer", "--check-privacy"]).strip()
assert re.fullmatch(rb"demo-[0-9a-f-]{36}@example\.com", canary)
print("Sandbox, denied Python connection, scan cache and both clipboard forms passed.")
library = Path.home() / "Library"
container = library / "Containers/dk.juanonymizer.mac/Data"
cli = subprocess.check_output([sys.executable, "-IB", Path(__file__).with_name("verify-cli.py"),
                               container / "Library/Application Support", app / "Contents/Resources"]).splitlines()
assert len(cli) == 2 and cli[0].startswith(b"OK: CLI-")
assert re.fullmatch(rb"demo-[0-9a-f-]{36}@example\.com", cli[1]) and cli[1] != canary
print(cli[0].decode())
for base in (container / "tmp", container / "Library", library / "Logs", library / "Application Support"):
    inspected = 0
    skipped = []
    hits = 0
    for directory, _, filenames in os.walk(base, onerror=skipped.append):
        for name in filenames:
            path = Path(directory) / name
            try:
                if path.is_symlink() or not path.is_file() or path.stat().st_mtime < start:
                    continue
                inspected += 1
                hits += contains(path, (canary, cli[1]))
            except OSError as error:
                skipped.append(error)
    # Avoid displaying names or unrelated file contents from the user's directories.
    print(base.relative_to(Path.home()), "changed files:", inspected, "matches:", hits, "unreadable:", len(skipped))
    assert hits == 0
