"""Sign nested Mach-O executables first; then seal the complete application."""
import subprocess
import sys
from pathlib import Path

app = Path(sys.argv[1])
identity = sys.argv[2]
magic = {bytes.fromhex(n) for n in ("feedface","cefaedfe","feedfacf","cffaedfe","cafebabe","bebafeca","cafebabf","bfbafeca")}
flags = ["--force", "--sign", identity]
if identity != "-":
    flags.extend(["--options", "runtime", "--timestamp"])
entitlements = Path(__file__).resolve().parents[1] / "app"
python = app / "Contents/Resources/Runtime/bin/python3.11"
for item in (app / "Contents/Resources/Runtime").rglob("*"):
    if item.is_symlink() or not item.is_file():
        continue
    with item.open("rb") as f:
        header = f.read(4)
    if header in magic:
        extra = ["--entitlements", str(entitlements / "Python.entitlements")] if item == python else []
        subprocess.run(["codesign", *flags, *extra, str(item)], check=True, stdout=subprocess.DEVNULL, stderr=subprocess.PIPE)
subprocess.run(["codesign", *flags, "--entitlements", str(entitlements / "Python.entitlements"),
                str(app / "Contents/Helpers/JuanonymizerCLIHelper")], check=True)
subprocess.run(["codesign", *flags, "--entitlements", str(entitlements / "App.entitlements"), str(app)], check=True)
subprocess.run(["codesign", "--verify", "--deep", "--strict", str(app)], check=True)
