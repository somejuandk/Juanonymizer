"""Scan Danish plain text with the bundled DaCy pipeline. Offsets are Python code points."""
from collections import defaultdict
from datetime import date
import json
import re
import sys
from pathlib import Path

STREET_TYPE = (
    r"(?:vej(?:en)?|gade(?:n)?|plads(?:en)?|torv(?:et)?|stræde(?:t)?|"
    r"boulevard(?:en)?|all[ée](?:en)?|vang(?:en)?|have(?:n)?|strand(?:en)?|"
    r"vænge(?:t)?|sti(?:en)?|bakke(?:n)?|park(?:en)?)"
)
CAPITAL = r"(?-i:[A-ZÆØÅ])"
PROPER_WORD = rf"{CAPITAL}[^\W\d_]*(?:-[^\W\d_]+)*"
STREET_PREFIX = r"(?-i:Gl\.|Gammel|Ny|Vester|Øster|Nørre|Sønder|Store|Lille|Kongens|Sankt|Skt\.)"
# Standalone words like Park, Have and Vejen are ambiguous before a number.
SEPARATE_TYPE = r"(?-i:Alle|Allé|Plads|Boulevard|Vej|Gade|Torv|Stræde)"
STREET_NAME = (
    rf"(?:(?:{STREET_PREFIX} +(?={CAPITAL}))?[^\W\d_][\w-]*{STREET_TYPE}"
    rf"|(?:(?:{STREET_PREFIX}|(?:{CAPITAL}\.){{1,3}}) +)?{PROPER_WORD} +{SEPARATE_TYPE}"
    r"|(?-i:Ved Stranden))"
)
POSTAL_CITY = r"[1-9]\d{3} +(?-i:[A-ZÆØÅ][a-zæøåé-]+(?: (?:[A-ZÆØÅ][a-zæøåé-]+|[A-ZÆØÅ]{1,2})\b)?)"
FLOOR = r"(?:(?:st\.|\d{1,2}\.) *(?:tv\.|th\.|mf\.)|\d{1,2}\. +sal\b)"
DATE_VALUE = (
    r"(?:\d{1,2}(?P<separator>[./-])\d{1,2}(?P=separator)\d{4}|\d{1,2}/\d{1,2}-\d{4}|"
    r"\d{1,2}\. +(?:januar|februar|marts|april|maj|juni|juli|august|september|oktober|november|december) +\d{4})"
)
ACCOUNT_LABEL = r"\bkonto(?:nr\.?|nummer)?\s*[:.]?\s*"
TRIP_COUNT = re.compile(r"hele +vejen +\d+ +gange", re.I)
PROJECT_AREAS = re.compile(r"\bprojek(?:tet|terne) +(park|have) +\d+ +og +(park|have) +\d+\b", re.I)

RULES = (
    ("PROFILE_URL", r"(?<![\w./@-])(?P<value>(?:https?://)?(?:(?:www|[a-z]{2})\.)?linkedin\.com/in/[\w%.-]+/?(?:[?#][^\s<>\"']*)?)"),
    ("KONTO", r"\b(?P<value>DK\d{2}(?:[ ]?\d{4}){3}[ ]?\d{2})\b"),
    ("FØDSELSDATO", rf"\b(?:fødselsdato(?:en)?|født)\s*(?:er|den|d\.)?\s*[:.]?\s*(?P<value>{DATE_VALUE})\b"),
    ("MEDLEMSNR", r"\bmedlems[- ]?(?:nr\.?|nummer(?:et)?)\s*[:#]?\s*(?P<value>\d+(?:-\d+)*)\b"),
    ("SAGSNR", r"\b(?:sags[- ]?|sag +)(?:nr\.?|nummer(?:et)?)\s*[:#]?\s*(?P<value>\d+(?:-\d+)*)\b"),
    ("KUNDENR", r"\bkunde[- ]?(?:nr\.?|nummer(?:et)?)\s*[:#]?\s*(?P<value>(?:[A-Z]-)?\d+(?:-\d+)*)\b"),
    ("ADRESSE", rf"\b(?P<value>{STREET_NAME} +\d{{1,4}}[a-z]?\b(?:,? *{FLOOR})?(?:,? +{POSTAL_CITY})?)"),
    ("ADRESSE", rf"\b(?P<value>{POSTAL_CITY})\b"),
    ("PROFILE_URL", r"""(?P<value>https?://[^\s/<>"']+/(?:[^\s/?#<>"']+/)*(?:deltagere|profil(?:er)?|profiles?|brugere|users)/[^\s<>"']+)"""),
    ("CPR", r"\bcpr(?:[- ]?(?:nr\.?|nummer(?:et)?))?\s*(?:er\b\s*)?[:.]?\s*(?P<value>\d{6}[- ]?\d{4})\b"),
    ("CPR", r"(?<!\d)(?P<value>\d{6}-\d{4})(?!\d)"),
    ("MAIL", r"(?<![\w.+%-])(?P<value>[\w.+%-]+@[\w.-]+\.[^\W\d_]{2,})"),
    ("REG_NR", r"\breg(?:istrerings)?\.?[- ]?(?:nr\.?|nummer)\s*[:.]?\s*(?P<value>\d{4})\b"),
    ("REG_NR", ACCOUNT_LABEL + r"(?P<value>\d{4})(?=[ \t]+\d{10}\b)"),
    ("KONTO", ACCOUNT_LABEL + r"(?:\d{4}[ \t]+(?=\d{10}\b))?(?P<value>\d{6,14})\b"),
    ("ADGANGSKODE", r"\b(?:nøgleboks(?:ens)?\s+(?:kode|pinkode)|kode[n]?\s+til\s+nøgleboksen)\s*(?:er|:)?\s*(?P<value>\d{4,8})\b"),
    ("ORDRENR", r"\bordre(?:[- ]?(?:nr\.?|nummer(?:et)?))?\s*(?:er\b\s*)?[:#]?\s*(?P<value>\d+)\b"),
    ("TELEFON", r"\bmit\s+(?:telefon)?nummer\s*(?:er\b\s*)?:?\s*(?P<value>(?:\+45\s*)?\d{8})\b"),
    ("TELEFON", r"(?<!\w)(?P<value>(?:\+45[ -]?)?\d{2}[ -]\d{2}[ -]\d{2}[ -]\d{2})(?!\d)"),
    ("TELEFON", r"(?<!\w)(?P<value>(?:\+45|0045)[ -]?\d{8})(?!\d)"),
    ("TELEFON", r"\b(?:mobil(?:nummer|nr\.?)?|mob\.?|m(?=:)|direkte|tlf\.?|telefon(?:nummer)?|ring(?:e)?(?: tilbage)?(?: til| på)?)\s*[:.]?\s*(?P<value>\d{8}|\d{2} \d{2} \d{4}|\d{2} \d{3} \d{3})\b"),
    ("TELEFON", r"(?<![\w.-])(?P<value>(?:\+45[ -]?)?\d{4}[ -]\d{4})(?![\w-])"),
    ("CPR", r"(?<![\w.-])(?P<value>\d{10})(?![\w-])"),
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


MAX_CHARS = 100_000
CHUNK = 3000
CONTEXT = 256
BOUNDARY = re.compile(r"\n\s*\n|(?<=[.!?])\s+")
SPACE = re.compile(r"\s+")
ISSUED_TYPES = {kind for kind, _ in RULES} | set(LABELS.values()) | {"SKJULT"}
PLACEHOLDER = re.compile(
    r"\[[ \t]*(?:" + "|".join(sorted(ISSUED_TYPES)) + r")[ \t]*_[ \t]*[0-9]+[ \t]*\]",
    re.IGNORECASE,
)
# DaCy can miss a lowercase username even when the brackets are processed normally.
BRACKETED_ID = re.compile(r"\[(?P<value>[^\W\d_][^\W_]*(?:_[^\W_]+)+)\]")



def model_entities(model, text):
    if len(text) <= 4000:
        yield from ((e.start_char, e.end_char, e.label_) for e in model(text).ents)
        return
    start = 0
    while start < len(text):
        end = min(start + CHUNK, len(text))
        if end < len(text):
            # Prefer a paragraph/sentence near the target; never bisect a word.
            tail = text[end-CHUNK//2:end]
            breaks = list(BOUNDARY.finditer(tail)) or list(SPACE.finditer(tail))
            if breaks:
                end = end - len(tail) + breaks[-1].end()
            else:
                while end < len(text) and not text[end].isspace():
                    end += 1
        left, right = max(0, start-CONTEXT), min(len(text), end+CONTEXT)
        while left > 0 and not text[left-1].isspace():
            left -= 1
        while right < len(text) and not text[right].isspace():
            right += 1
        for entity in model(text[left:right]).ents:
            first, last = left+entity.start_char, left+entity.end_char
            if start <= first < end or first < start < last:
                yield first, last, entity.label_
        start = end


def person_mentions(text, entities):
    """Use only model-recognised people as anchors for surface aliases."""
    names = {text[a:b] for a, b, label in entities if label == "PER"}
    aliases = defaultdict(set)
    for name in sorted(names, key=len):
        if name.endswith("s") and name[:-1] in names:
            continue
        parts = name.split()
        if len(parts) >= 2:
            for form in (name, parts[0], parts[-1]):
                aliases[form].add(name)
    for name in names:
        if name not in aliases and not (name.endswith("s") and name[:-1] in aliases):
            aliases[name].add(name)

    # Qualify first names only; keep the department visible after a full name.
    for a, b, label in entities:
        first = text[a:b]
        if label != "PER" or len(first.split()) != 1:
            continue
        dept = re.match(r" fra (salg|økonomi|support|marketing|HR)\b", text[b:])
        if dept:
            qualified = text[a:b+dept.end()]
            aliases[first].add(qualified)
            aliases[qualified].add(qualified)
            aliases[dept[1] + "s-" + first].add(qualified)

    if not aliases:
        return
    alternatives = "|".join(re.escape(name) for name in sorted(aliases, key=len, reverse=True))
    pattern = re.compile(r"(?<![\w-])(" + alternatives + r")(s?)(?![\w-])")
    for match in pattern.finditer(text):
        form = match[1]
        identities = aliases[form]
        identity = next(iter(identities)) if len(identities) == 1 else form
        yield match.start(), match.end(1), match.end(), identity


def plausible_field(kind, value, text, end):
    # Bare digit sequences may also be quantities, amounts, or adjacent years.
    if kind == "CPR" and len(value) == 10 and value.isdigit():
        try:
            date(2000 + int(value[4:6]), int(value[2:4]), int(value[:2]))
        except ValueError:
            return False
    if kind == "TELEFON" and re.fullmatch(r"(?:19|20)\d{2}[ -](?:19|20)\d{2}", value):
        return False
    if kind in {"TELEFON", "CPR"} and re.match(r"\s*(?:kr\b|kroner\b|enheder\b|stk\b|%)", text[end:end+16], re.I):
        return False
    return True


def scan(model, text):
    if not isinstance(text, str) or not text.strip() or len(text) > MAX_CHARS:
        raise ValueError("Indsæt 1–100.000 tegn. Del længere tekster i flere scanninger.")
    candidates = []
    for priority, (kind, pattern) in enumerate(PATTERNS):
        for match in pattern.finditer(text):
            start, end = match.span("value")
            if not plausible_field(kind, match["value"], text, end):
                continue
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
    entities = list(model_entities(model, text))
    # DaCy sometimes labels “Mobil” as a place or “IBAN” as an organisation.
    # Preserve the label only when the corresponding typed value follows it.
    field_starts = {(a, kind) for a, _, _, kind in candidates}
    labels = {"mobil": "TELEFON", "mob": "TELEFON", "m": "TELEFON", "iban": "KONTO"}
    def is_field_label(a, b):
        kind = labels.get(text[a:b].rstrip(":.").lower())
        if not kind:
            return False
        while b < len(text) and text[b] in ":. \t":
            b += 1
        return (b, kind) in field_starts

    # DaCy can tag a trip count as MISC or a numbered project area as LOC.
    area_names = {m.span(i) for m in PROJECT_AREAS.finditer(text) for i in (1, 2)}
    entities = [(a, b, label) for a, b, label in entities
                if not is_field_label(a, b)
                and not (label == "MISC" and TRIP_COUNT.fullmatch(text[a:b]))
                and not (label == "LOC" and (a, b) in area_names)]
    aliases = list(person_mentions(text, entities))
    identities = {(a, b): name for a, b, _, name in aliases}
    # Aliases already cover the raw entity including any possessive s.
    covered = {(a, end) for a, _, end, _ in aliases}
    for a, b, _, _ in aliases:
        candidates.append((a, b, len(PATTERNS), "PERSON"))
    for a, b, label in entities:
        if (a, b) not in covered:
            candidates.append((a, b, len(PATTERNS)+1, LABELS.get(label, "OPLYSNING")))

    for match in BRACKETED_ID.finditer(text):
        candidates.append((*match.span("value"), len(PATTERNS)+2, "OPLYSNING"))

    # Exempt only the literal itself, even when NER includes nearby sensitive text.
    literals = list(PLACEHOLDER.finditer(text))
    if literals:
        remaining = []
        first_literal = 0
        for start, end, priority, kind in sorted(candidates):
            while first_literal < len(literals) and literals[first_literal].end() <= start:
                first_literal += 1
            index = first_literal
            while index < len(literals) and literals[index].start() < end:
                literal = literals[index]
                if start < literal.start():
                    remaining.append((start, literal.start(), priority, kind))
                start = literal.end()
                index += 1
            if start < end:
                remaining.append((start, end, priority, kind))
        candidates = remaining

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
        piece = {"text": text[start:end], "kind": kind}
        if kind == "PERSON" and (start,end) in identities:
            piece["identity"] = identities[start,end]
        pieces.append(piece)
        cursor = end
    if cursor < len(text):
        pieces.append({"text": text[cursor:]})
    return {"pieces": pieces}


def check_private_runtime(canary):
    import errno
    import socket

    # A refused connection is inconclusive; require an OS permissions error.
    with socket.socket() as sock:
        outcome = sock.connect_ex(("127.0.0.1", 9))
    if outcome not in {errno.EPERM, errno.EACCES}:
        raise RuntimeError("Sandboxens netværkskontrol mislykkedes.")
    for path in Path.cwd().rglob("*"):
        if path.is_file() and canary.encode() in path.read_bytes():
            raise RuntimeError("Prøvetekst i motorens cache.")


def serve(source, output):
    model = load_model()
    for line in source:
        try:
            response = scan(model, json.loads(line)["text"])
        except Exception:
            response = {"error": "Scanningen kunne ikke gennemføres."}
        print(json.dumps(response, ensure_ascii=False), file=output, flush=True)


if __name__ == "__main__":
    if sys.argv[1:] == ["--serve"]:
        serve(sys.stdin.buffer, sys.stdout)
        sys.exit(0)
    try:
        request = json.load(sys.stdin)
        response = scan(load_model(), request["text"])
        if sys.argv[1:] == ["--check-privacy"]:
            check_private_runtime(request["text"])
            response["checkedCache"] = str(Path.cwd())
        print(json.dumps(response, ensure_ascii=False))
    except Exception:
        print(json.dumps({"error": "Scanningen kunne ikke gennemføres."}))
        sys.exit(1)
