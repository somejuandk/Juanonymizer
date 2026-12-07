"""Trim build utilities and install the locked packages in a fresh staging directory."""
import shutil
import sys
from pathlib import Path

site, wheels, runtime = map(Path, sys.argv[1:])
assert site == runtime / "lib/python3.11/site-packages"
assert runtime.parent.name == "Resources" and runtime.parent.parent.name == "Contents"
shutil.rmtree(site)
wheels.rename(site)
# Console entry points carry build-machine shebangs and are unused by the app.
shutil.rmtree(site / "bin", ignore_errors=True)
for path in (runtime / "bin").iterdir():
    if path.name != "python3.11":
        path.unlink()
for directory in [runtime / "include", runtime / "share", runtime / "lib/pkgconfig"]:
    shutil.rmtree(directory, ignore_errors=True)
for filename in ("uv_cache.json", "direct_url.json"):
    for path in site.glob("*.dist-info/" + filename):
        path.unlink()
for cache in list(runtime.rglob("__pycache__")):
    if cache.exists():
        shutil.rmtree(cache)
