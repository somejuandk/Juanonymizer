"""Bundle only the fictional inputs and expected DaCy spans used by --check-scans."""
import shutil
import sys
from pathlib import Path

root = Path(__file__).resolve().parents[1]
dest = Path(sys.argv[1]) / "Verification"
suite = dest / "scripts"
suite.mkdir(parents=True, exist_ok=True)
for name in ("verify-scans.py", "verify-cli.py"):
    shutil.copyfile(root / "scripts" / name, suite / name)
records = Path("docs/model-selection")
(dest / records).mkdir(parents=True, exist_ok=True)
for name in ("calibration.md", "dacy-reference.json"):
    shutil.copyfile(root / records / name, dest / records / name)
