"""Run inside the packaged Python. Check all 20 recorded NER cases and rule coverage."""
import json
import re
import runpy
import sys
from pathlib import Path
from types import SimpleNamespace

root = Path(__file__).resolve().parents[1]
scanner = runpy.run_path(str(Path(sys.executable).resolve().parents[2] / "scan.py"))
model = scanner["load_model"]()
records = json.loads((root / "docs/model-selection/dacy-reference.json").read_text())
assert len(records) == 20
for number, item in enumerate(records, start=1):
    actual = [[e.start_char, e.end_char, e.label_, e.text] for e in model(item["original"]).ents]
    assert actual == item["expected"], f"DaCy reference {number}"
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

# Only an issued type and decimal number may shield the text inside brackets.
for value in ["Line Holm_1980", "line_holm", "line_1980", "PERSON_holm"]:
    text = f"Ring til [{value}] inden fredag kl. 12."
    pieces = scanner["scan"](model, text)["pieces"]
    assert "".join(p["text"] for p in pieces) == text
    assert any(p.get("kind") and value in p["text"] for p in pieces), pieces
    assert "fredag kl. 12" in "".join(p["text"] for p in pieces if "kind" not in p)
for value in ("[PERSON_1]", "[REG_NR_12]", "[SKJULT_2]", "[ person_1 ]"):
    assert scanner["scan"](model, value)["pieces"] == [{"text": value}]
print("Bracketed names, usernames and literal placeholders passed")

# Person aliases from the locked fictional calibration cases, including case 3's departments.
calibration = (root / "docs/model-selection/calibration.md").read_text()
for number, groups in [
    (2, [("Jonas Bak", "Jonas")]),
    (3, [("Mette fra økonomi",), ("Mette fra salg", "salgs-Mette"), ("Anders",)]),
    (5, [("Sara Lind", "Sara")]),
]:
    section = calibration.split(f"## {number}.", 1)[1]
    text = re.search(r"^> (.+)", section, re.MULTILINE)[1].replace("[[", "").replace("]]", "")
    pieces = scanner["scan"](model, text)["pieces"]
    assert "".join(piece["text"] for piece in pieces) == text
    identities = {p["text"]: p.get("identity") for p in pieces if p.get("kind") == "PERSON"}
    for names in groups:
        assert all(identities[n] == names[0] for n in names), identities

support_note = "Line Holm fra support kan nås på 12 34 56 78 eller line@example.com. Lines sag haster."
pieces = scanner["scan"](model, support_note)["pieces"]
assert "".join(p["text"] for p in pieces) == support_note
assert [(p["text"], p["identity"]) for p in pieces if p.get("kind") == "PERSON"] == [
    ("Line Holm", "Line Holm"), ("Line", "Line Holm"),
]
preview = "".join(f"[{p['kind']}]" if "kind" in p else p["text"] for p in pieces)
assert preview == "[PERSON] fra support kan nås på [TELEFON] eller [MAIL]. [PERSON]s sag haster."
print("Full name, visible department and possessive alias passed")

ambiguous = "Line Holm mødte Line Bak. Line kom først."
people = scanner["scan"](model, ambiguous)["pieces"]
assert {p.get("identity") for p in people if p.get("kind") == "PERSON"} == {"Line Holm", "Line Bak", "Line"}

# Cross a preferred sentence break inside an otherwise unpunctuated long note.
sample = "Der er stadig tid inden fredag kl. 12 og beløbet er 12.500 kr. "
long_text = (sample * 47 + "Sara Lind kan kontaktes på 00 12 34 56. CPR: 140280-0000. ") * 7 + "Sara er klar."
pieces = scanner["scan"](model, long_text)["pieces"]
assert "".join(p["text"] for p in pieces) == long_text
for kind, expected in [("PERSON", ["Sara Lind"]*7+["Sara"]), ("TELEFON", ["00 12 34 56"]*7), ("CPR", ["140280-0000"]*7)]:
    assert [p["text"] for p in pieces if p.get("kind") == kind] == expected, kind
assert all(p["identity"] == "Sara Lind" for p in pieces if p.get("kind") == "PERSON")
assert not any("fredag" in p["text"] or "12.500" in p["text"] for p in pieces if "kind" in p)
print("Calibration 2/3/5, ambiguous names and long note passed")

# Put a first and last name on opposite sides of the whitespace fallback.
boundary_text = ("x " * 1497) + "Line Holm" + (" venter" * 250)
crossing = scanner["scan"](model, boundary_text)["pieces"]
assert any(p.get("kind") == "PERSON" and p["text"] == "Line Holm" for p in crossing)
try:
    scanner["scan"](model, "x" * (scanner["MAX_CHARS"] + 1))
except ValueError as error:
    assert "100.000" in str(error)
else:
    raise AssertionError("Expected upper limit")

# Issue 6: exact spans keep surrounding labels, deadlines and punctuation useful.
field_cases = [
    ("tlf 12345678", "12345678", "TELEFON"),
    ("12 34 56 78", "12 34 56 78", "TELEFON"),
    ("M: +45 12 34 56 78", "+45 12 34 56 78", "TELEFON"),
    ("cpr 1402800000", "1402800000", "CPR"),
    ("140280-0000", "140280-0000", "CPR"),
    ("kontonr. 0000123456", "0000123456", "KONTO"),
    ("Tlf. 1234 5678", "1234 5678", "TELEFON"),
    ("1234 5678", "1234 5678", "TELEFON"),
    ("Mobil: 12345678", "12345678", "TELEFON"),
    ("Mob. 12345678", "12345678", "TELEFON"),
    ("M: 12345678", "12345678", "TELEFON"),
    ("Direkte: 12345678", "12345678", "TELEFON"),
    ("1402800000", "1402800000", "CPR"),
    ("Send til Nørregade 8, st. tv., 8000 Aarhus C.", "Nørregade 8, st. tv., 8000 Aarhus C", "ADRESSE"),
    ("Postnummeret er 8000 Aarhus C.", "8000 Aarhus C", "ADRESSE"),
    ("fødselsdato 14.02.1980", "14.02.1980", "FØDSELSDATO"),
    ("IBAN DK5000400440116243", "DK5000400440116243", "KONTO"),
    ("medlemsnummer 48217", "48217", "MEDLEMSNR"),
    ("sagsnr. 2026-48217", "2026-48217", "SAGSNR"),
    ("kundenr. 48217", "48217", "KUNDENR"),
    ("Se https://www.linkedin.com/in/line-holm/.", "https://www.linkedin.com/in/line-holm/", "PROFILE_URL"),
    ("Se linkedin.com/in/line-holm.", "linkedin.com/in/line-holm", "PROFILE_URL"),
]
for text, value, kind in field_cases:
    pieces = scanner["scan"](model, text)["pieces"]
    actual = "".join(f"[{p['kind']}]" if "kind" in p else p["text"] for p in pieces)
    assert actual == text.replace(value, f"[{kind}]"), (text, actual)
for text in ["fredag kl. 12", "torsdag kl. 14", "12.500 kr.", "den 3. marts", "1. maj", "kl. 17",
             "frist 14.02.1980", "3102990000", "2025 2026", "1234 5678 kr."]:
    assert scanner["scan"](model, text)["pieces"] == [{"text": text}], text
print(f"{len(field_cases)} Danish field formats and ten context checks passed")

# Compare exact spans with and without DaCy, so NER cannot mask a missing rule.
street_addresses = [
    "Strandvejen 100, 2900 Hellerup", "Hovedgaden 12", "Rådhuspladsen 1, 1550 København V",
    "H.C. Andersens Boulevard 27", "Åboulevarden 31, 8000 Aarhus C", "Nørre Alle 7",
    "Søndervangen 4", "Birkehaven 22", "Ved Stranden 18", "Vester Voldgade 4, 2. th.",
    "Kongens Nytorv 13", "Gl. Kongevej 60", "Sankt Annæ Plads 13",
    "Ny Østergade 3", "Amagerbrogade 12, 3. sal",
]
regressions = [(s, "[ADRESSE]") for s in street_addresses] + [
    ("mobilnr. 12345678", "mobilnr. [TELEFON]"),
    ("Mobilnummer: 12 34 5678", "Mobilnummer: [TELEFON]"),
    ("telefon: 12 345 678", "telefon: [TELEFON]"),
    ("0045 12345678", "[TELEFON]"),
    ("født 14/2-1980", "født [FØDSELSDATO]"),
    ("født d. 14. februar 1980", "født d. [FØDSELSDATO]"),
    ("kundenummer K-48217", "kundenummer [KUNDENR]"),
    ("sag nr. 48217", "sag nr. [SAGSNR]"),
    ("konto 1234 0000123456", "konto [REG_NR] [KONTO]"),
    ("På Hovedgaden 12 er der åbent.", "På [ADRESSE] er der åbent."),
    ("Se Vestergade 12 for detaljer.", "Se [ADRESSE] for detaljer."),
    ("Kunden Nørregade 8 har ringet.", "Kunden [ADRESSE] har ringet."),
]
unchanged = [
    "I alle 3 tilfælde gik det godt.",
    "Til alle 12 medarbejdere: husk fristen.",
    "For alle 5 afdelinger gælder det samme.",
    "Vi skal have 3 kopier og I have 2 options.",
    "På vej 2 gange om ugen.",
    "Der er en facade 3 meter høj.",
    "Hun er undervejs 20 minutter.",
    "Mødet er fredag kl. 12 og koster 12.500 kr.",
    "Den 3. marts og 1. maj 2026.",
    "Kontakt os inden torsdag kl. 14.",
    "Hele Vejen 3 gange.",
    "Projektet Park 2 og Have 3 er klar.",
]
# The rules leave the initial town name alone. DaCy independently tags it as LOC.
lyngby = "Lyngby Hovedgade 4B, 1. tv., 2800 Kongens Lyngby"
for mode, pipeline, lyngby_preview in [
    ("rules alone", lambda _: SimpleNamespace(ents=()), "Lyngby [ADRESSE]"),
    ("packaged DaCy", model, "[STED] [ADRESSE]"),
]:
    fields = regressions + [(lyngby, lyngby_preview)]
    for text, expected in fields + [(s, s) for s in unchanged]:
        pieces = scanner["scan"](pipeline, text)["pieces"]
        assert "".join(p["text"] for p in pieces) == text
        actual = "".join(f"[{p['kind']}]" if "kind" in p else p["text"] for p in pieces)
        assert actual == expected, (mode, text, actual, expected)
    print(f"{mode}: {len(fields)} exact field previews and {len(unchanged)} unchanged sentences passed")
