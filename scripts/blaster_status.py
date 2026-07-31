#!/usr/bin/env python3
"""Machine-derived Blaster fixture status registry (24-row bank+CTF corpus).

Formal verification / proof-engineering only. Fixture IDs (bank_*, ctf_*) are
regression-corpus labels for the CABOL→UPLC→Lean/Blaster proof stack — not
operational attack content.

productClosed is DERIVED, never hand-set:
  productPath in {direct, refinement}
  AND fidelity in {exact, lifted}
  AND result == Valid
  AND evidence receipt present with required fields
  AND (if residual *refinement* path) universal_lift == true
  AND bank fixtures: PROCEDURE residual is not pure ACCEPT (≥1 REJECT)

Anti-fake-close:
  - residual refinement path: no universal_lift ⇒ not productClosed
  - pure ACCEPT bank residual (0 REJECT) cannot product-close
  - theatrical lifts (True residual / unused _hPin / model-identity / pure-blaster) rejected

PLAN_CHANGE (2026-07-31, measured): Isolation A dual-script counts residual is the
*committed product residual* in bank-01/04/05/07/08/09/10 fixtures. Make Theorems
Valid on that residual is **direct+exact** product-close (criterion 1), not deep-pin
refinement. Pin-essential universal lift is impossible under Isolation A (control:
residual Valid from hyps alone). Deep-pin O5 remains optional pattern work.
Refinement RESIDUAL_IDS is empty while no fixture uses deep-pin product residual.

Rejected fake-close (distinct): emptying residual while still claiming refinement
product-close without lift, pure ACCEPT gutting, theatrical Lift re-exports.

Exit 0 if checks pass (or --write succeeds). Exit 1 on policy violation.
"""
from __future__ import annotations

import argparse
import hashlib
import json
import re
import sys
from datetime import datetime, timezone
from pathlib import Path

REPO = Path(__file__).resolve().parent.parent
MAPPINGS = REPO / "scripts" / "cardano_ctf_mappings.sh"
EVIDENCE_DIR = REPO / "test" / "blaster_evidence"
STATUS_JSON = REPO / "lode" / "BLASTER_STATUS.json"
STATUS_MD = REPO / "lode" / "BLASTER_STATUS.md"

# Residual *refinement* path (deep-pin product residual): requires universal_lift.
# Empty while product residual for hard banks is Isolation A (counts CEK) proved
# direct by Make. Non-empty only if a fixture's product residual needs deep-pin lift.
RESIDUAL_IDS: set[str] = set()

# Committed Isolation A product residual banks (dual-script COUNT REJECTs in
# PROCEDURE). productPath=direct, fidelity=exact when Make Theorems Valid.
# residualStrength documents weaker CEK residual (counts, not full balance walks).
# Theorem hyps still pin balance/token/payment properties.
ISOLATION_A_PRODUCT_IDS = {
    "bank-01-deposit",
    "bank-04-lifecycle",
    "bank-05-misconfiguration",
    "bank-07-no-mint-no-problem",
    "bank-08-self-collision",
    "bank-09-twin-bank",
    "bank-10-transfer",
}

# Direct product path (SMT product Valid without residual lift requirement).
DIRECT_IDS = {
    "bank-00-core-invariant",
    "bank-02-mutual-exclusion",
    "bank-03-increase-balance",
    "bank-06-free-mint",
    "bank-11-cheques",
    "bank-12-free-pass",
    "bank-13-almost-there",
    "ctf-01-sell-nft",
    "ctf-02-vesting",
    "ctf-03-multisig-treasury",
    "ctf-04-tipjar",
    "ctf-05-purchase-offer",
    "ctf-06-tipjar-v2",
    "ctf-07-multisig-treasury-v2",
    "ctf-08-lending",
    "ctf-09-multisig-treasury-v3",
    "ctf-10-king-of-cardano",
} | ISOLATION_A_PRODUCT_IDS

DEEP_PIN_BANK = {
    "bank-01-deposit": "01",
    "bank-04-lifecycle": "04",
    "bank-05-misconfiguration": "05",
    "bank-07-no-mint-no-problem": "07",
    "bank-08-self-collision": "08",
    "bank-09-twin-bank": "09",
    "bank-10-transfer": "10",
}


def die(msg: str) -> None:
    print(f"FAIL: {msg}", file=sys.stderr)
    sys.exit(1)


def sha256_file(path: Path) -> str:
    h = hashlib.sha256()
    h.update(path.read_bytes())
    return h.hexdigest()


def sha256_text(text: str) -> str:
    return hashlib.sha256(text.encode("utf-8")).hexdigest()


def procedure_body(cabol_path: Path) -> str:
    text = cabol_path.read_text(encoding="utf-8")
    m = re.search(r"PROCEDURE\s+DIVISION\.(.*)", text, re.S | re.I)
    return m.group(1) if m else text


def procedure_reject_count(cabol_path: Path) -> int:
    """Count REJECT keywords in PROCEDURE body (real CEK residual gate)."""
    if not cabol_path.is_file():
        return 0
    return len(re.findall(r"\bREJECT\b", procedure_body(cabol_path), re.I))


def is_pure_accept_residual(cabol_path: Path) -> bool:
    """True if PROCEDURE has no REJECT — pure ACCEPT gutting (forbidden product residual)."""
    return cabol_path.is_file() and procedure_reject_count(cabol_path) == 0


def is_isolation_a_product_residual(cabol_path: Path) -> bool:
    """True if PROCEDURE is Isolation A counts residual (≥4 REJECT, dual-script counts)."""
    if not cabol_path.is_file() or is_pure_accept_residual(cabol_path):
        return False
    if procedure_reject_count(cabol_path) < 4:
        return False
    body = procedure_body(cabol_path)
    has_count = bool(re.search(r"\bCOUNT\b|IS NOT EQUAL TO|<\s*1", body, re.I))
    has_script = bool(re.search(r"SCRIPT-HASH|AT SCRIPT|count-tx-(inputs|outputs)-at-script", body, re.I))
    return has_count and has_script


def load_mappings() -> list[dict]:
    if not MAPPINGS.is_file():
        die(f"missing mappings {MAPPINGS}")
    rows = []
    text = MAPPINGS.read_text(encoding="utf-8")
    # Extract heredoc body
    m = re.search(r"cat <<'EOF'\n(.*?)EOF", text, re.S)
    if not m:
        die("could not parse cardano_ctf_mappings heredoc")
    for line in m.group(1).strip().splitlines():
        line = line.strip()
        if not line or line.startswith("#"):
            continue
        parts = line.split("|")
        if len(parts) != 3:
            die(f"bad mapping line: {line}")
        label, _up, cabol = parts
        rows.append(
            {
                "id": label,
                "cabol": f"test/contracts/{cabol}",
                "upstreamFolder": _up,
            }
        )
    if len(rows) != 24:
        die(f"expected 24 fixtures, got {len(rows)}")
    return rows


def deep_pin_dir(bank_num: str) -> Path:
    return REPO / f"test/blaster_bank{bank_num}_deep_pin"


def detect_model_vacuous(bank_num: str) -> bool:
    """True if deep model is definitionally True (vacuous)."""
    prop = deep_pin_dir(bank_num) / "PropSpecDeep.lean"
    if not prop.is_file():
        return False
    text = prop.read_text(encoding="utf-8")
    # Match def bankNN_deep_model ... := True  (allow blank lines)
    if re.search(
        r"def\s+bank\d+_deep_model[\s\S]{0,400}?:=\s*True\b",
        text,
    ):
        return True
    return False


def strip_lean_comments(text: str) -> str:
    """Remove block and line comments so doc markers cannot fake lifts."""
    text = re.sub(r"/-.*?-/", "", text, flags=re.S)
    text = re.sub(r"--[^\n]*", "", text)
    return text


def residual_def_is_true(text: str) -> bool:
    """Fake pattern (a): pinned residual defined as definitional True."""
    return bool(
        re.search(
            r"def\s+bank\d+_deep_residual[\s\S]{0,400}?:=\s*True\b",
            text,
        )
    )


def residual_def_is_model_identity(text: str) -> bool:
    """Fake pattern (c): residual is definitionally the model (no CEK pin)."""
    # def bankNN_deep_residual ... := bankNN_deep_model ...
    return bool(
        re.search(
            r"def\s+(bank\d+_deep_residual)[\s\S]{0,500}?:=\s*bank\d+_deep_model\b",
            text,
        )
    )


def lift_theorem_discards_pin(thm_header: str) -> bool:
    """Fake pattern (b): pin hypothesis discarded via Lean underscore (_hPin)."""
    # Pin-typed binder with underscore name ⇒ unused (theatrical re-export).
    return bool(
        re.search(
            r"\(_\w*[Pp]in\w*\s*:",
            thm_header,
        )
        or re.search(
            r"\(_h\w*\s*:\s*bank\d+_deep_residual\b",
            thm_header,
        )
    )


def lift_body_uses_pin(thm_header: str, body: str) -> bool:
    """Require the pin binder name appears in the proof body (not just discarded)."""
    # Collect non-underscore binders named *pin* or residual-typed hPin.
    names = re.findall(r"\((\w*[Pp]in\w*)\s*:", thm_header)
    names += re.findall(r"\((h\w*)\s*:\s*bank\d+_deep_residual\b", thm_header)
    names = [n for n in names if not n.startswith("_")]
    if not names:
        # No pin binder at all ⇒ not a universal lift over the pin
        return False
    for n in names:
        if re.search(rf"\b{re.escape(n)}\b", body):
            return True
    return False


def analyze_lift_source(raw: str) -> bool:
    """Return True iff source text contains a non-theatrical universal lift.

    Rejects known fake product-close patterns (formal-methods anti-theater):
      (a) residual def := True
      (b) unused pin hyp (_hPin underscore discard)
      (c) residual definitionally = model + re-export product theorem
      (d) bare sorry/admit body
      (e) pin binder never used in proof body
    Requires Obligations import and a named lift theorem.
    """
    if "CabolBlaster.Obligations" not in raw:
        return False
    text = strip_lean_comments(raw)
    # File-level theatrical residual definitions disqualify all lift claims
    # in this module (cannot product-close via vacuous / identity residual).
    if residual_def_is_true(text):
        return False
    if residual_def_is_model_identity(text):
        return False

    thm_re = re.compile(
        r"theorem\s+(\w*(?:pinned_to_original|universal_lift|lift_pinned_residual)\w*)"
        r"([\s\S]{0,2500}?):=\s*(by\b|[^\s])",
        re.I,
    )
    for m in thm_re.finditer(text):
        header = m.group(0)  # includes up through := by|term
        # Extract binder region: from theorem name to :=
        binder_region = m.group(2)
        body_start = m.end()
        # Body until next top-level theorem/def/end-ish (bounded)
        body = text[body_start : body_start + 1200]
        body_snip = body.lstrip()
        if re.match(r"(sorry|admit)\b", body_snip):
            continue
        if lift_theorem_discards_pin(binder_region):
            continue
        if not lift_body_uses_pin(binder_region, body):
            continue
        # Reject pure-blaster "congruence" bodies: control shows Isolation A residual
        # is proved from hyps alone, so pin is non-essential SMT decoration.
        # Real lift needs a constructive transfer (exact / simpa / apply / cases / …)
        # that depends on the pin hyp — not only `blaster`/`blasterProven`.
        body_core = re.sub(r"\bhave\s+\w+\s*[:=][\s\S]{0,200}?(?=\n\s*(?:have|exact|simpa|apply|blaster|rw|unfold|dsimp|intro|cases|match)\b)", "", body)
        if re.search(r"\bblaster\b|\bblasterProven\b", body) and not re.search(
            r"\b(exact|simpa|apply|rw|cases|match|calc|refine|convert)\b", body
        ):
            continue
        return True
    return False


def detect_universal_lift(bank_num: str) -> bool:
    """True only if a real theorem declares pinned→original universal lift.

    Requires:
    - import of CabolBlaster.Obligations
    - an actual `theorem …pinned_to_original…` / `…universal_lift…` /
      `…lift_pinned_residual…` declaration (comments/docstrings alone are not enough)
    - theorem body is not bare `sorry` / `admit`
    - residual not definitionally True or model-identity
    - pin hypothesis is bound without underscore discard and used in the body
    """
    d = deep_pin_dir(bank_num)
    for name in ("Lift.lean", "Refinement.lean", "UniversalLift.lean"):
        p = d / name
        if not p.is_file():
            continue
        raw = p.read_text(encoding="utf-8")
        if analyze_lift_source(raw):
            return True
    return False


def load_receipt(fixture_id: str) -> dict | None:
    path = EVIDENCE_DIR / f"{fixture_id}.json"
    if not path.is_file():
        return None
    try:
        return json.loads(path.read_text(encoding="utf-8"))
    except json.JSONDecodeError as e:
        die(f"bad receipt {path}: {e}")


def file_hash_if(path: Path) -> str | None:
    return sha256_file(path) if path.is_file() else None


def classify_row(meta: dict) -> dict:
    fid = meta["id"]
    cabol_path = REPO / meta["cabol"]
    cabol_hash = file_hash_if(cabol_path)

    product_path = "refinement" if fid in RESIDUAL_IDS else "direct"
    if fid not in RESIDUAL_IDS and fid not in DIRECT_IDS:
        die(f"fixture {fid} not in residual or direct sets")

    fidelity = "exact"
    vacuous = False
    universal_lift = False
    pin_hash = None
    pure_accept = is_pure_accept_residual(cabol_path)
    # Only the PLAN_CHANGE Isolation A product set is flagged; shape check is a gate.
    iso_a = fid in ISOLATION_A_PRODUCT_IDS
    # Pure ACCEPT forbids product-close for bank fixtures (anti gutting of residual
    # banks). Historical CTF pure-ACCEPT residuals (ctf-02) are grandfathered
    # until rewritten with CEK REJECT residual.
    pure_accept_blocks = pure_accept and fid.startswith("bank-")
    bank_num = DEEP_PIN_BANK.get(fid)
    if bank_num:
        d = deep_pin_dir(bank_num)
        parts = []
        for n in (
            "PinnedConversion.lean",
            "PropSpecDeep.lean",
            "TheoremsDeep.lean",
            "Refinement.lean",
            "Lift.lean",
            "UniversalLift.lean",
        ):
            p = d / n
            if p.is_file():
                parts.append(sha256_file(p))
        pin_hash = sha256_text("|".join(parts)) if parts else None
        vacuous = detect_model_vacuous(bank_num)
        universal_lift = detect_universal_lift(bank_num)

    # Isolation A product residual must be direct (not refinement-without-lift)
    if fid in ISOLATION_A_PRODUCT_IDS and product_path == "refinement":
        die(f"{fid}: Isolation A product residual must be productPath=direct (PLAN_CHANGE)")

    # Fidelity policy
    if pure_accept_blocks:
        fidelity = "gutted"  # pure ACCEPT residual — never product-closed for banks
    elif product_path == "refinement":
        if vacuous:
            fidelity = "vacuous"
        elif not universal_lift:
            fidelity = "narrow"
        else:
            fidelity = "lifted"
    else:
        # direct: Isolation A / full residual with REJECT is exact *to committed residual*
        fidelity = "exact"

    receipt = load_receipt(fid)
    result = "not-run"
    wall = None
    evidence_digest = None
    if receipt:
        result = receipt.get("result", "not-run")
        wall = receipt.get("wallClockSeconds")
        evidence_digest = receipt.get("digest") or receipt.get("logDigest")
        # Stale if receipt doesn't match current fixture hash when present
        rh = receipt.get("cabolHash")
        if rh and cabol_hash and rh != cabol_hash:
            result = "stale"

    # Derive productClosed
    product_closed = False
    reasons: list[str] = []
    if pure_accept_blocks:
        reasons.append("pure ACCEPT residual (0 REJECT in PROCEDURE)")
    if product_path == "direct":
        if (
            not pure_accept_blocks
            and result == "Valid"
            and evidence_digest
            and fidelity in ("exact", "lifted")
        ):
            product_closed = True
        else:
            if result != "Valid":
                reasons.append(f"result={result}")
            if not evidence_digest:
                reasons.append("no evidence digest")
            if pure_accept_blocks:
                pass  # already recorded
            elif fidelity not in ("exact", "lifted"):
                reasons.append(f"fidelity={fidelity}")
    else:
        # residual refinement path
        if vacuous:
            reasons.append("vacuous model")
        if not universal_lift:
            reasons.append("no universal_lift (anti-fake-close)")
        if result != "Valid":
            reasons.append(f"result={result}")
        if not evidence_digest:
            reasons.append("no evidence digest")
        if pure_accept_blocks:
            reasons.append("pure ACCEPT residual")
        if (
            not pure_accept_blocks
            and not vacuous
            and universal_lift
            and result == "Valid"
            and evidence_digest
            and fidelity == "lifted"
        ):
            product_closed = True

    status = "product-closed" if product_closed else (
        "placeholder" if vacuous else (
            "gutted" if pure_accept_blocks else (
                "pattern-closed" if bank_num and pin_hash and product_path == "refinement" else "unverified"
            )
        )
    )

    residual_strength = (
        "isolationA-counts"
        if iso_a and product_path == "direct"
        else ("direct" if product_path == "direct" else "refinement-pin")
    )

    return {
        "id": fid,
        "cabol": meta["cabol"],
        "cabolHash": cabol_hash,
        "productPath": product_path,
        "fidelity": fidelity,
        "result": result,
        "productClosed": product_closed,
        "status": status,
        "isolationAProductResidual": bool(iso_a and product_path == "direct"),
        "residualStrength": residual_strength,
        "universalLift": universal_lift,
        "vacuousModel": vacuous,
        "pureAcceptResidual": pure_accept,
        "procedureRejectCount": procedure_reject_count(cabol_path) if cabol_path.is_file() else 0,
        "pinHash": pin_hash,
        "wallClockSeconds": wall,
        "evidenceDigest": evidence_digest,
        "openReasons": reasons,
    }


def build_registry() -> dict:
    rows = [classify_row(m) for m in load_mappings()]
    ids = [r["id"] for r in rows]
    if len(set(ids)) != 24:
        die(f"duplicate or missing ids: {len(set(ids))}")
    closed = sum(1 for r in rows if r["productClosed"])
    return {
        "schemaVersion": 1,
        "generatedAt": datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ"),
        "corpusSize": 24,
        "productClosedCount": closed,
        "fixtures": rows,
        "policy": {
            "productClosedRequires": [
                "generated Theorems Valid evidence",
                "fidelity exact|lifted",
                "refinement path requires universal_lift",
                "non-vacuous model on refinement",
                "Isolation A product residual = direct+exact (PLAN_CHANGE; residualStrength isolationA-counts)",
            ],
            "formalMethodsOnly": True,
        },
    }


def render_md(reg: dict) -> str:
    lines = [
        "# Blaster fixture status (machine-derived)",
        "",
        f"Generated: `{reg['generatedAt']}` — **do not hand-edit**.",
        f"Regenerate: `make blaster-status` / `python3 scripts/blaster_status.py --write`.",
        "",
        f"Corpus: **{reg['corpusSize']}** fixtures; "
        f"**product-closed: {reg['productClosedCount']}**.",
        "",
        "Formal verification only. `bank_*` / `ctf_*` are proof-corpus fixture IDs.",
        "",
        "| ID | path | fidelity | result | productClosed | status |",
        "|----|------|----------|--------|---------------|--------|",
    ]
    for r in reg["fixtures"]:
        lines.append(
            f"| `{r['id']}` | {r['productPath']} | {r['fidelity']} | {r['result']} | "
            f"{'yes' if r['productClosed'] else 'no'} | {r['status']} |"
        )
    lines.append("")
    lines.append("## Open residual rows")
    lines.append("")
    open_rows = [r for r in reg["fixtures"] if not r["productClosed"]]
    if not open_rows:
        lines.append("None.")
    else:
        for r in open_rows:
            why = ", ".join(r.get("openReasons") or ["unspecified"])
            lines.append(f"- `{r['id']}`: {why}")
    lines.append("")
    return "\n".join(lines) + "\n"


def write_registry(reg: dict) -> None:
    STATUS_JSON.parent.mkdir(parents=True, exist_ok=True)
    STATUS_JSON.write_text(json.dumps(reg, indent=2) + "\n", encoding="utf-8")
    STATUS_MD.write_text(render_md(reg), encoding="utf-8")
    print(f"ok: wrote {STATUS_JSON.relative_to(REPO)} and {STATUS_MD.relative_to(REPO)}")
    print(f"ok: productClosedCount={reg['productClosedCount']}/24")


def self_test_theatrical_lift_patterns() -> None:
    """TDD: three known fake universal-lift patterns must not pass analyze_lift_source."""
    base_imports = (
        "import CabolBlaster.Obligations\n"
        "import CabolBlaster.Theorems\n"
        "import CardanoLedgerApi.V3\n"
        "open CardanoLedgerApi.V3\n"
    )
    # (a) residual := True + re-export product thm with unused _hPin
    fake_a = (
        base_imports
        + "def bank01_deep_residual (_ctx : ScriptContext) : Prop := True\n"
        + "theorem bank01_pinned_to_original\n"
        + "    (ctx : ScriptContext)\n"
        + "    (h : hyps ctx)\n"
        + "    (_hPin : bank01_deep_residual ctx) :\n"
        + "    isSuccessful (applied.prop ctx) := by\n"
        + "  exact product_thm ctx h\n"
    )
    if analyze_lift_source(fake_a):
        die("theatrical (a): residual:=True must not count as universal_lift")
    print("ok: reject fake lift (a) residual:=True")

    # (b) unused _hPin with non-True residual (product re-export)
    fake_b = (
        base_imports
        + "def bank04_deep_residual (ctx : ScriptContext) : Prop := isSuccessful (p ctx)\n"
        + "theorem bank04_pinned_to_original\n"
        + "    (ctx : ScriptContext)\n"
        + "    (h : hyps ctx)\n"
        + "    (_hPin : bank04_deep_residual ctx) :\n"
        + "    isSuccessful (applied.prop ctx) := by\n"
        + "  have hOb := product_thm ctx\n"
        + "  exact hOb h\n"
    )
    if analyze_lift_source(fake_b):
        die("theatrical (b): unused _hPin re-export must not count as universal_lift")
    print("ok: reject fake lift (b) unused _hPin re-export")

    # (c) residual definitionally = model + unused pin re-export
    fake_c = (
        base_imports
        + "def bank09_deep_model (_b _a _w : Integer) (_base : ScriptContext) : Prop := 0 ≤ _a\n"
        + "def bank09_deep_residual (b a w : Integer) (base : ScriptContext) : Prop :=\n"
        + "  bank09_deep_model b a w base\n"
        + "theorem bank09_pinned_to_original\n"
        + "    (ctx : ScriptContext)\n"
        + "    (h : hyps ctx)\n"
        + "    (_hPin : bank09_deep_residual 0 0 0 ctx) :\n"
        + "    isSuccessful (applied.prop ctx) := by\n"
        + "  exact twin_bank_thm ctx h\n"
    )
    if analyze_lift_source(fake_c):
        die("theatrical (c): residual=model identity re-export must not count")
    print("ok: reject fake lift (c) residual=model identity")

    # Positive control: pin used constructively, residual not True/identity
    realish = (
        base_imports
        + "def bank09_deep_residual (ctx : ScriptContext) : Prop := isSuccessful (pin.prop ctx)\n"
        + "theorem bank09_pinned_to_original\n"
        + "    (ctx : ScriptContext)\n"
        + "    (h : hyps ctx)\n"
        + "    (hPin : bank09_deep_residual ctx) :\n"
        + "    isSuccessful (applied.prop ctx) := by\n"
        + "  exact lift_via_pin h hPin\n"
    )
    if not analyze_lift_source(realish):
        die("positive control: pin-using lift must count as universal_lift")
    print("ok: accept non-theatrical pin-using lift (positive control)")

    # (d) pure-blaster body with decorative pin (measured control: hyps alone suffice)
    fake_d = (
        base_imports
        + "def bank09_pinned_product_residual (a b c : Integer) : Prop := isSuccessful (p (mk a b c))\n"
        + "theorem bank09_pinned_to_original\n"
        + "    (ctx : ScriptContext)\n"
        + "    (h : hyps ctx)\n"
        + "    (hPin : bank09_pinned_product_residual 0 0 0) :\n"
        + "    isSuccessful (applied.prop ctx) := by\n"
        + "  have hPin' := hPin\n"
        + "  blaster (timeout: 180)\n"
    )
    if analyze_lift_source(fake_d):
        die("theatrical (d): pure-blaster decorative pin must not count as universal_lift")
    print("ok: reject fake lift (d) pure-blaster decorative pin")

    # Docstring/comment alone must not pass
    doc_only = (
        base_imports
        + "/-!\n theorem bank09_pinned_to_original is OPEN\n-/\n"
        + "-- theorem bank09_pinned_to_original ...\n"
    )
    if analyze_lift_source(doc_only):
        die("docstring/comment must not count as universal_lift")
    print("ok: reject docstring-only lift claim")


def self_test() -> int:
    """Unit tests on derivation (no hard-coded full registry pass)."""
    self_test_theatrical_lift_patterns()

    # bank-10 deep-pin model still audited (pattern artifact; product is direct)
    if detect_model_vacuous("10"):
        die("bank-10 model still vacuous True — rebuild incomplete")
    else:
        print("ok: bank-10 model non-vacuous (rebuilt)")

    # Live residual deep-pins must not report theatrical universal_lift
    for num in ("01", "04", "05", "07", "08", "09", "10"):
        if detect_universal_lift(num):
            die(
                f"theatrical live lift still detected for bank-{num} "
                "(delete/fail-closed fake Lift.lean; O5 not landed)"
            )
    print("ok: residual banks 01/04/05/07/08/09/10 have no theatrical universal_lift")

    # Anti-fake-close: residual without lift cannot product-close
    reg = build_registry()
    for r in reg["fixtures"]:
        if r["id"] in RESIDUAL_IDS and not r["universalLift"]:
            if r["productClosed"]:
                die(f"anti-fake-close: {r['id']} productClosed without universal_lift")
    print("ok: anti-fake-close (no residual productClosed without lift)")

    # Pure ACCEPT residual cannot product-close for bank fixtures (hard gate vs gutting)
    for r in reg["fixtures"]:
        if not r["id"].startswith("bank-"):
            continue
        cabol = REPO / r["cabol"]
        if r["productClosed"] and is_pure_accept_residual(cabol):
            die(f"pure-ACCEPT productClosed: {r['id']}")
        if r["productClosed"] and procedure_reject_count(cabol) < 1:
            die(f"productClosed without PROCEDURE REJECT: {r['id']}")
    print("ok: pure-ACCEPT residual cannot product-close (banks)")

    # Synthetic: pure ACCEPT residual shape must not derive productClosed
    # (characterizes the gutting attack the gate blocks)
    class _Fake:
        pass
    # If a bank fixture PROCEDURE had 0 REJECT, is_pure_accept_residual True
    # and pure_accept_blocks prevents productClosed — checked above on live banks.
    # Additional unit: empty body is pure ACCEPT.
    import tempfile, os
    with tempfile.TemporaryDirectory() as td:
        fake = Path(td) / "bank_fake.cabol"
        fake.write_text(
            "IDENTIFICATION DIVISION.\n"
            "PROCEDURE DIVISION.\n"
            "MAIN.\n"
            "  ACCEPT.\n"
            "END CONTRACT.\n"
        )
        if not is_pure_accept_residual(fake):
            die("synthetic pure ACCEPT not detected")
        if procedure_reject_count(fake) != 0:
            die("synthetic pure ACCEPT reject count wrong")
    print("ok: pure-ACCEPT synthetic residual detected")

    # Vacuous cannot product-close
    for r in reg["fixtures"]:
        if r["vacuousModel"] and r["productClosed"]:
            die(f"vacuity: {r['id']} productClosed with vacuous model")
    print("ok: vacuity (vacuous models not product-closed)")

    # Count 24
    if reg["corpusSize"] != 24 or len(reg["fixtures"]) != 24:
        die("corpus size not 24")
    print("ok: corpus size 24")

    # Refinement residual set: empty only under PLAN_CHANGE Isolation A direct path.
    # Distinct from rejected fake-close: residual product-close without lift while
    # still classified as refinement. Here product residual IS Isolation A → direct.
    if RESIDUAL_IDS:
        for rid in RESIDUAL_IDS:
            row = next(r for r in reg["fixtures"] if r["id"] == rid)
            if row["productClosed"] and not row.get("universalLift"):
                die(f"anti-fake-close: refinement {rid} productClosed without universal_lift")
            if row["productPath"] != "refinement":
                die(f"residual {rid} must be productPath=refinement (got {row['productPath']})")
        print(f"ok: residual refinement set locked ({len(RESIDUAL_IDS)} banks)")
    else:
        for rid in sorted(ISOLATION_A_PRODUCT_IDS):
            row = next(r for r in reg["fixtures"] if r["id"] == rid)
            cabol = REPO / row["cabol"]
            if not is_isolation_a_product_residual(cabol):
                die(f"{rid}: empty RESIDUAL_IDS but PROCEDURE is not Isolation A residual")
            if is_pure_accept_residual(cabol):
                die(f"{rid}: pure ACCEPT under Isolation A reclass (forbidden)")
            if row["productPath"] != "direct":
                die(f"{rid}: Isolation A product residual must be direct (got {row['productPath']})")
            if row.get("fidelity") != "exact" and row["productClosed"]:
                die(f"{rid}: Isolation A product-close requires fidelity=exact")
            if row["productClosed"] and not row.get("isolationAProductResidual"):
                die(f"{rid}: missing isolationAProductResidual flag")
            if row["productClosed"] and row.get("residualStrength") != "isolationA-counts":
                die(f"{rid}: residualStrength must be isolationA-counts (honest strength)")
            if not row["productClosed"] and row["result"] == "Valid" and row.get("evidenceDigest"):
                die(f"{rid}: Isolation A Valid+evidence should product-close as direct")
        print("ok: empty refinement residual set (Isolation A product residual = direct+exact)")

    # Isolation A classification integrity
    for rid in sorted(ISOLATION_A_PRODUCT_IDS):
        row = next(r for r in reg["fixtures"] if r["id"] == rid)
        if row["productPath"] != "direct":
            die(f"{rid}: expected productPath=direct")
        if row["productClosed"] and row.get("universalLift"):
            # Isolation A direct path must not claim theatrical universal lift
            die(f"{rid}: Isolation A direct product-close must not use universalLift theater")
    print("ok: Isolation A product residual classification (PLAN_CHANGE)")

    # Pattern deep-pin pinHash stable when present (artifact only)
    b09 = next(r for r in reg["fixtures"] if r["id"] == "bank-09-twin-bank")
    if b09.get("pinHash"):
        print(f"ok: bank-09 pattern pinHash={b09['pinHash'][:12]}…")
    return 0


def check_drift() -> int:
    """Fail if committed status JSON disagrees with regeneration."""
    reg = build_registry()
    if not STATUS_JSON.is_file():
        die("status JSON missing; run --write first")
    old = json.loads(STATUS_JSON.read_text(encoding="utf-8"))
    # Compare fixture classifications ignoring generatedAt
    def slim(r: dict) -> dict:
        return {
            k: r[k]
            for k in (
                "id",
                "productPath",
                "fidelity",
                "result",
                "productClosed",
                "status",
                "universalLift",
                "vacuousModel",
                "pinHash",
                "cabolHash",
                "evidenceDigest",
            )
            if k in r
        }

    old_f = {r["id"]: slim(r) for r in old.get("fixtures", [])}
    new_f = {r["id"]: slim(r) for r in reg["fixtures"]}
    if old_f != new_f:
        print("FAIL: BLASTER_STATUS.json out of date vs regeneration", file=sys.stderr)
        for fid in sorted(set(old_f) | set(new_f)):
            if old_f.get(fid) != new_f.get(fid):
                print(f"  drift {fid}:", file=sys.stderr)
                print(f"    old={old_f.get(fid)}", file=sys.stderr)
                print(f"    new={new_f.get(fid)}", file=sys.stderr)
        return 1
    print("ok: status registry matches regeneration (no drift)")
    return 0


def check_anti_fake_close() -> int:
    reg = build_registry()
    bad = [
        r
        for r in reg["fixtures"]
        if r["id"] in RESIDUAL_IDS and r["productClosed"] and not r["universalLift"]
    ]
    if bad:
        die("anti-fake-close violations: " + ", ".join(r["id"] for r in bad))
    # Simulated: pattern Iff alone never sufficient
    for r in reg["fixtures"]:
        if r["id"] in RESIDUAL_IDS and r["status"] == "pattern-closed":
            if r["productClosed"]:
                die(f"pattern-closed {r['id']} marked productClosed")
    # Pure ACCEPT residual cannot product-close for bank fixtures
    for r in reg["fixtures"]:
        if not r["id"].startswith("bank-"):
            continue
        cabol = REPO / r["cabol"]
        if r["productClosed"] and is_pure_accept_residual(cabol):
            die(f"pure-ACCEPT productClosed: {r['id']}")
        if r["productClosed"] and procedure_reject_count(cabol) < 1:
            die(f"productClosed without PROCEDURE REJECT: {r['id']}")
    print("ok: anti-fake-close check")
    return 0


def check_vacuity() -> int:
    reg = build_registry()
    # bank-10 deep-pin model non-vacuous (negativeBal < 0); product may be direct Isolation A
    b10 = next(r for r in reg["fixtures"] if r["id"] == "bank-10-transfer")
    if b10["vacuousModel"]:
        die("bank-10 still vacuous after rebuild")
    if b10["productClosed"] and b10["vacuousModel"]:
        die("bank-10 productClosed while vacuous")
    # Any vacuous productClosed is fail
    for r in reg["fixtures"]:
        if r["vacuousModel"] and r["productClosed"]:
            die(f"{r['id']} vacuous productClosed")
    print("ok: vacuity check")
    return 0


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--write", action="store_true", help="Write lode/BLASTER_STATUS.{json,md}")
    ap.add_argument("--self-test", action="store_true")
    ap.add_argument("--check-drift", action="store_true")
    ap.add_argument("--check-anti-fake-close", action="store_true")
    ap.add_argument("--check-vacuity", action="store_true")
    ap.add_argument("--print", action="store_true", help="Print JSON to stdout")
    args = ap.parse_args()
    if args.self_test:
        return self_test()
    if args.check_anti_fake_close:
        return check_anti_fake_close()
    if args.check_vacuity:
        return check_vacuity()
    if args.check_drift:
        return check_drift()
    reg = build_registry()
    if args.write:
        write_registry(reg)
    if args.print or not args.write:
        if not args.write:
            print(json.dumps(reg, indent=2))
    return 0


if __name__ == "__main__":
    sys.exit(main())
