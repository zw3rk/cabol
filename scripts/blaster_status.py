#!/usr/bin/env python3
"""Machine-derived Blaster fixture status registry (24-row bank+CTF corpus).

Formal verification / proof-engineering only. Fixture IDs (bank_*, ctf_*) are
regression-corpus labels for the CABOL→UPLC→Lean/Blaster proof stack — not
operational attack content.

productClosed is DERIVED, never hand-set:
  productPath in {direct, refinement}
  AND result == Valid
  AND evidence receipt present with required fields
  AND (if residual refinement path) universal_lift == true and non-vacuous model
  AND bank fixtures: PROCEDURE residual is not pure ACCEPT (≥1 REJECT)

Schema (2026-08-07 honesty pass — Qwen 3.8-max review):
  - productPath: direct | refinement. The former overloaded `fidelity` field
    is REMOVED. Mapping: exact→direct, lifted→refinement. The quality states
    the old field carried (narrow / vacuous / gutted) now surface only via
    `status` and `openReasons` — they are not product-path values.
  - residualRejectCount: REJECT keyword count of the PROCEDURE residual
    (renamed from procedureRejectCount; identical value).
  - residualFidelity: machine reject-count proxy grade
    {none, thin, moderate, strong} — NOT the subjective writeup grade
    (High/Medium/Low) in lode/BLASTER_CORPUS_WRITEUP.md.

Anti-fake-close:
  - residual refinement path: no universal_lift ⇒ not productClosed (even if Valid)
  - pure ACCEPT bank residual (0 REJECT) cannot product-close
  Isolation A Valid on residual IDs is measured progress, NOT product-closed.
  bank-09 O5 pinned→original OPEN: leave pattern-closed; do not product-wire.

Exit 0 if checks pass (or --write succeeds). Exit 1 on policy violation.
"""
from __future__ import annotations

import argparse
import hashlib
import json
import math
import os
import re
import sys
import tempfile
from datetime import datetime, timezone
from pathlib import Path
from typing import NamedTuple

import blaster_provenance

REPO = Path(__file__).resolve().parent.parent
MAPPINGS = REPO / "scripts" / "cardano_ctf_mappings.sh"
EVIDENCE_DIR = REPO / "test" / "blaster_evidence"
STATUS_JSON = REPO / "lode" / "BLASTER_STATUS.json"
STATUS_MD = REPO / "lode" / "BLASTER_STATUS.md"

# Residual refinement path: product-close requires universal_lift
# (hyps→model→pinned residual→original residual). Isolation A Valid receipts
# are measured but NOT product-closed without that chain (anti-fake-close).
# Pure-ACCEPT bank residual gate is an additional anti-gutting check, not a
# product-close license for residual IDs.
RESIDUAL_IDS = {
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
}


# bugInResidual — R4 honesty field (2026-08-07). Declared per fixture to match
# the audited hyp-vs-residual census in lode/BLASTER_HYP_RESIDUAL.md, so the
# machine registry carries the same "where the attack actually lives" answer as
# the prose table rather than a re-derive from REJECT count alone (REJECT count
# is a *strength* proxy, not a localization claim).
#
#   yes     — PROCEDURE residual re-encodes the defective policy / its omission;
#             attack path is admitted by residual CEK, not only by theorem hyps.
#   partial — hybrid / thin residual: structural or conservation REJECTs exist,
#             but core attack semantics live mainly in theorem hyps. R4 labels
#             hybrid banks 01/04/05/07/08 as partial permanently (strengthening
#             toward the named bug risks SMT timeout / Isolation-A gutting).
#   no      — residual is structure-only or pure ACCEPT; attack lives almost
#             only in hyps.
#
# Source of truth for these values: BLASTER_HYP_RESIDUAL.md master table (rows
# per fixture). Do not hand-wave a row to `yes` to weaken an R4 label.
BUG_IN_RESIDUAL: dict[str, str] = {
    # CTF (direct)
    "ctf-01-sell-nft": "yes",
    "ctf-02-vesting": "yes",
    "ctf-03-multisig-treasury": "yes",
    "ctf-04-tipjar": "partial",
    "ctf-05-purchase-offer": "yes",
    "ctf-06-tipjar-v2": "partial",
    "ctf-07-multisig-treasury-v2": "yes",
    "ctf-08-lending": "yes",
    "ctf-09-multisig-treasury-v3": "yes",
    "ctf-10-king-of-cardano": "yes",
    # Bank (direct)
    "bank-00-core-invariant": "yes",
    "bank-02-mutual-exclusion": "yes",
    "bank-03-increase-balance": "yes",
    "bank-06-free-mint": "partial",
    "bank-11-cheques": "yes",
    "bank-12-free-pass": "yes",
    "bank-13-almost-there": "partial",
    # Bank (refinement + UL) — R4 hybrid banks 01/04/05/07/08 partial; 09 strong yes; 10 semantic gap partial
    "bank-01-deposit": "partial",
    "bank-04-lifecycle": "partial",
    "bank-05-misconfiguration": "partial",
    "bank-07-no-mint-no-problem": "partial",
    "bank-08-self-collision": "partial",
    "bank-09-twin-bank": "yes",
    "bank-10-transfer": "partial",
}

# The five R4 hybrid banks: bugInResidual is permanently `partial`. Strengthening
# toward the named bug (owner reassignment / forged lifecycle / fake config /
# token escape / self-collision) would require residual CEK to re-check those
# semantics and risks SMT timeout or Isolation-A gutting; honest labeling is the
# chosen product state. A regression that flips any of these to `yes` must be a
# deliberate residual strengthening with fresh Valid evidence, not an accidental
# dict edit.
R4_HYBRID_PARTIAL = {
    "bank-01-deposit",
    "bank-04-lifecycle",
    "bank-05-misconfiguration",
    "bank-07-no-mint-no-problem",
    "bank-08-self-collision",
}

# Wave-7 architecture boundary.  The fuel-10000 bank-09 free leaf remains a
# useful research probe, but it is not a product closure gate: the explicit CEK
# trampoline removes the interpreter-stack abort yet still exceeds the bounded
# proof budget.  The committed free-leaf/UL evidence recorded below is research
# provenance; not a product path — residual product closure always requires the
# fully sealed universallift-rebuild-v2 receipt (classify_row's
# ul_receipt_sealed gate), Bank-09 included.
BANK09_ARCHITECTURE_LOCK = {
    "freeLeafStatus": "hard-deferred-by-proof",
    "universalLiftRebuild": "trusted-digest-only",
    "architectureEvidence":
        "test/blaster_evidence/bank-09-freeleaf-wave7-trampoline.json",
}


# Fixture erosion floor: residual banks must retain defect-bearing PROCEDURE content.
# Isolation A counts-only gutting still has ≥4 REJECT and passes pure-ACCEPT gate.
FIXTURE_EROSION = {
    # min_reject floors block Isolation A counts-only gutting (typically 4 REJECT).
    "bank-01-deposit": {"min_reject": 5, "required_substrings": []},
    "bank-04-lifecycle": {"min_reject": 5, "required_substrings": []},
    "bank-05-misconfiguration": {"min_reject": 5, "required_substrings": []},
    "bank-07-no-mint-no-problem": {"min_reject": 5, "required_substrings": []},
    "bank-08-self-collision": {"min_reject": 5, "required_substrings": []},
    "bank-09-twin-bank": {
        "min_reject": 8,
        "required_substrings": [
            "sum-input-value-at-script",
            "sum-output-value-at-script",
            "read-input-datum-field-int",
            "read-output-datum-field-int",
            "count-tx-outputs-at-address-with-lovelace-at-least",
            "account balance went negative",
        ],
    },
    "bank-10-transfer": {"min_reject": 5, "required_substrings": []},
}


DEEP_PIN_BANK = {
    "bank-01-deposit": "01",
    "bank-04-lifecycle": "04",
    "bank-05-misconfiguration": "05",
    "bank-07-no-mint-no-problem": "07",
    "bank-08-self-collision": "08",
    "bank-09-twin-bank": "09",
    "bank-10-transfer": "10",
}


# ---------------------------------------------------------------------------
# Frozen v3 / UL-v2 classification shapes (interfaces-freeze.md v1.1).
# product closure requires a fully sealed proof-run-v3 receipt; residual
# product closure additionally requires a fully sealed universallift-rebuild-v2
# receipt. Legacy/digest-only receipts never close a row, Bank-09 included.
# ---------------------------------------------------------------------------

AXIOM_POLICY_VERSION = "cabol.blaster.axiom-policy/v2"
UNIVERSAL_LIFT_TARGET = "CabolBlaster.UniversalLift"
CAMPAIGN_LEDGER_RELPATH = Path("lode/blaster/ledger.json")

# Per-bank required deep-pin module set (freeze §3; missing required module
# fails closed). The stamp's deepPin.closureDigest covers exactly this set.
DEEP_PIN_REQUIRED_MODULES: dict[str, tuple[str, ...]] = {
    "01": (
        "PinnedConversion", "PreparedDeep", "PreparedComposed", "PropSpecDeep",
        "PropSpecDeepNC", "TheoremsDeep", "PinSpec", "Lift", "UniversalLift",
        "LiftKernel", "LiftObs",
    ),
    "04": (
        "PinnedConversion", "PreparedDeep", "PropSpecDeep", "PropSpecDeepNC",
        "TheoremsDeep", "PinSpec", "Lift", "UniversalLift",
    ),
    "05": (
        "PinnedConversion", "PreparedDeep", "PropSpecDeep", "PropSpecDeepNC",
        "TheoremsDeep", "PinSpec", "Lift", "UniversalLift",
    ),
    "07": (
        "PinnedConversion", "PreparedDeep", "PropSpecDeep", "PropSpecDeepNC",
        "TheoremsDeep", "PinSpec", "Lift", "UniversalLift",
    ),
    "08": (
        "PinnedConversion", "PreparedDeep", "PropSpecDeep", "PropSpecDeepNC",
        "TheoremsDeep", "PinSpec", "Lift", "UniversalLift",
    ),
    "09": (
        "PinnedConversion", "PreparedDeep", "PreparedComposed", "PropSpecDeep",
        "PropSpecDeepNC", "TheoremsDeep", "PinSpecModel", "PinSpecNeg", "Lift",
        "LiftKernel", "LiftObs", "LiftEq", "Refinement", "UniversalLift",
        "DecisionDagCore", "ObsCongruenceProbe", "ObsCongruenceProbeBase",
    ),
    "10": (
        "PinnedConversion", "PreparedDeep", "PropSpecDeep", "PropSpecDeepNC",
        "TheoremsDeep", "PinSpec", "Lift", "UniversalLift",
    ),
}

# Product receipt v2 field set (legacy sealed shape) and the v3 superset
# (freeze §2): + toolIdentity, toolIdentityDigest, theoremRole, axiomCheck.
PRODUCT_V2_FIELDS = frozenset(
    {
        "schemaVersion", "evidenceFormat", "id", "result", "runnerExit",
        "cabol", "cabolHash", "wallClockSeconds", "logPath", "logDigest",
        "digest", "sealedProvenanceDigest", "sealedProvenance",
        "sealedCompletionDigest", "sealedCompletion", "recordedAt", "note",
        "formalMethodsOnly",
    }
)
PRODUCT_V3_FIELDS = PRODUCT_V2_FIELDS | {
    "toolIdentity",
    "toolIdentityDigest",
    "theoremRole",
    "axiomCheck",
}

# UL receipt v2 field set (freeze §3).
UL_V2_FIELDS = frozenset(
    {
        "schemaVersion", "evidenceFormat", "theoremRole", "id", "cabolHash",
        "generatedInputs", "deepPinClosure", "buildInputs", "dependencies",
        "proofTool", "toolIdentity", "commandTarget", "logPath", "logDigest",
        "completion", "theoremObject", "recordedAt", "formalMethodsOnly",
    }
)

# Optional C1 stamp extension (interfaces-freeze §3.1). deepPin is the only
# extension: freeze v1.1 §1 seals toolIdentity into the provenance stamp and
# toolIdentityDigest into the completion record proper, and blaster_provenance's
# core validators (REQUIRED_STAMP_KEYS / validate_completion) require both —
# stripping them here would fail core validation for every C1-conforming seal
# (union defect C-INT). Status core-validates the stripped stamp with
# blaster_provenance and validates the deepPin extension here.
STAMP_EXTENSION_KEYS = ("deepPin",)
COMPLETION_EXTENSION_KEYS = ()
COMPLETION_CORE_FIELDS = frozenset(
    {
        "schema", "phase", "outcome", "runnerExit", "evidenceEligible",
        "toolMode", "proofToolDigest", "provenanceDigest", "targets",
        "theoremObject",
    }
)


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


# Residual reject-count banding → machine proxy grade. This is a coarse
# REJECT-count signal, deliberately NOT the subjective High/Medium/Low
# residual-fidelity grade written in lode/BLASTER_CORPUS_WRITEUP.md and
# the retired 2026-08-07 state-of-play snapshot (git tag
# archive/v0.1.0-closed-world). Kept conservative: thresholds chosen so
# the grandfathered ctf-02 (0) and bank-06 (1) read as `none`/`thin`, the
# hybrid banks (≥5) read as `moderate`, and bank-09 (10) reads as `strong`.
RESIDUAL_FIDELITY_BANDS = (
    (8, "strong"),
    (4, "moderate"),
    (1, "thin"),
)


def residual_fidelity_grade(reject_count: int) -> str:
    """REJECT-count proxy grade: none | thin | moderate | strong.

    Distinguished from the prose writeup's subjective High/Medium/Low residual
    grade (which also weighs WHICH checks survive, not only how many).
    """
    if reject_count <= 0:
        return "none"
    for floor, grade in RESIDUAL_FIDELITY_BANDS:
        if reject_count >= floor:
            return grade
    return "none"


# PinSpec direction — which transport lemma directions a residual bank's
# PinSpec companion actually declares. Sourced from the deep_pin PinSpec*.lean
# source, NOT from a claim: we scan for declared `theorem` headers (comments /
# docstrings do not count) and classify the binder→conclusion shape.
#
#   both         — reverse (Success(pin) → model) AND forward (model →
#                  Success(pin)) theorems declared. Hybrid banks 01/04/05/07/08.
#   reverse-only — reverse transport declared; no forward theorem. bank-10
#                  (forward is Falsified by proof; counterexample recorded).
#   forward-only — forward declared; no reverse (not currently used).
#   none         — no direction-declaring theorem (e.g. bank-09 uses PinSpecModel
#                  reverse + PinSpecNeg non-vacuity; reported as reverse-only
#                  because its productized transport is the reverse lemma).
#
# bank-10 is the only residual bank whose forward direction is Falsified (U4,
# 2026-08-07); its reverse-only label is by-proof, not an untried gap. See
# test/blaster_evidence/bank-10-transfer-pinspec-falsified.json.
def _pinspec_has_reverse(text: str) -> bool:
    """A reverse theorem: Success(pin) → model.

    Match `theorem <name>pin_success_to_model` / `...pin_model...` whose
    conclusion is an arithmetic/model leaf (not isSuccessful).
    """
    # Named reverse transport (hybrid banks): bankNN_pin_success_to_model
    if re.search(r"\btheorem\s+\w*pin_success_to_model\b", text):
        return True
    # bank-09 PinSpecModel: bank09_pin_success_to_model (same shape)
    if re.search(r"\btheorem\s+\w*pin_success_to_model\w*\b", text):
        return True
    return False


def _pinspec_has_forward(text: str) -> bool:
    """A forward theorem: model → Success(pin).

    Named forward transport (hybrid banks): bankNN_model_to_pin_success.
    """
    if re.search(r"\btheorem\s+\w*model_to_pin_success\w*\b", text):
        return True
    if re.search(r"\btheorem\s+\w*model_to_\w*success\w*\b", text):
        return True
    return False


def pin_spec_direction(bank_num: str) -> str:
    """Derive forward/reverse/both/none from declared PinSpec theorems.

    Scans PinSpec*.lean for declared (non-comment) transport theorems. Comments
    and docstrings are stripped first, so a documented-but-not-declared forward
    theorem (e.g. bank-10's Falsified direction) does not count as present.
    """
    d = deep_pin_dir(bank_num)
    has_fwd = False
    has_rev = False
    for name in ("PinSpec.lean", "PinSpecModel.lean", "PinSpecNeg.lean"):
        p = d / name
        if not p.is_file():
            continue
        text = strip_lean_comments(p.read_text(encoding="utf-8"))
        if _pinspec_has_reverse(text):
            has_rev = True
        if _pinspec_has_forward(text):
            has_fwd = True
    if has_fwd and has_rev:
        return "both"
    if has_rev:
        return "reverse-only"
    if has_fwd:
        return "forward-only"
    return "none"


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
    """Remove Lean line and NESTED block comments (DEF-G-04).

    Reuses the nesting-aware stripper from check_blaster_axiom_allowlist.py:
    the previous local regex copy (`/-.*?-/`) did not handle nested
    `/- … /- … -/ … -/` blocks, so a comment closed early and its remaining
    body could fake lifts/axioms.
    """
    sys.path.insert(0, str(Path(__file__).resolve().parent))
    from check_blaster_axiom_allowlist import strip_lean_comments as _strip

    return _strip(text)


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


def lift_pin_binders(thm_header: str) -> list[tuple[str, str]]:
    """Return (name, type_region) for non-underscore pin-like binders."""
    out: list[tuple[str, str]] = []
    for m in re.finditer(r"\((\w*[Pp]in\w*)\s*:\s*([^)]*)\)", thm_header):
        name, ty = m.group(1), m.group(2)
        if not name.startswith("_"):
            out.append((name, ty))
    for m in re.finditer(
        r"\((h\w*)\s*:\s*(bank\d+_deep_residual\b[^)]*)\)", thm_header
    ):
        name, ty = m.group(1), m.group(2)
        if not name.startswith("_"):
            out.append((name, ty))
    return out


def lift_pin_is_success_at_pin(thm_header: str) -> bool:
    """Codex strategy-24 / GOAL I2: hPin must be Success(product at pin), not a model leaf.

    Accepts binders whose type mentions isSuccessful (or residual alias that is
    definitionally product Success), optionally at a DeepPinned / pin ctx.
    Rejects bare model_of_ctx / inequality / equality model leaves.
    """
    pins = lift_pin_binders(thm_header)
    if not pins:
        return False
    for _name, ty in pins:
        ty_l = ty.lower()
        # Explicit model-leaf theater (skeptic 2026-08-05)
        if re.search(r"model_of_ctx\b", ty):
            return False
        if re.search(r"\bisSuccessful\b", ty):
            return True
        # residual / pinned residual aliases used as Success(pin) wrappers
        if re.search(
            r"(deep_residual|pinned_product_residual|product_at_pin|pin_success)\b",
            ty,
            re.I,
        ):
            return True
        # Bare arithmetic model leaf: 0 ≤ x, x < 0, x = 0, …
        if re.search(r"[≤<>]|\\le|\\lt|=\s*0|0\s*=", ty) and "isSuccessful" not in ty:
            return False
        _ = ty_l  # reserved for future heuristics
    return False


def lift_is_isolation_a_hyps_reexport(body: str) -> bool:
    """Reject Isolation-A pattern: discharge Success(ctx) via product_of_hyps / obligation re-export.

    Real seam is Success(Product(pin(ctx))) → Success(Product(ctx)) via congruence.
    Rebuilding source hyps from a model leaf then calling product_of_hyps is theater
    when hyps alone already imply Success (product Theorems Valid).
    """
    if re.search(r"\bproduct_of_hyps\b", body):
        return True
    if re.search(r"\bsource_combine\b", body) and re.search(
        r"\bproduct_of_hyps\b|\bexact\s+And\.intro\b", body
    ):
        return True
    # Classic re-export: unfold obligation; exact product theorem on hyps
    if re.search(
        r"\b(cabolBlasterDiagnostic_\w+_obligation|deposit_can_reassign|forged_account_can_drain|"
        r"fake_config_can_drain|account_token_can_leave|self_collision_can_escape|"
        r"twin_bank_can_double|transfer_can_create_negative)\b",
        body,
    ) and re.search(r"\b(exact|simpa)\b", body) and not re.search(
        r"\b(product_success_congr|success_congr|obs(?:ervation)?_eq|hyps_pin_obs|"
        r"lift_via_pin|congr_success)\b",
        body,
        re.I,
    ):
        # Allow if body clearly transfers from hPin Success (exact hPin alone is pin-ctx identity)
        if re.search(r"\bexact\s+hPin\b", body) and not re.search(
            r"\bproduct_of_hyps\b", body
        ):
            return False
        if re.search(r"\bproduct_of_hyps\b|\bsource_combine\b", body):
            return True
        # obligation re-export without congruence lemmas
        if re.search(
            r"unfold\s+cabolBlasterDiagnostic_\w+_obligation|\bhave\s+hOb\s*:=",
            body,
        ):
            return True
    return False


def _lift_conclusion_is_trivial(binder_region: str) -> bool:
    """True iff the theorem's conclusion type is trivially `True`.

    The conclusion follows the last paren-depth-0 `:` in the binder
    region (after binder groups like `(hPin : ...)`); for an
    implication conclusion `A -> True` the final conclusion is still
    `True`. Also trivial: a bare `True` conclusion. Non-True
    conclusions (e.g. a Success proposition) return False.
    """
    depth = 0
    last_colon = -1
    for i, ch in enumerate(binder_region):
        if ch in "([{":
            depth += 1
        elif ch in ")]}":
            depth = max(0, depth - 1)
        elif ch == ":" and depth == 0:
            last_colon = i
    if last_colon < 0:
        return True
    conclusion = binder_region[last_colon + 1 :].strip()
    # Final target of any top-level implication chain.
    depth = 0
    target_start = 0
    i = 0
    while i < len(conclusion) - 1:
        ch = conclusion[i]
        if ch in "([{":
            depth += 1
        elif ch in ")]}":
            depth = max(0, depth - 1)
        elif depth == 0 and conclusion[i : i + 2] == "->":
            target_start = i + 2
            i += 1
        i += 1
    target = conclusion[target_start:].strip().strip("()").strip()
    return target == "True"


def analyze_lift_source(raw: str) -> bool:
    """Return True iff source text contains a non-theatrical universal lift.

    Rejects known fake product-close patterns (formal-methods anti-theater):
      (a) residual def := True
      (b) unused pin hyp (_hPin underscore discard)
      (c) residual definitionally = model + re-export product theorem
      (d) bare sorry/admit body
      (e) pin binder never used in proof body
      (f) model-leaf hPin + product_of_hyps / Isolation-A re-export (not Success at pin)
      (g) pure-blaster decorative pin
    Requires Obligations import and a named lift theorem.
    Real seam (GOAL I2 / Codex strategy-24):
      H(ctx) → Success(Product(pin(ctx))) → Success(Product(ctx))
    with essential pin Success (not model leaf rebuild).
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
        # (h) the theorem conclusion itself must be the lifted Success
        # proposition, not a trivial `True` (or an implication whose final
        # conclusion is `True`): a `True` impostor that binds and mentions
        # a pin hyp must never pass as a universal lift. The conclusion is
        # the binder-region text after the last depth-0 `:` (the colon
        # introducing the return type, after any binder groups).
        if _lift_conclusion_is_trivial(binder_region):
            continue
        if not lift_body_uses_pin(binder_region, body):
            continue
        # (f) pin must be Success at pin residual, not model leaf
        if not lift_pin_is_success_at_pin(binder_region):
            continue
        # (f') Isolation-A hyps re-export / product_of_hyps theater
        if lift_is_isolation_a_hyps_reexport(body):
            continue
        # (f'') pin-ctx identity only: `exact hPin` with no congruence transport
        # (special case Success(pin)→Success(pin) is not H(ctx)→Success(ctx))
        if re.match(r"hPin\b", body_snip) or re.match(r"exact\s+hPin\b", body_snip):
            continue
        if re.search(r"\bexact\s+hPin\b", body) and not re.search(
            r"\b(product_success_congr|success_congr|obs(?:ervation)?_eq|"
            r"hyps_pin_obs|lift_via_pin|congr_success)\b",
            body,
            re.I,
        ):
            continue
        # Reject pure-blaster "congruence" bodies: control shows Isolation A residual
        # is proved from hyps alone, so pin is non-essential SMT decoration.
        # Real lift needs a constructive transfer (exact / simpa / apply / cases / …)
        # that depends on the pin hyp — not only `blaster`/`blasterProven`.
        body_core = re.sub(r"\bhave\s+\w+\s*[:=][\s\S]{0,200}?(?=\n\s*(?:have|exact|simpa|apply|blaster|rw|unfold|dsimp|intro|cases|match)\b)", "", body)
        # DEF-G-04: search body_core (have-scaffolding stripped) — a blaster
        # buried in a `have` side goal is still a decorative pin.
        if re.search(r"\bblaster\b|\bblasterProven\b", body_core) and not re.search(
            r"\b(exact|simpa|apply|rw|cases|match|calc|refine|convert)\b", body
        ):
            continue
        return True
    return False


def pin_success_companion_ok(bank_num: str, lift_raw: str) -> bool:
    """If UniversalLift imports PinSpec/PinSpecModel, require companion with pin_success_to_model.

    Anti-incomplete-lift: text-only UL that imports missing PinSpec would otherwise
    count as universalLift without a tracked pin-Success lemma.
    """
    text = strip_lean_comments(lift_raw)
    needs_pinspec = bool(
        re.search(r"import\s+CabolBlaster\.PinSpec\b", text)
        or re.search(r"\bpin_success_to_model\b", text)
    )
    needs_model = bool(re.search(r"import\s+CabolBlaster\.PinSpecModel\b", text))
    if not needs_pinspec and not needs_model:
        return True
    d = deep_pin_dir(bank_num)
    companions: list[Path] = []
    if needs_pinspec:
        companions.append(d / "PinSpec.lean")
    if needs_model:
        companions.append(d / "PinSpecModel.lean")
    # bank-09 may only import PinSpecModel; bank-01..10 hybrid use PinSpec
    found = False
    for p in companions:
        if not p.is_file():
            continue
        body = strip_lean_comments(p.read_text(encoding="utf-8"))
        if re.search(r"theorem\s+\w*pin_success_to_model\b", body):
            # must bind Success(pin) hyp — not model-leaf theater
            if re.search(
                r"hPin\s*:\s*isSuccessful",
                body,
            ) or re.search(r"isSuccessful\s*\([\s\S]{0,200}?DeepPinnedCtx", body):
                found = True
                break
    return found


def residual_fixture_id_for_bank(bank_num: str) -> str | None:
    """Map deep_pin bank number to residual fixture id."""
    for fid, num in DEEP_PIN_BANK.items():
        if num == bank_num and fid in RESIDUAL_IDS:
            return fid
    return None


def _log_honestly_succeeded(log_path: Path) -> bool:
    """True if log ends with Build completed after any earlier failure."""
    if not log_path.is_file():
        return False
    text = log_path.read_text(encoding="utf-8", errors="replace")
    if "Build completed successfully" not in text and "Built CabolBlaster.UniversalLift" not in text:
        return False
    last_ok = max(
        text.rfind("Build completed successfully"),
        text.rfind("Built CabolBlaster.UniversalLift"),
    )
    last_fail = max(
        text.rfind("error: build failed"),
        text.rfind("error: Lean exited with code 1"),
        text.rfind("Build failed"),
    )
    return last_ok > last_fail


def _resolve_artifact(path_str: str) -> Path | None:
    """Resolve an evidence-receipt path (absolute or repo-relative) if it exists."""
    if not path_str:
        return None
    p = Path(path_str)
    if p.is_file():
        return p
    p2 = REPO / path_str
    return p2 if p2.is_file() else None


# ---------------------------------------------------------------------------
# Sealed-evidence classification machinery (freeze v1.1 §1–§3.1).
# ---------------------------------------------------------------------------


def campaign_proof_revision(repo: Path = REPO) -> str | None:
    """The campaign's sealed proof revision, or None when nothing may close.

    Fail-closed: a missing, malformed, or null ``proofRevision`` returns None,
    which classifies every receipt stale (freeze §1: nothing closes).
    """
    path = Path(repo) / CAMPAIGN_LEDGER_RELPATH
    if not path.is_file():
        return None
    try:
        ledger = blaster_provenance.load_bounded_json_file(
            path, purpose="campaign ledger"
        )
    except blaster_provenance.ProvenanceError:
        return None
    if not isinstance(ledger, dict):
        return None
    revision = ledger.get("proofRevision")
    if (
        not isinstance(revision, str)
        or blaster_provenance.HEX_REVISION.fullmatch(revision) is None
    ):
        return None
    return revision


def parse_axiom_listing(text: str) -> tuple[str, list[str]]:
    """Extract (theorem-id, sorted declaration set) from a #print axioms log.

    The frozen live-check log shape (freeze §4) is Lean's
    ``'<Qualified.Id>' depends on axioms: [a, b]`` (or the
    ``does not depend on any axioms`` empty form). Multiple listings must be
    identical; mixed or conflicting listings are rejected.
    """
    listing_re = re.compile(r"'([^']+)'\s+depends on axioms:\s*\[([^\]]*)\]")
    none_re = re.compile(r"'([^']+)'\s+does not depend on any axioms")
    results: list[tuple[str, list[str]]] = []
    for m in listing_re.finditer(text):
        declarations = sorted(
            {part.strip() for part in m.group(2).split(",") if part.strip()}
        )
        results.append((m.group(1), declarations))
    for m in none_re.finditer(text):
        results.append((m.group(1), []))
    if not results:
        raise ValueError("axiom log has no complete 'depends on axioms' listing")
    if len({theorem for theorem, _ in results}) != 1 or len(
        {tuple(declarations) for _, declarations in results}
    ) != 1:
        raise ValueError("axiom log has mixed or conflicting axiom listings")
    return results[0]


def axiom_declaration_set_digest(declarations: list[str]) -> str:
    """Canonical declaration-set digest: sha256 over the sorted set (freeze §4)."""
    return blaster_provenance.sha256_json(sorted(set(declarations)))


def deep_pin_closure_digest(bank_num: str, module_digests: dict[str, str]) -> str:
    """ClosureDigest over exactly the frozen per-bank required set (freeze §3)."""
    required = DEEP_PIN_REQUIRED_MODULES[bank_num]
    return blaster_provenance.sha256_json(
        {module: module_digests[module] for module in required}
    )


def _validate_tool_identity(value: object, field: str = "toolIdentity") -> dict:
    """Shape law for the sealed toolIdentity block (freeze §1)."""
    record = blaster_provenance._expect_keys(
        value, {"runner", "provenance", "generator", "generatorRevision"}, field
    )
    for name in ("runner", "provenance", "generator"):
        entry = blaster_provenance._expect_keys(
            record[name], {"path", "sha256"}, f"{field}.{name}"
        )
        blaster_provenance._validate_bounded_string(
            entry["path"], f"{field}.{name}.path"
        )
        blaster_provenance._validate_hash(entry["sha256"], f"{field}.{name}.sha256")
    revision = blaster_provenance._expect_keys(
        record["generatorRevision"], {"gitRevision", "dirty"},
        f"{field}.generatorRevision",
    )
    git_revision = revision["gitRevision"]
    if (
        not isinstance(git_revision, str)
        or not git_revision
        or len(git_revision.encode("utf-8")) > 64
        or (
            git_revision != "unknown"
            and blaster_provenance.HEX_REVISION.fullmatch(git_revision) is None
        )
    ):
        raise blaster_provenance.ProvenanceError(
            f"malformed provenance stamp: {field}.generatorRevision.gitRevision"
        )
    if type(revision["dirty"]) is not bool:
        raise blaster_provenance.ProvenanceError(
            f"malformed provenance stamp: {field}.generatorRevision.dirty"
        )
    return record


def _repo_relative_path(value: str) -> Path | None:
    if not isinstance(value, str) or not value:
        return None
    path = Path(value)
    if path.is_absolute() or ".." in path.parts:
        return None
    return path


def _tool_identity_live_reason(tool: dict, repo: Path) -> str | None:
    """Live re-hash of runner/provenance always; generator only when present.

    Freeze §1: a recorded path that exists with a differing digest is stale;
    an absent generator path defers to the sealed digest together with the
    proofRevision + clean-tree eligibility check.
    """
    for name in ("runner", "provenance"):
        relative = _repo_relative_path(tool[name]["path"])
        if relative is None:
            return f"toolIdentity.{name} path is not repo-relative"
        path = Path(repo) / relative
        if not path.is_file():
            return f"toolIdentity.{name} file is missing: {tool[name]['path']}"
        if blaster_provenance.sha256_file(path) != tool[name]["sha256"]:
            return f"toolIdentity.{name} digest mismatch (stale receipt)"
    generator = tool["generator"]
    generator_path = Path(generator["path"])
    if not generator_path.is_absolute():
        if ".." in generator_path.parts:
            return "toolIdentity.generator path escapes the repository"
        generator_path = Path(repo) / generator_path
    if generator_path.is_file() and (
        blaster_provenance.sha256_file(generator_path) != generator["sha256"]
    ):
        return "toolIdentity.generator digest mismatch (stale receipt)"
    return None


def _closure_eligibility_reason(tool: dict, repo: Path) -> str | None:
    """Freeze §1 closure eligibility: sealed revision == campaign proofRevision
    AND a clean tree; unknown revision, dirty tree, or null proofRevision
    classifies the receipt stale, never Valid."""
    sealed = tool["generatorRevision"]["gitRevision"]
    proof_revision = campaign_proof_revision(repo)
    if proof_revision is None:
        return "campaign proofRevision is null or unreadable: nothing may close"
    if sealed != proof_revision:
        return f"generatorRevision {sealed} is not the campaign proofRevision"
    if tool["generatorRevision"]["dirty"] is not False:
        return "generatorRevision.dirty is true (dirty tree at stamp time)"
    return None


def _split_stamp(record: dict) -> tuple[dict, dict]:
    """Core-validate a possibly C1-extended stamp; return (core, extensions)."""
    core = {
        key: value for key, value in record.items()
        if key not in STAMP_EXTENSION_KEYS
    }
    blaster_provenance.validate_provenance(core)
    return core, {k: record[k] for k in STAMP_EXTENSION_KEYS if k in record}


def _parse_sealed_log(log_path: Path) -> tuple[dict, dict | None]:
    """Extension-tolerant sealed-log parse (scanner + canonical decode from
    blaster_provenance; core validation happens in _split_stamp)."""
    stamps, completions = blaster_provenance._scan_log_records(log_path)
    if not stamps:
        raise blaster_provenance.ProvenanceError(
            "missing Blaster provenance stamp in proof log"
        )
    if len(stamps) != 1:
        raise blaster_provenance.ProvenanceError(
            "duplicate Blaster provenance stamps in proof log"
        )
    provenance = blaster_provenance._decode_json(
        stamps[0], purpose="Blaster provenance stamp", canonical=True
    )
    if not isinstance(provenance, dict):
        raise blaster_provenance.ProvenanceError(
            "malformed provenance stamp: root is not an object"
        )
    if len(completions) > 1:
        raise blaster_provenance.ProvenanceError(
            "duplicate Blaster proof completions in proof log"
        )
    completion = None
    if completions:
        completion = blaster_provenance._decode_json(
            completions[0], purpose="Blaster proof completion", canonical=True
        )
    return provenance, completion


def _verify_file_record(record: object, repo: Path, field: str) -> None:
    record = blaster_provenance._validate_file_record(record, field)
    path = blaster_provenance._resolve_stored_path(record["path"], repo, f"{field}.path")
    if not path.is_file() or path.is_symlink():
        raise blaster_provenance.ProvenanceError(
            f"sealed file is missing: {field}: {path}"
        )
    if blaster_provenance.sha256_file(path) != record["sha256"]:
        raise blaster_provenance.ProvenanceError(
            f"sealed file hash mismatch: {field}"
        )


def _axiom_check_live_reason(
    axiom: dict, full_provenance: dict, full_completion: dict, repo: Path
) -> str | None:
    """Freeze §2 axiomCheck live validation: log present, declaration-set
    digest match, and theorem-object agreement with sealedCompletion."""
    log_path = Path(repo) / axiom["logPath"]
    if not log_path.is_file():
        return "axiom check log is missing"
    try:
        text = log_path.read_text(encoding="utf-8", errors="strict")
        theorem, declarations = parse_axiom_listing(text)
    except (OSError, UnicodeDecodeError, ValueError) as exc:
        return f"axiom check log is unreadable or incomplete: {exc}"
    if axiom_declaration_set_digest(declarations) != axiom["declarationSetDigest"]:
        return "axiom declaration-set digest mismatch"
    # Theorem-object agreement (freeze §4): the printed qualified id must be
    # the manifest's single product-final leanTheorem, whose fresh object is
    # the sealed completion's theoremObject.
    manifest_record = full_provenance["projectManifest"]
    manifest_path = blaster_provenance._resolve_stored_path(
        manifest_record["path"], repo, "projectManifest.path"
    )
    try:
        manifest = blaster_provenance.load_bounded_json_file(
            manifest_path, purpose="generated manifest"
        )
    except blaster_provenance.ProvenanceError:
        return "generated manifest is unreadable for axiom agreement"
    sources = manifest.get("sourceTheorems") if isinstance(manifest, dict) else None
    if not isinstance(sources, list) or len(sources) != 1:
        return "manifest must declare exactly one product-final sourceTheorems entry"
    lean_theorem = sources[0].get("leanTheorem") if isinstance(sources[0], dict) else None
    if (
        not isinstance(lean_theorem, dict)
        or not isinstance(lean_theorem.get("module"), str)
        or not isinstance(lean_theorem.get("name"), str)
    ):
        return "manifest sourceTheorems entry has no leanTheorem module/name"
    # Top-level declarations (no namespace block): the printed declaration is
    # the bare leanName (freeze §4 amendment, Wave-H smoke finding).
    lean_name = sources[0].get("leanName") if isinstance(sources[0], dict) else None
    expected = lean_name if isinstance(lean_name, str) and lean_name else lean_theorem["name"]
    if theorem != expected:
        return (
            f"axiom log theorem {theorem} disagrees with the sealed theorem "
            f"object ({expected})"
        )
    return None


def _product_targets_reason(core_provenance: dict, core_completion: dict, repo: Path) -> str | None:
    """Freeze §2 extra-target rule (G2 amendment): non-empty, at least one
    ``*.Theorems`` evidence target, and zero UNDECLARED extras — every
    completion target must be manifest-declared. Manifest-declared
    multi-target completions are the pipeline's honest default (the sealer
    already accepts them); declaredness is the soundness-relevant law."""
    targets = core_completion["targets"]
    if not targets:
        return "evidence completion targets must be non-empty"
    if not any(str(t).endswith(".Theorems") for t in targets):
        return (
            "evidence completion targets must include at least one "
            "*.Theorems target"
        )
    manifest_record = core_provenance["projectManifest"]
    manifest_path = blaster_provenance._resolve_stored_path(
        manifest_record["path"], repo, "projectManifest.path"
    )
    try:
        manifest = blaster_provenance.load_bounded_json_file(
            manifest_path, purpose="generated manifest"
        )
    except blaster_provenance.ProvenanceError:
        return "generated manifest is unreadable for target check"
    lean = manifest.get("lean") if isinstance(manifest, dict) else None
    declared = lean.get("buildTargets") if isinstance(lean, dict) else None
    if not isinstance(declared, list):
        return "generated manifest declares no buildTargets"
    for target in targets:
        if target not in declared:
            return f"completion target is not manifest-declared: {target}"
    return None


def _check_recorded_inputs(stamp: dict, repo: Path) -> None:
    """Check portable files from a completed run. Never establishes live eligibility."""
    for key in ("projectManifest", "source"):
        if _repo_relative_path(stamp[key]["path"]) is None:
            raise blaster_provenance.ProvenanceError(f"nonportable {key} path")
        _verify_file_record(stamp[key], repo, key)


def _classify_product_v3(
    receipt: dict, cabol_path: Path, *, repo: Path, recorded: bool = False
) -> ReceiptEvidence:
    """Only full live validation can return Valid. Archive checks return recorded."""
    digest = receipt.get("digest") or receipt.get("logDigest")

    def invalid(reason: str) -> ReceiptEvidence:
        return ReceiptEvidence("invalid-evidence", "sealed-v3", reason, None)

    def stale(reason: str) -> ReceiptEvidence:
        return ReceiptEvidence("stale", "sealed-v3", reason, None)

    wall_clock = receipt.get("wallClockSeconds")
    sealed_digest = receipt.get("sealedProvenanceDigest")
    completion_digest = receipt.get("sealedCompletionDigest")
    log_digest = receipt.get("logDigest")
    axiom = receipt.get("axiomCheck")
    tool = receipt.get("toolIdentity")
    if (
        set(receipt) != PRODUCT_V3_FIELDS
        or receipt.get("result") != "Valid"
        or type(receipt.get("runnerExit")) is not int
        or receipt["runnerExit"] != 0
        or receipt.get("formalMethodsOnly") is not True
        or not isinstance(receipt.get("id"), str)
        or re.fullmatch(r"[a-z0-9][a-z0-9-]{0,127}", receipt["id"]) is None
        or not isinstance(receipt.get("cabol"), str)
        or not receipt["cabol"]
        or ".." in Path(receipt["cabol"]).parts
        or not isinstance(receipt.get("cabolHash"), str)
        or blaster_provenance.HEX_SHA256.fullmatch(receipt["cabolHash"]) is None
        or (
            wall_clock is not None
            and (
                not isinstance(wall_clock, (int, float))
                or isinstance(wall_clock, bool)
                or not math.isfinite(wall_clock)
                or wall_clock < 0
            )
        )
        or not isinstance(receipt.get("recordedAt"), str)
        or re.fullmatch(r"\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}Z", receipt["recordedAt"])
        is None
        or not isinstance(receipt.get("note"), str)
        or len(receipt["note"].encode("utf-8")) > 4096
        or not isinstance(sealed_digest, str)
        or blaster_provenance.HEX_SHA256.fullmatch(sealed_digest) is None
        or not isinstance(completion_digest, str)
        or blaster_provenance.HEX_SHA256.fullmatch(completion_digest) is None
        or not isinstance(log_digest, str)
        or blaster_provenance.HEX_SHA256.fullmatch(log_digest) is None
        or receipt.get("digest") != log_digest
        or receipt.get("theoremRole") != "product-final"
        or not isinstance(axiom, dict)
    ):
        return invalid("missing sealed provenance, tool identity, or axiom check")
    if (
        set(axiom) != {"policyVersion", "logPath", "declarationSetDigest", "outcome"}
        or not isinstance(axiom.get("policyVersion"), str)
        or axiom.get("policyVersion") != AXIOM_POLICY_VERSION
        or not isinstance(axiom.get("logPath"), str)
        or not axiom["logPath"]
        or Path(axiom["logPath"]).is_absolute()
        or ".." in Path(axiom["logPath"]).parts
        or not isinstance(axiom.get("declarationSetDigest"), str)
        or blaster_provenance.HEX_SHA256.fullmatch(axiom["declarationSetDigest"])
        is None
        or not isinstance(axiom.get("outcome"), str)
    ):
        return invalid("malformed axiomCheck block")
    if axiom["outcome"] != "pass":
        # Freeze §2: anything but a passed live axiom check classifies stale,
        # never Valid.
        return stale(f"axiom check outcome is {axiom['outcome']!r}, not pass")
    try:
        _validate_tool_identity(tool)
    except blaster_provenance.ProvenanceError as exc:
        return invalid(f"malformed toolIdentity: {exc}")
    if receipt["toolIdentityDigest"] != blaster_provenance.sha256_json(tool):
        return invalid("toolIdentityDigest mismatch")

    log_path = _receipt_log_path(receipt, repo)
    if log_path is None:
        return invalid("missing proof log path")
    try:
        # G2 P3-1: the sealed logDigest is re-verified live (mirror of the UL
        # path) so an appended/rewritten log demotes even when its stamp and
        # completion records still parse.
        if blaster_provenance.sha256_bounded_file(
            log_path,
            max_bytes=blaster_provenance.MAX_LOG_BYTES,
            purpose="product proof log",
        ) != receipt["logDigest"]:
            return stale("product proof log digest mismatch")
        if blaster_provenance.sha256_json(receipt["sealedProvenance"]) != sealed_digest:
            raise blaster_provenance.ProvenanceError("sealed provenance digest mismatch")
        if blaster_provenance.sha256_json(receipt["sealedCompletion"]) != completion_digest:
            raise blaster_provenance.ProvenanceError("sealed completion digest mismatch")
        full_provenance, full_completion = _parse_sealed_log(log_path)
        if full_provenance != receipt["sealedProvenance"]:
            raise blaster_provenance.ProvenanceError(
                "proof log stamp differs from sealed provenance"
            )
        if full_completion is None or full_completion != receipt["sealedCompletion"]:
            raise blaster_provenance.ProvenanceError(
                "proof log completion differs from sealed completion"
            )
        core_provenance, _ = _split_stamp(full_provenance)
        core_completion = {
            key: value for key, value in full_completion.items()
            if key not in COMPLETION_EXTENSION_KEYS
        }
        stamp_tool = full_provenance.get("toolIdentity")
        if stamp_tool is not None and stamp_tool != tool:
            raise blaster_provenance.ProvenanceError(
                "stamp toolIdentity differs from the sealed receipt copy"
            )
        completion_tool_digest = full_completion.get("toolIdentityDigest")
        if completion_tool_digest is not None and (
            completion_tool_digest != receipt["toolIdentityDigest"]
        ):
            raise blaster_provenance.ProvenanceError(
                "completion toolIdentityDigest differs from the sealed receipt copy"
            )
        if recorded:
            _check_recorded_inputs(core_provenance, repo)
        else:
            blaster_provenance.verify_live_provenance(core_provenance, repo=repo)
        blaster_provenance.validate_completion(core_completion)
        if full_completion["provenanceDigest"] != blaster_provenance.sha256_json(
            full_provenance
        ):
            raise blaster_provenance.ProvenanceError(
                "completion provenance digest mismatch"
            )
        if full_completion["proofToolDigest"] != blaster_provenance.proof_tool_digest(
            full_provenance["proofTool"]
        ):
            raise blaster_provenance.ProvenanceError(
                "completion proof tool identity mismatch"
            )
        if not recorded:
            _verify_file_record(
                full_completion["theoremObject"], repo, "completion.theoremObject"
            )
        stamped_path = Path(core_provenance["source"]["path"])
        if not stamped_path.is_absolute():
            stamped_path = repo / stamped_path
        if stamped_path.resolve() != Path(cabol_path).resolve():
            raise blaster_provenance.ProvenanceError(
                "sealed provenance source path mismatch"
            )
        if receipt["cabolHash"] != core_provenance["source"]["sha256"]:
            raise blaster_provenance.ProvenanceError(
                "top-level source hash differs from sealed provenance"
            )
    except (OSError, blaster_provenance.ProvenanceError) as exc:
        return stale(str(exc))

    reason = _tool_identity_live_reason(tool, repo)
    if reason:
        return stale(reason)
    reason = _closure_eligibility_reason(tool, repo)
    if reason:
        return stale(reason)
    reason = _axiom_check_live_reason(axiom, full_provenance, full_completion, repo)
    if reason:
        return stale(reason)
    reason = _product_targets_reason(core_provenance, core_completion, repo)
    if reason:
        return stale(reason)
    return ReceiptEvidence("recorded" if recorded else "Valid", "sealed-v3", None, digest)


class ULReceiptClassification(NamedTuple):
    """Outcome of live-validating one `<id>-universallift.json` receipt.

    classification: none | legacy-unsealed | eligible | stale | invalid.
    Only `eligible` (a fully sealed universallift-rebuild-v2 receipt) can
    support product closure; digest-only receipts never close a row.
    """

    classification: str
    eligible: bool
    reason: str | None
    receipt: dict | None


def _mapped_cabol_path(fixture_id: str, repo: Path) -> Path | None:
    try:
        rows = load_mappings()
    except SystemExit:
        return None
    for row in rows:
        if row["id"] == fixture_id:
            return Path(repo) / row["cabol"]
    return None


def _ul_completion_shape_reason(completion: object) -> str | None:
    if not isinstance(completion, dict):
        return "UL completion is not an object"
    if set(completion) not in (
        COMPLETION_CORE_FIELDS,
        COMPLETION_CORE_FIELDS | {"toolIdentityDigest"},
    ):
        return "UL completion field set mismatch"
    if (
        completion["schema"] != blaster_provenance.COMPLETION_SCHEMA
        or completion["phase"] != "terminal-proof"
        or completion["outcome"] != "Valid"
        or type(completion["runnerExit"]) is not int
        or completion["runnerExit"] != 0
        or completion["evidenceEligible"] is not True
        or completion["toolMode"] != "nix-flake"
    ):
        return "malformed UL completion outcome"
    for field in ("proofToolDigest", "provenanceDigest"):
        if (
            not isinstance(completion[field], str)
            or blaster_provenance.HEX_SHA256.fullmatch(completion[field]) is None
        ):
            return f"malformed UL completion {field}"
    if completion["targets"] != [UNIVERSAL_LIFT_TARGET]:
        return "UL completion targets must be exactly [CabolBlaster.UniversalLift]"
    try:
        blaster_provenance._validate_file_record(
            completion["theoremObject"], "completion.theoremObject"
        )
    except blaster_provenance.ProvenanceError as exc:
        return f"malformed UL completion theoremObject: {exc}"
    return None


def _deep_pin_live_reason(deep_pin: object, bank_num: str, repo: Path) -> str | None:
    """Re-verify the stamp's deepPin closure live (freeze §3.1): every sealed
    module digest re-hashed against the committed tree, the frozen required
    set fully covered, and the closureDigest covering exactly that set."""
    if not isinstance(deep_pin, dict) or set(deep_pin) != {
        "bank", "moduleDigests", "closureDigest"
    }:
        return "stamp deepPin section malformed"
    if deep_pin["bank"] != bank_num:
        return (
            f"stamp deepPin bank {deep_pin['bank']!r} != fixture bank {bank_num!r}"
        )
    module_digests = deep_pin["moduleDigests"]
    if not isinstance(module_digests, dict) or not module_digests:
        return "stamp deepPin moduleDigests malformed"
    tree = Path(repo) / f"test/blaster_bank{bank_num}_deep_pin"
    for name, digest in module_digests.items():
        if not isinstance(name, str) or re.fullmatch(r"[A-Za-z0-9_]+", name) is None:
            return "stamp deepPin module name malformed"
        if (
            not isinstance(digest, str)
            or blaster_provenance.HEX_SHA256.fullmatch(digest) is None
        ):
            return f"stamp deepPin digest malformed for {name}"
        path = tree / f"{name}.lean"
        if not path.is_file():
            return f"sealed deep-pin module missing from the committed tree: {name}.lean"
        if blaster_provenance.sha256_file(path) != digest:
            return f"sealed deep-pin module digest mismatch: {name}.lean"
    required = DEEP_PIN_REQUIRED_MODULES.get(bank_num)
    if required is None:
        return f"no frozen required deep-pin module set for bank {bank_num}"
    missing = sorted(module for module in required if module not in module_digests)
    if missing:
        return (
            "required deep-pin modules missing from the sealed closure: "
            + ", ".join(missing)
        )
    if deep_pin["closureDigest"] != deep_pin_closure_digest(bank_num, module_digests):
        return "stamp deepPin closureDigest does not cover the frozen required set"
    return None


def _validate_ul_v2_receipt(
    receipt: dict, fixture_id: str, bank_num: str, cabol_path: Path | None, repo: Path,
    *, recorded: bool = False,
) -> tuple[str | None, str | None]:
    """Return (classification, reason); (None, None) means eligible."""
    def invalid(reason: str) -> tuple[str | None, str | None]:
        return ("invalid", reason)

    def stale(reason: str) -> tuple[str | None, str | None]:
        return ("stale", reason)

    if set(receipt) != UL_V2_FIELDS:
        return invalid("UL v2 receipt field set mismatch")
    if receipt["id"] != fixture_id:
        return invalid("UL receipt id mismatch")
    if receipt["theoremRole"] != "universal-lift":
        return invalid("UL receipt theoremRole must be universal-lift")
    if receipt["formalMethodsOnly"] is not True:
        return invalid("UL receipt must be formalMethodsOnly")
    if receipt["commandTarget"] != UNIVERSAL_LIFT_TARGET:
        return invalid("UL commandTarget must be CabolBlaster.UniversalLift")
    if (
        not isinstance(receipt["recordedAt"], str)
        or re.fullmatch(r"\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}Z", receipt["recordedAt"])
        is None
    ):
        return invalid("UL recordedAt malformed")
    for field in ("cabolHash", "logDigest", "deepPinClosure"):
        value = receipt[field]
        if (
            not isinstance(value, str)
            or blaster_provenance.HEX_SHA256.fullmatch(value) is None
        ):
            return invalid(f"UL {field} malformed")
    tool = receipt["toolIdentity"]
    try:
        _validate_tool_identity(tool)
    except blaster_provenance.ProvenanceError as exc:
        return invalid(f"UL toolIdentity malformed: {exc}")
    # Freeze §3: the UL receipt binds its toolIdentity through the terminal
    # completion's toolIdentityDigest (the receipt itself carries no digest
    # field) and — post-C1 — through verbatim stamp equality below.
    completion = receipt["completion"]
    reason = _ul_completion_shape_reason(completion)
    if reason:
        return invalid(reason)

    log_path = _receipt_log_path(receipt, repo)
    if log_path is None:
        return invalid("UL receipt log path malformed")
    try:
        if blaster_provenance.sha256_bounded_file(
            log_path,
            max_bytes=blaster_provenance.MAX_LOG_BYTES,
            purpose="UL proof log",
        ) != receipt["logDigest"]:
            return stale("UL proof log digest mismatch")
        full_provenance, full_completion = _parse_sealed_log(log_path)
        core_provenance, extensions = _split_stamp(full_provenance)
        deep_pin = extensions.get("deepPin")
        if not isinstance(deep_pin, dict):
            return stale("UL log stamp lacks the sealed deepPin closure section")
        if receipt["generatedInputs"] != {
            "manifest": full_provenance["projectManifest"],
            "leanSources": full_provenance["leanSources"],
        }:
            return stale("UL generatedInputs differ from the sealed stamp")
        if receipt["buildInputs"] != full_provenance["buildInputs"]:
            return stale("UL buildInputs differ from the sealed stamp")
        if receipt["dependencies"] != full_provenance["dependencies"]:
            return stale("UL dependencies differ from the sealed stamp")
        if receipt["proofTool"] != full_provenance["proofTool"]:
            return stale("UL proofTool differs from the sealed stamp")
        stamp_tool = full_provenance.get("toolIdentity")
        if stamp_tool is not None and stamp_tool != tool:
            return stale("UL stamp toolIdentity differs from the sealed receipt copy")
        if receipt["deepPinClosure"] != deep_pin.get("closureDigest"):
            return stale("UL deepPinClosure differs from the stamp closureDigest")
        if full_completion != completion:
            return stale("UL log completion differs from the sealed receipt completion")
        if completion["provenanceDigest"] != blaster_provenance.sha256_json(
            full_provenance
        ):
            return stale("UL completion provenance digest mismatch")
        if completion["proofToolDigest"] != blaster_provenance.proof_tool_digest(
            full_provenance["proofTool"]
        ):
            return stale("UL completion proof tool identity mismatch")
        completion_tool_digest = completion.get("toolIdentityDigest")
        if completion_tool_digest is not None and (
            completion_tool_digest != blaster_provenance.sha256_json(tool)
        ):
            return stale(
                "UL completion toolIdentityDigest differs from the receipt "
                "toolIdentity"
            )
        if recorded:
            _check_recorded_inputs(core_provenance, repo)
        else:
            blaster_provenance.verify_live_provenance(core_provenance, repo=repo)
        # G2 P3-2: mirror the product path's cabolHash↔stamp-source cross-check
        # — the receipt's top-level source hash must equal the hash sealed in
        # the stamp, not merely the live file.
        if receipt["cabolHash"] != core_provenance["source"]["sha256"]:
            return stale("UL cabolHash differs from the sealed stamp source hash")
        if isinstance(cabol_path, Path):
            if (
                blaster_provenance.sha256_file(cabol_path) != receipt["cabolHash"]
            ):
                return stale("UL cabolHash differs from the live CABOL source")
        else:
            return stale("cannot resolve the fixture CABOL source")
        reason = _ul_theorem_object_reason(receipt, completion, repo, live=not recorded)
        if reason:
            return stale(reason)
    except (OSError, blaster_provenance.ProvenanceError) as exc:
        return stale(str(exc))
    reason = _deep_pin_live_reason(deep_pin, bank_num, repo)
    if reason:
        return stale(reason)
    reason = _tool_identity_live_reason(tool, repo)
    if reason:
        return stale(reason)
    reason = _closure_eligibility_reason(tool, repo)
    if reason:
        return stale(reason)
    return ("recorded", None) if recorded else (None, None)


def _ul_theorem_object_reason(
    receipt: dict, completion: dict, repo: Path, *, live: bool = True
) -> str | None:
    recorded = receipt["theoremObject"]
    if isinstance(recorded, str):
        if (
            blaster_provenance.HEX_SHA256.fullmatch(recorded) is None
            or recorded != completion["theoremObject"]["sha256"]
        ):
            return "UL theoremObject digest differs from the completion's fresh object"
    elif recorded != completion["theoremObject"]:
        return "UL theoremObject differs from the completion record"
    if live:
        _verify_file_record(
            completion["theoremObject"], repo, "UL completion.theoremObject"
        )
    return None


def classify_universal_lift_receipt(
    fixture_id: str,
    *,
    cabol_path: Path | None = None,
    repo: Path = REPO,
    receipt: dict | None = None,
) -> ULReceiptClassification:
    """Live-classify one `<id>-universallift.json` receipt (freeze §3/§3.1).

    Legacy digest-only receipts (including the Bank-09 trusted-digest-only
    lock) classify ``legacy-unsealed`` and are never eligible; only a fully
    sealed universallift-rebuild-v2 receipt that passes every live check is.
    """
    bank_num = DEEP_PIN_BANK.get(fixture_id)
    if bank_num is None:
        return ULReceiptClassification("invalid", False, "unknown UL fixture id", None)
    if cabol_path is None:
        cabol_path = _mapped_cabol_path(fixture_id, repo)
    if receipt is None:
        path = Path(repo) / "test" / "blaster_evidence" / (
            f"{fixture_id}-universallift.json"
        )
        if not path.is_file():
            return ULReceiptClassification("none", False, "no UL receipt", None)
        try:
            receipt = blaster_provenance.load_bounded_json_file(
                path, purpose=f"UL receipt {path.name}"
            )
        except blaster_provenance.ProvenanceError as exc:
            return ULReceiptClassification("invalid", False, str(exc), None)
    if not isinstance(receipt, dict):
        return ULReceiptClassification(
            "invalid", False, "UL receipt root is not an object", receipt
        )
    if receipt.get("schemaVersion") is None:
        return ULReceiptClassification(
            "legacy-unsealed",
            False,
            "digest-only UL receipt (never product-closes)",
            receipt,
        )
    if (
        type(receipt.get("schemaVersion")) is not int
        or receipt["schemaVersion"] != 2
        or receipt.get("evidenceFormat") != "universallift-rebuild-v2"
    ):
        return ULReceiptClassification(
            "invalid", False, "unsupported UL receipt schema", receipt
        )
    classification, reason = _validate_ul_v2_receipt(
        receipt, fixture_id, bank_num, cabol_path, Path(repo)
    )
    if classification is not None:
        return ULReceiptClassification(classification, False, reason, receipt)
    return ULReceiptClassification("eligible", True, None, receipt)


def universal_lift_receipt_sealed_eligible(
    fixture_id: str,
    *,
    cabol_path: Path | None = None,
    repo: Path = REPO,
    receipt: dict | None = None,
) -> bool:
    """True iff the fixture's UL receipt is a fully sealed v2 eligible receipt."""
    state = classify_universal_lift_receipt(
        fixture_id, cabol_path=cabol_path, repo=repo, receipt=receipt
    )
    return state.eligible


def recorded_lift_ok(fid: str, receipt: dict) -> bool:
    # The archive can attest a historical build, never a live proof. If the
    # local build exists, require the full live classifier (including rehash).
    if receipt.get("schemaVersion") != 2 or receipt.get("evidenceFormat") != "universallift-rebuild-v2":
        return False
    if _repo_relative_path(receipt.get("logPath")) is None:
        return False
    result, _ = _validate_ul_v2_receipt(
        receipt, fid, DEEP_PIN_BANK[fid], _mapped_cabol_path(fid, REPO), REPO, recorded=True
    )
    if result != "recorded":
        return False
    return not (REPO / receipt["generatedInputs"]["manifest"]["path"]).parent.joinpath(".lake").exists()


def universal_lift_build_receipt_ok(bank_num: str) -> bool:
    """Residual lifts require a recorded successful UniversalLift lake build.

    Text-only UniversalLift.lean that fails typecheck must not product-close.
    Receipt: test/blaster_evidence/<fixture-id>-universallift.json with
    result Build completed (or Valid) and oleanPresent true when present.

    Durability (U2): UL oleans/logs live in gitignored SCRATCH workdirs (~2GB)
    that are cleaned up after a build session. The receipt is therefore trusted
    via recorded CONTENT HASHES when the ephemeral artifact is absent, and only
    verified live when the file is present. Anti-theater is preserved: a receipt
    only validates if it records result=Build completed, oleanPresent=true, and
    a logDigest (and oleanSha256 when claimed). No theatrical lift (vacuous /
    model-leaf / unused-pin / pure-blaster) ever produced such a receipt, so
    content-hash trust cannot reopen a closed anti-fake-close hole.

    Freeze §3: only a fully sealed universallift-rebuild-v2 receipt is
    product-eligible; the legacy digest-only shape keeps its historical
    content-anchor role for the universalLift flag but can never close a row
    (classify_row gates residual closure on
    universal_lift_receipt_sealed_eligible).
    """
    fid = residual_fixture_id_for_bank(bank_num)
    if fid is None:
        return True  # non-residual deep pins not gated here
    state = classify_universal_lift_receipt(fid)
    if state.classification == "eligible":
        return True
    if state.classification == "stale" and state.receipt:
        return recorded_lift_ok(fid, state.receipt)
    if state.classification == "legacy-unsealed":
        return _legacy_universal_lift_receipt_ok(fid)
    return False


def _legacy_universal_lift_receipt_ok(fid: str) -> bool:
    """Content-anchor trust for the legacy digest-only UL receipt shape."""
    if fid is None:
        return True  # non-residual deep pins not gated here
    path = EVIDENCE_DIR / f"{fid}-universallift.json"
    if not path.is_file():
        return False
    try:
        rec = json.loads(path.read_text(encoding="utf-8"))
    except json.JSONDecodeError:
        return False
    result = str(rec.get("result") or "")
    if result not in ("Build completed", "Valid", "Built"):
        return False
    if rec.get("oleanPresent") is False:
        return False

    # Dishonest log guard: if the log is still present, it must honestly succeed
    # and (when a digest is recorded) match it. If it has been cleaned up, the
    # recorded logDigest carries the proof of the original honest log.
    log_path = rec.get("logPath")
    log_digest = rec.get("logDigest")
    lp = _resolve_artifact(log_path) if log_path else None
    if lp is not None:
        if not _log_honestly_succeeded(lp):
            return False
        if log_digest and sha256_file(lp) != log_digest:
            return False

    # Olean guard: live-verify + hash-check when present; trust recorded digest
    # when the ephemeral olean has been cleaned up.
    olean = rec.get("olean")
    olean_sha = rec.get("oleanSha256")
    op = _resolve_artifact(olean) if olean else None
    if op is not None:
        if olean_sha and sha256_file(op) != olean_sha:
            return False
        return True  # live olean present and matches (or no sha recorded)
    # Ephemeral olean absent (SCRATCH cleaned): require recorded content anchor.
    if olean_sha or log_digest:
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
    - if lift imports PinSpec/PinSpecModel or calls pin_success_to_model, a
      companion PinSpec*.lean with theorem pin_success_to_model must exist in
      the same deep_pin tree (productized pin-Success measurement)
    - residual banks: recorded successful CabolBlaster.UniversalLift lake build
      receipt under test/blaster_evidence/<id>-universallift.json
    """
    d = deep_pin_dir(bank_num)
    for name in ("Lift.lean", "Refinement.lean", "UniversalLift.lean"):
        p = d / name
        if not p.is_file():
            continue
        raw = p.read_text(encoding="utf-8")
        if not analyze_lift_source(raw):
            continue
        if not pin_success_companion_ok(bank_num, raw):
            continue
        if not universal_lift_build_receipt_ok(bank_num):
            continue
        return True
    return False


def load_receipt(fixture_id: str) -> dict | None:
    path = EVIDENCE_DIR / f"{fixture_id}.json"
    if not path.is_file():
        return None
    try:
        receipt = blaster_provenance.load_bounded_json_file(
            path, purpose=f"evidence receipt {path.name}"
        )
        if not isinstance(receipt, dict):
            raise blaster_provenance.ProvenanceError("receipt root is not an object")
        return receipt
    except blaster_provenance.ProvenanceError as e:
        die(f"bad receipt {path}: {e}")


class ReceiptEvidence(NamedTuple):
    result: str
    evidence_format: str
    reason: str | None
    digest: str | None


def _receipt_log_path(receipt: dict, repo: Path) -> Path | None:
    value = receipt.get("logPath")
    if not isinstance(value, str) or not value:
        return None
    path = Path(value)
    if not path.is_absolute() and ".." in path.parts:
        return None
    return path if path.is_absolute() else repo / path


def classify_receipt_evidence(
    receipt: dict, cabol_path: Path, *, repo: Path = REPO
) -> ReceiptEvidence:
    """Classify one receipt without trusting its mutable top-level source hash.

    Legacy receipts remain historical digest records. They cannot become current
    merely because somebody refreshes their top-level ``cabolHash``. Sealed
    receipts derive freshness from the source hash sealed into the one
    post-generation log stamp: only proof-run-v3 (freeze §2, with live
    toolIdentity re-hash, closure eligibility, and axiom check) can classify
    Valid; v2 classifies unsupported-evidence and never closes.
    """
    result = receipt.get("result", "not-run")
    digest = receipt.get("digest") or receipt.get("logDigest")
    if receipt.get("schemaVersion") is None:
        current_hash = file_hash_if(cabol_path)
        claimed_hash = receipt.get("cabolHash")
        if claimed_hash and current_hash and claimed_hash != current_hash:
            return ReceiptEvidence(
                "stale",
                "legacy-unsealed",
                "legacy-unsealed receipt: source hash mismatch",
                digest,
            )
        return ReceiptEvidence(
            "legacy-unsealed",
            "legacy-unsealed",
            "legacy receipt has no sealed proof-run provenance",
            digest,
        )

    schema_version = receipt.get("schemaVersion")
    if type(schema_version) is not int:
        return ReceiptEvidence(
            "invalid-evidence", "unsupported", "unsupported receipt schema", None
        )
    if schema_version == 2 and receipt.get("evidenceFormat") == "proof-run-v2":
        # Freeze §2: v2 receipts are a forward-compatible floor; they never
        # close (no v2 receipt exists in the tree today).
        return ReceiptEvidence(
            "unsupported-evidence",
            "proof-run-v2",
            "v2 proof-run receipts classify unsupported-evidence "
            "(superseded by proof-run-v3)",
            None,
        )
    if schema_version == 3 and receipt.get("evidenceFormat") == "proof-run-v3":
        return _classify_product_v3(receipt, cabol_path, repo=repo)
    return ReceiptEvidence(
        "invalid-evidence", "unsupported", "unsupported receipt schema", None
    )


def file_hash_if(path: Path) -> str | None:
    return sha256_file(path) if path.is_file() else None


def classify_row(meta: dict) -> dict:
    fid = meta["id"]
    cabol_path = REPO / meta["cabol"]
    cabol_hash = file_hash_if(cabol_path)

    product_path = "refinement" if fid in RESIDUAL_IDS else "direct"
    if fid not in RESIDUAL_IDS and fid not in DIRECT_IDS:
        die(f"fixture {fid} not in residual or direct sets")

    # bugInResidual: declared localization grade (R4 honesty field). Sourced from
    # the audited hyp-vs-residual census, not re-derived from REJECT count.
    if fid not in BUG_IN_RESIDUAL:
        die(f"fixture {fid} missing bugInResidual declaration")
    bug_in_residual = BUG_IN_RESIDUAL[fid]
    if bug_in_residual not in ("yes", "partial", "no"):
        die(f"fixture {fid} bad bugInResidual value {bug_in_residual!r}")

    vacuous = False
    universal_lift = False
    pin_hash = None
    pin_direction = "none"
    ul_receipt_state = None
    pure_accept = is_pure_accept_residual(cabol_path)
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
            "PinSpec.lean",
            "PinSpecModel.lean",
            "PinSpecNeg.lean",
        ):
            p = d / n
            if p.is_file():
                parts.append(sha256_file(p))
        pin_hash = sha256_text("|".join(parts)) if parts else None
        vacuous = detect_model_vacuous(bank_num)
        universal_lift = detect_universal_lift(bank_num)
        pin_direction = pin_spec_direction(bank_num)
        # Freeze §3: residual product closure additionally requires a fully
        # sealed universallift-rebuild-v2 receipt; digest-only receipts never
        # close a row (Bank-09 included).
        ul_receipt_state = classify_universal_lift_receipt(fid)
    ul_receipt_sealed = bool(ul_receipt_state and ul_receipt_state.eligible)

    # Residual reject count (renamed from procedureRejectCount; same value):
    # CEK residual strength proxy, NOT the subjective writeup grade.
    residual_reject = procedure_reject_count(cabol_path) if cabol_path.is_file() else 0
    residual_fidelity = residual_fidelity_grade(residual_reject)

    receipt = load_receipt(fid)
    result = "not-run"
    wall = None
    evidence_digest = None
    evidence_reason = None
    evidence_format = "none"
    if receipt:
        wall = receipt.get("wallClockSeconds")
        classified = classify_receipt_evidence(receipt, cabol_path)
        result = classified.result
        evidence_digest = classified.digest
        evidence_reason = classified.reason
        evidence_format = classified.evidence_format

    # Derive productClosed.
    # productPath alone now carries direct|refinement; the old overloaded
    # `fidelity` quality states (narrow/vacuous/gutted) are not product-path
    # values and surface via status/openReasons instead.
    product_closed = False
    reasons: list[str] = []
    if evidence_reason:
        reasons.append(evidence_reason)
    if pure_accept_blocks:
        reasons.append("pure ACCEPT residual (0 REJECT in PROCEDURE)")
    if product_path == "direct":
        if (
            not pure_accept_blocks
            and result == "Valid"
            and evidence_digest
        ):
            product_closed = True
        else:
            if result != "Valid":
                reasons.append(f"result={result}")
            if not evidence_digest:
                reasons.append("no evidence digest")
            if pure_accept_blocks:
                pass  # already recorded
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
        ):
            if ul_receipt_sealed:
                product_closed = True
            else:
                reasons.append(
                    "universal lift receipt not sealed-eligible "
                    f"({ul_receipt_state.classification if ul_receipt_state else 'none'})"
                )

    status = "product-closed" if product_closed else (
        "placeholder" if vacuous else (
            "gutted" if pure_accept_blocks else (
                "pattern-closed" if bank_num and pin_hash else "unverified"
            )
        )
    )

    row = {
        "id": fid,
        "cabol": meta["cabol"],
        "cabolHash": cabol_hash,
        "productPath": product_path,
        "result": result,
        "productClosed": product_closed,
        "status": status,
        "universalLift": universal_lift,
        "vacuousModel": vacuous,
        "pureAcceptResidual": pure_accept,
        "residualRejectCount": residual_reject,
        "residualFidelity": residual_fidelity,
        "bugInResidual": bug_in_residual,
        "pinSpecDirection": pin_direction,
        "pinHash": pin_hash,
        "wallClockSeconds": wall,
        "evidenceDigest": evidence_digest,
        "evidenceFormat": evidence_format,
        "universalLiftReceipt": (
            ul_receipt_state.classification if ul_receipt_state else None
        ),
        "openReasons": reasons,
    }
    if fid == "bank-09-twin-bank":
        row.update(BANK09_ARCHITECTURE_LOCK)
    return row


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
                "productPath direct|refinement",
                "residual path requires universal_lift",
                "non-vacuous model",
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
        "Only the rows marked product-closed count toward the current total.",
        "The registry lists direct proofs and refinement proofs separately.",
        "",
        "`productPath` (direct|refinement) replaced the overloaded `fidelity` field",
        "(exact→direct, lifted→refinement). `residualRejectCount` is the CEK residual",
        "REJECT strength proxy (renamed from procedureRejectCount; same value);",
        "`residualFidelity` (none/thin/moderate/strong) is a machine reject-count grade,",
        "NOT the subjective High/Medium/Low writeup grade in",
        "`lode/BLASTER_CORPUS_WRITEUP.md`. `bugInResidual` (yes/partial/no) is the",
        "declared attack-localization grade from `lode/BLASTER_HYP_RESIDUAL.md`",
        "(where the exploit is actually enforced): hybrid residual banks 01/04/05/07/08",
        "are **partial** — their residual CEK does not fully re-check owner/forge/",
        "config/token-escape semantics; those live mainly in theorem hyps (R4 label).",
        "`pinSpecDirection` (both|reverse-only|forward-only|none) is the declared",
        "PinSpec transport direction set: `both` for hybrid banks, `reverse-only`",
        "for bank-10 (forward is Falsified by proof; counterexample recorded in",
        "`test/blaster_evidence/bank-10-transfer-pinspec-falsified.json`) and bank-09.",
        "Bank-09 is architecture-locked as `freeLeafStatus=hard-deferred-by-proof`",
        "and `universalLiftRebuild=trusted-digest-only`: its committed free-leaf/UL",
        "evidence is research provenance; not a product path — product closure",
        "requires the fully sealed universallift-rebuild-v2 receipt like every",
        "residual bank.",
        "",
        "| ID | path | residualReject | residualFidelity | bugInResidual | pinSpecDir | result | productClosed | status |",
        "|----|------|----------------|------------------|---------------|------------|--------|---------------|--------|",
    ]
    for r in reg["fixtures"]:
        lines.append(
            f"| `{r['id']}` | {r['productPath']} | {r['residualRejectCount']} | "
            f"{r['residualFidelity']} | {r['bugInResidual']} | {r.get('pinSpecDirection', 'none')} | {r['result']} | "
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
    lines.append("## Residual strength (REJECT-count proxy)")
    lines.append("")
    lines.append(
        "`residualFidelity` bands: none=0, thin=1–3, moderate=4–7, strong≥8. "
        "This is a coarse REJECT-count signal, not the per-contract subjective "
        "grade in `BLASTER_CORPUS_WRITEUP.md`."
    )
    lines.append("")
    bands: dict[str, list[str]] = {}
    for r in reg["fixtures"]:
        bands.setdefault(r["residualFidelity"], []).append(
            f"{r['id']} ({r['residualRejectCount']})"
        )
    for grade in ("strong", "moderate", "thin", "none"):
        if grade in bands:
            lines.append(f"- **{grade}**: {', '.join(bands[grade])}")
    lines.append("")
    return "\n".join(lines) + "\n"


def atomic_write_text(path: Path, text: str) -> None:
    """R2: write via a unique same-directory temp file + os.replace,
    so a crash mid-write never leaves a torn BLASTER_STATUS."""
    path.parent.mkdir(parents=True, exist_ok=True)
    fd, tmp_name = tempfile.mkstemp(
        dir=str(path.parent), prefix=path.name + ".", suffix=".tmp"
    )
    try:
        with os.fdopen(fd, "w", encoding="utf-8") as tmp:
            tmp.write(text)
            tmp.flush()
            os.fsync(tmp.fileno())
        os.replace(tmp_name, path)
    except BaseException:
        try:
            os.unlink(tmp_name)
        except OSError:
            pass
        raise


def write_registry(reg: dict) -> None:
    atomic_write_text(STATUS_JSON, json.dumps(reg, indent=2) + "\n")
    atomic_write_text(STATUS_MD, render_md(reg))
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

    # Positive control: Success(pin) → Success(ctx) via constructive congruence
    realish = (
        base_imports
        + "def bank09_deep_residual (ctx : ScriptContext) : Prop := isSuccessful (pin.prop ctx)\n"
        + "theorem bank09_pinned_to_original\n"
        + "    (ctx : ScriptContext)\n"
        + "    (h : hyps ctx)\n"
        + "    (hPin : isSuccessful (applied.prop (bank09DeepPinnedCtx (leaves ctx) ctx))) :\n"
        + "    isSuccessful (applied.prop ctx) := by\n"
        + "  exact product_success_congr (hyps_pin_obs_eq h) hPin\n"
    )
    if not analyze_lift_source(realish):
        die("positive control: pin-Success transport must count as universal_lift")
    print("ok: accept non-theatrical pin-Success transport (positive control)")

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

    # (f) Isolation-A model-leaf theater (skeptic 2026-08-05): hPin : model_of_ctx;
    # rebuild source hyps; exact product_of_hyps — pin non-essential (hyps imply model).
    fake_f = (
        base_imports
        + "def bank01_model_of_ctx (ctx : ScriptContext) : Prop := 0 ≤ bal ctx\n"
        + "theorem bank01_source_combine (ctx : ScriptContext) (hs : src ctx)\n"
        + "    (hPin : bank01_model_of_ctx ctx) : src ctx := by exact hs\n"
        + "theorem bank01_product_of_hyps (ctx : ScriptContext) (h : hyps ctx) :\n"
        + "    isSuccessful (applied.prop ctx) := by exact product_thm ctx h\n"
        + "theorem bank01_pinned_to_original\n"
        + "    (ctx : ScriptContext)\n"
        + "    (h : hyps ctx)\n"
        + "    (hPin : bank01_model_of_ctx ctx) :\n"
        + "    isSuccessful (applied.prop ctx) := by\n"
        + "  have hs := source_hyps ctx h\n"
        + "  have hs' := bank01_source_combine ctx hs hPin\n"
        + "  exact bank01_product_of_hyps ctx (And.intro (valid ctx h) hs')\n"
    )
    if analyze_lift_source(fake_f):
        die("theatrical (f): model-leaf + product_of_hyps must not count as universal_lift")
    print("ok: reject fake lift (f) model-leaf Isolation-A re-export")

    # Live residual Lift.lean files must not pass if they are model-leaf theater
    for num in ("01", "04", "05", "07", "08", "09", "10"):
        p = deep_pin_dir(num) / "Lift.lean"
        if not p.is_file():
            continue
        raw = p.read_text(encoding="utf-8")
        if "model_of_ctx" in raw and "product_of_hyps" in raw:
            if analyze_lift_source(raw):
                die(
                    f"theatrical (f-live): {p.relative_to(REPO)} model-leaf+product_of_hyps "
                    "still counts as universal_lift"
                )
    print("ok: reject live residual model-leaf Lift.lean theater when present")

    # Docstring/comment alone must not pass
    doc_only = (
        base_imports
        + "/-!\n theorem bank09_pinned_to_original is OPEN\n-/\n"
        + "-- theorem bank09_pinned_to_original ...\n"
    )
    if analyze_lift_source(doc_only):
        die("docstring/comment must not count as universal_lift")
    print("ok: reject docstring-only lift claim")


def _fixture_honest_ul_receipt(repo, receipt: dict) -> dict:
    """``fresh_ul_receipt`` with the stamp source re-bound to the UL source.

    G2 P3-2: the classifier now cross-checks the receipt's ``cabolHash``
    against the hash sealed in the stamp's ``source`` record (the product-path
    law, mirrored). The shared synthetic corpus generates ONE project whose
    manifest names the product source, so its UL stamp seals the product file
    while the receipt binds the UL file — a shortcut the §2-era classifier
    never inspected. Re-bind the stamp source and re-derive the bound digests
    so the sealed shape is the honest production shape (stamp source ==
    receipt source == UL file). The shared fixture module itself is read-only
    here; the rebind lives at this seam (the same seam
    test_blaster_status_v3_unit.py applies).
    """
    stamp_at = completion_at = None
    lines = repo.ul_log.read_text(encoding="utf-8").splitlines()
    for index, line in enumerate(lines):
        if line.startswith(blaster_provenance.STAMP_PREFIX):
            stamp_at = index
            stamp = json.loads(line[len(blaster_provenance.STAMP_PREFIX):])
        elif line.startswith(blaster_provenance.COMPLETION_PREFIX):
            completion_at = index
            completion = json.loads(
                line[len(blaster_provenance.COMPLETION_PREFIX):]
            )
    if stamp_at is None or completion_at is None:
        die("synthetic UL fixture log lacks the sealed stamp/completion records")
    stamp["source"] = {
        "path": str(repo.ul_source),
        "sha256": sha256_file(repo.ul_source),
    }
    completion["provenanceDigest"] = blaster_provenance.sha256_json(stamp)
    lines[stamp_at] = blaster_provenance.STAMP_PREFIX + (
        blaster_provenance.canonical_json(stamp)
    )
    lines[completion_at] = blaster_provenance.COMPLETION_PREFIX + (
        blaster_provenance.canonical_json(completion)
    )
    repo.ul_log.write_text("\n".join(lines) + "\n", encoding="utf-8")
    receipt["completion"] = completion
    receipt["logDigest"] = sha256_file(repo.ul_log)
    return receipt


def self_test_sealed_receipt_fixtures() -> None:
    """B2.2: sealed-receipt classification on isolated fixtures.

    Valid-receipt classification must never require completed live corpus
    proofs: the v3 / UL-v2 law is exercised hermetically against the synthetic
    fixture set under scripts/test_blaster_status_fixtures/, so this self-test
    accepts an honestly open or stale live corpus registry. The full mutation
    matrix lives in scripts/test_blaster_status_v3_unit.py.
    """
    fixtures_dir = Path(__file__).resolve().parent / "test_blaster_status_fixtures"
    if str(fixtures_dir) not in sys.path:
        sys.path.insert(0, str(fixtures_dir))
    import tempfile

    import synthetic_corpus

    with tempfile.TemporaryDirectory() as td:
        repo = synthetic_corpus.SyntheticRepo(Path(td))
        with synthetic_corpus.fake_nix_proof_tools(repo.proof_tools_root):
            receipt = repo.fresh_product_receipt()
            verdict = classify_receipt_evidence(receipt, repo.product_source, repo=repo.root)
            if verdict.result != "Valid":
                die(f"fixture v3 positive must classify Valid: {verdict.reason}")
            print("ok: fixture v3 fully-sealed receipt classifies Valid")

            repo.write_ledger(proof_revision=None)
            open_verdict = classify_receipt_evidence(
                receipt, repo.product_source, repo=repo.root
            )
            if open_verdict.result != "stale":
                die("null proofRevision must classify stale (nothing closes)")
            print("ok: fixture null proofRevision never closes (honestly open)")

            repo.write_ledger()
            receipt = _fixture_honest_ul_receipt(repo, repo.fresh_ul_receipt())
            state = classify_universal_lift_receipt(
                repo.fixture_id, cabol_path=repo.ul_source, repo=repo.root,
                receipt=receipt,
            )
            if not state.eligible:
                die(f"fixture UL-v2 positive must be eligible: {state.reason}")
            legacy = classify_universal_lift_receipt(
                repo.fixture_id,
                cabol_path=repo.ul_source,
                repo=repo.root,
                receipt=repo.legacy_ul_receipt(),
            )
            if legacy.classification != "legacy-unsealed" or legacy.eligible:
                die("legacy digest-only UL receipt must never be eligible")
            print(
                "ok: fixture UL-v2 eligible; legacy digest-only receipt "
                "legacy-unsealed and ineligible"
            )

            receipt = repo.fresh_product_receipt()
            repo.runner_script.write_text("#!/bin/bash\n# mutated\n", encoding="utf-8")
            mutated = classify_receipt_evidence(
                receipt, repo.product_source, repo=repo.root
            )
            if mutated.result != "stale":
                die("mutated runner identity must classify stale")
            print("ok: fixture runner-identity mutation classifies stale")


def self_test() -> int:
    """Unit tests on derivation (no hard-coded full registry pass)."""
    self_test_theatrical_lift_patterns()
    self_test_sealed_receipt_fixtures()

    # bank-10 deep-pin model still audited (pattern artifact; product is direct)
    if detect_model_vacuous("10"):
        die("bank-10 model still vacuous True — rebuild incomplete")
    else:
        print("ok: bank-10 model non-vacuous (rebuilt)")

    # Live residual deep-pins: theatrical patterns must not pass analyze_lift_source.
    # Real constructive lifts (detect_universal_lift True) are allowed and required
    # for residual product-close (Path A).
    for num in ("01", "04", "05", "07", "08", "09", "10"):
        d = deep_pin_dir(num)
        for name in ("Lift.lean", "Refinement.lean", "UniversalLift.lean"):
            p = d / name
            if not p.is_file():
                continue
            raw = p.read_text(encoding="utf-8")
            text = strip_lean_comments(raw)
            if residual_def_is_true(text) or residual_def_is_model_identity(text):
                if "pinned_to_original" in text or "universal_lift" in text:
                    die(f"theatrical residual def in bank-{num} {name}")
            if re.search(r"\(_\w*[Pp]in\w*\s*:", text) and re.search(
                r"pinned_to_original|universal_lift", text, re.I
            ):
                die(f"theatrical unused _hPin lift in bank-{num} {name}")
    print("ok: residual banks 01/04/05/07/08/09/10 have no theatrical lift patterns")

    # Pin-Success companion: residual UniversalLift that imports PinSpec* must have
    # tracked PinSpec*.lean with theorem pin_success_to_model (anti incomplete UL).
    for num in ("01", "04", "05", "07", "08", "09", "10"):
        ul = deep_pin_dir(num) / "UniversalLift.lean"
        if not ul.is_file():
            continue
        raw = ul.read_text(encoding="utf-8")
        if not analyze_lift_source(raw):
            continue
        if not pin_success_companion_ok(num, raw):
            die(
                f"incomplete lift bank-{num}: UniversalLift needs deep_pin "
                f"PinSpec/PinSpecModel with pin_success_to_model"
            )
        if not detect_universal_lift(num):
            die(f"detect_universal_lift false for bank-{num} with UL+PinSpec")
    print("ok: residual UniversalLift has productized PinSpec pin_success_to_model")

    # Residual UL build receipts required (anti text-only untypechecked UL)
    for num in ("01", "04", "05", "07", "08", "09", "10"):
        ul = deep_pin_dir(num) / "UniversalLift.lean"
        if not ul.is_file():
            continue
        if analyze_lift_source(ul.read_text(encoding="utf-8")) and pin_success_companion_ok(
            num, ul.read_text(encoding="utf-8")
        ):
            if not universal_lift_build_receipt_ok(num):
                die(
                    f"incomplete UL build receipt bank-{num}: need "
                    f"test/blaster_evidence/*-universallift.json with Build completed"
                )
    print("ok: residual UniversalLift build receipts present")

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

    # pinSpecDirection (U4): bank-10 forward is Falsified by proof, so its
    # machine direction is reverse-only — not an untried gap. Hybrid banks
    # declare both directions; bank-09 reverse-only (PinSpecModel); directs none.
    dir_of = {r["id"]: r.get("pinSpecDirection", "none") for r in reg["fixtures"]}
    for rid in ("bank-01-deposit", "bank-04-lifecycle", "bank-05-misconfiguration",
                "bank-07-no-mint-no-problem", "bank-08-self-collision"):
        if dir_of.get(rid) != "both":
            die(f"pinSpecDirection: {rid} expected 'both', got {dir_of.get(rid)!r}")
    if dir_of.get("bank-09-twin-bank") != "reverse-only":
        die(f"pinSpecDirection: bank-09 expected 'reverse-only', got {dir_of.get('bank-09-twin-bank')!r}")
    if dir_of.get("bank-10-transfer") != "reverse-only":
        die(
            f"pinSpecDirection: bank-10 expected 'reverse-only' (forward Falsified), "
            f"got {dir_of.get('bank-10-transfer')!r}"
        )
    # Direct fixtures have no PinSpec companion.
    for rid in DIRECT_IDS:
        if dir_of.get(rid) not in ("none",):
            die(f"pinSpecDirection: direct {rid} expected 'none', got {dir_of.get(rid)!r}")
    print("ok: pinSpecDirection (bank-10 reverse-only-by-proof; hybrid banks both)")

    # Count 24
    if reg["corpusSize"] != 24 or len(reg["fixtures"]) != 24:
        die("corpus size not 24")
    print("ok: corpus size 24")

    # Residual set non-empty until real universal lifts land (prevent re-empty fake-close).
    # REJECTED path (db7b232c, reverted eae0f83b): empty RESIDUAL_IDS + Isolation A
    # Valid as direct product-closed without hyps→model→pinned→original.
    required_residual = {
        "bank-01-deposit",
        "bank-04-lifecycle",
        "bank-05-misconfiguration",
        "bank-07-no-mint-no-problem",
        "bank-08-self-collision",
        "bank-09-twin-bank",
        "bank-10-transfer",
    }
    if RESIDUAL_IDS != required_residual:
        die(f"RESIDUAL_IDS drift: expected {sorted(required_residual)}, got {sorted(RESIDUAL_IDS)}")
    if not RESIDUAL_IDS:
        die("RESIDUAL_IDS empty — Isolation A empty-set fake-close is rejected")
    closed_n = sum(1 for r in reg["fixtures"] if r["productClosed"])
    if closed_n == 24 and any(
        not next(x for x in reg["fixtures"] if x["id"] == rid).get("universalLift")
        for rid in required_residual
    ):
        die("24/24 productClosed with residual row lacking universal_lift (fake-close)")
    for rid in required_residual:
        row = next(r for r in reg["fixtures"] if r["id"] == rid)
        if row["productClosed"] and not row.get("universalLift"):
            die(f"anti-fake-close: {rid} productClosed without universal_lift")
        if row["productPath"] != "refinement":
            die(f"residual {rid} must be productPath=refinement until real lift (got {row['productPath']})")
        # productClosed allowed only with universalLift (checked above)
    print("ok: residual set locked (7 banks; product-close only with real universal_lift)")

    # Drift: pin hash stable for bank-09 when pin exists
    b09 = next(r for r in reg["fixtures"] if r["id"] == "bank-09-twin-bank")
    if b09.get("freeLeafStatus") != "hard-deferred-by-proof":
        die(
            "bank-09 architecture lock: freeLeafStatus must be "
            "'hard-deferred-by-proof'"
        )
    if b09.get("universalLiftRebuild") != "trusted-digest-only":
        die(
            "bank-09 architecture lock: universalLiftRebuild must be "
            "'trusted-digest-only'"
        )
    architecture_evidence = b09.get("architectureEvidence")
    if not architecture_evidence:
        die("bank-09 architecture lock: architectureEvidence is required")
    architecture_evidence_path = REPO / architecture_evidence
    if not architecture_evidence_path.is_file():
        die(f"bank-09 architecture evidence missing: {architecture_evidence}")
    architecture_receipt = json.loads(
        architecture_evidence_path.read_text(encoding="utf-8")
    )
    if architecture_receipt.get("freeLeafProbe", {}).get("exitCode") != 124:
        die("bank-09 architecture evidence: free-leaf probe must record exit 124")
    if architecture_receipt.get("productRegression", {}).get("exitCode") != 0:
        die("bank-09 architecture evidence: product regression must record exit 0")
    print("ok: bank-09 free-leaf/UniversalLift architecture lock")
    if b09.get("pinHash"):
        print(f"ok: bank-09 pinHash={b09['pinHash'][:12]}…")

    # Fixture erosion floor (Path A): bank-09 full residual content must remain
    for rid, spec in FIXTURE_EROSION.items():
        row = next(r for r in reg["fixtures"] if r["id"] == rid)
        cabol = REPO / row["cabol"]
        body = procedure_body(cabol) if cabol.is_file() else ""
        nrej = procedure_reject_count(cabol)
        if nrej < spec["min_reject"]:
            die(f"fixture erosion: {rid} REJECT count {nrej} < {spec['min_reject']}")
        for s in spec["required_substrings"]:
            if s not in body and s not in cabol.read_text(encoding="utf-8"):
                die(f"fixture erosion: {rid} missing required content {s!r}")
    print("ok: fixture erosion floor (residual banks full residual content)")

    # R4 hybrid honesty: banks 01/04/05/07/08 are permanently bugInResidual=partial.
    # Strengthening toward the named bug must be a deliberate residual change with
    # fresh Valid evidence, not an accidental dict edit. Lock the label here.
    for rid in R4_HYBRID_PARTIAL:
        if BUG_IN_RESIDUAL.get(rid) != "partial":
            die(
                f"R4 regression: {rid} bugInResidual must be 'partial' "
                f"(got {BUG_IN_RESIDUAL.get(rid)!r}); strengthen residual + refresh "
                f"evidence before flipping"
            )
        row = next(r for r in reg["fixtures"] if r["id"] == rid)
        if row["bugInResidual"] != "partial":
            die(f"R4 regression: {rid} registry bugInResidual != partial")
    print("ok: R4 hybrid banks 01/04/05/07/08 locked bugInResidual=partial")

    # Full coverage + match: every fixture's registry bugInResidual equals the
    # declared dict (anti silent drift between declaration and classification).
    for r in reg["fixtures"]:
        rid = r["id"]
        if rid not in BUG_IN_RESIDUAL:
            die(f"bugInResidual coverage: {rid} not declared")
        if r["bugInResidual"] != BUG_IN_RESIDUAL[rid]:
            die(
                f"bugInResidual drift: {rid} registry={r['bugInResidual']!r} "
                f"declared={BUG_IN_RESIDUAL[rid]!r}"
            )
    if len(BUG_IN_RESIDUAL) != 24:
        die(f"bugInResidual coverage: {len(BUG_IN_RESIDUAL)} rows (expected 24)")
    print("ok: bugInResidual declared for all 24 (no drift)")

    return 0


def _drift_fixture_projection(row: dict) -> dict:
    """Return every durable classification field checked for registry drift."""
    return {
        key: row[key]
        for key in (
                "id",
                "productPath",
                "result",
                "productClosed",
                "status",
                "universalLift",
                "universalLiftReceipt",
                "vacuousModel",
                "residualRejectCount",
                "residualFidelity",
                "bugInResidual",
                "pinSpecDirection",
                "pinHash",
                "cabolHash",
                "evidenceDigest",
                "evidenceFormat",
                "openReasons",
                "freeLeafStatus",
                "universalLiftRebuild",
                "architectureEvidence",
        )
        if key in row
    }


def check_recorded() -> int:
    """Compare the tracked snapshot to the ledger and portable proof records.

    Keep --check-drift, --print and --write strictly live. Never promote a
    recorded result in a registry or pass it to the campaign as eligible.
    """
    old = json.loads(STATUS_JSON.read_text(encoding="utf-8"))
    ledger = json.loads((REPO / CAMPAIGN_LEDGER_RELPATH).read_text(encoding="utf-8"))
    rows = {r["row"]: r for r in ledger["rows"]}
    current = build_registry()
    # Check both sides before pairing. The system Python on macOS can
    # predate zip(strict=True). Reject duplicate or displaced IDs as well.
    if any(len(xs) != 24 for xs in (ledger["rows"], rows, old["fixtures"], current["fixtures"])):
        die("campaign or registry has the wrong fixture count")
    live_ids = [f["id"] for f in current["fixtures"]]
    if set(live_ids) != set(rows) or [f["id"] for f in old["fixtures"]] != live_ids:
        die("campaign and registry fixture IDs disagree")
    if STATUS_MD.read_text(encoding="utf-8") != render_md(old):
        die("recorded markdown differs from the registry")
    count = 0
    for saved, live in zip(old["fixtures"], current["fixtures"]):
        fid = live["id"]
        entry = rows[fid]
        closed = entry["status"] == "closed"
        if closed != saved["productClosed"] or entry["path"] != live["productPath"]:
            die(f"{fid}: ledger and registry disagree")
        count += int(closed)
        if closed:
            receipt = load_receipt(fid)
            if (not receipt or receipt.get("schemaVersion") != 3
                    or receipt.get("evidenceFormat") != "proof-run-v3"
                    or receipt.get("id") != fid or receipt.get("cabol") != live["cabol"]
                    or _repo_relative_path(receipt.get("logPath")) is None
                    or entry["acceptedReceipt"] != f"test/blaster_evidence/{fid}.json"
                    or entry["baseRevision"] != ledger["proofRevision"]
                    or live["vacuousModel"] or live["pureAcceptResidual"]):
                die(f"{fid}: invalid recorded product")
            proof = _classify_product_v3(receipt, REPO / live["cabol"], repo=REPO, recorded=True)
            if (proof.result != "recorded" or proof.digest != entry["evidenceDigest"]
                    or receipt["axiomCheck"]["logPath"] != entry["axiomLog"]):
                die(f"{fid}: inconsistent recorded proof: {proof.reason}")
            project = (REPO / receipt["sealedProvenance"]["projectManifest"]["path"]).parent
            if (project / ".lake").exists() and not live["productClosed"]:
                die(f"{fid}: local build present but live proof stale")
            if fid in RESIDUAL_IDS:
                if not live["universalLift"]:
                    die(f"{fid}: no verified lift build")
                ul = classify_universal_lift_receipt(fid)
                if not ul.eligible and not (ul.receipt and recorded_lift_ok(fid, ul.receipt)):
                    die(f"{fid}: invalid recorded lift")
                if saved["universalLiftReceipt"] != "eligible":
                    die(f"{fid}: recorded lift was not eligible")
            if (saved["result"] != "Valid" or saved["status"] != "product-closed"
                    or saved["openReasons"] or saved["evidenceDigest"] != proof.digest):
                die(f"{fid}: recorded outcome inconsistent with proof")
            if not live["productClosed"]:
                # Only live revalidation depends on disposable build outputs.
                dynamic = {"result", "status", "productClosed", "openReasons", "evidenceDigest"}
                if fid in RESIDUAL_IDS:
                    dynamic.add("universalLiftReceipt")
                saved = {k: v for k, v in saved.items() if k not in dynamic}
                live = {k: v for k, v in live.items() if k not in dynamic}
        if live != saved:
            die(f"{fid}: recorded registry drift")
    if count != old["productClosedCount"] or old["corpusSize"] != 24:
        die("recorded count mismatch")
    print(f"ok: {count} recorded closures checked; {current['productClosedCount']} live")
    return 0


def check_drift() -> int:
    """Fail if committed status JSON disagrees with regeneration."""
    reg = build_registry()
    if not STATUS_JSON.is_file():
        die("status JSON missing; run --write first")
    old = json.loads(STATUS_JSON.read_text(encoding="utf-8"))

    old_f = {r["id"]: _drift_fixture_projection(r) for r in old.get("fixtures", [])}
    new_f = {r["id"]: _drift_fixture_projection(r) for r in reg["fixtures"]}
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
    ap.add_argument("--check-recorded", action="store_true")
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
    if args.check_recorded:
        return check_recorded()
    if args.check_drift:
        return check_drift()
    reg = build_registry()
    # DEF-G-11: --print together with --write used to silently drop the
    # print; make the combination an explicit error.
    if args.print and args.write:
        print("--print and --write are mutually exclusive", file=sys.stderr)
        return 2
    if args.write:
        write_registry(reg)
    if args.print or not args.write:
        print(json.dumps(reg, indent=2))
    return 0


if __name__ == "__main__":
    sys.exit(main())
