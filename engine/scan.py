"""Scan Danish plain text with the bundled DaCy pipeline. Offsets are Python code points."""
import json
import re
import sys
from pathlib import Path

RULES = (
    ("PROFILE_URL", r"""(?P<value>https?://[^\s/<>"']+/(?:[^\s/?#<>"']+/)*(?:deltagere|profil(?:er)?|profiles?|brugere|users)/[^\s<>"']+)"""),
    ("CPR", r"\bcpr(?:[- ]?(?:nr\.?|nummer(?:et)?))?\s*(?:er\b\s*)?[:.]?\s*(?P<value>\d{6}[- ]?\d{4})\b"),
    ("CPR", r"(?<!\d)(?P<value>\d{6}-\d{4})(?!\d)"),
    ("MAIL", r"(?P<value>[\w.+%-]+@[\w.-]+\.[^\W\d_]{2,})"),
    ("REG_NR", r"\breg(?:istrerings)?\.?[- ]?(?:nr\.?|nummer)\s*[:.]?\s*(?P<value>\d{4})\b"),
    ("KONTO", r"\bkonto(?:nr\.?|nummer)?\s*[:.]?\s*(?P<value>\d{6,14})\b"),
    ("ADGANGSKODE", r"\b(?:nøgleboks(?:ens)?\s+(?:kode|pinkode)|kode[n]?\s+til\s+nøgleboksen)\s*(?:er|:)?\s*(?P<value>\d{4,8})\b"),
    ("ORDRENR", r"\bordre(?:[- ]?(?:nr\.?|nummer(?:et)?))?\s*(?:er\b\s*)?[:#]?\s*(?P<value>\d+)\b"),
    ("TELEFON", r"\bmit\s+(?:telefon)?nummer\s*(?:er\b\s*)?:?\s*(?P<value>(?:\+45\s*)?\d{8})\b"),
    ("TELEFON", r"(?<!\w)(?P<value>(?:\+45[ -]?)?\d{2}[ -]\d{2}[ -]\d{2}[ -]\d{2})(?!\d)"),
    ("TELEFON", r"(?:\+45\s*|\b(?:tlf\.?|telefon(?:nummer)?|ring(?:e)?(?: tilbage)?(?: til| på)?)\s*[:.]?\s*)(?P<value>\d{8})\b"),
)
PATTERNS = [(kind, re.compile(pattern, re.IGNORECASE)) for kind, pattern in RULES]
LABELS = {"PER": "PERSON", "ORG": "ORGANISATION", "LOC": "STED", "MISC": "OPLYSNING"}


def load_model():
    import da_dacy_small_trf
    import spacy
    import torch

    torch.set_num_threads(2)
    directory = Path(da_dacy_small_trf.__file__).parent / "da_dacy_small_trf-0.2.0"
    components = json.loads((directory / "meta.json").read_text())["pipeline"]
    return spacy.load(directory, exclude=[c for c in components if c not in {"transformer", "ner"}])


def scan(model, text):
    if not isinstance(text, str) or not text.strip() or len(text) > 4000:
        raise ValueError("Indsæt mellem 1 og 4.000 tegn.")
    candidates = []
    for priority, (kind, pattern) in enumerate(PATTERNS):
        for match in pattern.finditer(text):
            start, end = match.span("value")
            if kind == "PROFILE_URL":
                # Leave sentence punctuation and surrounding prose brackets in place.
                value = match["value"].rstrip(".,;:!?")
                for left, right in (("(", ")"), ("[", "]"), ("{", "}")):
                    while value.endswith(right) and value.count(right) > value.count(left):
                        value = value[:-1]
                end = start + len(value)
            # Include the international prefix when it belongs to a compact number.
            if kind == "TELEFON" and match.group().startswith("+45"):
                start = match.start()
            candidates.append((start, end, priority, kind))
    for entity in model(text).ents:
        candidates.append((entity.start_char, entity.end_char, len(PATTERNS), LABELS.get(entity.label_, "OPLYSNING")))

    # Cover the full union of intersecting spans. A high-priority field supplies its type.
    regions = []
    for start, end, priority, kind in sorted(candidates):
        if regions and start < regions[-1][1]:
            left, right, old_priority, old_kind = regions.pop()
            chosen_priority, chosen_kind = min((old_priority, old_kind), (priority, kind))
            regions.append((left, max(right, end), chosen_priority, chosen_kind))
        else:
            regions.append((start, end, priority, kind))
    pieces, cursor = [], 0
    for start, end, _, kind in regions:
        if start > cursor:
            pieces.append({"text": text[cursor:start]})
        pieces.append({"text": text[start:end], "kind": kind})
        cursor = end
    if cursor < len(text):
        pieces.append({"text": text[cursor:]})
    return {"pieces": pieces}


if __name__ == "__main__":
    try:
        request = json.load(sys.stdin)
        response = scan(load_model(), request["text"])
        print(json.dumps(response, ensure_ascii=False))
    except Exception:
        print(json.dumps({"error": "Scanningen kunne ikke gennemføres."}))
        sys.exit(1)
