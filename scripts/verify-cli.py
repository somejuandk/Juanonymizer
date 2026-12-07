"""Signed-app check. Exercise real CLI processes in an isolated conversation."""
import os
import stat
import subprocess
import sys
import tempfile
import time
import uuid
from pathlib import Path

environment = {"PATH": "/usr/bin:/bin", "LC_CTYPE": "UTF-8"}
if len(sys.argv) == 2:  # Parent is the sandboxed app and this Python inherits its sandbox.
    resources = Path(sys.executable).resolve().parents[2]
    executable = resources.parent / "Helpers/JuanonymizerCLIHelper"
    client_cwd = Path(sys.argv[1])
    test_flag = "--cli-check-space-here"
else:  # Launched from Terminal by verify-privacy.py; exercise the standalone signature.
    resources = Path(sys.argv[2]).resolve()
    executable = resources.parent / "MacOS/Juanonymizer"
    client_cwd = None
    test_flag = "--cli-check-space"
temporary = tempfile.TemporaryDirectory()
alias = Path(temporary.name) / "juanonymizer"
alias.symlink_to(executable)
test_id = str(uuid.uuid4()).upper()
directory = Path(sys.argv[1]) / ("CLI-test-" + test_id)
canary = ("demo-" + str(uuid.uuid4()) + "@example.com").encode()


def call(*args, data=b"", stdin=None, code=0):
    result = subprocess.run([alias, test_flag, test_id, *args], input=data if stdin is None else None, stdin=stdin,
                            capture_output=True, timeout=180, env=environment, cwd=client_cwd)
    assert result.returncode == code, (args[0], result.returncode)
    assert result.stderr and canary not in result.stderr, args[0]
    return result.stdout, result.stderr.decode()


try:
    if client_cwd is not None:
        # Only the sandboxed test parent may launch the inheriting helper directly.
        unsafe = Path(temporary.name) / "unsafe"
        unsafe.mkdir()
        unsafe.chmod(0o750)
        denied = subprocess.run([executable, "--cli-check-space", test_id, "--cli-daemon"],
                                cwd=unsafe, capture_output=True, timeout=20, env=environment)
        assert denied.returncode == 5 and not list(unsafe.iterdir())
    assert call("status")[1].strip() == "Ingen aktiv samtale. Koblinger: 0. Model indlæst: nej."
    assert call("restore", data=b"[MAIL_1]", code=4)[0] == b""
    assert call("new")[0] == b""
    assert call("status")[1].strip() == "Aktiv samtale. Koblinger: 0. Model indlæst: nej."
    text = canary + b"\n"
    masked, details = call("protect", "-", data=text)
    assert masked == b"[MAIL_1]\n" and "Skjulte forekomster: 1." in details
    assert call("restore", data=masked)[0] == text
    assert call("protect", data=b"anden@example.com / " + canary)[0] == b"[MAIL_2] / [MAIL_1]"
    assert call("status")[1].strip() == "Aktiv samtale. Koblinger: 2. Model indlæst: ja."
    first_cache, = [p for p in directory.iterdir() if p.is_dir()]
    # Restore and status keep the conversation active but must let the model expire.
    deadline = time.monotonic() + 8
    while first_cache.exists():
        assert time.monotonic() < deadline, "model did not unload"
        assert call("restore", "-", data=masked)[0] == text
        call("status")
        time.sleep(0.2)
    assert call("status")[1].strip() == "Aktiv samtale. Koblinger: 2. Model indlæst: nej."
    assert call("restore", data=masked)[0] == text
    assert call("protect", data=b"anden@example.com")[0] == b"[MAIL_2]"
    second_cache, = [p for p in directory.iterdir() if p.is_dir()]
    assert second_cache != first_cache
    assert call("status")[1].strip() == "Aktiv samtale. Koblinger: 2. Model indlæst: ja."
    info = (directory / "session.sock").stat()
    assert stat.S_ISSOCK(info.st_mode) and info.st_uid == os.geteuid()
    assert stat.S_IMODE(directory.stat().st_mode) == 0o700
    assert stat.S_IMODE(info.st_mode) & 0o077 == 0
    assert call("protect", data=b"x" * 100001, code=3)[0] == b""
    boundary = ("ø" * 100000).encode()
    assert call("restore", data=boundary)[0] == boundary
    assert call("restore", data=boundary + b"x", code=3)[0] == b""
    for action in ("protect", "restore"):
        assert call(action, str(resources / "NOTICE"), code=2)[0] == b""
    assert call("restore", data=b"\xff", code=2)[0] == b""
    assert call("new")[0] == b"" and "Koblinger: 0." in call("status")[1]
    reply, details = call("restore", data=masked)
    assert reply == masked and "Ukendte pladsholdere: 1." in details
    source = "Line Holm fra support kan nås på 12 34 56 78 eller line@example.com. Lines sag haster."
    expected = "[PERSON_1] fra support kan nås på [TELEFON_1] eller [MAIL_1]. [PERSON_1]s sag haster."
    assert call("protect", data=source.encode())[0] == expected.encode()
    assert call("restore", data=expected.encode())[0] == source.encode()
    assert call("restore", data=b"Hej [PERSON_1].")[0] == b"Hej Line Holm."
    # The caller opens the file, exactly as with "protect < notat.txt".
    note = "Mødet er fredag kl. 12.".encode()
    with tempfile.TemporaryFile() as stream:
        stream.write(note)
        stream.seek(0)
        assert call("protect", stdin=stream)[0] == note
    assert call("stop")[0] == b"" and not (directory / "session.sock").exists()
    assert call("restore", data=masked, code=4)[0] == b""

    call("protect", data=canary)
    # No status requests here: the daemon must wake and release both on its own.
    idle_cache, = [p for p in directory.iterdir() if p.is_dir()]
    deadline = time.monotonic() + 8
    while idle_cache.exists():
        assert time.monotonic() < deadline, "idle model still running"
        time.sleep(0.1)
    assert (directory / "session.sock").exists()
    deadline = time.monotonic() + 12
    while (directory / "session.sock").exists():
        assert time.monotonic() < deadline, "idle session still running"
        time.sleep(0.1)
    assert "Ingen aktiv" in call("status")[1]
    assert call("restore", data=masked, code=4)[0] == b""
    assert [p.name for p in directory.iterdir()] == ["daemon.lock"]
    assert (directory / "daemon.lock").read_bytes() == b""
    print("OK: CLI-rundtur, delte pladsholdere, nulstilling, stdin, modeludløb og genindlæsning, samtaleudløb, stop og tom låsefil.")
    print(canary.decode())  # The outer privacy check searches recently changed files for it.
finally:
    call("stop")
    temporary.cleanup()
    if directory.exists() and sorted(p.name for p in directory.iterdir()) == ["daemon.lock"]:
        (directory / "daemon.lock").unlink()
        directory.rmdir()
