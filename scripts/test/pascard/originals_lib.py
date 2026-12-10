"""Lane 88 r33 (B): shared originals-cache helpers.

Single home for the cite pattern, the live cite universe (unit headers +
live battery whys), cite resolution (SOURCE / self / reviewed cross pins /
inline repo pins / unit-tree suffix+basename), the encoder/linkage rule,
and the row-datum vs original-type check. Imported by fetch_originals.py,
regen_checker_pins.py and check_corpus_records.py (all same-directory
imports, so every entry point resolves it).
"""
from __future__ import annotations

import json
import re
from pathlib import Path

UNITS = Path("examples/corpus-idiomatic/cardano-2026-08-29")
CORPUS = Path("corpus-idiomatic/cardano-2026-08-29")
BATTERY_DIRS = (
    "r27-batteries",
    "r28-batteries",
    "r30-batteries",
    "r31-batteries",
    "r32-batteries",
    "r37-batteries",
)

# Lane 88 r33: comma-separated (optionally spaced) line lists pin every
# listed line; older tails stopped at the first.
CITE_RX = re.compile(
    r"[A-Za-z0-9_][A-Za-z0-9_./-]*\.(?:py|hs|ak|scala|ts|js|cabal|md|yaml"
    r"|yml|json|toml|lock|sh|plutus|uplc|hl|pebble|pluto|purs|java)"
    r":\d+(?:-\d+)?(?:,\s*\d+(?:-\d+)?)*")

REPO_PIN_RX = re.compile(r"\(([A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+)[/,]([0-9a-f]{7,40})\b")

CODE_EXTS = {
    "py", "hs", "ak", "scala", "ts", "js", "cabal", "hl", "pebble",
    "pluto", "purs", "java", "sh",
}

COMMENT_LEADERS = {
    "ak": ("//",),
    "scala": ("//",),
    "ts": ("//",),
    "js": ("//",),
    "java": ("//",),
    "cabal": ("--",),
    "hs": ("--",),
    "plutus": ("--",),
    "uplc": ("--",),
    "py": ("#",),
    "sh": ("#",),
    "yaml": ("#",),
    "yml": ("#",),
    "hl": ("//",),
    "pebble": ("//",),
    "pluto": ("--",),
    "purs": ("--",),
}


def extract_cites(root):
    """Pin-manifest universe: unit headers + every battery row why."""
    cites = set()
    for f in sorted((root / UNITS).glob("*/*.pascard")):
        head = f.read_text(encoding="utf-8").split("*)")[0]
        cites.update(CITE_RX.findall(head))
    for b in sorted((root / CORPUS).glob("r*-batteries/CU-*.json")):
        if b.name.endswith(".params.json"):
            continue
        try:
            j = json.loads(b.read_text(encoding="utf-8"))
        except json.JSONDecodeError:
            continue
        for r in j.get("rows", []):
            cites.update(CITE_RX.findall(r.get("why", "") or ""))
    return sorted(cites)


def unit_cites(unit, root):
    """Live cite universe for one unit: {cite: [contexts]}.

    Unit headers (unwrapped to paragraphs: header prose wraps at ~80
    columns, so a cite at a physical line edge would otherwise lose its
    sentence) plus row whys of non-superseded batteries (keepers and
    live prefails). Contexts carry the cite's paragraph/why for repo
    pins and encoder linkage.
    """
    cites = {}
    for f in sorted((root / UNITS / unit).glob("*.pascard")):
        head = f.read_text(encoding="utf-8").split("*)")[0]
        for para in re.split(r"\n[ \t]*\n", head):
            para1 = " ".join(para.split())
            if not para1:
                continue
            for c, sent in cite_contexts(para1):
                cites.setdefault(c, []).append(sent)
    for d in BATTERY_DIRS:
        for b in sorted((root / CORPUS / d).glob("CU-*.json")):
            if b.name.endswith(".params.json"):
                continue
            try:
                j = json.loads(b.read_text(encoding="utf-8"))
            except json.JSONDecodeError:
                continue
            if j.get("unit") != unit:
                continue
            if j.get("superseded_by"):
                continue
            # Wave 3A: shared battery dirs also hold other frontends'
            # batteries; only .pascard-artifact batteries are PasCard evidence.
            _art = j.get("artifact") or ""
            if _art and not _art.endswith(".pascard"):
                continue
            for r in j.get("rows", []):
                why = r.get("why", "") or ""
                for c, sent in cite_contexts(why):
                    cites.setdefault(c, []).append(sent)
    return cites


def lim_pascard_cites(unit, root):
    """Cite universe of the unit's OWN LIMITATIONS.md ## pascard
    section: {cite: [contexts]}. Other languages' sections are never
    read (lane 88 r35 B1). Bullet blocks, like behavior_paragraphs."""
    cites = {}
    lim = root / UNITS / unit / "LIMITATIONS.md"
    if not lim.is_file():
        return cites
    m = re.search(r"^## pascard\n(.*?)(?=^## |\Z)",
                  lim.read_text(encoding="utf-8", errors="replace"),
                  re.S | re.M)
    if not m:
        return cites
    for b in _bullet_blocks(m.group(1)):
        for c, sent in cite_contexts(b):
            cites.setdefault(c, []).append(sent)
    return cites


def explicit_repo_pin(contexts):
    for ctx in contexts or []:
        m = REPO_PIN_RX.search(ctx or "")
        if m:
            return m.group(1), m.group(2)
    return None, None


def parse_line_spec(spec):
    """'10-11' / '19,29' / '10695-10708, 10845-10903' -> [(lo,hi)]."""
    out = []
    for m in re.findall(r"(\d+)(?:-(\d+))?", spec):
        a, b = int(m[0]), int(m[1] or m[0])
        out.append((min(a, b), max(a, b)))
    return out


def cite_file_and_spec(cite):
    fn, _, spec = cite.partition(":")
    return fn, parse_line_spec(spec)


def code_lines(text, ext):
    """File lines with blank and comment-only lines removed."""
    leaders = COMMENT_LEADERS.get(ext, ("#", "//", "--"))
    out = []
    for ln in text.splitlines():
        s = ln.strip()
        if not s:
            continue
        if s.startswith(leaders):
            continue
        out.append(s)
    return out


_LINK_RX = re.compile(r"[A-Za-z_][A-Za-z0-9_']{2,}")

# Glue words that prove nothing about the cited lines.
STOPWORDS = frozenset(
    "the and for with from that this these those which while where also "
    "only just each every both into over under after before above below "
    "between through during without within upon out off per via plus yet "
    "such very more most less least many much some any all another same "
    "own too there here then than now source artifact original accept "
    "accepts accepted reject rejects rejected rejector battery row rows "
    "unit claim round lane surface pascard plutus script validator "
    "scriptcontext context true false yes not are was were been being "
    "has have had does did will would should could may might must shall "
    "can cannot but however therefore thus hence since because until "
    "its our their his her your they them then when what who whom whose "
    "how why whether either neither nor both one two first second third "
    "new old other make made makes using used uses use gets got get set "
    "sets part parts case cases way ways form forms arm arms leg legs "
    "path paths side sides bound bounds value values field fields file "
    "files line lines range ranges list lists map maps tag tags constr "
    "datum data redeemer redeemers param params purpose purposes check "
    "checked gate gates cast casts view views proof prove proves proofed "
    "probe probes wire width shape trace traces order orders example "
    "examples instance item items tree trees leaf leaves node nodes net "
    "ground grounds reads read never ever always nevertheless moreover "
    "furthermore instead still back front top bottom head heads tail "
    "tails fine fail failed fails failure pass passed passes failopen "
    "failclosed open closed finite infinite non plus minus equal equals "
    "exactly strict strictly looser tighter weaker stronger wider older "
    "newer above below "
    "family foundation recorded smart dropped".split())

# Implementation-language, product and ecosystem names are prose
# adjectives ("the Aiken validator", "the HeliosLang compiler"),
# never encoder/constructor names (r34 B6): the cited range cannot be
# expected to spell them. Compared lowered (as all STOPWORDS);
# "plutus" already sits in STOPWORDS above. Arm and type names
# ("Refund", "Collect") are NOT here: a moved cite must still bind
# them (reviewer n04/n04b bite).
LANG_STOPWORDS = frozenset(
    "aiken helios helioslang plutarch plinth scalus opshin lucid mesh "
    "meshjs marlowe pebble python haskell typescript javascript "
    "language cardano".split())


def why_tokens(why):
    toks = []
    for t in _LINK_RX.findall(why or ""):
        t = t.lower().strip("'")
        if t in STOPWORDS:
            continue
        toks.append(t)
    return toks


def stem(tok):
    # Plurals ("nfts" -> "nft", "delegates" -> "delegate"). Threshold
    # len>3 keeps short words ("gas", "bus") intact; "ss" endings
    # ("class") never strip.
    if len(tok) > 3 and tok.endswith("s") and not tok.endswith("ss"):
        return tok[:-1]
    return tok


def code_shaped(tok):
    """A token shaped like code: snake_case or CamelCase with an
    interior capital (not an acronym, not a plain word, not a number,
    not a merely sentence-initial Titlecase word). Only these bind
    the linkage half: behavioral paraphrase ("datum unread", "owner
    sig required") names nothing checkable, while an encoder or
    constructor ("PriceBetDatum", "key_signed", "input_datum") must
    occur at the cited lines. Case-sensitive: callers must pass the
    raw token (why_tokens lowercases).
    """
    if "_" in tok:
        return True
    if len(tok) > 3 and any(c.isupper() for c in tok[1:]) and any(
            c.islower() for c in tok[1:]):
        # Mixed-case CamelCase ("PriceBetDatum", "isEntirelyBefore").
        # ALL-CAPS ("WITHDRAW", "NFT", "CBL") is shouting or an acronym:
        # matching it case-insensitively would bind lane-doc ids like
        # CBL-30 that never occur in source code.
        return True
    return False


def resolve_cite(entry, cite, cache):
    """Resolve one cite to cached bytes, offline only.

    Returns ("file", repo, commit, path, sha256) for a cache hit or
    (None, reason). Resolution order mirrors the fetcher: the SOURCE
    self-match requires a path suffix (a pathed cite names its
    directory); reviewed SELF: entries; the exact `via` cite; then a
    basename match disambiguated by cited-line coverage over cached
    lengths, same-dir preference, then shortest-lexical path.

    r36: a bare basename (no directory) matching more than one
    manifest path is ambiguous and FAILS resolution outright (it
    silently resolved to the wrong file before: marlowe-cli
    Transaction.hs for Safety claims, one_way_swap for two_way_swap
    claims, role-based template swap.yaml for the inline template).
    Such cites must be path-qualified (Safety/Transaction.hs,
    two_way_swap/utils.ak). Conversely, a directory-qualified cite
    matching NO manifest path fails outright instead of remapping by
    bare basename onto an unrelated file.
    """
    fn, lohi = cite_file_and_spec(cite)
    files = entry.get("files", {})
    srcs = [p for p, m in files.items() if m.get("via") == "SOURCE"]
    src = srcs[0] if srcs else None
    base = fn.rsplit("/", 1)[-1]
    if src and (("/" in fn and (src == fn or src.endswith("/" + fn)))
                or ("/" not in fn
                    and base == src.rsplit("/", 1)[-1])):
        m = files[src]
        return ("file", entry["repo"], entry["commit"], src,
                m.get("sha256"))
    if ("SELF:" + fn) in files:
        return ("self", None, None, fn, None)
    for p, m in files.items():
        if m.get("via") == cite:
            return ("file", m.get("pin_repo") or entry["repo"],
                    m.get("pin_commit") or entry["commit"], p,
                    m.get("sha256"))
    cands = [p for p in files
             if not p.startswith("SELF:")
             and (p == fn or p.endswith("/" + fn)
                  or p.rsplit("/", 1)[-1] == base)]
    if "/" not in fn and len(cands) > 1:
        return (None, "ambiguous bare basename %r matches %d manifest "
                "paths (%s); qualify with directory"
                % (fn, len(cands), ", ".join(sorted(cands))))
    if "/" in fn:
        exact = [p for p in cands
                 if p == fn or p.endswith("/" + fn)]
        if len(exact) == 1:
            p = exact[0]
            m = files[p]
            return ("file", m.get("pin_repo") or entry["repo"],
                    m.get("pin_commit") or entry["commit"], p,
                    m.get("sha256"))
        if not exact:
            # A directory-qualified cite naming no manifest path must
            # fail instead of silently remapping by bare basename to
            # an unrelated file (r36: lib/cardano_swaps/types.ak in
            # CU-056, lib/types/pool.ak in CU-043).
            return (None, "unresolved (no manifest path matches %s)" % fn)
        cands = exact
    if len(cands) == 1:
        p = cands[0]
        m = files[p]
        return ("file", m.get("pin_repo") or entry["repo"],
                m.get("pin_commit") or entry["commit"], p,
                m.get("sha256"))
    if not cands:
        return (None, "unresolved (no manifest path matches %s)" % fn)
    hi = max(b for _, b in lohi) if lohi else 1
    repo, commit = entry["repo"], entry["commit"]
    long_enough = []
    for p in cands:
        m = files[p]
        fp = cache / (m.get("pin_repo") or repo) / (
            m.get("pin_commit") or commit) / p
        if (fp.is_file() and len(fp.read_text(errors="replace")
                                  .splitlines()) >= hi):
            long_enough.append(p)
    if len(long_enough) == 1:
        p = long_enough[0]
        m = files[p]
        return ("file", m.get("pin_repo") or repo,
                m.get("pin_commit") or commit, p, m.get("sha256"))
    pool = long_enough or cands
    if src and "/" in src:
        sdir = src.rsplit("/", 1)[0]
        samedir = [p for p in pool if p.rsplit("/", 1)[0] == sdir]
        if len(samedir) == 1:
            p = samedir[0]
            m = files[p]
            return ("file", m.get("pin_repo") or repo,
                    m.get("pin_commit") or commit, p, m.get("sha256"))
        pool = samedir or pool
    pool = sorted(pool, key=lambda t: (len(t), t))
    p = pool[0]
    m = files[p]
    return ("file", m.get("pin_repo") or repo,
            m.get("pin_commit") or commit, p, m.get("sha256"))


_EVIDENCE_EXTS = frozenset(
    "tsv csv log txt png svg pdf html xml".split())


def title_token(tok):
    """A Titlecase word ("Refund", "Collect"): a single leading capital,
    the rest lowercase letters, longer than 2. These are arm/type
    names in Cardano code and count as named encoder tokens — unlike
    a merely sentence-initial common word, whose lowercase is a
    stopword ("Source", "Lane", "Claim" never bind).
    """
    return (len(tok) > 2 and tok[0].isupper() and tok[1:].islower()
            and tok.isalpha())


def code_tokens(why, drop=()):
    """Named encoder/constructor tokens of a context, RAW case for
    matching (r34 B6: the cite range itself must contain the token the
    context names, compared case-sensitively). Trailing possessive 's
    is stripped first, so "RemoveDelegate's" binds "RemoveDelegate".
    A token binds when it is code-shaped (snake_case, CamelCase with
    an interior capital) or a Titlecase arm/type name whose lowercase
    is not a stopword. Evidence-artifact names ("cu022_shape.tsv")
    never bind: they are lane files, not source encoders. A filename
    stem dropped as bare location ("htlc" in "htlc.ak:19") is kept
    when qualified ("ValidityInterval.from"): the qualifier names the
    namespace, so the token identifies code.
    """
    out = []
    # Evidence-artifact filenames ("cu022_shape.tsv") never bind: they
    # are lane files, not source encoders. (_LINK_RX never spans the
    # dot, so collect their stems from the raw text.)
    ev = set(m.group(1).lower() for m in re.finditer(
        r"([A-Za-z0-9_]+)\.(?:%s)\b" % "|".join(sorted(_EVIDENCE_EXTS)),
        why or ""))
    # Qualified names (X.y where y is not a file extension): both
    # parts identify code.
    qualified = set()
    for m in re.finditer(r"([A-Za-z_][A-Za-z0-9_']*)\.([A-Za-z_][A-Za-z0-9_]*)",
                         why or ""):
        if m.group(2).lower() not in CODE_EXTS:
            qualified.add(m.group(1).lower())
            qualified.add(m.group(2).lower())
    for t in _LINK_RX.findall(why or ""):
        if t.endswith("'s") or t.endswith("'S"):
            t = t[:-2]
        tl = t.lower().strip("'")
        if tl in STOPWORDS or tl in LANG_STOPWORDS or tl in ev:
            continue
        if not code_shaped(t) and not title_token(t):
            continue
        if tl in drop or stem(tl) in drop:
            if tl not in qualified and stem(tl) not in qualified:
                continue
        out.append(t)
    return out


def cite_contexts(paragraph):
    """[(cite, fragment)] for each cite occurrence in a paragraph.

    Cites are masked before sentence-splitting so their interior
    periods never split, and `//` / `;` separators split (battery whys
    pack source-claim and artifact-claim in one line). Within a
    sentence carrying several cites, each cite owns the fragment since
    the previous cite (clause-level attribution): a sentence rejecting
    on "bidder sig (f:10), higher bid (f:20)" must not demand the
    first clause's encoder at the second cite's lines.
    """
    masks = []

    def mask(m):
        masks.append(m.group(0))
        return "\x00%d\x00" % (len(masks) - 1)

    masked = CITE_RX.sub(mask, paragraph)
    sents = re.split(r"\s*//\s*|(?<=[.;!?])\s+", masked)
    out = []
    for s in sents:
        spans = [(m.group(1), m.start(), m.end())
                 for m in re.finditer(r"\x00(\d+)\x00", s)]
        for i, (idx, _start, end) in enumerate(spans):
            frag = s[spans[i - 1][2] if i else 0:end]
            # Up to 4 words after the cite, same clause only (stop at
            # the next cite or a clause boundary): a parenthetical or
            # check naming the cited thing belongs to this cite; the
            # next clause's subject does not.
            after_raw = s[end:spans[i + 1][1]
                            if i + 1 < len(spans) else len(s)]
            after_cut = re.split(r"[,;(/]", after_raw, maxsplit=1)[0]
            after = " ".join(
                re.findall(r"[A-Za-z_][A-Za-z0-9_']*", after_cut)[:4])
            for j, orig in enumerate(masks):
                if j != int(idx):
                    frag = frag.replace("\x00%d\x00" % j, " ")
            # Blank cite strings: a sibling cite's filename in this
            # fragment ("price_bet_test.ak") is location, not an
            # encoder the cited lines must contain. The CURRENT cite
            # stays: _about_words locates the claim around it.
            frag = frag.replace("\x00%s\x00" % idx, masks[int(idx)])
            frag = " ".join((frag + " " + after).split())
            # Keep the cite (at the fragment's heart) under the
            # evidence cap: trim the outer wings, never the middle.
            if len(frag) > 600:
                frag = frag[:200] + " [...] " + frag[-350:]
            if frag:
                out.append((masks[int(idx)], frag))
    return out


def linkage_ok(why, cited_text, drop=()):
    """Does the prose name code visible at the cited lines?

    Only code-shaped tokens bind (see code_shaped). Tokens matching
    `drop` (the cited file's own stem) are ignored. A context naming
    no code-shaped token passes on existence+range: the invented-
    encoder-text bite names a phantom encoder, so it still bites.
    """
    toks = code_tokens(why, drop)
    if not toks:
        return True, "no code-shaped burden"
    hay = cited_text.lower()
    for t in toks:
        if t in hay or stem(t) in hay:
            return True, t
    return False, "none of %d code tokens at cited lines" % len(toks)


LINK_WINDOW = 5


def plain_tokens(why, drop=()):
    """All non-stopword tokens (lowered), for the lenient tier."""
    out = []
    for t in _LINK_RX.findall(why or ""):
        if t.endswith("'s") or t.endswith("'S"):
            t = t[:-2]
        tl = t.lower().strip("'")
        if tl in STOPWORDS:
            continue
        if tl in drop or stem(tl) in drop:
            continue
        out.append(tl)
    return out


def linkage_in_range(why, lines, lohi, drop=()):
    """r34 B6: the cited range itself must contain the encoder.

    The haystack is exactly the cited lines: the +-5 window and the
    plain-word leniency tier are gone (the plain tier admitted
    cite-spoofing: reviewer n04 passed on unstemmed "datum" overlap).
    A context naming no encoder/constructor token still passes on
    existence+range. Each cited sub-range is tried independently, and
    matching is case-sensitive on the raw token: "Collect" binds the
    Collect arm only where the range spells it.
    """
    toks = code_tokens(why, drop)
    if not toks:
        return True, "no encoder named (existence+range)"
    for lo1, hi1 in lohi:
        rng = "\n".join(lines[max(0, lo1 - 1):hi1])
        good = [t for t in toks if t in rng]
        if good:
            return True, "in-range encoder: " + ",".join(good[:3])
    return False, "no named encoder in the cited range itself"


# Words that prove nothing about a cited range even as ABOUT overlap:
# vacuous quantifiers a reanchored cite can always match.
_ABOUT_NONWORDS = frozenset(
    "nothing something anything everything".split())

_ABOUT_ENF_RX = re.compile(
    r"expect|require|assert|trace_if_false|trace_if\b|must[A-Z]|ensure|"
    r"error|fail|==|!=|>=|<=|&&|\|\||\bcheck\b|\bverify\b|throw|\breject\b|"
    r"perror")
_ABOUT_DEF_RX = re.compile(
    r"\b(?:spend|def|let|val)\s+([A-Za-z_][A-Za-z0-9_]*)|"
    r"([A-Za-z_][A-Za-z0-9_]*)\s*=\s*(?!=)|"
    # Function calls define their callee (`key_signed(...)`); a
    # parenthesised Capitalised name is a cast (`(PlutusData)(...)`),
    # not a definition the sentence can evidence.
    r"([a-z_][A-Za-z0-9_]*)\s*\(|"
    # Constructor/type openings (Aiken `GUESS {`, records) and field
    # declarations (`_datum:`) name the line's subject, which an
    # after-word may evidence on a single cited line.
    r"([A-Za-z_][A-Za-z0-9_]*)\s*\{|"
    r"([A-Za-z_][A-Za-z0-9_]*)\s*:")
# r35 B1: the ABOUT rule. A cite passes only when the cited range
# contains what the sentence is ABOUT (the named function/check), not
# any word of the sentence. The ABOUT words are the content words in
# the 15 word-positions before the cite (the claim the cite evidences)
# plus up to 4 after it (a parenthetical naming the cited thing), with
# the lane's glue stopwords plus vacuous quantifiers removed; "datum"
# and "data" count (they are the subject matter of datum cites).
_ABOUT_OK_EXTRA = frozenset("datum data".split())


def _about_words(frag, drop):
    """(before, after): content words around the cite, with strength.

    BEFORE holds the up-to-15 word-positions preceding the cite (the
    claim the cite evidences); AFTER holds up to 4 word-positions after
    it (a parenthetical naming the cited thing). Each entry is a
    (word, strong) pair: strong marks raw tokens that were capitalized
    or digit-mixed (names, identifiers such as Claim, DN1), which the
    sentence is about even when short. cite_contexts keeps the current
    cite in the fragment, so the CITE_RX branch locates it.
    """
    def pack(raws):
        out = []
        for raw in raws:
            w = raw.lower().strip("'")
            if not w:
                continue
            # Strength kind: 2 = digit-mixed (a name like DN1 or
            # Constr-0 wherever it stands), 1 = capitalised (a name
            # like Mint or NFT, unless sentence-initial grammar).
            kind = 0
            if len(raw) >= 2 and not raw.isdigit():
                if any(c.isdigit() for c in raw):
                    kind = 2
                elif any(c.isupper() for c in raw):
                    kind = 1
            out.append((w, kind))
        return out

    text = frag or ""
    m = CITE_RX.search(text)
    if m:
        pre = re.findall(r"[A-Za-z_][A-Za-z0-9_']*",
                         text[:m.start()])[-15:]
        post = re.findall(r"[A-Za-z_][A-Za-z0-9_']*",
                          text[m.end():m.end() + 60])[:4]
        return (pack(pre), pack(post))
    return ([], [])


# Glue and record-location words: never what a sentence is ABOUT. This
# is deliberately tiny: domain nouns (arm, trace, datum, check, shape,
# claim, branch) ARE what record sentences are about, so they stay
# eligible here even though the linkage tier stopwords them. Language
# names stay excluded via LANG_STOPWORDS.
_ABOUT_GLUE = frozenset(
    "the and for with from that this these those which while where also "
    "only just each every both into over under after before above below "
    "between through during without within upon out off per via plus yet "
    "such very more most less least many much some any all another same "
    "own too there here then than now not are was were been being "
    "has have had does did will would should could may might must shall "
    "can cannot but however therefore thus hence since because until "
    "its our their his her your they them then when what who whom whose "
    "how why whether either neither nor both one two first second third "
    "new old other make made makes using used uses use gets got get set "
    "sets part parts way ways side sides file files line lines range "
    "ranges list lists tag tags source sources artifact artifacts battery "
    "batteries row rows unit units lane lanes round rounds surface "
    "surfaces pascard "
    # Record-convention jargon, never the claim: battery row types and
    # unit/lane cross-references (PROBE, CU-211, PAS-15, FC04, ...).
    "probe cu pas fc ep dn "
    # Shout-verbs name no check: "source REJECTS X" is ABOUT X, and a
    # bare "rejects (f:10)" makes no linkable claim. (The bare-decl
    # action rule still sees holds/decodes/checks-verbs.)
    "reject rejects rejected rejecting accept accepts accepted accepting "
    # "honest guard" is scene-setting: the code never spells it.
    "honest dishonest".split())


# Record cross-references are never required names (CU-211 precedent,
# PAS-15(6), FC04, DN1, E5): the cited code cannot spell them.
_JARGON_RX = re.compile(r"^[a-z]{1,3}[0-9]+$")


def _about_ok(wt, drop):
    w, strong = wt
    if len(w) < 2 or w in _ABOUT_GLUE or w in LANG_STOPWORDS:
        return False
    if w in drop or stem(w) in drop:
        return False
    if w.isdigit():
        return False
    if len(w) < 4 and not strong:
        return False
    return True


def _word_tokens(text):
    """Normalized identifier tokens of a text: the full lowercase
    identifier (`committed_id`, `campaignDeadline`), its underscores
    stripped (`committedid`, `campaigndeadline`), and its underscore
    parts (`committed`, `id`, `constrdata` from `__core__constrData`).
    No camel-splitting: `campaignDeadline` is not `campaign` (an
    accessor use does not evidence a claim ABOUT the datum type), and
    `NftMarketplaceRedeemerBuy` is not `buy` (a use of the tag constant
    does not evidence the validator body). r35 B1."""
    out = set()
    for m in re.finditer(r"[A-Za-z_][A-Za-z0-9_]*", text or ""):
        raw = m.group(0).lower()
        out.add(raw)
        stripped = raw.replace("_", "")
        if stripped:
            out.add(stripped)
        for p in raw.split("_"):
            if p:
                out.add(p)
    return out


def _range_quality(rng, hits):
    # r35 B1: no multi-line auto-pass. A 2+-line range binds only
    # through the quality gauntlet below (a token-exact code hit on a
    # logic line); a substring hit in a comment, string literal, or a
    # longer identifier (`// TimeRange builtins`, `"__helios__timerange"`,
    # `addDataFuncs`, `campaignDeadline`) does not evidence the claim.
    if _ABOUT_ENF_RX.search(rng or ""):
        return True, "enforcement"
    return False, ""


def _defined_names(rng):
    out = set()
    for m in _ABOUT_DEF_RX.finditer(rng or ""):
        for g in m.groups():
            if g:
                out.add(g.lower())
    # A function/validator header declares parameters, not subjects:
    # `token_name` in `validator gift_card(token_name: ...)` is a
    # parameter the header does not evidence. Field declarations
    # (`player: Option<...>`) and signatures (`name :: ...`) DO name
    # their subject, so only header lines are pruned.
    for ln in (rng or "").splitlines():
        if re.match(r"\s*(validator|fn|function|def|procedure|"
                     r"pub\s+fn)\b", ln):
            for m in re.finditer(r"([A-Za-z_][A-Za-z0-9_]*)\s*:", ln):
                out.discard(m.group(1).lower())
    return out


def _range_kind(rng):
    """Structural kind of a cited range for the ABOUT rule."""
    ls = [ln.strip() for ln in (rng or "").splitlines() if ln.strip()]
    if not ls:
        return "empty"
    # `require(cond)` is an enforcement call (Scala/Aiken), not an
    # import; only string-form require (`require 'x'`, `require('x')`)
    # imports. Without this every require-line misclassifies as import
    # and can never quality-bind.
    def is_import(ln):
        if re.match(r"(import|from|include|open|use)\b", ln):
            return True
        if re.match(r"require\s+['\"]", ln):
            return True
        if re.match(r"require\s*\(\s*['\"]", ln):
            return True
        return False
    if all(is_import(ln) for ln in ls):
        return "import"
    if all(re.match(r"(//|--|#|\*|/\*|\"\"\"|''')", ln) for ln in ls):
        return "comment"
    if len(ls) == 1:
        ln = ls[0]
        if re.match(r"(pub\s+)?(fn|def|function|procedure)\b", ln):
            return "fndef"
        if re.match(r"(enum|struct|type|data|newtype)\b", ln):
            return "typedef"
        if re.match(r"[A-Za-z_][A-Za-z0-9_]*"
                    r"(\s*,\s*[A-Za-z_][A-Za-z0-9_]*)+\s*,?\s*$", ln):
            return "enumlist"
        return "single"
    return "multi"


# Kind words: a sentence naming the kind of thing it cites licenses a
# non-logic range of that kind (an import claim cites an import line).
# Reference/see describe the cite act ("see the X reference"), never
# the claim, so a reference cite needs only its target present.
_KIND_WORDS = frozenset(
    "import imports comment comments type types enum enums variant "
    "variants function functions definition definitions defines defined "
    "declares declared declaration declarations signature signatures "
    "reference references referenced refer see".split())


def _call_args(rng):
    """Identifier arguments of lowercase calls on the range's lines.

    `key_signed(extra_signatories, seller)` applies the check to
    `seller`: a sentence ABOUT seller evidences on this line even
    though seller is used, not defined. Exact matches only (an
    argument `token_name` does not evidence a claim about `token`).
    """
    out = set()
    for m in re.finditer(r"[a-z_][A-Za-z0-9_]*\s*\(([^()]*)\)", rng or ""):
        for a in m.group(1).split(","):
            a = a.strip()
            if re.fullmatch(r"[A-Za-z_][A-Za-z0-9_]*", a):
                out.add(a.lower())
    return out


def _type_names(rng):
    """Type names in field/param declarations (`name: Type<...>`) .

    `player: Option<VerificationKeyHash>` evidences a claim ABOUT
    VerificationKeyHash: the line states the field's type. Exact
    matches only.
    """
    out = set()
    for m in re.finditer(r":\s*([A-Za-z_][A-Za-z0-9_]*)", rng or ""):
        out.add(m.group(1).lower())
    for m in re.finditer(r"<([^<>]*)>", rng or ""):
        for t in re.findall(r"[A-Za-z_][A-Za-z0-9_]*", m.group(1)):
            out.add(t.lower())
    return out


def _identifiers(ctx, drop):
    """Code-shaped names the sentence uses (dotted, snake_case,
    CamelCase, Titlecase-4+, CAPS/digit mixes, long digit runs).
    Plain lowercase words are prose, not names. Filename parts are
    locations, not claims."""
    out = set()
    rx = re.compile(r"[A-Za-z_][A-Za-z0-9_]*(?:\.[A-Za-z_][A-Za-z0-9_]*)+|"
                    r"[a-z]+(?:_[a-z0-9]+)+|"
                    r"[A-Za-z]*[a-z][A-Z][A-Za-z0-9]*|"
                    r"[A-Z][a-z]{3,}|[0-9]{4,}")
    for m in rx.finditer(ctx or ""):
        w = m.group(0).lower()
        parts = re.split(r"[._]", w)
        if any(p in drop or stem(p) in drop for p in parts):
            continue
        if w in _ABOUT_GLUE or w in LANG_STOPWORDS:
            continue
        out.add(w)
    return out


_ACTION_WORDS = frozenset(
    "decode decodes decoded reads checks validates consumes verifies "
    "enforces computes returns parses evaluates runs executes uses used "
    "feeds demands requires spells spelled ensures "
    # A use-site claim ("accepts while X holds") needs logic, not the
    # bare `name :: Type` declaration line.
    "accept accepts accepted hold holds reject rejects rejected".split())


def _is_bare_decl(rng):
    ls = [ln.strip() for ln in (rng or "").splitlines() if ln.strip()]
    if len(ls) != 1:
        return False
    ln = ls[0]
    if _ABOUT_ENF_RX.search(ln):
        return False
    # On a `name :: Type` signature line the parens are type
    # application (`Term s (PTxInfo ...)`), not a call: the line
    # declares, it does not evidence a use-site claim.
    if "::" not in ln and re.search(r"[A-Za-z_][A-Za-z0-9_]*\s*\(", ln):
        return False
    if re.match(r"\s*(import|from)\b", ln):
        return False
    return True


def about_binds(ctx, rng, drop):
    """Does the cited range contain what this context is ABOUT?

    ABOUT words name the claim; hits are those occurring in the
    range. A hit binds on an enforcement line, and on an import line
    (an import evidences an import claim whichever side names the
    module). On a multi-line range the hit must be a token-exact code
    hit on a logic line (comments and string literals stripped, `_`
    split, no camel-splitting, no pure-substring): a name occurring
    only in a comment, a string, or inside a longer identifier
    (`// TimeRange builtins`, `"__helios__timerange"`, `addDataFuncs`,
    `campaignDeadline`, `NftMarketplaceRedeemerBuy`) does not evidence
    the claim. On a single logic line the hit must be the defined
    thing: a BEFORE word matching a defined name by substring (the use
    names the definition), an AFTER word only by exact match
    (incidental after-words such as "buy" must not bind). A context
    with no ABOUT words makes no linkable claim. A range sharing no
    word with the sentence fails when it is non-logic without a kind
    claim, when the sentence names code identifiers the range lacks
    (as whole tokens), or when the sentence names claim-words but no
    code identifier at all (vacuous-logic is for claim-free fragments
    only: existence+range). An action claim on a bare declaration
    fails (a use-site claim needs logic, not a label). Returns
    (binds, reason).
    """
    pre, post = _about_words(ctx, drop)
    pre = [(w, s) for (w, s) in pre if _about_ok((w, s), drop)]
    post = [(w, s) for (w, s) in post if _about_ok((w, s), drop)]
    if not pre and not post:
        return False, "no about words"
    rl = (rng or "").lower()
    prehits = [w for (w, _s) in pre if w in rl]
    posthits = [w for (w, _s) in post if w in rl]
    hits = prehits + posthits
    kind = _range_kind(rng)
    aws = set(w for (w, _s) in pre + post)
    if not hits:
        if kind in ("import", "comment", "typedef", "enumlist", "fndef"):
            if not (aws & _KIND_WORDS):
                return False, "non-logic range, no kind claim"
            return True, "kind-matched"
        ids = _identifiers(ctx, drop)
        rtoks = _word_tokens(rng)
        if any(i not in rtoks for i in ids) and ids:
            return False, "missing identifiers"
        return True, "vacuous-logic"
    # An action claim on a bare label fails only when the range shares
    # no word with the sentence: a definition line naming the check
    # (`UAdaRedeemer = Union[…, Nothing, …]`) evidences a claim that
    # names its members, but a bare label never evidences a use-site
    # claim (`pisEntirelyAfter holds` needs logic, not the signature).
    if not hits and _is_bare_decl(rng) and (aws & _ACTION_WORDS):
        return False, "action claim on bare declaration"
    # Declarations name things; they do not evidence claims ABOUT
    # other things. When the range is declaration-shaped (an arm
    # header, field, `=`/`::` definition, typedef, fndef, enum list,
    # or a multi-line range of nothing but such lines), every
    # non-kind about-word must occur: `Execute { amount }` evidences
    # `Execute`, not burn/payment legs; `val tokenName = …` evidences
    # `tokenName`, not `take(4)`. (Logic lines — calls, args, types,
    # enforcement, multi-line bodies — bind broadly.)
    def _norm(s):
        return re.sub(r"[^a-z0-9]", "", (s or "").lower())
    nrl = _norm(rl)

    def _present(w):
        # Spelling-insensitive for names (`signedBy` vs `signed_by`);
        # exact for pure values (`1000` is not `10000`).
        if re.search(r"[a-z]", w):
            return _norm(w) in nrl
        return w in rl
    def _is_decl_line(ln):
        s = ln.strip()
        if not s:
            return True
        # Continuation lines (`| arm`, `, field`) inherit the block.
        s = re.sub(r"^[|,=]\s*", "", s)
        if not s:
            return True
        if re.match(r"(//|--|#|\*|/\*|\"\"\"|''')", s):
            return True
        if re.match(r"(import|from|include|open|use)\b", s):
            return True
        if re.match(r"(pub\s+)?(fn|def|function|procedure)\b", s):
            return True
        if re.match(r"(enum|struct|type|data|newtype)\b", s):
            return True
        # `=` defines, but `==` enforces and `=>` maps: only a bare
        # `=` (not followed by `=` or `>`) declares.
        if re.match(r"(?:(?:val|def|let|var|const|local|final)\s+)?"
                    r"[A-Za-z_][A-Za-z0-9_]*\s*(\{|::?|=(?![=>]))", s):
            return True
        if re.match(r"[A-Z][A-Za-z0-9_]*\s*\{", s):
            return True
        # A case arm maps its subject (`None -> True`): the arm header
        # names the mapping, not the legs around it.
        if re.match(r"(\|\s*)?[A-Za-z_][A-Za-z0-9_]*\s*->", s):
            return True
        return False
    if (kind in ("typedef", "fndef", "enumlist")
            or (kind == "single" and _is_decl_line(
                (rng or "").strip().splitlines()[0]
                if (rng or "").strip() else ""))
            or (kind == "multi" and all(
                _is_decl_line(ln) for ln in (rng or "").splitlines()
                if ln.strip()))):
        # Presence is spelling-insensitive: record prose uses camelCase
        # (`signedBy`) where code uses snake_case (`signed_by`).
        missing = [w for w in aws
                   if not _present(w) and w not in _KIND_WORDS]
        if missing:
            return False, "declaration lacks %s" % missing[-1]
    # Multi-line quality needs a code hit on a logic line: a name
    # occurring only in declarations, comments, or string literals
    # (`type instance …`, `// TimeRange builtins`,
    # `"__helios__timerange"`) does not evidence a logic claim about
    # datum fields, bounds, or inclusivity. Declaration-only ranges
    # fall back to the narrow rule (name-only sentences bind).
    if kind == "multi":
        body = []
        for ln in (rng or "").splitlines():
            s = ln.strip()
            if not s:
                continue
            if _is_decl_line(ln):
                if re.match(r"(import|from|include|open|use|require)\b", s):
                    continue
                # A declaration line evidences claims ABOUT the thing it
                # declares: keep the declared head name (`poolCheckStakeChange
                # = ...`, `collectionRange :: ...`, `Collect -> ...`) and
                # any stated type (`player: Option<VerificationKeyHash>`).
                # r35 B1: signature/type cites (the parameter's declared
                # type) must keep binding after the multi-line
                # auto-pass went away.
                keep = []
                m0 = re.match(
                    r"(?:(?:val|def|let|var|const|local|final|pub|inline|"
                    r"override|annotation)\s+)*([A-Za-z_][A-Za-z0-9_]*)", s)
                if m0:
                    keep.append(m0.group(1))
                keep.extend(_type_names(s))
                # A definition's right-hand side is still logic
                # (`val x = f(y)` computes): keep it for code hits.
                m = re.search(r"=(?![=>])", s)
                rhs = s[m.end():] if m else ""
                s = " ".join(keep) + " " + rhs
                if not s.strip():
                    continue
            s = re.sub(r"//.*$|--.*$|#.*$", " ", s)
            s = re.sub(r"\"(?:[^\"\\]|\\.)*\"|'(?:[^'\\]|\\.)*'", " ",
                       s)
            body.append(s)
        codel = "\n".join(body).lower()
        bodytoks = _word_tokens(codel)
        codehits = [w for w in hits if w in bodytoks]
        if codehits:
            return True, "%s+quality(multi-line)" % codehits[-1]
        missing = [w for w in aws
                   if not _present(w) and w not in _KIND_WORDS]
        if missing:
            return False, "declaration lacks %s" % missing[-1]
        return True, "declaration names all"
    # A documentation-comment range evidences a claim ABOUT a word the
    # comment itself states (lifecycle, invariant, and arithmetic notes
    # are cited for what they say). r35 B1: the hit must be a whole
    # token (`settlement` in "until settlement"), never an inflected
    # substring (`collect` in "collects").
    if kind == "comment" and len((rng or "").splitlines()) >= 2:
        chits = [w for w in hits if w in _word_tokens(rng)]
        if chits:
            return True, "%s+comment-token" % chits[-1]
    # A case-arm hit binds once narrow passed: `None -> True` shows
    # the mapping the sentence names (rich leg-claims failed above).
    if kind == "single" and re.match(
            r"\s*(\|\s*)?[A-Za-z_][A-Za-z0-9_]*\s*->", rng or ""):
        if hits:
            return True, "%s+case-arm" % hits[-1]
    ok, why = _range_quality(rng, hits)
    if ok:
        return True, "%s+quality(%s)" % (hits[-1], why)
    defined = _defined_names(rng)
    is_import = kind == "import"
    if is_import:
        return True, "%s+import-line" % hits[-1]
    # A BEFORE word binds on the defined thing it names, or on a
    # longer defined name it heads (`redeemer` names `UAdaRedeemer`;
    # `mint` names `just_single_mint?`). A shorter word is not
    # evidenced by a longer name it merely sits inside (`datum` is
    # not evidenced by a `datums()` call site; `token` is not
    # evidenced by `token_name`).
    for h in prehits:
        if any(h == d or d.rstrip("?!").endswith(h) for d in defined):
            return True, "%s+defines-clause-word" % h
    # A `hit_rest?` predicate is the check for hit (`goal_failed?`
    # evidences "goal failed"); a bare `!hit` / `not hit` shows the
    # flag the sentence names.
    for h in prehits + posthits:
        if any(re.fullmatch(r"%s(_[a-z0-9]+)+\?" % re.escape(h), d)
               for d in defined):
            return True, "%s+predicate" % h
    for h in prehits + posthits:
        if re.search(r"!\s*%s\b|\bnot\s+%s\b" % (re.escape(h),
                                                 re.escape(h)),
                     rng or "", re.I):
            return True, "%s+negated-flag" % h
    for h in posthits:
        if h in defined:
            return True, "%s+defines-clause-word" % h
    # A hit applied by a call evidences the claim even when the line
    # defines something else (`key_signed(..., seller)` is ABOUT
    # seller); a hit naming the line's stated type evidences a type
    # claim (`player: Option<VerificationKeyHash>` is ABOUT
    # VerificationKeyHash). Exact matches only: `token_name` does not
    # evidence `token`.
    args = _call_args(rng)
    for h in hits:
        if h in args:
            return True, "%s+call-arg" % h
    types = _type_names(rng)
    for h in hits:
        if h in types:
            return True, "%s+type-name" % h
    if hits:
        return False, "hits %s but single-line label" % hits[-1]
    return False, "no hit binds"


def linkage_in_window(why, lines, lohi, drop=(), width=LINK_WINDOW):
    """linkage_ok against the cited lines plus a neighborhood.

    The cited range itself is checked exactly (file/line existence is
    separate); the encoder may be named up to `width` lines away (the
    cite anchors an arm, the prose names its handler). Each cited
    sub-range is tried independently: a sentence carrying several
    cites links each cite to its own neighborhood. Two tiers: a
    code-shaped token must link when the prose names code; otherwise
    any shared plain word (often a code comment: "exact equality")
    also links. A phantom encoder bites at both tiers.
    """
    for lo1, hi1 in lohi:
        win = "\n".join(lines[max(0, lo1 - 1 - width):hi1 + width])
        good, info = linkage_ok(why, win, drop)
        if good:
            return True, info
        for t in plain_tokens(why, drop):
            if t in win.lower() or stem(t) in win.lower():
                return True, "plain overlap %r" % t
    return False, "no code or plain token within %d lines" % width


# ------------------------------------------------------------------ #
# Row-datum Data parsing (the `(con data ...)` pluc arg form).        #
# ------------------------------------------------------------------ #

_TOKEN_RX = re.compile(
    r"Constr|List|Map|I|B|\(|\)|\[|\]|,|#(?:[0-9a-fA-F]+)?|-?\d+"
    r'|"(?:[^"\\]|\\.)*"')


def parse_data(text):
    """Parse one `(con data ...)` (or bare Data) s-expression.

    Accepts both the comma-separated legacy battery encoding
    (`Constr 0 [B #aa, I 0]`, `Map [(k, v), ...]`) and the
    space-separated pluc encoding (`Constr 0 [B #aa I 0]`,
    `Map [(k v) ...]`).
    """
    toks = [t for t in _TOKEN_RX.findall(text) if t.strip()]
    pos = [0]

    def peek():
        return toks[pos[0]] if pos[0] < len(toks) else ""

    def eat(want=None):
        t = peek()
        if want is not None and t != want:
            raise ValueError("want %r got %r" % (want, t))
        pos[0] += 1
        return t

    def seq(end):
        """One or more comma-or-space-separated nodes up to `end`."""
        out = [node()]
        while peek() not in (end, ""):
            if peek() == ",":
                eat(",")
                if peek() == end:
                    break
            out.append(node())
        return out

    def node():
        t = peek()
        if t == "Constr":
            eat()
            tag = int(eat())
            eat("[")
            fs = []
            if peek() != "]":
                fs = seq("]")
            eat("]")
            return ("constr", tag, fs)
        if t == "List":
            eat()
            eat("[")
            fs = []
            if peek() != "]":
                fs = seq("]")
            eat("]")
            return ("list", fs)
        if t == "Map":
            eat()
            eat("[")
            ps = []
            if peek() != "]":
                while True:
                    eat("(")
                    k = node()
                    if peek() == ",":
                        eat(",")
                    v = node()
                    eat(")")
                    ps.append((k, v))
                    if peek() == ",":
                        eat(",")
                    if peek() == "]":
                        break
            eat("]")
            return ("map", ps)
        if t == "I":
            eat()
            return ("int", int(eat()))
        if t == "B":
            # pluc prints byte strings as `B #<hex>` (two tokens).
            eat()
            hexpart = ""
            if peek().startswith("#"):
                hexpart = eat()[1:]
            return ("bytes", hexpart)
        if t == "(":
            eat("(")
            if peek() == "con":
                eat("con")
                eat("data")
                v = node()
                eat(")")
                return ("con-data", v)
            vs = seq(")")
            eat(")")
            return vs[0] if len(vs) == 1 else ("tuple", vs)
        if t == "con":
            eat("con")
            eat("data")
            return ("con-data", node())
        raise ValueError("unexpected %r" % t)

    v = node()
    if pos[0] != len(toks):
        raise ValueError("trailing tokens %r" % (toks[pos[0]:pos[0] + 3],))
    return v


# V3 ScriptInfo tags: 0 Minting | 1 Spending | 2 Rewarding |
# 3 Certifying | 4 Voting | 5 Proposing.
def scriptinfo_datum(arg):
    """Classify the spending datum carried by a row arg.

    Returns ("datum", shape) where shape is (tag, arity) for a
    constructor datum or ("raw", kind) for a non-constructor datum;
    ("absent",) for a Nothing datum; ("nondatum", reason) when the
    purpose carries no datum (minting etc.); ("unparsed", reason)
    when the arg is not a well-formed V3 context.
    """
    try:
        v = parse_data(arg)
    except (ValueError, IndexError) as e:
        return ("unparsed", "parse: %s" % str(e)[:80])
    if isinstance(v, tuple) and v[0] == "con-data":
        v = v[1]
    if not (isinstance(v, tuple) and v[0] == "constr"):
        return ("unparsed", "top is not Constr")
    _, _tag, fields = v
    if len(fields) != 3:
        return ("unparsed", "ctx arity %d != 3" % len(fields))
    si = fields[2]
    if not (isinstance(si, tuple) and si[0] == "constr"):
        return ("unparsed", "scriptinfo not Constr")
    _, si_tag, si_fields = si
    if si_tag != 1:
        return ("nondatum", "purpose tag %d" % si_tag)
    if len(si_fields) != 2:
        return ("unparsed", "spending arity %d != 2" % len(si_fields))
    dat = si_fields[1]
    if not (isinstance(dat, tuple) and dat[0] == "constr"):
        return ("unparsed", "datumopt not Constr")
    if dat[1] == 1 and not dat[2]:
        return ("absent",)
    if dat[1] == 0 and len(dat[2]) == 1:
        d = dat[2][0]
        if isinstance(d, tuple) and d[0] == "constr":
            return ("datum", (d[1], len(d[2])))
        if isinstance(d, tuple):
            return ("datum", ("raw", d[0]))
        return ("datum", ("raw", "atom"))
    return ("unparsed",
            "datumopt shape tag=%s arity=%s" % (dat[1], len(dat[2])))


# ------------------------------------------------------------------ #
# Original datum-type extraction (per-language, structural).          #
# Every _X_types returns {typename: [(tag, name, arity)]} with        #
# declaration-order tags (explicit CONSTR_ID wins for Opshin).        #
# ------------------------------------------------------------------ #

def _balanced_bodies(text, keyword_rx):
    """Yield (name, body) for each `keyword Name ... {`...`}` block,
    matching braces by depth (constructor field braces nest)."""
    out = []
    for m in re.finditer(keyword_rx, text):
        name, depth, i = m.group(1), 0, m.end() - 1
        # m ends with the opening brace.
        start = i + 1
        while i < len(text):
            if text[i] == "{":
                depth += 1
            elif text[i] == "}":
                depth -= 1
                if depth == 0:
                    out.append((name, text[start:i]))
                    break
            i += 1
    return out


def _split_top(body):
    """Split on depth-0 commas (constructor / field boundary).

    Angle brackets count as depth (generic field types like
    Pairs<PolicyId, Int> must not split); stray comparison operators
    inside type bodies are rare enough to ignore.
    """
    top, depth, cur = [], 0, ""
    for ch in body + ",":
        if ch in "{[(<":
            depth += 1
        elif ch in "}]>)":
            depth -= 1
        if ch == "," and depth == 0:
            top.append(cur)
            cur = ""
        else:
            cur += ch
    return top


def _aiken_types(text):
    types = {}
    for name, body in _balanced_bodies(
            # The opening brace must sit on the type's own line: a `=`
            # alias (no brace) must not swallow the next definition.
            text, r"(?:pub\s+)?type\s+(\w+)[^\n{]*\{"):
        # Doc comments carry commas/brackets/`<=` that would split or
        # depth-shift the body (CU-132 OptionDatum counted 4 of 9).
        body = re.sub(r"//[^\n]*", "", body)
        cons = []
        for seg in _split_top(body):
            seg = seg.strip()
            cm = re.match(r"(\w+)(?:\s*\{([\s\S]*)\})?$", seg)
            if not cm:
                # Bare-word constructor lists (`BID WITHDRAW END`).
                words = [w for w in re.findall(r"[A-Za-z_]\w*", seg)
                         if w not in ("type", "pub")]
                if words and all(re.fullmatch(r"[A-Za-z_]\w*", w) for w in
                                 seg.split()):
                    for w in words:
                        cons.append((len(cons), w, 0))
                continue
            cname, cfields = cm.group(1), cm.group(2)
            if cfields is None:
                cons.append((len(cons), cname, 0))
            else:
                fields = [f.strip() for f in _split_top(cfields) if f.strip()]
                cons.append((len(cons), cname, len(fields)))
        if not cons:
            # Record shorthand: the body is a field list (`seller: VKH,
            # ...`), i.e. a single tag-0 constructor.
            fields = [s for s in _split_top(body)
                      if ":" in s and s.strip()]
            if fields:
                cons = [(0, name, len(fields))]
        if cons:
            types[name] = cons
    return types


def _helios_types(text):
    types = {}
    for name, body in _balanced_bodies(text, r"struct\s+(\w+)[^\n{]*\{"):
        fields = [ln for ln in body.splitlines()
                  if ":" in ln and "func " not in ln
                  and "(" not in ln.split(":")[0]]
        types[name] = [(0, name, len(fields))]
    for name, body in _balanced_bodies(text, r"enum\s+(\w+)[^\n{]*\{"):
        top, depth, cur = [], 0, ""
        for ch in body + ",":
            if ch == "{":
                depth += 1
            elif ch == "}":
                depth -= 1
            if ch == "," and depth == 0:
                top.append(cur)
                cur = ""
            else:
                cur += ch
        cons = []
        for seg in top:
            seg = seg.strip()
            cm = re.match(r"(\w+)(?:\s*\{([^}]*)\})?$", seg, re.S)
            if not cm:
                continue
            cname, cfields = cm.group(1), cm.group(2)
            if cfields is None:
                cons.append((len(cons), cname, 0))
            else:
                cons.append((len(cons), cname,
                             len([f for f in cfields.split(",") if f.strip()])))
        if cons:
            types[name] = cons
    return types


def _haskell_types(text):
    """Returns (types, machines).

    types: {TypeName: [(tag, ctor, arity)]}. machines: {Alias:
    (state_type, input_type)} from `type A = [M.]StateMachine S I`.
    """
    types, machines = {}, {}
    for m in re.finditer(
            r"data\s+(\w+)[^\n=]*(?:\n[ \t]+[^\n=]*)?="
            r"\s*([^\n]+(?:\n\s*\|[^\n]+)*)((?:\n\s*\{[^}]*\})?)", text):
        name, rhs, tail = m.group(1), m.group(2), m.group(3)
        cons = []
        for alt in rhs.split("|"):
            alt = alt.strip()
            cm = re.match(r"(\w+)\s*(?:\{([^}]*)\})?\s*(.*)$", alt, re.S)
            if not cm:
                continue
            cname = cm.group(1)
            if cm.group(2) is not None:
                fields = [f for f in cm.group(2).split(",") if f.strip()]
                cons.append((len(cons), cname, len(fields)))
            else:
                rest = cm.group(3).strip()
                if rest and not rest.startswith("--"):
                    toks = [t for t in re.split(r"\s+", rest)
                            if t and not t.startswith("(") and t != "->"]
                    cons.append((len(cons), cname, len(toks)))
                else:
                    cons.append((len(cons), cname, 0))
        # Ormolu style: a single bare constructor with its record block on
        # the following lines (`= Ctor\n { f :: T, ... }`).
        if (len(cons) == 1 and cons[0][2] == 0 and "|" not in rhs
                and tail.strip().startswith("{")):
            inner = tail.strip()[1:].rstrip("}").rstrip()
            if inner.endswith("}"):
                inner = inner[:-1]
            fields = [f for f in inner.split(",") if f.strip()]
            cons = [(0, cons[0][1], len(fields))]
        if cons:
            types[name] = cons
    for m in re.finditer(r"newtype\s+(\w+)[^\n=]*=\s*(\w+)", text):
        types[m.group(1)] = [(0, m.group(2), 1)]
    for m in re.finditer(
            r"type\s+(\w+)[^=\n]*=\s*(?:\w+\.)?StateMachine\s+(\w+)\s+(\w+)",
            text):
        machines[m.group(1)] = (m.group(2), m.group(3))
    return types, machines


def _scalus_types(text):
    types = {}
    for m in re.finditer(r"case\s+class\s+(\w+)[^\n(]*\(([^)]*)\)", text):
        name, params = m.group(1), m.group(2)
        arity = len([p for p in params.split(",") if p.strip()])
        types[name] = [(0, name, arity)]
    for m in re.finditer(r"enum\s+(\w+)[^:]*:(.*?)(?=\n\w|\Z)", text, re.S):
        name, body = m.group(1), m.group(2)
        cons = []
        for cm in re.finditer(r"case\s+(\w+)(?:\(([^)]*)\))?", body):
            cname, cparams = cm.group(1), cm.group(2)
            cons.append((len(cons), cname,
                         len([p for p in (cparams or "").split(",")
                               if p.strip()])))
        if cons:
            types[name] = cons
    return types


def _java_types(text):
    types = {}
    for m in re.finditer(r"record\s+(\w+)\s*\(([^)]*)\)", text):
        name, params = m.group(1), m.group(2)
        arity = len([p for p in params.split(",") if p.strip()])
        types[name] = [(0, name, arity)]
    return types


def _pebble_types(text):
    types = {}
    for name, body in _balanced_bodies(text, r"state\s+(\w+)[^\n{]*\{"):
        fields, depth = [], 0
        for ln in body.splitlines():
            s = ln.split("//")[0]
            depth += s.count("{") - s.count("}")
            if depth != 0:
                continue
            s = s.strip().rstrip(";")
            fm = re.match(r"(\w+)\s*:\s*[^();]+$", s)
            if fm and "(" not in s:
                fields.append(fm.group(1))
        types[name] = [(0, name, len(fields))]
    return types


def _opsin_types(text):
    types = {}
    for m in re.finditer(
            r"(?:@dataclass[^\n]*\n)?class\s+(\w+)\s*\(([^)]*)\):"
            r"(.*?)(?=\n@|\ndef\s|\nclass\s|\Z)",
            text, re.S):
        name, bases, body = m.group(1), m.group(2), m.group(3)
        if "PlutusData" not in bases and "PlutusData" not in body[:200]:
            continue
        # r34 B6: docstring attribute docs ("source: the published,
        # ...") are not fields — strip triple-quoted blocks first, or
        # the arity is inflated (CU-117 VestingParams counted 12 for 6
        # real fields, hiding the equality the rows actually meet).
        code = re.sub(r'"""(.*?)"""', "", body, flags=re.S)
        code = re.sub(r"'''(.*?)'''", "", code, flags=re.S)
        fields = [ln for ln in code.splitlines()
                  if re.match(r"\s+\w+\s*:", ln) and "def " not in ln]
        cid = re.search(r"CONSTR_ID\s*=\s*(\d+)", body)
        # No explicit CONSTR_ID: the compiler assigns the tag (opshin
        # hashes the record-type string). None = tag unchecked, arity
        # still enforced.
        tag = int(cid.group(1)) if cid else None
        types[name] = [(tag, name, len(fields))]
    return types


_GENERIC_DATUM_RX = re.compile(
    r"\b(?:Option\s*\[\s*Data\s*\]|BuiltinData|Data)\b")


def _merge_types(base, extra):
    """Merge sibling-module types under SOURCE defs (SOURCE wins)."""
    for name, cons in extra.items():
        base.setdefault(name, cons)
    return base


def _types_of(text, ext):
    """(types, machines) for one file; machines only for Haskell."""
    if ext == "ak":
        return _aiken_types(text), {}
    if ext == "hl":
        return _helios_types(text), {}
    if ext in ("hs", "plutus", "uplc", "purs"):
        return _haskell_types(text)
    if ext == "java":
        return _java_types(text), {}
    if ext == "pebble":
        return _pebble_types(text), {}
    if ext == "scala":
        return _scalus_types(text), {}
    if ext == "py":
        return _opsin_types(text), {}
    return None, {}


def datum_type_of(text, ext, siblings=()):
    """Datum constructors of an original.

    ("generic",) when the spending entry point takes Option<Data>/Data;
    ("concrete", [(tag, name, arity)]) otherwise; ("unknown", reason)
    when no datum shape is locatable. `siblings` is a list of
    (text, ext) from same-repo helper modules (e.g. Aiken `use`
    targets): their types fill gaps under the SOURCE file's own
    definitions. A None tag means compiler-assigned (arity still
    enforced).
    """
    machines = {}
    types, machines = _types_of(text, ext)
    if types is None:
        return ("unknown", "no extractor for .%s" % ext)
    for sib_text, sib_ext in siblings:
        sib_types, sib_machines = _types_of(sib_text, sib_ext)
        if sib_types is None:
            continue
        _merge_types(types, sib_types)
        for alias, sm in sib_machines.items():
            machines.setdefault(alias, sm)
    # Anchor 0 (r35 B2): the on-chain DatumType instance. A plutus-apps
    # typed validator's datum is `DatumType X` by construction, not the
    # validator's first parameter. Unit () is Constr 0 [] exactly.
    # Names with no local constructor table (imported-opaque newtypes
    # such as PaymentPubKeyHash) fall through to the older anchors.
    if ext == "hs":
        im = re.search(
            r"type\s+(?:instance\s+)?DatumType\s+\w+\s*=\s*(\S+)", text)
        if im:
            dtn = im.group(1)
            if dtn == "()":
                return ("concrete", [(0, "()", 0)])
            if dtn in types:
                return ("concrete", types[dtn])
    # Anchor 1: a spending entry point's datum-typed parameter. Prefer a
    # datum-named parameter; fall back to a generic-typed one. Entry
    # paren blocks are balanced-scanned so every parameter is seen.
    pairs = []
    for m in re.finditer(
            r"(?:spend|main|validator|mkValidator|handle)\s*\(", text):
        depth, i, start = 0, m.end() - 1, m.end() - 1
        while i < len(text):
            if text[i] == "(":
                depth += 1
            elif text[i] == ")":
                depth -= 1
                if depth == 0:
                    break
            i += 1
        for pm in re.finditer(r"(\w+)\s*:\s*([\w\[\]<>,\s/]+?)(?:,|\)|$)",
                             text[start:i]):
            pairs.append((pm.group(1).lower(), pm.group(2)))
    # Opshin purpose-style validators read the datum off the resolved
    # input: `datum: Type = resolve_datum_unsafe(...)`.
    for m in re.finditer(
            r"(\w+)\s*:\s*(\w+)\s*=\s*resolve_datum_unsafe", text):
        pairs.append(("datum", m.group(2)))
    # Haskell/PlutusTx entry points declare `name :: Datum -> ...` (no
    # parens). The first arrow argument is the datum type; a
    # `...ValidatorType M` / `StateMachine S I` mention anchors the state
    # machine's state type instead.
    for m in re.finditer(
            r"(?:mkValidator|mkMintingPolicy|mkStakeValidator|validator|validate|spend|main)"
            r"\s*::\s*([^\n]+?)(?:\n\s*\n|\n\w|\Z)", text):
        sig = m.group(1).replace("\n", " ")
        args = [a.strip() for a in sig.split("->")]
        if len(args) >= 2:
            pairs.append(("datum", args[0]))
        vm = re.search(r"ValidatorType\s+(\w+)", sig)
        if vm:
            pairs.append(("datum", vm.group(1)))
        sm = re.search(r"(?:\w+\.)?StateMachine\s+(\w+)\s+(\w+)", sig)
        if sm:
            pairs.append(("datum", sm.group(1)))
    named = [p for p in pairs
             if "datum" in p[0] or p[0] in ("d", "dat")]
    for pname, ptype in named + pairs:
        if "datum" not in pname and pname not in ("d", "dat"):
            if not _GENERIC_DATUM_RX.search(ptype):
                continue
            return ("generic",)
        # An Option<Inner> datum unwraps to Inner (the row datum is the
        # Maybe payload); bare Data stays generic.
        opt = re.search(r"Option\s*[<\[]\s*(\w+)", ptype)
        if opt:
            inner = opt.group(1)
            if inner in ("Data", "BuiltinData"):
                return ("generic",)
            if inner in types:
                return ("concrete", types[inner])
            continue
        tname = re.search(r"(\w+)", ptype)
        tword = tname.group(1) if tname else ""
        # A state-machine alias anchors its state (datum) type.
        if tword in machines:
            state = machines[tword][0]
            if state in types:
                return ("concrete", types[state])
            return ("unknown",
                    "state-machine state type %s not defined" % state)
        if _GENERIC_DATUM_RX.search(ptype):
            # Qualified mentions (Builtin.BuiltinData) also count.
            if re.search(r"BuiltinData|\bData\b", ptype):
                return ("generic",)
            if tword in types:
                return ("concrete", types[tword])
            continue
        if tword in types:
            return ("concrete", types[tword])
    # Anchor 2: a type literally named *Datum*.
    for tname in sorted(types):
        if "datum" in tname.lower():
            return ("concrete", types[tname])
    # Anchor 3: a single data type in the file.
    if len(types) == 1:
        return ("concrete", next(iter(types.values())))
    # Fallback: the entry point exists but takes no datum at all (e.g.
    # an Opshin `validator(script, context)`): the original imposes no
    # datum shape, so any well-formed datum matches.
    if pairs and not any(
            "datum" in p or p in ("d", "dat")
            or "data" in t.lower()
            for p, t in pairs) and not any(
                "datum" in t for t in types):
        return ("generic",)
    return ("unknown", "no datum anchor in .%s original" % ext)


# ------------------------------------------------------------------ #
# Unit-side datum records and datum-divergence disclosures.           #
# ------------------------------------------------------------------ #

RECORD_RX = re.compile(
    r"(\w+)\s*=\s*record\b(?:\s*constr\s*(\d+))?(.*?)\bend\s*;", re.S)
DATUM_AS_RX = re.compile(r"\.\s*[Dd]atum\s+as\s+(\w+)")


def unit_datum_records(unit_dir):
    """({name: (tag, arity)}, {bound names}) from a unit's .pascard.

    Records come from `Name = record [constr N] ... end` declarations
    (bare records are Constr 0). Bound names are the cast targets of
    `X.Datum as Name` — the record the spending datum is decoded to.
    """
    shapes, bound = {}, set()
    for p in sorted(Path(unit_dir).glob("*.pascard")):
        text = p.read_text(encoding="utf-8", errors="replace")
        for m in RECORD_RX.finditer(text):
            fields = [f for f in m.group(3).split(";") if ":" in f]
            tag = int(m.group(2)) if m.group(2) else 0
            shapes[m.group(1)] = (tag, len(fields))
        for m in DATUM_AS_RX.finditer(text):
            bound.add(m.group(1))
    return shapes, bound


# A disclosure line that both names a datum divergence (relocation,
# stand-in, wire-width, strictness) and grounds it (wire shape or
# source cite). Both halves must sit on ONE line so the quote the
# checker reports is self-contained.
DATUM_DISC_RX = re.compile(
    r"relocat\w+[^\n]{0,120}\bdatum\b|\bdatum\b[^\n]{0,120}relocat\w+"
    r"|stand-in[^\n]{0,120}\bdatum\b|\bdatum\b[^\n]{0,120}stand-in"
    r"|binds the source datum|wire[ -]width record|exact-arity"
    r"|hash tag|strictness difference|retired \d+-field record"
    r"|datum encoding", re.I)
GROUND_RX = re.compile(
    r"Constr \d+(?:/\d+)?|\b\d+-field\b"
    r"|\b(?:one|two|three|four|five|six|seven|eight|nine|ten|eleven"
    r"|twelve)-field\b|hash tag|tag \d+"
    r"|[A-Za-z0-9_][A-Za-z0-9_./-]*\.(?:py|hs|ak|scala|ts|js|hl|pebble"
    r"|pluto|purs|java):\d+")

_NUMWORD = {"zero": 0, "one": 1, "two": 2, "three": 3, "four": 4,
            "five": 5, "six": 6, "seven": 7, "eight": 8, "nine": 9,
            "ten": 10, "eleven": 11, "twelve": 12}


# A dual disclosure line cites the decided subset rule when it names
# it: the consumed-subset stand-in convention or the review r31 B2(a)
# decided nullary strictness. Only such lines can license a row datum
# narrower than the original's type field count.
SUBSET_RULE_RX = re.compile(
    r"consumed-subset|decided subset|review r31 B2\(a\)", re.I)


# A behavioural accepts/rejects sentence about the shipped artifact
# (r34 B3 behaviour-cite rule). The subject must be the artifact or a
# part of it standing for it; source-side claims ("the source accepts
# ...") are out of scope and carry their own cites. Bare terminal
# verbs ("body: [...; accept") are the language keyword, not a claim:
# a verb needs a complement (or one of the posture nouns) to count.
BEHAV_RX = re.compile(
    r"\b(artifacts?|programs?|units?|bod(?:y|ies)|shells?|renderings?|"
    r"branch(?:es)?|arms?|legs?|claims?|"
    r"refunds?|teardowns?|micropayments|bids?|wins?|joins?|timeouts?|"
    r"announcewinners?|settles?|executetx|spends?|mints?|collects?|"
    r"withdraws?|updates?|pauses?|redeemers?|guards?|checks?)\b"
    r"[^.]{0,120}?"
    r"(accepts?\s+(every|any|all|nothing|no\b|each\b)|"
    r"rejects?\s+(every|any|all|nothing|no\b|each\b)|"
    r"bare\s+accept|guard-free|fail-?open|fail-?closed|"
    r"strictly\s+(weaker|stronger)|"
    r"neither\s+weaker\s+nor\s+stronger|"
    r"net\s+acceptance\s+relation|acceptance[\s-](relation|set|power|is)|"
    r"acceptance-power|"
    r"requires?\s+(a\s+well-formed|no\s|every|any|all\b)|"
    # Acceptance-exactness only: a bare "exactly" (follows X exactly,
    # keeps its exact meaning) is not an acceptance claim. The claim
    # must relate the artifact to the source/battery verdicts.
    r"exact(ly)?\s+(with\s+the\s+source|like\s+the\s+source|on\s+battery|"
    r"the\s+source)|"
    r"matches?[^.]{0,40}?\bexact\b|exact[^.]{0,40}?(agree|match|identical))"
    r"|\bit\s+accepts\s+every\b"
    r"|\baccepting\s+any\b"
    r"|(?<!source\s)(?<!sources\s)(?<!source:\s)\baccepts\s+(every|any)\b"
    # Subjectless posture claims (the posture noun phrase is itself the
    # subject: "Net acceptance relation: strictly weaker ...").
    r"|net\s+acceptance\s+relation[^.]{0,80}?"
    r"(strictly\s+(weaker|stronger)|neither\s+weaker\s+nor\s+stronger)"
    r"|\bneither\s+weaker\s+nor\s+stronger\b"
    # Bare terminal verbs with a narrow artifact subject ("unmatched
    # redeemers reject", "the artifact accepts ...").
    r"|\b(redeemers?|arms?|branch(?:es)?|legs?)\b[^.]{0,30}?\brejects?\b"
    r"|\b(artifacts?|programs?|branch(?:es)?|arms?|legs?)\b\s+"
    r"[^.]{0,30}?\baccepts?\b"
    # r35 B2: keeper wording at least as wide as the gap rule's
    # (review f04 "lets any spend through" and gap "lets every X
    # through"; allows/admits-every parity).
    r"|lets?\s+(any|every|all)\b[^.]{0,40}?\bthrough\b"
    r"|allows?\s+(any|every|all)\b[^.]{0,40}?\bthrough\b"
    r"|\b(artifacts?|programs?|units?|this\s+unit)\s+admits?\b"
    r"|admits?\s+(every|any)\b",
    re.IGNORECASE)
BEHAV_HISTORY_RX = re.compile(
    r"(retired form|retired verdict|superseded|pre-conversion|"
    r"no\s+artifact|ships\s+no|former|prior|\bwas\b|\bwere\b|\bhad\b|"
    r"would\s+have|used\s+to)",
    re.IGNORECASE)
BEHAV_ROW_RX = re.compile(r"[A-Za-z0-9_]+(?:-[A-Za-z0-9_]+)+")


def _bullet_blocks(text):
    """Split markdown into bullet blocks: a line starting with "- "
    begins a new block, continuation lines join it, blank lines reset.
    A history marker on one bullet must not exempt its neighbour, and
    a row cite in one bullet must not cover another."""
    blocks, cur = [], []
    for line in text.splitlines():
        if not line.strip():
            if cur:
                blocks.append(" ".join(cur))
                cur = []
        elif re.match(r"\s*-\s", line):
            if cur:
                blocks.append(" ".join(cur))
            cur = [line.strip()]
        else:
            cur.append(line.strip())
    if cur:
        blocks.append(" ".join(cur))
    return [b for b in blocks if b]


def behavior_paragraphs(unit_dir):
    """(origin, paragraph) record texts holding behaviour claims: the
    .pascard header (blank-line paragraphs), the LIMITATIONS.md
    pascard section and VERIFICATION.md (bullet blocks). Newlines are
    folded, so a sentence split over physical lines is still one
    sentence."""
    out = []
    for p in sorted(Path(unit_dir).glob("*.pascard")):
        head = p.read_text(encoding="utf-8",
                           errors="replace").split("*)")[0]
        for para in re.split(r"\n[ \t]*\n", head):
            para1 = " ".join(para.split())
            if para1:
                out.append((p.name + " header", para1))
    lim = Path(unit_dir) / "LIMITATIONS.md"
    if lim.is_file():
        m = re.search(r"^## pascard\n(.*?)(?=^## |\Z)",
                      lim.read_text(encoding="utf-8", errors="replace"),
                      re.S | re.M)
        if m:
            for b in _bullet_blocks(m.group(1)):
                out.append(("LIMITATIONS.md", b))
    ver = Path(unit_dir) / "VERIFICATION.md"
    if ver.is_file():
        # Wave 3A: only the unit's OWN `## pascard` section (as for
        # LIMITATIONS.md above): the other frontends' sections hold their
        # own behaviour prose, gated by their own checkers.
        m = re.search(r"^## pascard\n(.*?)(?=^## |\Z)",
                      ver.read_text(encoding="utf-8", errors="replace"),
                      re.S | re.M)
        if m:
            for b in _bullet_blocks(m.group(1)):
                out.append(("VERIFICATION.md", b))
    return out


_BEHAV_ACCEPT_RX = re.compile(
    r"\baccepts?|admit(?:s|ted)?|allows?|lets?|fail-?open|guard-free|"
    r"bare\s+accept\b",
    re.IGNORECASE)
_BEHAV_REJECT_RX = re.compile(
    r"\brejects?|\bden(?:y|ies|ied)\b|fail-?closed|\bblocked?\b",
    re.IGNORECASE)


def behavior_violations(unit_dir, row_names, verdicts=None):
    """Paragraphs carrying a behavioural sentence that cites no live
    battery row. Returns [(origin, sentence)]. A paragraph is covered
    only by a row of matching polarity: an accept-claim needs a named
    accept row, a reject-claim a named reject row (review r34 f03
    names a reject row for an accept claim). There is no minimum match
    length (a short "accepts any spend" is a claim) and no mid-sentence
    history exemption: only a bullet-leading retired marker exempts
    (mixed bullets still fall through to sentence scrutiny).
    verdicts maps row name to artifact verdict."""
    out = []
    verdicts = verdicts or {}
    for origin, para in behavior_paragraphs(unit_dir):
        # A bullet explicitly marked retired at its start is fully
        # retired history. (Mixed bullets — retired premise plus a live
        # shipped-form coda — still fall through to sentence scrutiny.)
        if BEHAV_HISTORY_RX.search(para[:160]) and re.match(
                r"\s*(-\s+)?\(retired|retired form,|retired verdict,|"
                r"retired premise,|superseded|pre-conversion", para,
                re.I):
            continue
        for m in BEHAV_RX.finditer(para):
            # Surface-capability statements ("no reject channel") are
            # not behaviour claims about rows.
            window = para[max(0, m.start() - 20):m.end() + 20]
            if re.search(r"\bno\s+\w+\s+channel\b", window, re.I):
                continue
            rows = [n for n in BEHAV_ROW_RX.findall(para)
                    if n in set(row_names)]
            if rows:
                acc = _BEHAV_ACCEPT_RX.search(para) is not None
                rej = _BEHAV_REJECT_RX.search(para) is not None
                if not acc and not rej:
                    continue
                arts = [verdicts.get(n, "") for n in rows]
                if ((acc and "accept" in arts)
                        or (rej and "reject" in arts)):
                    continue
            out.append((origin, m.group(0).strip()[:200]))
            break
    return out


def _arity_word(w):
    w = w.lower()
    return int(w) if w.isdigit() else _NUMWORD.get(w)


def disclosure_shapes(lines):
    """Licensed (tag|None, arity|None) shapes from disclosure lines.

    Only lines that both disclose (DATUM_DISC_RX) and ground
    (GROUND_RX) license shapes; the checker quotes the line.
    """
    out = []
    for line in lines:
        if not (DATUM_DISC_RX.search(line) and GROUND_RX.search(line)):
            continue
        for m in re.finditer(r"Constr (\d+)/(\d+)", line):
            # `dispatched at Constr 0/1`: each tag licensed, arity open.
            out.append((int(m.group(1)), None, line))
            out.append((int(m.group(2)), None, line))
        for m in re.finditer(r"Constr (\d+)\s*\[([^\]]*)\]", line):
            inner = m.group(2).strip()
            if not inner:
                out.append((int(m.group(1)), 0, line))
                continue
            parts = ([p for p in inner.split(",") if p.strip()]
                     if "," in inner else inner.split())
            out.append((int(m.group(1)), len(parts), line))
        for m in re.finditer(r"Constr (\d+)(?!\s*\[|\d)", line):
            if not any(t == int(m.group(1)) for t, _, _ in out):
                out.append((int(m.group(1)), None, line))
        for m in re.finditer(
                r"\b(\d+|one|two|three|four|five|six|seven|eight|nine"
                r"|ten|eleven|twelve)-field\b", line, re.I):
            out.append((None, _arity_word(m.group(1)), line))
    return out


def disclosure_lines(unit_dir):
    """All disclosure-shaped lines (LIMITATIONS.md + .pascard banner)."""
    lines = []
    for fn in ("LIMITATIONS.md",):
        p = Path(unit_dir) / fn
        if p.is_file():
            lines.extend(p.read_text(encoding="utf-8",
                                     errors="replace").splitlines())
    for p in sorted(Path(unit_dir).glob("*.pascard")):
        head = p.read_text(encoding="utf-8",
                           errors="replace").split("*)")[0]
        lines.extend(head.splitlines())
    return lines


def shape_licensed(shape, licensed):
    """A licensed (tag|None, arity|None) entry covers the row shape."""
    tag, ar = shape
    for t, a in licensed:
        if (t is None or t == tag) and (a is None or a == ar):
            return True
    return False


def assess_row(shape, orig, licensed, dual_quotes, subset_quotes=()):
    """One accept-row datum verdict.

    shape: (tag, arity) or ("raw", kind). orig: datum_type_of result.
    licensed: set of (tag|None, arity|None) from declared records plus
    disclosure shapes. dual_quotes: disclosure lines that both disclose
    and ground (for the exemption quote). subset_quotes: dual lines
    that additionally cite the decided subset rule (SUBSET_RULE_RX).

    Returns ("pass", kind) | ("exempt", quote) | ("fail", reason).
    r34 B6: the row datum field count must EQUAL the original type
    field count. A strictly narrower row (same tag, fewer fields)
    passes only as a cited consumed subset: a dual disclosure line
    must both license the exact narrower shape and cite the decided
    subset rule. Wider shapes keep the old dual+license path.
    """
    taglike = isinstance(shape, tuple) and shape[0] != "raw"
    exact = (orig[0] == "concrete" and taglike and any(
        (t is None or t == shape[0]) and shape[1] == a
        for (t, _n, a) in orig[1]))
    narrower = (orig[0] == "concrete" and taglike and not exact and any(
        (t is None or t == shape[0]) and shape[1] < a
        for (t, _n, a) in orig[1]))
    if orig[0] == "generic" or exact:
        return ("pass", "generic-original" if orig[0] == "generic"
                else "exact-shape")
    if narrower:
        if subset_quotes and taglike and shape_licensed(shape, licensed):
            return ("exempt", subset_quotes[0])
        return ("fail", "shape %s narrower than %s without a cited "
                "consumed-subset disclosure"
                % (shape, orig[1] if orig[0] == "concrete"
                   else "unknown-original"))
    # Beyond the original: a dual disclosure line must exist, and a
    # constructor shape must additionally be licensed (declared record
    # or disclosure-named shape).
    if not dual_quotes:
        return ("fail", "shape %s beyond %s, undisclosed"
                % (shape, orig[1] if orig[0] == "concrete"
                   else "unknown-original"))
    if taglike and not shape_licensed(shape, licensed):
        return ("fail", "shape %s unlicensed" % (shape,))
    return ("exempt", dual_quotes[0])
