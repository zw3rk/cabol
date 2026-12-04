#!/usr/bin/env python3
"""Renumber colliding language-family register entries (ruling 12, 2026-10-14).

Five numbers are each used by several rules. The earliest heading of each
number in its register keeps that number. Every later heading of that number
takes the next free number of its prefix (CBL-51, ABA-45, KRD-40, PAS-33 at
the ruling's base). Each citation is rewritten only when the evidence names
exactly one of those entries. Anything still ambiguous is reported and left
as written.

Evidence, all mechanical:

* commit identity: git blame of the citing line. If that commit introduced
  exactly one entry of this number (the heading's introducing commit), the
  citation means that entry. A commit that introduced several narrows the
  set but does not decide.
* commit lane: a lane token in the blame commit's subject
  (``gap-closure(M-C)``, ``merge lane tk``, ``karda(T-K)``). A lane token
  qualified by a round marker (``residual-closure(R3/MA)``) belongs to
  another campaign's lane namespace, not to a gap-closure entry, and is
  not evidence.
* section lane: the nearest preceding ``from lane X's REGISTER`` banner,
  or a JSON ``"lane"`` field, when that lane owns one entry of this number.
* section heading: the entry of this number whose heading is still in
  effect. A later markdown heading, or a later rule heading, ends it.
  ``**New rule`` is a lead-in, not a new entry, so it does not end it.
* nearby title: a word sequence taken from that entry's heading and from
  no other entry of the same number. A word counts only when it is at
  least six letters and sits next to the number; two such words may sit
  a little further out. Function words and short words do not count.
* nearby lane: a lane token within 40 characters of the number.
  A section banner for a different lane blocks the commit and the
  subject, so a merge commit cannot rename another lane's text.

If the signals that fire do not intersect in exactly one entry, the
citation is undecidable. A citing line in a lane-review dossier that
records a next-number or absence check of an old register (``no CBL-31
exists in``, ``ABA-25 is the next free number``, ``ABA-25 proposal
numbering is correct``, ``(CBL-31 continuing after CBL-30)``) is a
historical literal and stays, whatever the blame subject names.
Default is a dry run. ``--apply --yes`` writes.
A second apply changes nothing. A bold heading carries its note
immediately after the closing ``**``:
`` (renumbered from CBL-31 on 2026-10-14, ruling 12)``. An ATX heading
is followed by a blank line and
``*Renumbered from PAS-22 on 2026-10-14 (ruling 12).*``.
Neither note is a citation.
"""
import argparse
import os
import re
import subprocess
import sys

DATE = "2026-10-14"
RULING = "ruling 12"
PROVENANCE_TEXT = "renumbered from %s on %s, %s"

REGISTERS = (
    "lode/language-family/corpus-translation-2026-09-17/sections/cabol.md",
    "lode/language-family/corpus-translation-2026-09-17/sections/adabasic.md",
    "lode/language-family/corpus-translation-2026-09-17/sections/karda.md",
    "lode/language-family/corpus-translation-2026-09-17/sections/pascard.md",
    "lode/language-family/corpus-translation-2026-09-17/sections/cardalog.md",
)
COLLIDING = ("CBL-31", "ABA-25", "KRD-20", "KRD-21", "PAS-22")
PREFIXES = ("CBL", "ABA", "KRD", "PAS", "CLG")

# Hyphenated forms before the compacted ones so "I-C" is one token.
_LANE_ALT = (
    "I-C|T-C|M-C|S-C|D-S|I-K|D-K|T-K|M-K|I-A|D-A|T-A|M-A|"
    "I-P|D-P|T-P|M-P|V-A|V-K|V-C|V-P|R-P|"
    "VC|IC|TC|MC|SC|DS|VA|DA|TA|MA|VK|DK|TK|IK|MK|VP|RP|MP|"
    "IP|DP|TP|IA|IK|DK|TK|MK|MC|SC"
)
LANE_RE = re.compile(r"(?i)(?<![A-Za-z0-9])(" + _LANE_ALT + r")(?![A-Za-z0-9])")
BANNER_RE = re.compile(
    r"(?i)\bfrom lane\s+([A-Za-z][A-Za-z0-9-]{0,6})(?:'s|'s)?\s+REGISTER\b")
JSON_LANE_RE = re.compile(r'"lane"\s*:\s*"([A-Za-z0-9-]+)"')
HEADING_RE = re.compile(
    r"^(?P<quote>> )?(?:\*\*|### )(?:Add |New rule )?"
    r"(?P<id>(?:CBL|ABA|KRD|PAS|CLG)-\d+) —(?P<rest>.*)$")
NOTE_MARK = "Controller note (recorded collision,"
ID_RE = re.compile(
    r"(?<![A-Za-z0-9-])((?:CBL|ABA|KRD|PAS|CLG)-\d+)(?![A-Za-z0-9-])")
OCC_RE = re.compile(
    r"(?<![A-Za-z0-9-])(" + "|".join(COLLIDING) + r")(?![A-Za-z0-9-])")
PROV_RE = re.compile(
    r"^>?\s*renumbered from [A-Z]+-\d+ on \d{4}-\d{2}-\d{2}, ruling \d+\s*$")
# Inline form sits on the heading line, so the whole line cannot be skipped.
NOTE_INLINE_RE = re.compile(
    r"\(renumbered from [A-Z]+-\d+ on \d{4}-\d{2}-\d{2}, ruling \d+\)")
ITALIC_PROV_RE = re.compile(
    r"^>?\s*\*Renumbered from [A-Z]+-\d+ on \d{4}-\d{2}-\d{2} "
    r"\(ruling \d+\)\.\*\s*$")

# Unigrams shorter than this, or in this list, are not title evidence.
UNIGRAM_MIN = 5
STOP = {
    "about", "after", "again", "their", "there", "which", "while", "where",
    "these", "those", "other", "would", "could", "should", "being", "under",
    "until", "still", "also", "only", "into", "from", "with", "that", "this",
    "have", "been", "were", "will", "does", "each", "such", "than", "then",
    "them", "they", "when", "what", "some", "never", "into", "over", "lane",
    "line", "post", "rule", "reads", "read", "view", "views",
}

SKIP_SUFFIXES = (
    ".png", ".jpg", ".jpeg", ".gif", ".pdf", ".woff", ".zip", ".exe",
    ".uplc", ".map", ".html", ".compact",
)


def norm_lane(token):
    return token.upper().replace("-", "").replace("_", "")


# A lane token qualified by a round marker (R3/MA, R3-MK) belongs to
# another campaign's lane namespace, not to the gap-closure entries.
ROUND_TAG_RE = re.compile(r"R\d+\s*[-/]\s*[A-Za-z][A-Za-z0-9-]*")


def subject_lanes(subject):
    """Lane tokens in a blame subject, excluding round-qualified campaign tags."""
    return lanes_in(ROUND_TAG_RE.sub(" ", subject or ""))


def is_historical_check(line, start, end):
    """True when the line records a next-number or absence check of the cited id.

    Each shape is positional: the claim must sit immediately around the
    cited id, so a live proposal sentence elsewhere on the line ("rule
    continuing the numbering (ABA-25)", "Numbering continues after
    ABA-24", "ABA-25 next free") does not match.
    """
    before, after = line[:start], line[end:]
    if re.search(r"\bno\s+`?$", before) and re.match(r"`?\s+exists\s+in\b", after):
        return True
    if re.match(r"`?\s+is\s+the\s+next\s+free\s+(?:number|id)\b", after):
        return True
    if re.match(r"\s+proposal\s+numbering\s+is\s+correct\b", after):
        return True
    if (re.search(r"\(\s*`?$", before)
            and re.match(r"`?\s+continuing\s+after\s+[A-Z]+-\d+\s*\)", after)):
        return True
    return False


def norm_text(text):
    return re.sub(r"[^a-z0-9]+", " ", text.lower()).strip()


def tokens(text):
    n = norm_text(text)
    return n.split() if n else []


def prefix_of(ident):
    return ident.split("-", 1)[0]


def number_of(ident):
    return int(ident.split("-", 1)[1])


def inline_note(old_id):
    """Text placed immediately after a bold heading's closing **."""
    return " (" + (PROVENANCE_TEXT % (old_id, DATE, RULING)) + ")"


def italic_note(old_id):
    """Italic paragraph placed under an ATX heading."""
    return "*Renumbered from %s on %s (%s).*" % (old_id, DATE, RULING)


def without_note(text):
    """Drop an inline renumber note so it is not heading-title evidence."""
    return NOTE_INLINE_RE.sub(" ", text)


class Entry:
    def __init__(self, register, line, catalogue_old, current_id, lane,
                 title, heading):
        self.register = register
        self.line = line
        self.catalogue_old = catalogue_old
        self.current_id = current_id
        self.lane = norm_lane(lane)
        self.lane_raw = lane
        self.title = title
        self.heading = heading
        self.new_id = None
        self.intro_commit = None
        self.intro_subject = ""
        self.phrases = []

    @property
    def key(self):
        return (self.register, self.line, self.lane)

    def short_heading(self):
        rest = without_note(self.heading)
        m = HEADING_RE.match(rest)
        if m:
            rest = m.group("rest").strip()
        rest = without_note(rest)
        rest = re.sub(r"\s+", " ", rest)
        if len(rest) > 72:
            rest = rest[:69] + "..."
        return rest


def parse_notes(text, register):
    """Entries declared by a register's collision controller notes."""
    lines = text.split("\n")
    found = []
    i = 0
    while i < len(lines):
        if not lines[i].startswith(NOTE_MARK):
            i += 1
            continue
        buf = [lines[i]]
        i += 1
        while i < len(lines) and lines[i].strip() and not lines[i].startswith("---"):
            buf.append(lines[i])
            i += 1
        note = "\n".join(buf)
        m = re.search(
            r"numbered\s+((?:CBL|ABA|KRD|PAS|CLG)-\d+)\s*:\s*(.*)\Z",
            note, re.S)
        if not m:
            raise SystemExit("collision note in %s has no 'numbered ID:'" % register)
        old = m.group(1)
        body = m.group(2)
        prev = 0
        any_item = False
        for im in re.finditer(
                r"\(lane\s+([A-Za-z0-9-]+),\s*line\s+(\d+)\)", body):
            title = body[prev:im.start()]
            title = title.strip(" \t\n;.")
            prev = im.end()
            if not title:
                raise SystemExit("empty title before lane %s in %s" % (im.group(1), register))
            found.append((old, im.group(1), title, int(im.group(2))))
            any_item = True
        if not any_item:
            raise SystemExit("collision note in %s lists no lanes" % register)
    return found


def _heading_hits(lines, prefix):
    hits = []
    for i, line in enumerate(lines):
        if line.startswith("**New rule ") or line.startswith("> **New rule "):
            continue
        m = HEADING_RE.match(line)
        if not m:
            continue
        if prefix in norm_text(m.group("rest")):
            hits.append((i, m.group("id"), line))
    return hits


def find_heading(lines, title):
    """The one heading whose text contains the controller-note title.

    A wrapped note title is matched by the longest prefix that sits on a
    single heading line. A prefix that matches two headings is an error;
    a shorter prefix would be less specific, so it is not tried.
    """
    words = norm_text(title).split()
    if len(words) < 2:
        raise SystemExit("title %r is shorter than 2 words" % title)
    for n in range(len(words), 1, -1):
        prefix = " ".join(words[:n])
        hits = _heading_hits(lines, prefix)
        if len(hits) == 1:
            return hits[0]
        if len(hits) > 1:
            raise SystemExit(
                "title %r prefix %r matches %d headings: %s"
                % (title, prefix, len(hits), [h[0] + 1 for h in hits]))
    raise SystemExit("title %r matches 0 headings" % title)


def load_entries(root):
    """Catalogue from the controller notes, headings located by title."""
    entries = []
    texts = {}
    for rel in REGISTERS:
        path = os.path.join(root, rel)
        if not os.path.isfile(path):
            continue
        with open(path, encoding="utf-8") as fh:
            text = fh.read()
        texts[rel] = text
        lines = text.split("\n")
        for old, lane, title, noted_line in parse_notes(text, rel):
            idx, current, heading = find_heading(lines, title)
            ent = Entry(rel, idx + 1, old, current, lane, title, heading)
            ent.noted_line = noted_line
            entries.append(ent)
    return entries, texts


def max_heading_numbers(texts):
    """Highest primary heading number of each prefix, ignoring quote restatements."""
    best = {p: 0 for p in PREFIXES}
    for text in texts.values():
        for _ident, num, _line in primary_headings(text):
            p = prefix_of(_ident)
            if p in best and num > best[p]:
                best[p] = num
    return best


def primary_headings(text):
    """(id, number, line) of rule headings. A blockquote within 5 lines of
    the same id is a restatement of that rule, not a second entry."""
    lines = text.split("\n")
    raw = []
    for i, line in enumerate(lines, 1):
        if line.startswith("**New rule "):
            continue
        m = HEADING_RE.match(line)
        if not m:
            continue
        raw.append((i, m.group("id"), bool(m.group("quote"))))
    out = []
    for i, ident, quote in raw:
        if quote:
            near = any(
                (not q) and ident == ident2 and abs(i - j) <= 5
                for j, ident2, q in raw)
            if near:
                continue
        out.append((ident, number_of(ident), i))
    return out


def allocate(entries, texts):
    """First heading of each old number keeps it. Later ones take next free.

    An entry whose heading was already moved (provenance applied) keeps the
    id now on that heading. Next-free is the max primary heading number plus
    one, so a second run does not mint new ids.
    """
    best = max_heading_numbers(texts)
    # Numbers already sitting on renumbered headings are in `best`. Fresh
    # ids are minted only for headings that still show the colliding number
    # and are not the earliest such heading.
    next_free = {p: best[p] + 1 for p in best}
    by_reg = {}
    for e in entries:
        by_reg.setdefault(e.register, []).append(e)
    kept = {}
    minted = []
    for reg in REGISTERS:
        group = sorted(by_reg.get(reg, []), key=lambda e: e.line)
        for e in group:
            if e.current_id != e.catalogue_old:
                e.new_id = e.current_id
                continue
            slot = (e.register, e.catalogue_old)
            if slot not in kept:
                kept[slot] = e
                e.new_id = e.catalogue_old
            else:
                p = prefix_of(e.catalogue_old)
                e.new_id = "%s-%d" % (p, next_free[p])
                minted.append(e)
                next_free[p] += 1
    return minted, {p: best[p] + 1 for p in best}


def build_phrases(entries):
    """Word sequences unique to one entry among the entries of its old number."""
    by_old = {}
    for e in entries:
        by_old.setdefault(e.catalogue_old, []).append(e)
    for old, group in by_old.items():
        owners = {}
        per_entry = {}
        for e in group:
            seen = set()
            toks = tokens(without_note(e.heading))
            # The em-dash title plus the controller fragment, as one sequence
            # per source, so a short note title still counts.
            sequences = [toks, tokens(e.title)]
            ngrams = []
            for seq in sequences:
                for n in range(1, 5):
                    for i in range(0, len(seq) - n + 1):
                        ng = tuple(seq[i:i + n])
                        if ng in seen:
                            continue
                        if n == 1 and (len(ng[0]) < UNIGRAM_MIN or ng[0] in STOP):
                            continue
                        seen.add(ng)
                        ngrams.append(ng)
            per_entry[e.key] = ngrams
            for ng in ngrams:
                owners.setdefault(ng, set()).add(e.key)
        for e in group:
            e.phrases = [ng for ng in per_entry[e.key] if len(owners[ng]) == 1]


# A title phrase counts only this close to the number. A long JSON
# proposal or table row must not be decided by a phrase at the other end.
TITLE_RADIUS = 8
# A content word is at least this long. Shorter heading words ("bound",
# "upper", "value", "is a") are not a link to that entry.
CONTENT_MIN = 6
# One content word must sit next to the number. Two content words may sit
# anywhere inside TITLE_RADIUS.
SINGLE_RADIUS = 3


def _content_at(ng, start):
    return [start + k for k, tok in enumerate(ng)
            if len(tok) >= CONTENT_MIN and tok not in STOP]


def phrase_accepted(ng, start, id_at):
    """True when this unique phrase is close enough to count as a title link."""
    at = _content_at(ng, start)
    if len(at) >= 2:
        return min(abs(p - id_at) for p in at) <= TITLE_RADIUS
    if len(at) == 1:
        return abs(at[0] - id_at) <= SINGLE_RADIUS
    return False


def phrase_hits(entry_group, window_tokens, id_at):
    """Entries whose unique heading phrase sits next to the number."""
    lo = max(0, id_at - TITLE_RADIUS)
    hi = min(len(window_tokens), id_at + TITLE_RADIUS + 2)
    near = window_tokens[lo:hi]
    near_at = id_at - lo
    hit = []
    for e in entry_group:
        ok = False
        for ng in e.phrases:
            n = len(ng)
            for i in range(0, len(near) - n + 1):
                if tuple(near[i:i + n]) != ng:
                    continue
                if phrase_accepted(ng, i, near_at):
                    ok = True
                    break
            if ok:
                break
        if ok:
            hit.append(e)
    return hit


def window_for(prev, line, start, end):
    """Text around one match, and the token index of that match's id."""
    # Pull the previous line in only when the number starts near column 0,
    # which is how a wrapped sentence continues.
    if start <= 12 and prev:
        text = prev + " " + line
        shift = len(tokens(prev)) + (1 if tokens(prev) else 0)
        # tokens(prev + " " + line) is tokens(prev) + tokens(line) when both
        # end/start on word chars separated by space. Recompute properly.
        text = prev + "\n" + line
        local = tokens(line[:start])
        id_at = len(tokens(prev)) + len(local)
        return text, tokens(text), id_at
    local = tokens(line[:start])
    return line, tokens(line), len(local)


def lanes_in(text):
    return {norm_lane(m.group(1)) for m in LANE_RE.finditer(text)}


def lanes_near(line, start, end, radius=40):
    """Lane tokens within `radius` characters of the id, on real boundaries.

    Slicing the line first would make the tail of a word such as 'reads'
    look like the lane DS.
    """
    found = set()
    for m in LANE_RE.finditer(line):
        if m.end() < start - radius or m.start() > end + radius:
            continue
        if start <= m.start() and m.end() <= end:
            continue
        found.add(norm_lane(m.group(1)))
    return found


def decide(old_id, prev, line, start, end, blame_commit, blame_subject,
           banner, active, entries):
    """Return (entry or None, evidence, candidates)."""
    group = [e for e in entries if e.catalogue_old == old_id]
    if (is_historical_check(line, start, end)
            and "lane review" in (blame_subject or "").lower()):
        return None, "historical numbering check (left alone)", group
    by_lane = {}
    for e in group:
        by_lane.setdefault(e.lane, []).append(e)
    _text, wtoks, id_at = window_for(prev, line, start, end)
    signals = []

    if blame_commit:
        same = [e for e in group if e.intro_commit and e.intro_commit == blame_commit]
        # The open section is another lane's text. The merge commit that
        # introduced both does not decide this number.
        if same and banner and not any(e.lane == banner for e in same):
            same = []
        # A bulk merge subject names no lane. It may have introduced the
        # only entry of this number and also prose that cites an older one.
        # That commit narrows a set of several entries; it does not decide
        # a single entry whose lane it does not name.
        if len(same) == 1 and same[0].lane not in subject_lanes(blame_subject):
            same = []
        if same:
            signals.append(("commit", same))
    if blame_subject:
        named = []
        for lane in subject_lanes(blame_subject):
            named.extend(by_lane.get(lane, []))
        # de-dup preserving order
        seen = set()
        uniq = []
        for e in named:
            if e.key not in seen:
                seen.add(e.key)
                uniq.append(e)
        # "a CBL-31 from another lane" does not mean the commit's own entry.
        nearby = set(wtoks[max(0, id_at - 6):id_at + 8])
        if uniq and "another" in nearby and not any(e.lane in nearby or e.lane_raw.lower() in nearby for e in uniq):
            uniq = []
        if uniq and banner and banner not in {e.lane for e in uniq}:
            uniq = []
        if uniq:
            signals.append(("subject", uniq))
    near_named = []
    seen_near = set()
    for lane in lanes_near(line, start, end):
        for e in by_lane.get(lane, []):
            if e.key not in seen_near:
                seen_near.add(e.key)
                near_named.append(e)
    if near_named:
        signals.append(("nearby", near_named))
    if banner and by_lane.get(banner):
        signals.append(("section", by_lane[banner]))
    if active is not None and active.catalogue_old == old_id:
        signals.append(("heading", [active]))
    titled = phrase_hits(group, wtoks, id_at)
    if titled:
        signals.append(("title", titled))

    if not signals:
        return None, "no evidence", group
    inter = None
    for _name, chosen in signals:
        keys = {e.key for e in chosen}
        inter = keys if inter is None else inter & keys
    chosen_entries = [e for e in group if e.key in inter]
    ev = "; ".join(
        "%s=%s" % (name, ",".join(e.lane_raw for e in chosen))
        for name, chosen in signals)
    if len(chosen_entries) == 1:
        return chosen_entries[0], ev, chosen_entries
    cands = chosen_entries if chosen_entries else group
    why = "signals disagree" if not chosen_entries else "several entries remain"
    return None, why + " (" + ev + ")", cands


def skip_rel(rel):
    rel = rel.replace("\\", "/")
    if rel.startswith("test/family/locked_fc01/"):
        return True
    if rel.endswith(SKIP_SUFFIXES):
        return True
    parts = rel.split("/")
    if parts[0] == "lode" and (parts[1].startswith("MIDNIGHT") or parts[1].startswith("midnight-")):
        return True
    if rel.endswith(".compact"):
        return True
    base = os.path.basename(rel)
    if base in (
            "register_collision_renumber.py",
            "test_register_collision_renumber.py",
            "check_register_numbers.py"):
        return True
    return False


def iter_text_files(root):
    for dirpath, dirnames, filenames in os.walk(root):
        dirnames[:] = [d for d in dirnames if d != ".git"]
        for fn in filenames:
            path = os.path.join(dirpath, fn)
            rel = os.path.relpath(path, root)
            if skip_rel(rel):
                continue
            yield rel, path


def parse_blame(porcelain):
    """Line-aligned (commit, subject) from `git blame --porcelain`."""
    commits = {}
    cur = None
    out = []
    for ln in porcelain.split("\n"):
        m = re.match(r"^([0-9a-f]{40}) \d+ \d+(?: \d+)?$", ln)
        if m:
            cur = m.group(1)
            continue
        if ln.startswith("summary "):
            commits[cur] = ln[len("summary "):]
            continue
        if ln.startswith("\t"):
            out.append((cur or "", commits.get(cur, "")))
    return out


def git_blame(root, rel):
    proc = subprocess.run(
        ["git", "-C", root, "blame", "--porcelain", "--", rel],
        check=True, capture_output=True, text=True)
    return parse_blame(proc.stdout)


def attach_intro(root, entries, texts, blame_fn):
    by_reg = {}
    for e in entries:
        by_reg.setdefault(e.register, []).append(e)
    for rel, group in by_reg.items():
        blamed = blame_fn(root, rel)
        for e in group:
            if e.line - 1 < len(blamed):
                e.intro_commit, e.intro_subject = blamed[e.line - 1]


def scan_text(rel, text, blamed, entries, banner_kind):
    """Occurrences in one file. banner_kind is 'md' or 'json'."""
    lines = text.split("\n")
    by_old = {}
    for e in entries:
        by_old.setdefault(e.catalogue_old, []).append(e)
    heading_at = {}
    for e in entries:
        if e.register == rel:
            heading_at[e.line] = e
    banner = None
    active = {}
    in_note = False
    occs = []
    for i, line in enumerate(lines):
        prev = lines[i - 1] if i else ""
        # A new stage or a later rule ends the open entry. The banner
        # belongs to the entry it introduces, not to every later rule.
        if banner_kind == "md" and line.startswith("#"):
            banner = None
            active = {}
        bm = BANNER_RE.search(line) if banner_kind == "md" else None
        jm = JSON_LANE_RE.search(line) if banner_kind == "json" else None
        if bm or jm:
            banner = norm_lane((bm or jm).group(1))
            active = {k: e for k, e in active.items() if e.lane == banner}
        is_new_rule = line.startswith("**New rule ") or line.startswith("> **New rule ")
        if banner_kind == "md" and not is_new_rule and HEADING_RE.match(line):
            if (i + 1) in heading_at:
                ent = heading_at[i + 1]
                active[ent.catalogue_old] = ent
            else:
                banner = None
                active = {}
        if line.startswith(NOTE_MARK):
            in_note = True
        elif in_note and (not line.strip() or line.startswith("---")):
            in_note = False
        # The controller note is the catalogue. "numbered CBL-31" stays;
        # only the recorded line numbers move. A renumber note names the
        # old number too: the italic paragraph is its own line, and the
        # inline form is a span on the heading line. Neither is a citation.
        if in_note or PROV_RE.match(line) or ITALIC_PROV_RE.match(line):
            continue
        if not OCC_RE.search(line):
            continue
        note_spans = [m.span() for m in NOTE_INLINE_RE.finditer(line)]
        commit, subject = ("", "")
        if blamed and i < len(blamed):
            commit, subject = blamed[i]
        for m in OCC_RE.finditer(line):
            if any(a <= m.start() and m.end() <= b for a, b in note_spans):
                continue
            old = m.group(1)
            act = active.get(old)
            entry, ev, cands = decide(
                old, prev, line, m.start(), m.end(), commit, subject,
                banner, act, by_old.get(old, []))
            occs.append({
                "rel": rel,
                "line": i + 1,
                "start": m.start(),
                "end": m.end(),
                "old": old,
                "line_text": line,
                "entry": entry,
                "evidence": ev,
                "candidates": cands,
                "new": entry.new_id if entry else None,
            })
    return occs


def rewrite_lines(text, occs):
    """Replace decided tokens. Returns new text. Line count unchanged."""
    by_line = {}
    for o in occs:
        if not o["entry"] or o["new"] == o["old"]:
            continue
        by_line.setdefault(o["line"], []).append(o)
    if not by_line:
        return text
    lines = text.split("\n")
    for lineno, group in by_line.items():
        line = lines[lineno - 1]
        for o in sorted(group, key=lambda o: o["start"], reverse=True):
            if line[o["start"]:o["end"]] != o["old"]:
                raise SystemExit(
                    "offset drifted at %s:%d" % (o["rel"], lineno))
            line = line[:o["start"]] + o["new"] + line[o["end"]:]
        lines[lineno - 1] = line
    return "\n".join(lines)


def _is_atx_heading(line):
    body = line[2:] if line.startswith("> ") else line
    return body.startswith("### ")


def _closing_bold(lines, idx):
    """Line index and the column just after the heading's closing **.

    Continuation lines are walked as they stand, so a '> ' blockquote
    prefix stays on the line that holds the marker.
    """
    opener = lines[idx].find("**")
    if opener < 0:
        raise SystemExit("bold heading at line %d has no **" % (idx + 1))
    start = opener + 2
    last = min(len(lines), idx + 12)
    for i in range(idx, last):
        if i != idx and (lines[i] == "" or HEADING_RE.match(lines[i])):
            break
        col = start if i == idx else 0
        found = lines[i].find("**", col)
        if found >= 0:
            return i, found + 2
    raise SystemExit("bold heading at line %d has no closing **" % (idx + 1))


def _insert_bold_note(lines, idx, old_id):
    note = inline_note(old_id)
    line_i, close = _closing_bold(lines, idx)
    if lines[line_i][close:].startswith(note):
        return
    lines[line_i] = lines[line_i][:close] + note + lines[line_i][close:]


def _insert_atx_note(lines, idx, old_id):
    note = italic_note(old_id)
    if lines[idx].startswith("> "):
        note = "> " + note
    for ln in lines[idx + 1:idx + 6]:
        if ln.strip() == note:
            return
    # Own paragraph: a blank line, the note, then a blank line.
    if idx + 1 < len(lines) and lines[idx + 1] == "":
        at = idx + 2
        lines.insert(at, note)
        if at + 1 >= len(lines) or lines[at + 1] != "":
            lines.insert(at + 1, "")
    else:
        lines[idx + 1:idx + 1] = ["", note, ""]


def insert_provenance(text, entries):
    """Attach the renumber note to each heading whose number changed.

    A bold heading takes the note immediately after its closing ``**``,
    searching forward over continuation lines. An ATX heading takes a
    blank line and an italic paragraph. A note already in place is left
    alone, so a second apply changes nothing.
    """
    lines = text.split("\n")
    changed = [e for e in entries if e.new_id != e.catalogue_old]
    for e in sorted(changed, key=lambda e: -e.line):
        idx = e.line - 1
        if idx < 0 or idx >= len(lines):
            raise SystemExit("heading line %d out of range" % e.line)
        if not HEADING_RE.match(lines[idx]):
            raise SystemExit("line %d is no longer a heading" % e.line)
        if _is_atx_heading(lines[idx]):
            _insert_atx_note(lines, idx, e.catalogue_old)
        else:
            _insert_bold_note(lines, idx, e.catalogue_old)
    return "\n".join(lines)


def refresh_note_lines(text, entries):
    """Point each controller note's `line N` at the heading's current line."""
    if NOTE_MARK not in text:
        return text
    lines = text.split("\n")
    # Re-find headings by title so inserted provenance lines are accounted for.
    located = []
    for e in entries:
        idx, _cur, _h = find_heading(lines, e.title)
        located.append((e, idx + 1))
    out = []
    i = 0
    while i < len(lines):
        if not lines[i].startswith(NOTE_MARK):
            out.append(lines[i])
            i += 1
            continue
        buf = [lines[i]]
        i += 1
        while i < len(lines) and lines[i].strip() and not lines[i].startswith("---"):
            buf.append(lines[i])
            i += 1
        note = "\n".join(buf)
        for e, lineno in located:
            note2, n = re.subn(
                r"\(lane\s+%s,\s*line\s+\d+\)" % re.escape(e.lane_raw),
                "(lane %s, line %d)" % (e.lane_raw, lineno),
                note, count=1)
            if n:
                note = note2
        out.extend(note.split("\n"))
    return "\n".join(out)


def apply_registers(texts, entries, occs_by_rel):
    """Return {rel: new_text} for register files. Other files are token-only."""
    updated = {}
    by_reg = {}
    for e in entries:
        by_reg.setdefault(e.register, []).append(e)
    for rel, text in texts.items():
        new = rewrite_lines(text, occs_by_rel.get(rel, []))
        new = insert_provenance(new, by_reg.get(rel, []))
        new = refresh_note_lines(new, by_reg.get(rel, []))
        updated[rel] = new
    return updated


def format_report(occs, entries, bases, minted):
    lines = []
    lines.append("register collision renumber — %s, %s" % (DATE, RULING))
    lines.append("next free at plan time: " + ", ".join(
        "%s-%d" % (p, bases[p]) for p in ("CBL", "ABA", "KRD", "PAS") if p in bases))
    lines.append("entries: %d; freshly numbered: %d" % (len(entries), len(minted)))
    lines.append("")
    for o in occs:
        ent = o["entry"]
        if ent:
            kind = "WRITE" if o["new"] != o["old"] else "KEEP"
            decided = "%s %s -> %s | %s" % (
                ent.lane_raw, o["old"], o["new"], ent.short_heading())
        else:
            kind = "UNDECIDABLE"
            decided = "(left alone) candidates=" + ",".join(
                "%s@%d" % (c.lane_raw, c.line) for c in o["candidates"])
        old_line = o["line_text"].replace("\t", " ")
        if len(old_line) > 240:
            old_line = old_line[:237] + "..."
        new_line = old_line
        if ent and o["new"] != o["old"]:
            new_line = (
                o["line_text"][:o["start"]] + o["new"] + o["line_text"][o["end"]:])
            if len(new_line) > 240:
                new_line = new_line[:237] + "..."
        lines.append("%s %s:%d" % (kind, o["rel"], o["line"]))
        lines.append("  old: %s" % old_line)
        lines.append("  entry: %s" % decided)
        lines.append("  new: %s" % new_line)
        lines.append("  evidence: %s" % o["evidence"])
    lines.append("")
    lines.append(summary_text(occs))
    return "\n".join(lines) + "\n"


def summary_text(occs):
    rows = []
    total = {"found": 0, "rewritten": 0, "undecidable": 0, "kept": 0}
    for old in COLLIDING:
        group = [o for o in occs if o["old"] == old]
        found = len(group)
        rewritten = sum(1 for o in group if o["entry"] and o["new"] != o["old"])
        und = sum(1 for o in group if not o["entry"])
        kept = found - rewritten - und
        total["found"] += found
        total["rewritten"] += rewritten
        total["undecidable"] += und
        total["kept"] += kept
        rows.append("%s found=%d rewritten=%d undecidable=%d kept=%d" % (
            old, found, rewritten, und, kept))
    rows.append("TOTAL found=%d rewritten=%d undecidable=%d kept=%d" % (
        total["found"], total["rewritten"], total["undecidable"], total["kept"]))
    return "\n".join(rows)


def format_undecidable(occs):
    lines = ["undecidable citations — left unchanged", ""]
    n = 0
    for o in occs:
        if o["entry"]:
            continue
        n += 1
        cands = ", ".join(
            "%s %s line %d (%s)" % (c.lane_raw, c.catalogue_old, c.line, c.short_heading())
            for c in o["candidates"])
        text = o["line_text"].strip()
        if len(text) > 240:
            text = text[:237] + "..."
        lines.append("%s:%d %s" % (o["rel"], o["line"], o["old"]))
        lines.append("  text: %s" % text)
        lines.append("  candidates: %s" % cands)
        lines.append("  evidence: %s" % o["evidence"])
    lines.append("")
    lines.append("undecidable count: %d" % n)
    return "\n".join(lines) + "\n"


def format_mapping(entries):
    lines = [
        "# Register collision renumbering",
        "",
        "Ruling 12, %s. The earliest heading of each number keeps it." % DATE,
        "Every later heading takes the next free number of that prefix.",
        "",
        "| old | new | lane | register | line | introducing commit | heading |",
        "| --- | --- | --- | --- | --- | --- | --- |",
    ]
    for e in sorted(entries, key=lambda e: (e.register, e.line)):
        commit = e.intro_commit or ""
        if len(commit) > 12:
            commit = commit[:12]
        heading = e.short_heading().replace("|", "\\|")
        lines.append("| %s | %s | %s | %s | %d | %s | %s |" % (
            e.catalogue_old, e.new_id, e.lane_raw, e.register, e.line,
            commit, heading))
    lines.append("")
    return "\n".join(lines)


def check_bases(bases, minted, expect):
    """When a fresh number is minted, the base must be the ruling's base."""
    if not minted or not expect:
        return
    for p, n in expect.items():
        got = bases.get(p)
        if got != n:
            raise SystemExit(
                "next free %s-%s, ruling base is %s-%d"
                % (p, got, p, n))


def parse_expect(text):
    if not text:
        return {}
    out = {}
    for part in text.split(","):
        p, n = part.split("=")
        out[p.strip()] = int(n)
    return out


def run(root, apply, blame_fn=None, out=None, expect=None):
    if blame_fn is None:
        blame_fn = git_blame
    if out is None:
        out = sys.stdout
    entries, reg_texts = load_entries(root)
    if not entries:
        raise SystemExit("no collision entries found under %s" % root)
    build_phrases(entries)
    minted, bases = allocate(entries, reg_texts)
    check_bases(bases, minted, expect or {})
    attach_intro(root, entries, reg_texts, blame_fn)

    blame_cache = {}

    def blamed_for(rel):
        if rel not in blame_cache:
            blame_cache[rel] = blame_fn(root, rel)
        return blame_cache[rel]

    # Registers are blamed even when a caller already filled intro; reuse it.
    for rel in reg_texts:
        blame_cache[rel] = blame_fn(root, rel)
        for e in entries:
            if e.register == rel and e.line - 1 < len(blame_cache[rel]):
                e.intro_commit, e.intro_subject = blame_cache[rel][e.line - 1]

    occs = []
    file_texts = dict(reg_texts)
    for rel, path in iter_text_files(root):
        if rel in file_texts:
            text = file_texts[rel]
        else:
            try:
                with open(path, encoding="utf-8") as fh:
                    text = fh.read()
            except (UnicodeDecodeError, OSError):
                continue
            if not OCC_RE.search(text):
                continue
            file_texts[rel] = text
        if rel not in file_texts:
            continue
        if not OCC_RE.search(file_texts[rel]):
            continue
        kind = "json" if rel.endswith(".json") else "md"
        occs.extend(scan_text(rel, file_texts[rel], blamed_for(rel), entries, kind))

    report = format_report(occs, entries, bases, minted)
    out.write(report)
    if apply:
        by_rel = {}
        for o in occs:
            by_rel.setdefault(o["rel"], []).append(o)
        reg_new = apply_registers(reg_texts, entries, by_rel)
        for rel, text in file_texts.items():
            if rel in reg_new:
                new = reg_new[rel]
            else:
                new = rewrite_lines(text, by_rel.get(rel, []))
            if new != text:
                dest = os.path.join(root, rel)
                tmp = dest + ".renumber-tmp"
                with open(tmp, "w", encoding="utf-8") as fh:
                    fh.write(new)
                os.replace(tmp, dest)
    return {"entries": entries, "occs": occs, "bases": bases, "minted": minted,
            "report": report}


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--root", default=None)
    ap.add_argument("--apply", action="store_true")
    ap.add_argument("--yes", action="store_true")
    ap.add_argument("--report", default=None)
    ap.add_argument("--undecidable", default=None)
    ap.add_argument("--mapping", default=None)
    ap.add_argument("--expect-base", default="CBL=51,ABA=45,KRD=40,PAS=33")
    args = ap.parse_args(argv)
    root = args.root or subprocess.run(
        ["git", "rev-parse", "--show-toplevel"],
        capture_output=True, text=True, check=True).stdout.strip()
    if args.apply and not args.yes:
        sys.exit("--apply needs --yes")
    buf = sys.stdout
    result = run(root, args.apply, expect=parse_expect(args.expect_base))
    text = result["report"]
    if args.report:
        with open(args.report, "w", encoding="utf-8") as fh:
            fh.write(text)
    if args.undecidable:
        with open(args.undecidable, "w", encoding="utf-8") as fh:
            fh.write(format_undecidable(result["occs"]))
    if args.mapping:
        with open(args.mapping, "w", encoding="utf-8") as fh:
            fh.write(format_mapping(result["entries"]))
    if args.report:
        # The report was also written to stdout by run(). That is the record.
        pass
    return 0


if __name__ == "__main__":
    main()
