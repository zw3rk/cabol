#!/usr/bin/env python3
"""Role-aware axiom policy v2 + structural allowlist for Blaster Lean modules.

WO-C3 (interfaces-freeze.md v1.1 §4): this checker consumes the versioned
policy file `scripts/blaster_axiom_policy.json`
(`cabol.blaster.axiom-policy/v2`) and enforces, without Lake:

  1. the frozen per-bank required deep-pin module table (a missing required
     module fails; nothing is optional any more),
  2. the structural deny-list on strict-constructive modules and the
     product-path targets (no bare `blaster` closer except the documented
     NC `solve-result: 2` form, no `sorry`/`admit`, no `axiom` declarations),
  3. the exact reviewed `set_option maxHeartbeats` site allowlist that
     replaces the former directory-wide `deep_pin` exemption (multiset
     equality: unlisted sites and stale entries both fail), and
  4. the live-check evaluator (`--live-check`) for `#print axioms` output:
     role target match, complete expected declaration set, and the role
     allowlist (sorryAx/undeclared forbidden everywhere; `blaster`-tactic
     deps recorded-and-permitted everywhere except `pattern-final`, which
     stays strictly constructive).

Live `#print axioms` execution itself lives in
`scripts/print_blaster_product_axioms.sh` (bounded, pinned-tool, exit-code
honest). This module only evaluates its output.

Exit 0 if clean, 1 if violations, 2 on usage/policy errors.
"""
from __future__ import annotations

import argparse
import fnmatch
import hashlib
import json
import re
import sys
from collections import Counter
from dataclasses import dataclass
from pathlib import Path


POLICY_VERSION = "cabol.blaster.axiom-policy/v2"
DEFAULT_POLICY = Path(__file__).resolve().parent / "blaster_axiom_policy.json"
FROZEN_ROLES = (
    "product-final",
    "pattern-final",
    "pin-companion",
    "lift",
    "universal-lift",
)
SORRY_AXIOM = "sorryAx"

# Bare tactic use: `blaster` as a word (with or without following `(`).
FORBIDDEN_BLASTER = re.compile(r"\bblaster\b")
# NC-allowed form: blaster (…) that includes solve-result: 2 (expect non-Valid).
NC_BLASTER_OK = re.compile(
    r"\bblaster\b(?:(?!\bblaster\b).)*?\(solve-result:\s*2\)",
    re.S,
)
# DEF-G-04: no ^ anchor — term-mode `theorem t : P := sorry` and match-arm
# sorries are indented arbitrarily or mid-line; word boundaries suffice.
SORRY = re.compile(r"\b(sorry|admit)\b", re.M)
AXIOM_DECL = re.compile(r"^\s*axiom\s+\w+", re.M)
MAX_HEARTBEATS = re.compile(r"set_option\s+maxHeartbeats\s+(\d+)")

# `#print axioms` output shapes (Lean 4):
#   info: 'Foo.bar' depends on axioms: [propext, Classical.choice, Quot.sound]
#   info: 'Foo.bar' does not depend on any axioms
DEPENDS_ON = re.compile(r"'([^']+)' depends on axioms:\s*(.*)")
NO_AXIOMS = re.compile(r"'([^']+)' does not depend on any axioms")


class PolicyError(Exception):
    """The policy file is missing, malformed, or violates the v2 law."""


@dataclass(frozen=True)
class Target:
    rel: str
    # If True, any bare/paren blaster fails. If False, only non-NC blaster fails.
    forbid_all_blaster: bool = True


def _deep_pin_targets() -> list[Target]:
    banks = ("01", "04", "05", "07", "08", "09", "10")
    files = (
        "PinnedConversion.lean",
        "PreparedDeep.lean",
        "PreparedComposed.lean",  # optional single-prep pin composition (bank-09+)
        "PropSpecDeep.lean",
        "PropSpecDeepNC.lean",
        "TheoremsDeep.lean",
        "Refinement.lean",  # optional Obligations→model refinement (bank-09+)
    )
    out: list[Target] = []
    for bank in banks:
        for fname in files:
            # PropSpecDeepNC is still a final-ish module: constructive NC only,
            # no blaster closers (current corpus uses prop_spec counterexamples).
            out.append(
                Target(f"test/blaster_bank{bank}_deep_pin/{fname}", True)
            )
    return out


# Legacy static deny-list targets. Kept for backward-compatible imports (e.g.
# check_blaster_print_axioms.sh blasterProven scan); main() is policy-driven.
TARGETS: list[Target] = [
    Target("test/blaster_product_path/ProductPathDemo.lean", True),
    # Demo NC may use blaster with solve-result: 2 only (expect undetermined).
    Target("test/blaster_product_path/ProductPathDemoNC.lean", False),
] + _deep_pin_targets()


def strip_lean_comments(text: str) -> str:
    """Remove Lean line (`--`) and nested block (`/- … -/`) comments."""
    out: list[str] = []
    i = 0
    n = len(text)
    block_depth = 0
    while i < n:
        if block_depth > 0:
            if text.startswith("/-", i):
                block_depth += 1
                i += 2
                continue
            if text.startswith("-/", i):
                block_depth -= 1
                i += 2
                continue
            i += 1
            continue
        if text.startswith("/-", i):
            block_depth = 1
            i += 2
            continue
        if text.startswith("--", i):
            nl = text.find("\n", i)
            if nl < 0:
                break
            out.append("\n")
            i = nl + 1
            continue
        out.append(text[i])
        i += 1
    return "".join(out)


def _line_at(text: str, pos: int) -> str:
    line_start = text.rfind("\n", 0, pos) + 1
    line_end = text.find("\n", pos)
    if line_end < 0:
        line_end = len(text)
    return text[line_start:line_end]


def check_file(path: Path, forbid_all_blaster: bool = True) -> list[str]:
    if not path.is_file():
        return [f"missing {path}"]
    raw = path.read_text(encoding="utf-8")
    text = strip_lean_comments(raw)
    errs: list[str] = []

    # Collect NC-allowed blaster spans so we can skip those matches.
    nc_spans: list[tuple[int, int]] = []
    if not forbid_all_blaster:
        for m in NC_BLASTER_OK.finditer(text):
            nc_spans.append((m.start(), m.end()))

    def in_nc(pos: int) -> bool:
        return any(a <= pos < b for a, b in nc_spans)

    for m in FORBIDDEN_BLASTER.finditer(text):
        if not forbid_all_blaster and in_nc(m.start()):
            continue
        line = _line_at(text, m.start())
        errs.append(
            f"{path}: blaster tactic forbidden in product/pattern finals: {line.strip()}"
        )
    for m in SORRY.finditer(text):
        errs.append(f"{path}:{text[: m.start()].count(chr(10)) + 1}: sorry/admit")
    for m in AXIOM_DECL.finditer(text):
        errs.append(
            f"{path}:{text[: m.start()].count(chr(10)) + 1}: axiom declaration"
        )
    return errs


# ---------------------------------------------------------------------------
# Policy loading and validation
# ---------------------------------------------------------------------------


def validate_policy(policy: dict) -> None:
    """Validate policy content against the v2 law (fail closed)."""
    if not isinstance(policy, dict):
        raise PolicyError(f"policy must be a JSON object, got {type(policy)!r}")
    if policy.get("version") != POLICY_VERSION:
        raise PolicyError(
            f"policy version must be {POLICY_VERSION!r}, got "
            f"{policy.get('version')!r}"
        )
    for key in (
        "roles",
        "requiredDeepPinModules",
        "strictConstructiveModules",
        "productPathTargets",
        "maxHeartbeats",
    ):
        if key not in policy:
            raise PolicyError(f"policy missing required key {key!r}: {path}")
    roles = policy["roles"]
    if not isinstance(roles, dict) or set(roles) != set(FROZEN_ROLES):
        raise PolicyError(
            f"policy roles must be exactly {sorted(FROZEN_ROLES)}, got "
            f"{sorted(roles) if isinstance(roles, dict) else roles!r}"
        )
    for role, spec in roles.items():
        if not isinstance(spec, dict):
            raise PolicyError(f"role {role}: spec must be an object")
        if spec.get("sorryAx") != "forbidden":
            raise PolicyError(f"role {role}: sorryAx must be forbidden")
        if spec.get("undeclaredAxioms") != "forbidden":
            raise PolicyError(f"role {role}: undeclaredAxioms must be forbidden")
        targets = spec.get("targets")
        if not isinstance(targets, list) or not targets or not all(
            isinstance(t, str) and t for t in targets
        ):
            raise PolicyError(f"role {role}: targets must be a non-empty list")
        btd = spec.get("blasterTacticDeps")
        if not isinstance(btd, dict) or btd.get("mode") not in (
            "recorded-permitted",
            "forbidden",
        ):
            raise PolicyError(
                f"role {role}: blasterTacticDeps.mode must be "
                "recorded-permitted or forbidden"
            )
    required = policy["requiredDeepPinModules"]
    if not isinstance(required, dict) or not required:
        raise PolicyError("requiredDeepPinModules must be a non-empty object")
    for bank, modules in required.items():
        if not isinstance(modules, list) or not all(
            isinstance(m, str) and m for m in modules
        ):
            raise PolicyError(f"requiredDeepPinModules[{bank}]: bad module list")
    if not isinstance(policy["strictConstructiveModules"], list):
        raise PolicyError("strictConstructiveModules must be a list")
    targets = policy["productPathTargets"]
    if not isinstance(targets, list):
        raise PolicyError("productPathTargets must be a list")
    for entry in targets:
        if not isinstance(entry, dict) or "file" not in entry:
            raise PolicyError("productPathTargets entries need a file field")
        if entry.get("blasterTactic") not in (
            "forbidden",
            "nc-solve-result-2-only",
        ):
            raise PolicyError(
                f"productPathTargets[{entry.get('file')}]: bad blasterTactic"
            )
    hb = policy["maxHeartbeats"]
    if not isinstance(hb, dict) or hb.get("policy") != "exact-site-allowlist":
        raise PolicyError("maxHeartbeats.policy must be exact-site-allowlist")
    sites = hb.get("sites")
    if not isinstance(sites, list):
        raise PolicyError("maxHeartbeats.sites must be a list")
    for site in sites:
        if (
            not isinstance(site, dict)
            or not isinstance(site.get("file"), str)
            or not isinstance(site.get("value"), int)
            or isinstance(site.get("value"), bool)
            or site["value"] < 0
        ):
            raise PolicyError(
                f"maxHeartbeats site needs a file and non-negative value: {site!r}"
            )
    return policy


def load_policy(path: Path) -> dict:
    """Load the axiom policy file from disk and validate it (fail closed)."""
    if not path.is_file():
        raise PolicyError(f"policy file missing: {path}")
    try:
        policy = json.loads(path.read_text(encoding="utf-8"))
    except ValueError as exc:
        raise PolicyError(f"policy file is not valid JSON: {path}: {exc}")
    validate_policy(policy)
    return policy


# ---------------------------------------------------------------------------
# Structural pipeline (policy-driven, no Lake)
# ---------------------------------------------------------------------------


def policy_governed_files(policy: dict) -> list[str]:
    """Repo-relative files the policy governs (required modules + product)."""
    rels: list[str] = []
    for bank, modules in sorted(policy["requiredDeepPinModules"].items()):
        for mod in modules:
            rels.append(f"test/blaster_bank{bank}_deep_pin/{mod}.lean")
    for entry in policy["productPathTargets"]:
        rels.append(entry["file"])
    return rels


def heartbeat_errors(policy: dict, root: Path) -> list[str]:
    """Exact-site maxHeartbeats allowlist: multiset equality, both directions."""
    errs: list[str] = []
    want: Counter = Counter(
        (site["file"], int(site["value"]))
        for site in policy["maxHeartbeats"]["sites"]
    )
    got: Counter = Counter()
    for rel in policy_governed_files(policy):
        path = root / rel
        if not path.is_file():
            continue  # absence is reported by the required-module check
        text = strip_lean_comments(path.read_text(encoding="utf-8"))
        for m in MAX_HEARTBEATS.finditer(text):
            got[(rel, int(m.group(1)))] += 1
    for (rel, value), count in sorted(got.items()):
        if want.get((rel, value), 0) < count:
            errs.append(
                f"{rel}: set_option maxHeartbeats {value} is not in the exact "
                "reviewed site allowlist (policy drift)"
            )
    for (rel, value), count in sorted(want.items()):
        if got.get((rel, value), 0) < count:
            errs.append(
                f"stale maxHeartbeats allowlist entry: {rel} value {value} "
                "(no matching live site)"
            )
    return errs


def policy_structural_errors(policy: dict, root: Path) -> tuple[list[str], int]:
    """Errors from the policy-driven structural scan; also returns scan count."""
    errs: list[str] = []
    scanned = 0
    strict = set(policy["strictConstructiveModules"])
    for bank, modules in sorted(policy["requiredDeepPinModules"].items()):
        for mod in modules:
            rel = f"test/blaster_bank{bank}_deep_pin/{mod}.lean"
            path = root / rel
            if not path.is_file():
                errs.append(f"missing required deep-pin module {rel}")
                continue
            scanned += 1
            if mod in strict:
                # Strictly constructive: no blaster closer, no sorry, no axiom.
                errs.extend(check_file(path, forbid_all_blaster=True))
    for entry in policy["productPathTargets"]:
        rel = entry["file"]
        path = root / rel
        if not path.is_file():
            errs.append(f"missing product-path target {rel}")
            continue
        scanned += 1
        forbid_all = entry.get("blasterTactic", "forbidden") == "forbidden"
        errs.extend(check_file(path, forbid_all_blaster=forbid_all))
    errs.extend(heartbeat_errors(policy, root))
    return errs, scanned


# ---------------------------------------------------------------------------
# Live-check evaluator (parse-level; execution lives in the shell contract)
# ---------------------------------------------------------------------------


def _declaration_axioms(log_text: str) -> dict[str, list[str]]:
    """Extract per-declaration axiom lists; raise ValueError on partial input.

    G2 P3-3 unification: repeated identical listings and duplicates inside one
    listing are deduped (same law as ``blaster_status.parse_axiom_listing``);
    only mixed or conflicting listings are rejected. The declared set — and so
    the ``declarationSetDigest`` — is the sorted set of axiom names.
    """
    # Lean wraps long axiom lists across lines (Wave-H smoke finding #7:
    # '[propext,\n Classical.choice,\n …]' failed as "partial"). Join any
    # unterminated listing with its continuation lines before parsing — a
    # listing opened but never closed within the log is still partial.
    logical: list[tuple[int, str]] = []
    for lineno, line in enumerate(log_text.splitlines(), 1):
        if logical:
            prev_no, prev_line = logical[-1]
            dep = DEPENDS_ON.search(prev_line)
            rest = dep.group(2) if dep else ""
            no_ax = NO_AXIOMS.search(prev_line)
            if dep and not (rest.strip().startswith("[") and rest.strip().endswith("]")):
                logical[-1] = (prev_no, prev_line + " " + line.strip())
                continue
            _ = no_ax
        logical.append((lineno, line))
    decls: dict[str, list[str]] = {}
    for lineno, line in logical:
        no_ax = NO_AXIOMS.search(line)
        if no_ax:
            name = no_ax.group(1)
            if name in decls:
                if decls[name]:
                    raise ValueError(
                        f"log line {lineno}: conflicting axiom listings for "
                        f"{name!r}"
                    )
                continue  # identical repeat — dedupe
            decls[name] = []
            continue
        dep = DEPENDS_ON.search(line)
        if dep:
            name, rest = dep.group(1), dep.group(2).strip()
            if not (rest.startswith("[") and rest.endswith("]")):
                raise ValueError(
                    f"log line {lineno}: partial (unterminated) axiom listing "
                    f"for {name!r}: {rest!r}"
                )
            axioms = sorted(
                {s.strip() for s in rest[1:-1].split(",") if s.strip()}
            )
            if name in decls:
                if decls[name] != axioms:
                    raise ValueError(
                        f"log line {lineno}: conflicting axiom listings for "
                        f"{name!r}"
                    )
                continue  # identical repeat — dedupe
            decls[name] = axioms
    return decls


def evaluate_live_check(
    policy: dict, role: str, theorem: str, log_text: str
) -> tuple[int, list[str]]:
    """Evaluate `#print axioms` output against the role allowlist.

    Returns (exit_code, output_lines). Exit 0 requires the complete expected
    declaration set and a role-allowlist match; missing/partial/
    unexpected-axiom listings fail with the reason.
    """
    spec = policy["roles"].get(role)
    if spec is None:
        return 1, [f"FAIL: unknown role {role!r} in policy"]
    if not any(
        fnmatch.fnmatchcase(theorem, glob) for glob in spec["targets"]
    ):
        return 1, [
            f"FAIL: theorem {theorem!r} does not match role {role!r} targets "
            f"{spec['targets']} — failing closed"
        ]
    try:
        decls = _declaration_axioms(log_text)
    except ValueError as exc:
        return 1, [f"FAIL: {exc}"]
    if theorem not in decls:
        return 1, [
            f"FAIL: missing #print axioms listing for {theorem!r} "
            "(incomplete expected declaration set; got "
            f"{sorted(decls) or 'nothing'})"
        ]
    extra = sorted(name for name in decls if name != theorem)
    if extra:
        return 1, [
            f"FAIL: unexpected extra declaration listings in output: {extra}"
        ]
    axioms = decls[theorem]
    permitted = set(policy.get("permittedAxioms", []))
    btd = spec.get("blasterTacticDeps", {})
    blast_names = set(btd.get("names", []))
    blast_mode = btd.get("mode", "forbidden")
    problems: list[str] = []
    recorded: list[str] = []
    for axiom in axioms:
        if axiom == SORRY_AXIOM:
            problems.append(f"{SORRY_AXIOM} is forbidden for every role")
        elif axiom in permitted:
            continue
        elif axiom in blast_names:
            if blast_mode == "forbidden":
                problems.append(
                    f"blaster-tactic dependency {axiom} is forbidden for role "
                    f"{role} (strictly constructive)"
                )
            else:
                recorded.append(axiom)
        else:
            problems.append(
                f"undeclared axiom {axiom!r} is not in the role {role} "
                "allowlist"
            )
    if problems:
        return 1, [
            f"FAIL: role {role} axiom allowlist violated for {theorem!r}:"
        ] + [f"  - {p}" for p in problems]
    digest = hashlib.sha256(
        json.dumps(sorted(set(axioms)), separators=(",", ":")).encode("utf-8")
    ).hexdigest()
    lines = [
        f"ok: live-check role={role} theorem={theorem} policy={POLICY_VERSION}",
        "axiomDependencies ({}): {}".format(
            len(axioms), ", ".join(sorted(axioms)) if axioms else "none"
        ),
    ]
    for axiom in sorted(recorded):
        lines.append(
            f"recorded blaster-tactic dependency: {axiom} (role {role} "
            "permits; recorded, never presented as axiom-free)"
        )
    lines.append(f"policyVersion={POLICY_VERSION}")
    lines.append(f"declarationSetDigest={digest}")
    return 0, lines


# ---------------------------------------------------------------------------
# Self-test
# ---------------------------------------------------------------------------


def _synthetic_policy(hb_value: int = 0) -> dict:
    kernel = ["propext", "Classical.choice", "Quot.sound"]
    blast = {"names": ["Blaster.Tactic.blasterProven"]}

    def role(targets: str, mode: str) -> dict:
        return {
            "targets": [targets],
            "sorryAx": "forbidden",
            "undeclaredAxioms": "forbidden",
            "blasterTacticDeps": dict(blast, mode=mode),
        }

    return {
        "version": POLICY_VERSION,
        "permittedAxioms": kernel,
        "roles": {
            "product-final": role("CabolBlaster.Theorems.*", "recorded-permitted"),
            "pattern-final": role("CabolBlaster.TheoremsDeep.*", "forbidden"),
            "pin-companion": role(
                "CabolBlaster.PinSpec.*pin_success_to_model",
                "recorded-permitted",
            ),
            "lift": role("CabolBlaster.Lift.*", "recorded-permitted"),
            "universal-lift": role(
                "CabolBlaster.UniversalLift.*", "recorded-permitted"
            ),
        },
        "requiredDeepPinModules": {
            "zz": ["PinnedConversion", "PreparedDeep", "TheoremsDeep", "Lift"],
        },
        "strictConstructiveModules": [
            "PinnedConversion",
            "PreparedDeep",
            "TheoremsDeep",
        ],
        "productPathTargets": [],
        "maxHeartbeats": {
            "policy": "exact-site-allowlist",
            "sites": [
                {
                    "file": "test/blaster_bankzz_deep_pin/TheoremsDeep.lean",
                    "value": hb_value,
                }
            ],
        },
    }


def _synthetic_tree(root: Path, hb_value: int = 0) -> None:
    bank = root / "test" / "blaster_bankzz_deep_pin"
    bank.mkdir(parents=True, exist_ok=True)
    clean = "theorem clean_goal (h : True) : True := by\n  exact h\n"
    (bank / "PinnedConversion.lean").write_text(clean, encoding="utf-8")
    (bank / "PreparedDeep.lean").write_text(clean, encoding="utf-8")
    (bank / "TheoremsDeep.lean").write_text(
        f"set_option maxHeartbeats {hb_value}\n{clean}", encoding="utf-8"
    )
    # Role module (lift): literal blaster tactic allowed outside strict scan.
    (bank / "Lift.lean").write_text(
        "theorem lift_goal (h : True) : True := by\n  blaster (timeout: 10)\n",
        encoding="utf-8",
    )


def self_test() -> int:
    """Detector units, policy validation units, structural positives/negatives,
    and live-check evaluator units (synthetic import chain, missing
    declaration, axiom decl, sorry). No Lake."""
    import tempfile

    # -- legacy detector units (unchanged semantics) -------------------------
    with tempfile.TemporaryDirectory() as td:
        root = Path(td)
        rel = Path("test/blaster_bank04_deep_pin/PropSpecDeep.lean")
        path = root / rel
        path.parent.mkdir(parents=True, exist_ok=True)

        # 1) Parenthesized blaster must fail
        path.write_text(
            "theorem bank04_deep_goal (h : True) : True := by\n"
            "  blaster (timeout: 10)\n"
        )
        if not check_file(path, forbid_all_blaster=True):
            print("FAIL self-test: expected blaster ( detection", file=sys.stderr)
            return 1

        # 2) Bare blaster (no paren) must fail
        path.write_text(
            "theorem bank04_deep_goal (h : True) : True := by\n  blaster\n"
        )
        if not check_file(path, forbid_all_blaster=True):
            print("FAIL self-test: expected bare blaster detection", file=sys.stderr)
            return 1

        # 3) Clean exact must pass
        path.write_text(
            "theorem bank04_deep_goal (h : True) : True := by\n  exact h\n"
        )
        errs2 = check_file(path, forbid_all_blaster=True)
        if errs2:
            print(f"FAIL self-test clean module: {errs2}", file=sys.stderr)
            return 1

        # 4) sorry must fail
        path.write_text("theorem t : True := by\n  sorry\n")
        if not check_file(path, forbid_all_blaster=True):
            print("FAIL self-test: expected sorry detection", file=sys.stderr)
            return 1

        # 4b) DEF-G-04: term-mode sorry (mid-line, not at line start) must fail
        path.write_text("theorem t : True := sorry\n")
        if not check_file(path, forbid_all_blaster=True):
            print("FAIL self-test: expected term-mode sorry detection", file=sys.stderr)
            return 1

        # 5) Comment-only blaster must pass (strip comments)
        path.write_text(
            "theorem t (h : True) : True := by\n"
            "  -- blaster (timeout: 10)\n"
            "  exact h\n"
            "/- blaster (timeout: 99) -/\n"
        )
        if check_file(path, forbid_all_blaster=True):
            print(
                "FAIL self-test: commented blaster should be ignored after strip",
                file=sys.stderr,
            )
            return 1

        # 6) axiom in PinnedConversion path must fail
        pin_rel = Path("test/blaster_bank04_deep_pin/PinnedConversion.lean")
        pin_path = root / pin_rel
        pin_path.parent.mkdir(parents=True, exist_ok=True)
        pin_path.write_text("axiom sneaky : True\ntheorem t : True := sneaky\n")
        if not check_file(pin_path, forbid_all_blaster=True):
            print(
                "FAIL self-test: expected axiom detection in PinnedConversion",
                file=sys.stderr,
            )
            return 1

        # 7) bare axiom-free PinnedConversion passes
        pin_path.write_text("def pin : Nat := 0\n")
        if check_file(pin_path, forbid_all_blaster=True):
            print(
                "FAIL self-test: clean PinnedConversion should pass",
                file=sys.stderr,
            )
            return 1

        # 8) NC module: solve-result: 2 allowed; bare blaster / solve-result: 1 not
        nc = root / "nc.lean"
        nc.write_text(
            "theorem t : True := by\n"
            "  blaster (verbose: 1) (timeout: 10) (solve-result: 2)\n"
        )
        if check_file(nc, forbid_all_blaster=False):
            print(
                "FAIL self-test: NC solve-result: 2 should be allowed",
                file=sys.stderr,
            )
            return 1
        nc.write_text(
            "theorem t : True := by\n"
            "  blaster (verbose: 1) (timeout: 10) (solve-result: 1)\n"
        )
        if not check_file(nc, forbid_all_blaster=False):
            print(
                "FAIL self-test: NC solve-result: 1 must be forbidden",
                file=sys.stderr,
            )
            return 1
        nc.write_text("theorem t : True := by\n  blaster\n")
        if not check_file(nc, forbid_all_blaster=False):
            print(
                "FAIL self-test: bare blaster in NC module must be forbidden",
                file=sys.stderr,
            )
            return 1

    # -- policy validation units ---------------------------------------------
    rc = 0
    for what, mutate in (
        ("tampered version must be rejected",
         lambda p: p.update(version="cabol.blaster.axiom-policy/v1")),
        ("missing role must be rejected",
         lambda p: p["roles"].pop("lift")),
        ("permissive sorryAx must be rejected",
         lambda p: p["roles"]["product-final"].update(sorryAx="permitted")),
        ("bad blasterTacticDeps mode must be rejected",
         lambda p: p["roles"]["lift"]["blasterTacticDeps"].update(mode="silent-ok")),
    ):
        policy = _synthetic_policy()
        mutate(policy)
        try:
            validate_policy(policy)
        except PolicyError:
            pass
        else:
            print(f"FAIL self-test: policy {what}", file=sys.stderr)
            rc = 1

    # -- structural pipeline units -------------------------------------------
    with tempfile.TemporaryDirectory() as td:
        root = Path(td)
        _synthetic_tree(root, hb_value=0)
        policy = _synthetic_policy(hb_value=0)
        errs, scanned = policy_structural_errors(policy, root)
        if errs or scanned != 4:
            print(
                f"FAIL self-test: synthetic approved-role tree must pass: "
                f"{errs} (scanned={scanned})",
                file=sys.stderr,
            )
            rc = 1

        # missing required deep-pin module fails (no longer optional)
        (root / "test/blaster_bankzz_deep_pin/PinnedConversion.lean").unlink()
        errs, _ = policy_structural_errors(policy, root)
        if not any("missing required deep-pin module" in e for e in errs):
            print(
                "FAIL self-test: missing required deep-pin module must fail",
                file=sys.stderr,
            )
            rc = 1
        _synthetic_tree(root, hb_value=0)

        # role awareness: blaster in a strict module fails, in Lift it passes
        strict_path = root / "test/blaster_bankzz_deep_pin/PreparedDeep.lean"
        strict_path.write_text(
            "theorem t : True := by\n  blaster (timeout: 10)\n",
            encoding="utf-8",
        )
        errs, _ = policy_structural_errors(policy, root)
        if not any("blaster tactic forbidden" in e for e in errs):
            print(
                "FAIL self-test: blaster in strict-constructive module must fail",
                file=sys.stderr,
            )
            rc = 1
        strict_path.write_text(
            "axiom sneaky : Nat\ntheorem t : True := by\n  exact trivial\n",
            encoding="utf-8",
        )
        errs, _ = policy_structural_errors(policy, root)
        if not any("axiom declaration" in e for e in errs):
            print(
                "FAIL self-test: ^axiom declaration in required module must fail",
                file=sys.stderr,
            )
            rc = 1
        strict_path.write_text("theorem t : True := by\n  sorry\n", encoding="utf-8")
        errs, _ = policy_structural_errors(policy, root)
        if not any("sorry/admit" in e for e in errs):
            print("FAIL self-test: sorry in required module must fail", file=sys.stderr)
            rc = 1
        _synthetic_tree(root, hb_value=0)

        # heartbeat exact-site allowlist: drift in both directions fails
        drift = _synthetic_policy(hb_value=4000000)
        errs, _ = policy_structural_errors(drift, root)
        if not any("stale maxHeartbeats allowlist entry" in e for e in errs):
            print(
                "FAIL self-test: stale heartbeat allowlist entry must fail",
                file=sys.stderr,
            )
            rc = 1
        policy = _synthetic_policy(hb_value=0)
        (root / "test/blaster_bankzz_deep_pin/PreparedDeep.lean").write_text(
            "set_option maxHeartbeats 0\ntheorem t : True := by\n  exact trivial\n",
            encoding="utf-8",
        )
        errs, _ = policy_structural_errors(policy, root)
        if not any("not in the exact reviewed site allowlist" in e for e in errs):
            print(
                "FAIL self-test: unlisted maxHeartbeats site must fail",
                file=sys.stderr,
            )
            rc = 1
        _synthetic_tree(root, hb_value=0)
        errs, _ = policy_structural_errors(policy, root)
        if errs:
            print(
                f"FAIL self-test: restored synthetic tree must pass: {errs}",
                file=sys.stderr,
            )
            rc = 1

    # -- live-check evaluator units ------------------------------------------
    ok_product = (
        "'CabolBlaster.Theorems.thm_ok' depends on axioms: "
        "[propext, Classical.choice, Quot.sound, Blaster.Tactic.blasterProven]\n"
    )
    cases = (
        ("product final permits kernel + recorded blasterProven",
         ok_product, "product-final", "CabolBlaster.Theorems.thm_ok", 0),
        ("pattern final forbids blaster dependency (strict constructive)",
         "'CabolBlaster.TheoremsDeep.deep' depends on axioms: "
         "[propext, Blaster.Tactic.blasterProven]\n",
         "pattern-final", "CabolBlaster.TheoremsDeep.deep", 1),
        ("sorryAx fails",
         "'T' depends on axioms: [propext, sorryAx]\n",
         "product-final", "CabolBlaster.Theorems.T", 1),
        ("unexpected transitive axiom via synthetic import chain fails",
         "'CabolBlaster.Theorems.chain_top' depends on axioms: "
         "[propext, Classical.choice, Quot.sound, Synthetic.Chain.Axiom]\n",
         "product-final", "CabolBlaster.Theorems.chain_top", 1),
        ("missing declaration fails",
         "info: compiling CabolBlaster.Theorems\n",
         "product-final", "CabolBlaster.Theorems.thm_ok", 1),
        ("partial (unterminated) listing fails",
         "'CabolBlaster.Theorems.thm_ok' depends on axioms: [propext, Classical.choi\n",
         "product-final", "CabolBlaster.Theorems.thm_ok", 1),
        ("axiom-free theorem passes",
         "'CabolBlaster.Theorems.thm_clean' does not depend on any axioms\n",
         "product-final", "CabolBlaster.Theorems.thm_clean", 0),
        ("depends-on line for a different declaration fails",
         "'Some.Other.Theorem' depends on axioms: [propext]\n",
         "product-final", "CabolBlaster.Theorems.thm_ok", 1),
        ("theorem outside role target globs fails closed",
         ok_product, "pattern-final", "CabolBlaster.Theorems.thm_ok", 1),
        ("unknown role fails",
         ok_product, "bank-internal", "CabolBlaster.Theorems.thm_ok", 1),
    )
    policy = _synthetic_policy()
    for what, log_text, role, theorem, expected in cases:
        got_rc, lines = evaluate_live_check(policy, role, theorem, log_text)
        if got_rc != expected:
            print(
                f"FAIL self-test: live-check {what}: expected rc={expected}, "
                f"got {got_rc}: {lines}",
                file=sys.stderr,
            )
            rc = 1
    _, ok_lines = evaluate_live_check(
        policy, "product-final", "CabolBlaster.Theorems.thm_ok", ok_product
    )
    joined = "\n".join(ok_lines)
    for needle in (
        "Blaster.Tactic.blasterProven",
        "policyVersion=" + POLICY_VERSION,
        "declarationSetDigest=",
    ):
        if needle not in joined:
            print(
                f"FAIL self-test: live-check summary must record {needle}",
                file=sys.stderr,
            )
            rc = 1

    if rc:
        return rc
    print(
        "ok: axiom allowlist self-test "
        "(detector units, policy validation, required-module/heartbeat "
        "structure, live-check evaluator)"
    )
    return 0


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument(
        "--repo-root",
        type=Path,
        default=Path(__file__).resolve().parent.parent,
    )
    ap.add_argument(
        "--policy",
        type=Path,
        default=DEFAULT_POLICY,
        help="axiom policy JSON (default: scripts/blaster_axiom_policy.json)",
    )
    ap.add_argument(
        "--self-test",
        action="store_true",
        help="Run negative/positive unit checks on the detector itself",
    )
    ap.add_argument(
        "--live-check",
        action="store_true",
        help="Evaluate a #print axioms log against the policy role allowlist",
    )
    ap.add_argument("--role", help="theorem role (with --live-check)")
    ap.add_argument("--theorem", help="qualified theorem id (with --live-check)")
    ap.add_argument("--log", help="#print axioms log path (with --live-check)")
    args = ap.parse_args()
    if args.self_test:
        return self_test()
    try:
        policy = load_policy(args.policy)
    except PolicyError as exc:
        print(f"FAIL: {exc}", file=sys.stderr)
        return 2
    if args.live_check:
        if not (args.role and args.theorem and args.log):
            ap.error("--live-check requires --role, --theorem and --log")
        log_path = Path(args.log)
        if not log_path.is_file():
            print(f"FAIL: live-check log missing: {log_path}", file=sys.stderr)
            return 1
        rc, lines = evaluate_live_check(
            policy, args.role, args.theorem,
            log_path.read_text(encoding="utf-8", errors="replace"),
        )
        for line in lines:
            print(line, file=sys.stdout if rc == 0 else sys.stderr)
        return rc
    root: Path = args.repo_root
    all_errs, scanned = policy_structural_errors(policy, root)
    if all_errs:
        print("FAIL axiom/closer allowlist:", file=sys.stderr)
        for e in all_errs:
            print(f"  {e}", file=sys.stderr)
        return 1
    sites = len(policy["maxHeartbeats"]["sites"])
    required = sum(
        len(mods) for mods in policy["requiredDeepPinModules"].values()
    )
    print(
        f"ok: {scanned} modules pass blaster/sorry/axiom allowlist under "
        f"{POLICY_VERSION} ({required} required deep-pin modules, "
        f"{sites} exact maxHeartbeats sites; comments stripped)"
    )
    return 0


if __name__ == "__main__":
    sys.exit(main())
