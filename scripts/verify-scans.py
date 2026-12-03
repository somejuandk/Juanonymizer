"""Run inside the packaged Python. Check all 20 recorded NER cases and rule coverage."""
import json
import runpy
import sys
from pathlib import Path

root = Path(__file__).resolve().parents[1]
scanner = runpy.run_path(str(Path(sys.executable).resolve().parents[2] / "scan.py"))
model = scanner["load_model"]()
records = sorted((root / "docs/model-selection").glob("round-*.record.json"))
assert len(records) == 20
for record in records:
    item = json.loads(record.read_text())
    actual = [[e.start_char, e.end_char, e.label_, e.text] for e in model(item["original"]).ents]
    assert actual == item["raw"]["dacy"], record.name
examples = [
    ("CPR-nr. 140280-0000", "140280-0000", "CPR"),
    ("Min CPR: 1402800000", "1402800000", "CPR"),
    ("Ring på 00 24 68 10", "00 24 68 10", "TELEFON"),
    ("Skriv til line@example.com.", "line@example.com", "MAIL"),
    ("reg.nr. 0000, konto 0000198274", "0000", "REG_NR"),
    ("reg.nr. 0000, konto 0000198274", "0000198274", "KONTO"),
    ("Koden til nøgleboksen er 8042.", "8042", "ADGANGSKODE"),
]
for text, sensitive, label in examples:
    pieces = scanner["scan"](model, text)["pieces"]
    assert "".join(piece["text"] for piece in pieces) == text
    assert any(piece.get("kind") == label and sensitive in piece["text"] for piece in pieces), label
print(f"{len(records)} reference cases and {len(examples)} field checks passed")

# Exact output also checks that deadlines, punctuation and public links survive.
review_cases = [
    ("Ring til mig på 00 12 34 56 inden fredag.", "Ring til mig på [TELEFON] inden fredag."),
    ("Mit nummer er 00123456.", "Mit nummer er [TELEFON]."),
    ("Mit CPR-nummer er 1402800000.", "Mit CPR-nummer er [CPR]."),
    ("Det gælder ordre 70631. Levering kl. 9–11.", "Det gælder ordre [ORDRENR]. Levering kl. 9–11."),
    ("Ret min profil her: https://tilmelding.example.org/deltagere/ella-vang-427.", "Ret min profil her: [PROFILE_URL]."),
    ("Se min profil (https://example.org/brugere/liva?id=421).", "Se min profil ([PROFILE_URL])."),
    ("Se https://tilmelding.example.org/arrangementer/427.", "Se https://tilmelding.example.org/arrangementer/427."),
    ("Ordrenummer: 00123456.", "Ordrenummer: [ORDRENR]."),
    ("Der var 1402800000 enheder.", "Der var 1402800000 enheder."),
]
for text, expected in review_cases:
    pieces = scanner["scan"](model, text)["pieces"]
    assert "".join(piece["text"] for piece in pieces) == text
    actual = "".join(f"[{p['kind']}]" if "kind" in p else p["text"] for p in pieces)
    assert actual == expected, (text, actual, expected)
print(f"{len(review_cases)} exact preview checks passed")
