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
for item in (app / "Contents/Resources/Runtime").rglob("*"):
    if item.is_symlink() or not item.is_file():
        continue
    with item.open("rb") as f:
        header = f.read(4)
    if header in magic:
        subprocess.run(["codesign", *flags, str(item)], check=True, stdout=subprocess.DEVNULL, stderr=subprocess.PIPE)
subprocess.run(["codesign", *flags, str(app)], check=True)
subprocess.run(["codesign", "--verify", "--deep", "--strict", str(app)], check=True)
