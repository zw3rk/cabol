#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""C32 family census with a checker-owned normalized semantic authority."""
from __future__ import annotations

import argparse
import hashlib
import json
import math
import re
import subprocess
import sys
from dataclasses import dataclass
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
MANIFEST = ROOT / "test/family/family_contract_coverage.json"
SOURCE_ID_MAP = ROOT / "test/family/family_contract_coverage_ids.json"
REPORT = ROOT / "lode/language-family/FAMILY-CONTRACT-COVERAGE.md"
DOCS = [ROOT / "examples/family/README.md", ROOT / "examples/family/PORTFOLIO.md",
        ROOT / "examples/family/DEFECTS.md", ROOT / "examples/family/EXPOSE.md"]
for _fc in range(8):
    _name = f"FC{_fc:02d}-" + ["always-accept", "vesting", "hello-owner",
        "multisig-threshold", "nft-mint-one-shot", "vault-claim-cancel",
        "htlc-hashlock", "gift-simple"][_fc]
    DOCS += [ROOT / f"examples/family/contracts/{_name}/SPEC.md",
             ROOT / f"examples/family/contracts/{_name}/STATUS.md"]
BLOCK_BEGIN, BLOCK_END = "<!-- C32-GENERATED-BEGIN -->", "<!-- C32-GENERATED-END -->"
R3_AUTHORITY = ROOT / "src/family_evidence/cabol_family_evidence.ml"
R3_BEGIN = "  (* R3-FROZEN-VECTORS-GENERATED-BEGIN *)"
R3_END = "  (* R3-FROZEN-VECTORS-GENERATED-END *)"

L4_FACTS_TRUSTED_PROVENANCE = "exact_public_route_v1"


def loads_strict_json(text, label):
    """Parse JSON and reject duplicate object keys at evidence boundaries."""
    def pairs_hook(pairs):
        keys = [key for key, _ in pairs]
        seen = set()
        for key in keys:
            if key in seen:
                fail(f"{label}-DUPLICATE-KEY:{key}")
            seen.add(key)
        return dict(pairs)
    def reject_constant(value):
        fail(f"{label}-NONFINITE:{value}")
    def finite_float(token):
        value = float(token)
        if not math.isfinite(value):
            fail(f"{label}-NONFINITE:{token}")
        return value
    return json.loads(text, object_pairs_hook=pairs_hook,
                      parse_constant=reject_constant, parse_float=finite_float)


def frozen_policy_blocker(policy, language, variant):
    """Legacy portfolio-only caps retired once semantic execution is wired.

    FC05/FC06 now gate on executed semantic/ABI evidence in derive_level."""
    return None


def expected_semantic_outcomes():
    return {case.id: case.expected for case in CASES}


def required_semantic_ids(policy, semantic_variant=None):
    if semantic_variant is None:
        return {case.id for case in CASES if case.policy == policy}
    return {case.id for case in CASES
            if case.policy == policy and case.variant == semantic_variant}


def required_abi_ids(impl_variant):
    return {f"abi-{impl_variant}-{category}" for category in ABI_CATEGORIES}


def export_frozen_cases():
    """Write census-owned frozen inputs for FE semantic/ABI execution."""
    semantic_export = []
    for case in CASES:
        tree = materialize(case)
        semantic_export.append({
            "id": case.id,
            "policy": case.policy,
            "variant": case.variant,
            "expected": case.expected,
            "input": tree,
            "input_sha256": digest("c32.input", tree),
        })
    abi_export = []
    for variant_entry in VARIANTS:
        policy, variant = variant_entry.split(":")
        base = BASE_FOR_VARIANT[variant]
        tree = clone(BASES[base])
        for category in ABI_CATEGORIES:
            _, _before, after, path = abi_transform(tree, category)
            transformed = clone(tree)
            if path:
                put(transformed, path, after)
            else:
                transformed = clone(after)
            abi_export.append({
                "id": f"abi-{variant}-{category}",
                "policy": policy,
                "variant": variant,
                "expected": "validator-failure",
                "input": transformed,
                "input_sha256": digest("c32.input", transformed),
            })
    bundle = root_bundle(semantic_rows(), abi_rows())
    payload = {
        "schema": FROZEN_CASES_SCHEMA,
        "semantic_root": bundle["semantic_root"],
        "semantic_cases": semantic_export,
        "abi_cases": abi_export,
    }
    FROZEN_CASES.write_text(cjson(payload) + "\n")
    print(f"exported frozen cases: semantic={len(semantic_export)} abi={len(abi_export)}")
    return 0


FROZEN_CASES_SCHEMA = "cabol.family.frozen-cases/1"
_FROZEN_AUTHORITY = None
_FROZEN_AUTHORITY_BYTES = None


def authority_frozen_cases():
    """Checker-owned frozen inputs — never trust exporter or emitter values."""
    semantic = []
    for case in CASES:
        tree = materialize(case)
        semantic.append({
            "id": case.id,
            "policy": case.policy,
            "variant": case.variant,
            "expected": case.expected,
            "input": tree,
            "input_sha256": digest("c32.input", tree),
        })
    abi = []
    for variant_entry in VARIANTS:
        policy, variant = variant_entry.split(":")
        base = BASE_FOR_VARIANT[variant]
        tree = clone(BASES[base])
        for category in ABI_CATEGORIES:
            _, _before, after, path = abi_transform(tree, category)
            transformed = clone(tree)
            if path:
                put(transformed, path, after)
            else:
                transformed = clone(after)
            abi.append({
                "id": f"abi-{variant}-{category}",
                "policy": policy,
                "variant": variant,
                "expected": "validator-failure",
                "input": transformed,
                "input_sha256": digest("c32.input", transformed),
            })
    bundle = root_bundle(semantic_rows(), abi_rows())
    by_id = {row["id"]: row for row in semantic + abi}
    return {
        "schema": FROZEN_CASES_SCHEMA,
        "semantic_root": bundle["semantic_root"],
        "semantic_cases": semantic,
        "abi_cases": abi,
        "by_id": by_id,
        "semantic_ids": {row["id"] for row in semantic},
        "abi_ids": {row["id"] for row in abi},
    }


def current_semantic_root():
    return root_bundle(semantic_rows(), abi_rows())["semantic_root"]


def execution_results_root(domain, rows):
    if not isinstance(rows, list):
        return None
    canonical = sorted(
        [{"id": item["id"],
          "observed": item["observed"],
          "input_sha256": item["input_sha256"],
          "artifact_digest": item["artifact_digest"]}
         for item in rows],
        key=lambda item: item["id"])
    return digest(domain, canonical)


def validate_frozen_cases(data, label="FROZEN"):
    if data.get("schema") != FROZEN_CASES_SCHEMA:
        fail(f"{label}-SCHEMA")
    authority = authority_frozen_cases()
    if data.get("semantic_root") != authority["semantic_root"]:
        fail(f"{label}-SEMANTIC-ROOT")
    for field, expected_len, auth_cases in (
        ("semantic_cases", 77, authority["semantic_cases"]),
        ("abi_cases", 54, authority["abi_cases"]),
    ):
        cases = data.get(field)
        if not isinstance(cases, list) or len(cases) != expected_len:
            fail(f"{label}-{field.upper()}-COUNT")
        seen = set()
        auth_by_id = {case["id"]: case for case in auth_cases}
        for case in cases:
            if not isinstance(case, dict):
                fail(f"{label}-CASE-SHAPE")
            case_id = case.get("id")
            if case_id in seen:
                fail(f"{label}-DUPLICATE-ID:{case_id}")
            seen.add(case_id)
            auth = auth_by_id.get(case_id)
            if auth is None:
                fail(f"{label}-UNKNOWN-ID:{case_id}")
            for key in ("policy", "variant", "expected", "input", "input_sha256"):
                if case.get(key) != auth[key]:
                    fail(f"{label}-CASE-MISMATCH:{case_id}:{key}")
            if digest("c32.input", case["input"]) != case["input_sha256"]:
                fail(f"{label}-INPUT-DIGEST:{case_id}")
        if seen != set(auth_by_id):
            fail(f"{label}-{field.upper()}-ID-SET")
    return authority


def validate_frozen_cases_file():
    if not FROZEN_CASES.exists():
        fail("FROZEN-MISSING")
    return validate_frozen_cases(loads_strict_json(FROZEN_CASES.read_text(), "FROZEN"))


def frozen_authority():
    """Validated frozen file authority, invalidated when file bytes change."""
    global _FROZEN_AUTHORITY, _FROZEN_AUTHORITY_BYTES
    if not FROZEN_CASES.exists():
        fail("FROZEN-MISSING")
    current = FROZEN_CASES.read_bytes()
    if _FROZEN_AUTHORITY is not None and _FROZEN_AUTHORITY_BYTES != current:
        _FROZEN_AUTHORITY = None
    if _FROZEN_AUTHORITY is None:
        _FROZEN_AUTHORITY_BYTES = current
        _FROZEN_AUTHORITY = validate_frozen_cases(
            loads_strict_json(current.decode(), "FROZEN"))
    return _FROZEN_AUTHORITY


def load_manifest():
    return loads_strict_json(MANIFEST.read_text(), "MANIFEST")


def validate_execution_rows(rows, required_ids, authority_by_id, label):
    if not isinstance(rows, list):
        fail(f"{label}-SHAPE")
    present = [row.get("id") for row in rows]
    if len(present) != len(set(present)):
        fail(f"{label}-DUPLICATE-ID")
    if set(present) != required_ids:
        fail(f"{label}-ID-SET")
    for row in rows:
        case_id = row.get("id")
        auth = authority_by_id.get(case_id)
        if auth is None:
            fail(f"{label}-UNKNOWN-ID:{case_id}")
        if row.get("input_sha256") != auth["input_sha256"]:
            fail(f"{label}-INPUT-SHA256:{case_id}")
        if not re.fullmatch(r"[0-9a-f]{64}", row.get("input_sha256", "")):
            fail(f"{label}-INPUT-SHA256-FORMAT:{case_id}")


FC05_DISPATCH_STEMS = frozenset({"vault", "dispatch", "port"})
FC06_CLAIM_STEMS = frozenset({"port", "claim"})
FC06_DISPATCH_STEMS = frozenset({"port", "dispatch"})
FROZEN_DISPATCH_PATHS = {
    "FC05": frozenset({
        "examples/family/contracts/FC05-vault-claim-cancel/pascard/vault.pascard",
        "examples/family/contracts/FC05-vault-claim-cancel/adabasic/port.abas",
        "examples/family/contracts/FC05-vault-claim-cancel/karda/port.karda",
        "examples/family/contracts/FC05-vault-claim-cancel/cardalog/dispatch.clog",
    }),
    "FC06": frozenset({
        "examples/family/contracts/FC06-htlc-hashlock/pascard/port.pascard",
        "examples/family/contracts/FC06-htlc-hashlock/adabasic/port.abas",
        "examples/family/contracts/FC06-htlc-hashlock/karda/port.karda",
        "examples/family/contracts/FC06-htlc-hashlock/cardalog/dispatch.clog",
    }),
}


def required_topology_blocker(policy, bindings):
    """Require one exact combined dispatcher for each multi-action policy."""
    if policy not in FROZEN_DISPATCH_PATHS:
        return None
    dispatch = [binding for binding in bindings
                if binding["role"] == "action-dispatch"]
    if not dispatch:
        return f"frozen {policy} action-dispatch source missing"
    if len(dispatch) != 1:
        return f"frozen {policy} requires exactly one action-dispatch source"
    if dispatch[0].get("path") not in FROZEN_DISPATCH_PATHS[policy]:
        return (f"frozen {policy} action-dispatch source is not an enrolled "
                "combined route")
    return None


def apply_topology_cap(level, reason, blocker):
    """Supporting sources may earn L0-L2, but cannot replace frozen roles."""
    if blocker and LEVEL_ORDER.index(level) > LEVEL_ORDER.index("L2"):
        return "L2", blocker
    return level, reason


def semantic_variant_for(policy, stem, declared_variant=None):
    """Map a compiled source stem to the frozen semantic variant it implements."""
    explicit = {
        ("FC00", "port"): "always-accept",
        ("FC01", "claim"): "vesting-claim",
        ("FC01", "port"): "vesting-claim",
        ("FC01", "refund"): "vesting-refund",
        ("FC02", "port"): "hello-owner",
        ("FC03", "port"): "multisig-threshold",
        ("FC04", "port"): "nft-mint-one-shot",
        ("FC07", "port"): "gift-simple",
        ("FC06", "claim"): "htlc-claim",
        ("FC06", "port"): "htlc-hashlock",
        ("FC06", "refund"): "htlc-refund",
        ("FC06", "dispatch"): "htlc-hashlock",
    }
    if (policy, stem) in explicit:
        return explicit[(policy, stem)]
    if policy == "FC05":
        return "vault-claim-cancel"
    if declared_variant:
        return declared_variant
    return stem


def abi_variant_for_stem(policy, stem, semantic_variant=None):
    if policy == "FC01":
        return "vesting-refund" if stem == "refund" else "vesting-claim"
    if policy == "FC05":
        return "vault-claim-cancel"
    if policy == "FC06":
        return "htlc-hashlock"
    if stem == "port":
        return semantic_variant_for(policy, stem)
    if semantic_variant:
        return semantic_variant
    return stem


def declared_implementation_keys(manifest):
    return {(row[0], row[1], row[2]) for row in manifest["implementation_rows"]}


def overlay_entry_key(path):
    parts = path.split("/")
    if len(parts) != 3:
        fail(f"OVERLAY-KEY-SHAPE:{path}")
    return tuple(parts)


def merge_l4_facts_field(fields, facts):
    """Canonical review merge: exactly one l4_facts key."""
    if not isinstance(fields, dict):
        fail("REVIEW-FIELD-SHAPE")
    merged = {key: value for key, value in fields.items() if key != "l4_facts"}
    merged["l4_facts"] = facts
    return merged

# This constant is changed only after the executable evaluator and lock tests pass.
EXPECTED_SEMANTIC_ROOT = "1afb71b30db7b7d7ec21019e5341c2d9abd1289b07f8cb6db91982a7aba94db6"
MANUAL_HASHES = {
    "examples/family/README.md":"19cee48fa27cce73ca86958f729b473a28737ba30eb626863f973bc6dbc781d4",
    "examples/family/PORTFOLIO.md":"7bd5c27d4edacfcf1a7e4435049074ed7e354b4c1bb98975aa2c3d693687ec79",
    "examples/family/DEFECTS.md":"ff8dedc4496b05587c95b77b810cdfed59927922afc918c191d1dc3616069dd7",
    "examples/family/EXPOSE.md":"ced7000bfc658e286579280584c4bfe24168a262e97f0734160635d8555a1684",
    "examples/family/contracts/FC00-always-accept/SPEC.md":"0b2f736cf0ab3721e40db5e77cda7220f40e2982d2eb06238812a3c7080be797",
    "examples/family/contracts/FC00-always-accept/STATUS.md":"7562de6e4854fd51ce67fb48d724b14258dfbc52f0095050d3409ae31d933c36",
    "examples/family/contracts/FC01-vesting/SPEC.md":"18562665a0e4354227b0670f8b2c8f73a63dea5873d39e8a83f259aaccfeed1f",
    "examples/family/contracts/FC01-vesting/STATUS.md":"e13f4b86638399c5ea8e15ccd41835e7f3d687f34024fbace2d16987b31e35d0",
    "examples/family/contracts/FC02-hello-owner/SPEC.md":"1bac6bfbc4fccf9adae6108dd3518ed52f20bee198c2bee16eac19e2766d8414",
    "examples/family/contracts/FC02-hello-owner/STATUS.md":"e6bd70ed6059643dd16c459f3cdcec944b0999190442a46b0898d4bd52eaab6a",
    "examples/family/contracts/FC03-multisig-threshold/SPEC.md":"b8c5a27d2df1f6c1188d885dab5ea7e8a86d2a661d8494b5887907cabd642904",
    "examples/family/contracts/FC03-multisig-threshold/STATUS.md":"73a0538eaf9f37f6e8d81467feb7f62879586fb89459b27570bbfffcafcb8fa5",
    "examples/family/contracts/FC04-nft-mint-one-shot/SPEC.md":"763ff9c0331253c371cc7fb157e836ff1cfe68cfeee35673ab2958a404dfbfd5",
    "examples/family/contracts/FC04-nft-mint-one-shot/STATUS.md":"54e82e1a48ffb633b1dab707591e5e6071f872c5ea2f8a0266ec96a7ca927d50",
    "examples/family/contracts/FC05-vault-claim-cancel/SPEC.md":"1027d3861b6c764f208872b74e27a97b39349bd7e1173423a677b7a761a64a86",
    "examples/family/contracts/FC05-vault-claim-cancel/STATUS.md":"6ea78f45361dd46c8751bffdb7eaa00d4446c69c6636301b5f791dbb21adfcfd",
    "examples/family/contracts/FC06-htlc-hashlock/SPEC.md":"993c1484dd135a41aa0cb5b593edb695e280a33ad83551c8969fc2f40ca6353c",
    "examples/family/contracts/FC06-htlc-hashlock/STATUS.md":"380fa4b824c5b4ab4e3383821fea22c7e64d062cf976912cfe2390a754b75ac4",
    "examples/family/contracts/FC07-gift-simple/SPEC.md":"b2b1bdb7a90e40eb6a5d5c3172243071489aa3b24fa9ef39edd00a33ce5453b4",
    "examples/family/contracts/FC07-gift-simple/STATUS.md":"28b3a38ac3ccaafb6a8197097acc4c935f7f1b4ad1ffac6a61f33c9f597ed7c3",
}
LANG_EXT = {".pascard": "PasCard", ".abas": "AdaBasic", ".karda": "Karda", ".clog": "CardaLog"}
LANG_DIR = {v: k for k, v in LANG_EXT.items()}
FC_NAMES = ["always-accept", "vesting", "hello-owner", "multisig-threshold",
            "nft-mint-one-shot", "vault-claim-cancel", "htlc-hashlock", "gift-simple"]
ABI_CATEGORIES = ["wrong-known-purpose", "unknown-scriptinfo-tag", "short-scriptinfo-fields",
                  "long-scriptinfo-fields", "malformed-outer-scriptcontext",
                  "malformed-consumed-txinfo-or-scriptinfo-field"]
VARIANTS = ["FC00:always-accept", "FC01:vesting-claim", "FC01:vesting-refund", "FC02:hello-owner",
            "FC03:multisig-threshold", "FC04:nft-mint-one-shot", "FC05:vault-claim-cancel",
            "FC06:htlc-hashlock", "FC07:gift-simple"]


def fail(message):
    raise ValueError(message)


def cjson(value):
    return json.dumps(value, ensure_ascii=False, sort_keys=True, separators=(",", ":"))


def digest(domain, value):
    encoded = cjson(value).encode()
    return hashlib.sha256(domain.encode() + len(encoded).to_bytes(8, "big") + encoded).hexdigest()


def B(hex_value):
    if isinstance(hex_value, bytes):
        hex_value = hex_value.hex()
    if not isinstance(hex_value, str) or len(hex_value) % 2 or not re.fullmatch(r"[0-9a-f]*", hex_value):
        fail("bad bytes")
    return ["b", hex_value]


def text_bytes(value):
    return B(value.encode())


def I(value):
    if isinstance(value, bool):
        fail("bad integer")
    return ["i", int(value)]


def C(tag, *fields):
    return ["c", int(tag), list(fields)]


def L(*items): return ["l", list(items)]
def M(*pairs): return ["m", [[key, value] for key, value in pairs]]
def clone(value): return json.loads(json.dumps(value))


def get(value, path):
    for index in path:
        value = value[index]
    return value


def put(value, path, replacement):
    if not path:
        fail("PATCH-ROOT")
    target = value
    for index in path[:-1]:
        target = target[index]
    target[path[-1]] = clone(replacement)


def validate_data(value):
    if not isinstance(value, list) or not value or value[0] not in {"b", "i", "c", "l", "m"}:
        fail("DATA-CONSTRUCTOR")
    kind = value[0]
    if kind == "b":
        if len(value) != 2 or not isinstance(value[1], str) or len(value[1]) % 2 or not re.fullmatch(r"[0-9a-f]*", value[1]):
            fail("DATA-BYTES")
    elif kind == "i":
        if len(value) != 2 or not isinstance(value[1], int) or isinstance(value[1], bool):
            fail("DATA-INTEGER")
    elif kind == "c":
        if len(value) != 3 or not isinstance(value[1], int) or value[1] < 0 or not isinstance(value[2], list):
            fail("DATA-CONSTR")
        for item in value[2]: validate_data(item)
    elif kind == "l":
        if len(value) != 2 or not isinstance(value[1], list): fail("DATA-LIST")
        for item in value[1]: validate_data(item)
    else:
        if len(value) != 2 or not isinstance(value[1], list): fail("DATA-MAP")
        keys = []
        for pair in value[1]:
            if not isinstance(pair, list) or len(pair) != 2: fail("DATA-MAP-PAIR")
            validate_data(pair[0]); validate_data(pair[1]); keys.append(cjson(pair[0]))
        if len(keys) != len(set(keys)): fail("DATA-DUPLICATE-KEY")


def expect_constr(value, tag=None, fields=None):
    if not isinstance(value, list) or len(value) != 3 or value[0] != "c": fail("SHAPE-CONSTR")
    if tag is not None and value[1] != tag: fail("SHAPE-TAG")
    if fields is not None and len(value[2]) != fields: fail("SHAPE-ARITY")
    return value[2]


def expect_bytes(value, length=None):
    if not isinstance(value, list) or len(value) != 2 or value[0] != "b": fail("SHAPE-BYTES")
    raw = bytes.fromhex(value[1])
    if length is not None and len(raw) != length: fail("SHAPE-BYTES-LENGTH")
    return raw


def expect_int(value):
    if not isinstance(value, list) or len(value) != 2 or value[0] != "i" or isinstance(value[1], bool): fail("SHAPE-INT")
    return value[1]


def expect_list(value):
    if not isinstance(value, list) or len(value) != 2 or value[0] != "l": fail("SHAPE-LIST")
    return value[1]


def expect_map(value):
    if not isinstance(value, list) or len(value) != 2 or value[0] != "m": fail("SHAPE-MAP")
    return value[1]


def credential(name):
    return B(hashlib.sha256(("c32.credential:" + name).encode()).digest()[:28])


CREDENTIALS = {name: credential(name) for name in ("ben", "cust", "owner", "buyer", "seller", "a1", "a2", "a3", "other")}
PREIMAGE = b"c32-r6-preimage"
HASHLOCK_HEX = hashlib.sha256(PREIMAGE).hexdigest()
HELLO_HEX = b"Hello, World!".hex()
FC01_DEADLINE, FC01_MIN_PAYMENT, FC05_MIN_PAYMENT = 1000, 40, 40
AUTHORIZED_SET = ("a1", "a2", "a3")
CURRENT_POLICY_HEX = hashlib.sha256(b"c32.fc04.current-policy").digest()[:28].hex()
AUTHORITY_TXID_HEX = "11" * 32
ADA_POLICY_HEX, ADA_TOKEN_HEX = "", ""

CELL_PURPOSE_REGISTRY = {
    f"FC{i:02d}": ("minting" if i == 4 else "spending") for i in range(8)
}


POLICIES = {
    "FC00": {"policy": "FC00", "purpose": "v3", "script": "spending",
             "meaning": "accept any well-formed datum and redeemer under exact Spending ScriptContext",
             "constants": {"outer": "Constr0[TxInfo16,Redeemer,ScriptInfo]", "result": "success-unit"}},
    "FC01": {"policy": "FC01", "purpose": "v3", "script": "spending",
             "meaning": "Claim ben signer and lower validity >= 1000; Refund cust signer; payment/time unused",
             "constants": {"deadline": 1000, "claim_credential": "ben", "refund_credential": "cust"}},
    "FC02": {"policy": "FC02", "purpose": "v3", "script": "spending",
             "meaning": "exact Hello, World! redeemer bytes and datum owner signer",
             "constants": {"message_hex": HELLO_HEX, "datum_field_order": ["owner"]}},
    "FC03": {"policy": "FC03", "purpose": "v3", "script": "spending",
             "meaning": "at least two distinct authorized signers, max eight signer inputs",
             "constants": {"authorized_set": list(AUTHORIZED_SET), "maximum_signers": 8}},
    "FC04": {"policy": "FC04", "purpose": "v3", "script": "minting",
             "meaning": "authority input exactly once and one current-policy token name quantity one",
             "constants": {"authority_txid": AUTHORITY_TXID_HEX, "authority_index": 0,
                            "current_policy": CURRENT_POLICY_HEX, "required_quantity": 1}},
    "FC05": {"policy": "FC05", "purpose": "v3", "script": "spending",
             "meaning": "dispatch Claim ben/time/paid-to >= 40 or Cancel cust; unknown/arity reject",
             "constants": {"datum_field_order": ["beneficiary", "custodian", "deadline", "minimum_payment"],
                            "deadline": 1000, "minimum_payment": 40}},
    "FC06": {"policy": "FC06", "purpose": "v3", "script": "spending",
             "meaning": "Claim sha256(preimage)=hashlock and buyer signer; Refund seller signer and lower > deadline",
             "constants": {"datum_field_order": ["seller", "buyer", "sha256_hashlock", "deadline"]}},
    "FC07": {"policy": "FC07", "purpose": "v3", "script": "spending",
             "meaning": "datum beneficiary credential is signed; all other tested context fields unused",
             "constants": {"datum_field_order": ["beneficiary"]}},
}


def outref(index=0, txid=AUTHORITY_TXID_HEX): return C(0, B(txid), I(index))


def address(name): return C(0, C(0, CREDENTIALS[name]), C(1))


def value(ada=0, extra=None):
    pairs = [(B(ADA_POLICY_HEX), M((B(ADA_TOKEN_HEX), I(ada))))]
    if extra:
        pairs.extend(extra)
    return M(*pairs)


# --- Canonical Plutus V3 constructors (tags from plutus_v3.ml) ---
# Maybe Just = Constr 0 [a]; Maybe Nothing = Constr 1 []
# OutputDatum NoOutputDatum = Constr 0 []; inline = Constr 2 [Datum]
# Bool False = Constr 0 []; True = Constr 1 []
def maybe_just(value): return C(0, value)
def maybe_nothing(): return C(1)
def no_output_datum(): return C(0)


def txout(name="other", ada=0):
    return C(0, address(name), value(ada), no_output_datum(), maybe_nothing())


def txin(index=0): return C(0, outref(index), txout("other", 0))


def bound(number, closed=True):
    return C(0, C(1, I(number)), C(1) if closed else C(0))


def interval(lower=1000, upper=2000):
    return C(0, bound(lower, True), bound(upper, False))


def txinfo(inputs=None, outputs=None, mint=None, signers=None, lower=1000, upper=2000,
           fee=2, txid="22" * 32):
    return C(0, L(*(list(inputs) if inputs is not None else [txin()])),
             L(), L(*(list(outputs) if outputs is not None else [txout("ben", 40)])), I(fee),
             mint if mint is not None else value(0, [(B("aa" * 28), M((B("bb"), I(1))))]),
             L(), M(), interval(lower, upper), L(*(list(signers) if signers is not None else
             [CREDENTIALS["a1"], CREDENTIALS["a2"]])), M(), M(), B(txid), M(), L(),
             maybe_nothing(), maybe_nothing())


def context(script_tag=1, datum=None, redeemer=None, inputs=None, outputs=None,
            mint=None, signers=None, lower=1000, upper=2000, fee=2,
            txid="22" * 32):
    """Canonical V3 ScriptContext for Spending or Minting."""
    if script_tag == 1:
        payload = datum if datum is not None else C(0)
        script = C(1, outref(), maybe_just(payload))
    else:
        script = C(0, B(CURRENT_POLICY_HEX))
    return C(0, txinfo(inputs, outputs, mint, signers, lower, upper, fee, txid),
             redeemer if redeemer is not None else C(0), script)


TXINFO, REDEEMER, SCRIPTINFO = (2, 0), (2, 1), (2, 2)
def txfield(index): return TXINFO + (2, index)
def script_datum_base(): return SCRIPTINFO + (2, 1, 2, 0)
def datum_path(index): return script_datum_base() + (2, index)
DATUM_PATH = script_datum_base()
# Retained aliases for callers of the partial FC05/FC06 candidate.
def v3_script_datum_base(): return script_datum_base()
def v3_datum_path(index): return datum_path(index)
V3_DATUM_PATH = DATUM_PATH
MINT_PATH = txfield(4)
SIGNERS_PATH = txfield(8)
LOWER_PATH = txfield(7) + (2, 0, 2, 0, 2, 0)
UPPER_PATH = txfield(7) + (2, 1, 2, 0, 2, 0)
OUTPUTS_PATH = txfield(2)
OUTPUT_ADA_AMOUNT_PATH = OUTPUTS_PATH + (1, 0, 2, 1, 1, 0, 1, 1, 0, 1)


def patch(path, before, after, dimension):
    return {"dimension": dimension, "path": list(path), "before": before, "after": after}


@dataclass(frozen=True)
class Case:
    id: str
    policy: str
    variant: str
    expected: str
    base: str
    change: dict | None = None
    boundary: str = "none"


BASES = {
    "FC00": context(datum=C(0), redeemer=C(0)),
    "FC01-claim": context(datum=C(0, CREDENTIALS["ben"], I(FC01_DEADLINE)), redeemer=C(0), signers=[CREDENTIALS["ben"]]),
    "FC01-refund": context(datum=C(0, CREDENTIALS["cust"], I(FC01_DEADLINE)), redeemer=C(1), signers=[CREDENTIALS["cust"]], lower=1001),
    "FC02": context(datum=C(0, CREDENTIALS["owner"]), redeemer=B(HELLO_HEX), signers=[CREDENTIALS["owner"]]),
    "FC03": context(datum=C(0), redeemer=C(0), signers=[CREDENTIALS["a1"], CREDENTIALS["a2"]]),
    "FC04": context(script_tag=0, inputs=[txin(0)], signers=[CREDENTIALS["a1"]],
                    mint=M((B(CURRENT_POLICY_HEX), M((B("bb"), I(1))))), datum=C(0)),
    "FC05-claim": context(datum=C(0, CREDENTIALS["ben"], CREDENTIALS["cust"], I(1000), I(40)),
                          redeemer=C(0), signers=[CREDENTIALS["ben"]], outputs=[txout("ben", 40)]),
    "FC05-cancel": context(datum=C(0, CREDENTIALS["ben"], CREDENTIALS["cust"], I(1000), I(40)),
                           redeemer=C(1), signers=[CREDENTIALS["cust"]], outputs=[txout("ben", 40)]),
    "FC06-claim": context(datum=C(0, CREDENTIALS["seller"], CREDENTIALS["buyer"], B(HASHLOCK_HEX), I(1000)),
                          redeemer=C(0, B(PREIMAGE)), signers=[CREDENTIALS["buyer"]]),
    "FC06-refund": context(datum=C(0, CREDENTIALS["seller"], CREDENTIALS["buyer"], B(HASHLOCK_HEX), I(1000)),
                           redeemer=C(1), signers=[CREDENTIALS["seller"]], lower=1001),
    "FC07": context(datum=C(0, CREDENTIALS["ben"]), redeemer=C(0), signers=[CREDENTIALS["ben"]]),
}
BASE_FOR_VARIANT = {"always-accept": "FC00", "vesting-claim": "FC01-claim", "vesting-refund": "FC01-refund",
                    "hello-owner": "FC02", "multisig-threshold": "FC03", "nft-mint-one-shot": "FC04",
                    "vault-claim-cancel": "FC05-claim", "htlc-hashlock": "FC06-claim",
                    "gift-simple": "FC07"}
BASE_SPECS = [
    type("BaseSpec", (), {"base": base, "policy": policy, "variant": variant})
    for base, policy, variant in (("FC00", "FC00", "always-accept"), ("FC01-claim", "FC01", "vesting-claim"),
                                  ("FC01-refund", "FC01", "vesting-refund"), ("FC02", "FC02", "hello-owner"),
                                  ("FC03", "FC03", "multisig-threshold"), ("FC04", "FC04", "nft-mint-one-shot"),
                                  ("FC05-claim", "FC05", "vault-claim-cancel"), ("FC05-cancel", "FC05", "vault-claim-cancel"),
                                  ("FC06-claim", "FC06", "htlc-hashlock"), ("FC06-refund", "FC06", "htlc-hashlock"),
                                  ("FC07", "FC07", "gift-simple"))]


def _cases():
    cases = []
    def add(case_id, policy, variant, expected, base, change=None, boundary="none"):
        cases.append(Case(case_id, policy, variant, expected, base, change, boundary))
    add("fc00-accept", "FC00", "always-accept", "success-unit", "FC00")
    add("fc00-datum-arbitrary", "FC00", "always-accept", "success-unit", "FC00", patch(DATUM_PATH, C(0), C(7), "spending.datum"))
    add("fc00-redeemer-arbitrary", "FC00", "always-accept", "success-unit", "FC00", patch(REDEEMER, C(0), C(7), "context.redeemer"))
    add("fc01-claim-accept", "FC01", "vesting-claim", "success-unit", "FC01-claim")
    add("fc01-claim-early", "FC01", "vesting-claim", "validator-failure", "FC01-claim", patch(LOWER_PATH, I(1000), I(999), "tx.validity.lower"))
    add("fc01-claim-missing-beneficiary", "FC01", "vesting-claim", "validator-failure", "FC01-claim", patch(DATUM_PATH, C(0, CREDENTIALS["ben"], I(1000)), C(0, I(1000)), "spending.datum.beneficiary"))
    add("fc01-claim-wrong-signer", "FC01", "vesting-claim", "validator-failure", "FC01-claim", patch(SIGNERS_PATH, L(CREDENTIALS["ben"]), L(CREDENTIALS["other"]), "tx.signatories"))
    add("fc01-claim-payment-noninterference", "FC01", "vesting-claim", "success-unit", "FC01-claim", patch(OUTPUT_ADA_AMOUNT_PATH, I(40), I(0), "tx.outputs.payment"))
    add("fc01-refund-accept", "FC01", "vesting-refund", "success-unit", "FC01-refund", boundary="lower+1")
    add("fc01-refund-wrong-custodian", "FC01", "vesting-refund", "validator-failure", "FC01-refund", patch(SIGNERS_PATH, L(CREDENTIALS["cust"]), L(CREDENTIALS["other"]), "tx.signatories"), "lower+1")
    add("fc01-refund-missing-custodian", "FC01", "vesting-refund", "validator-failure", "FC01-refund", patch(SIGNERS_PATH, L(CREDENTIALS["cust"]), L(), "tx.signatories"), "lower+1")
    add("fc01-refund-time-noninterference", "FC01", "vesting-refund", "success-unit", "FC01-refund", patch(UPPER_PATH, I(2000), I(1999), "tx.validity.upper"), "lower+1")
    add("fc01-refund-payment-noninterference", "FC01", "vesting-refund", "success-unit", "FC01-refund", patch(OUTPUT_ADA_AMOUNT_PATH, I(40), I(0), "tx.outputs.payment"), "lower+1")
    hello = B(HELLO_HEX)
    add("fc02-accept", "FC02", "hello-owner", "success-unit", "FC02")
    add("fc02-message-missing-bang", "FC02", "hello-owner", "validator-failure", "FC02", patch(REDEEMER, hello, B(HELLO_HEX[:-2]), "context.redeemer"))
    add("fc02-message-extra-nul", "FC02", "hello-owner", "validator-failure", "FC02", patch(REDEEMER, hello, B(HELLO_HEX + "00"), "context.redeemer"))
    add("fc02-message-wrong", "FC02", "hello-owner", "validator-failure", "FC02", patch(REDEEMER, hello, B("00"), "context.redeemer"))
    add("fc02-redeemer-wrong-data-shape", "FC02", "hello-owner", "validator-failure", "FC02", patch(REDEEMER, hello, C(0), "context.redeemer"))
    add("fc02-owner-signer", "FC02", "hello-owner", "validator-failure", "FC02", patch(SIGNERS_PATH, L(CREDENTIALS["owner"]), L(CREDENTIALS["other"]), "tx.signatories"))
    add("fc02-output-noninterference", "FC02", "hello-owner", "success-unit", "FC02", patch(OUTPUT_ADA_AMOUNT_PATH, I(40), I(0), "tx.outputs.payment"))
    add("fc02-unused-context-noninterference", "FC02", "hello-owner", "success-unit", "FC02", patch(txfield(3), I(2), I(3), "tx.fee"))
    signer_base = L(CREDENTIALS["a1"], CREDENTIALS["a2"])
    for case_id, expected, signers in (("fc03-accept", "success-unit", signer_base),
        ("fc03-a1-a1-a2-accept", "success-unit", L(CREDENTIALS["a1"], CREDENTIALS["a1"], CREDENTIALS["a2"])),
        ("fc03-a1-a2-other-accept", "success-unit", L(CREDENTIALS["a1"], CREDENTIALS["a2"], CREDENTIALS["other"])),
        ("fc03-a1-a1-reject", "validator-failure", L(CREDENTIALS["a1"], CREDENTIALS["a1"])),
        ("fc03-a1-other-reject", "validator-failure", L(CREDENTIALS["a1"], CREDENTIALS["other"])),
        ("fc03-one-reject", "validator-failure", L(CREDENTIALS["a1"])),
        ("fc03-none-reject", "validator-failure", L()),
        ("fc03-more-than-eight-reject", "validator-failure", L(*([CREDENTIALS["a1"]] * 9)))):
        change = None if case_id == "fc03-accept" else patch(SIGNERS_PATH, signer_base, signers, "tx.signatories")
        add(case_id, "FC03", "multisig-threshold", expected, "FC03", change)
    for case_id, expected, mint in (("fc04-accept", "success-unit", None),
        ("fc04-missing-authority", "validator-failure", M((B(CURRENT_POLICY_HEX), M((B("bb"), I(1)))))),
        ("fc04-duplicate-authority", "validator-failure", L(txin(0), txin(0))),
        ("fc04-wrong-authority", "validator-failure", L(txin(2))),
        ("fc04-mint-missing", "validator-failure", M()),
        ("fc04-mint-current-zero", "validator-failure", M((B(CURRENT_POLICY_HEX), M((B("bb"), I(0)))))),
        ("fc04-mint-current-extra-zero", "validator-failure", M((B(CURRENT_POLICY_HEX), M((B("bb"), I(1)), (B("cc"), I(0)))))),
        ("fc04-mint-alternate-token-accept", "success-unit", M((B(CURRENT_POLICY_HEX), M((B("cc"), I(1)))))),
        ("fc04-mint-unrelated-policy-accept", "success-unit", M((B(CURRENT_POLICY_HEX), M((B("bb"), I(1)))), (B("dd" * 28), M((B("ee"), I(2)))))),
        ("fc04-mint-wrong-policy", "validator-failure", M((B("ff" * 28), M((B("bb"), I(1)))))),
        ("fc04-mint-negative", "validator-failure", M((B(CURRENT_POLICY_HEX), M((B("bb"), I(-1)))))),
        ("fc04-input-noninterference", "success-unit", None)):
        if case_id == "fc04-accept": change = None
        elif case_id == "fc04-duplicate-authority": change = patch(txfield(0), L(txin(0)), mint, "tx.inputs")
        elif case_id == "fc04-wrong-authority": change = patch(txfield(0), L(txin(0)), mint, "tx.inputs")
        elif case_id == "fc04-input-noninterference": change = patch(txfield(1), L(), L(txin(9)), "tx.reference_inputs")
        elif case_id in {"fc04-missing-authority"}: change = patch(txfield(0), L(txin(0)), L(), "tx.inputs")
        else: change = patch(MINT_PATH, get(BASES["FC04"], MINT_PATH), mint, "tx.mint")
        add(case_id, "FC04", "nft-mint-one-shot", expected, "FC04", change)
    claim = C(0); cancel = C(1)
    specs = [("fc05-claim-accept", "success-unit", "FC05-claim", None),
             ("fc05-claim-wrong-signer", "validator-failure", "FC05-claim", patch(SIGNERS_PATH, L(CREDENTIALS["ben"]), L(CREDENTIALS["other"]), "tx.signatories")),
             ("fc05-claim-early", "validator-failure", "FC05-claim", patch(LOWER_PATH, I(1000), I(999), "tx.validity.lower")),
             ("fc05-claim-underpayment", "validator-failure", "FC05-claim", patch(OUTPUT_ADA_AMOUNT_PATH, I(40), I(39), "tx.outputs.payment")),
             ("fc05-cancel-accept", "success-unit", "FC05-cancel", None),
             ("fc05-cancel-wrong-custodian", "validator-failure", "FC05-cancel", patch(SIGNERS_PATH, L(CREDENTIALS["cust"]), L(CREDENTIALS["other"]), "tx.signatories")),
             ("fc05-unknown", "validator-failure", "FC05-claim", patch(REDEEMER, claim, C(9), "context.redeemer")),
             ("fc05-claim-wrong-arity", "validator-failure", "FC05-claim", patch(REDEEMER, claim, C(0, I(1)), "context.redeemer")),
             ("fc05-cancel-wrong-arity", "validator-failure", "FC05-cancel", patch(REDEEMER, cancel, C(1, I(1)), "context.redeemer")),
             ("fc05-claim-fee-noninterference", "success-unit", "FC05-claim", patch(txfield(3), I(2), I(7), "tx.fee")),
             ("fc05-cancel-fee-noninterference", "success-unit", "FC05-cancel", patch(txfield(3), I(2), I(7), "tx.fee")),
             ("fc05-cancel-payment-noninterference", "success-unit", "FC05-cancel", patch(OUTPUT_ADA_AMOUNT_PATH, I(40), I(0), "tx.outputs.payment")),
             ("fc05-cancel-time-noninterference", "success-unit", "FC05-cancel", patch(LOWER_PATH, I(1000), I(1), "tx.validity.lower"))]
    for case_id, expected, base, change in specs: add(case_id, "FC05", "vault-claim-cancel", expected, base, change)
    fc6_claim = BASES["FC06-claim"]; fc6_refund = BASES["FC06-refund"]
    add("fc06-claim-accept", "FC06", "htlc-hashlock", "success-unit", "FC06-claim")
    add("fc06-unknown-action", "FC06", "htlc-hashlock", "validator-failure", "FC06-claim", patch(REDEEMER, C(0, B(PREIMAGE)), C(9), "context.redeemer"))
    add("fc06-wrong-preimage", "FC06", "htlc-hashlock", "validator-failure", "FC06-claim", patch(REDEEMER, C(0, B(PREIMAGE)), C(0, text_bytes("wrong")), "claim.redeemer.preimage"))
    add("fc06-empty-preimage", "FC06", "htlc-hashlock", "validator-failure", "FC06-claim", patch(REDEEMER, C(0, B(PREIMAGE)), C(0, B("")), "claim.redeemer.preimage"))
    add("fc06-wrong-hash", "FC06", "htlc-hashlock", "validator-failure", "FC06-claim", patch(datum_path(2), B(HASHLOCK_HEX), B(hashlib.sha256(b"wrong-hash").digest()), "datum.hashlock"))
    add("fc06-missing-buyer", "FC06", "htlc-hashlock", "validator-failure", "FC06-claim", patch(SIGNERS_PATH, L(CREDENTIALS["buyer"]), L(), "tx.signatories"))
    add("fc06-wrong-buyer", "FC06", "htlc-hashlock", "validator-failure", "FC06-claim", patch(datum_path(1), CREDENTIALS["buyer"], CREDENTIALS["other"], "datum.buyer"))
    add("fc06-datum-wrong-arity", "FC06", "htlc-hashlock", "validator-failure", "FC06-claim", patch(DATUM_PATH, get(fc6_claim, DATUM_PATH), C(0, CREDENTIALS["seller"], CREDENTIALS["buyer"], B(HASHLOCK_HEX)), "datum.arity"))
    add("fc06-claim-redeemer-wrong-arity", "FC06", "htlc-hashlock", "validator-failure", "FC06-claim", patch(REDEEMER, C(0, B(PREIMAGE)), C(0), "claim.redeemer.arity"))
    add("fc06-refund-accept", "FC06", "htlc-hashlock", "success-unit", "FC06-refund", boundary="lower+1")
    add("fc06-refund-lower-equal", "FC06", "htlc-hashlock", "validator-failure", "FC06-refund", patch(LOWER_PATH, I(1001), I(1000), "tx.validity.lower"), "lower+1")
    add("fc06-refund-lower-minus-one", "FC06", "htlc-hashlock", "validator-failure", "FC06-refund", patch(LOWER_PATH, I(1001), I(999), "tx.validity.lower"), "lower+1")
    add("fc06-refund-missing-seller", "FC06", "htlc-hashlock", "validator-failure", "FC06-refund", patch(SIGNERS_PATH, L(CREDENTIALS["seller"]), L(), "tx.signatories"), "lower+1")
    add("fc06-refund-wrong-seller", "FC06", "htlc-hashlock", "validator-failure", "FC06-refund", patch(datum_path(0), CREDENTIALS["seller"], CREDENTIALS["other"], "datum.seller"), "lower+1")
    add("fc06-refund-buyer-noninterference", "FC06", "htlc-hashlock", "success-unit", "FC06-refund", patch(datum_path(1), CREDENTIALS["buyer"], CREDENTIALS["other"], "datum.buyer"), "lower+1")
    add("fc06-refund-hashlock-noninterference", "FC06", "htlc-hashlock", "success-unit", "FC06-refund", patch(datum_path(2), B(HASHLOCK_HEX), B(hashlib.sha256(b"unused").digest()), "datum.hashlock"), "lower+1")
    add("fc06-refund-redeemer-wrong-arity", "FC06", "htlc-hashlock", "validator-failure", "FC06-refund", patch(REDEEMER, C(1), C(1, I(1)), "refund.redeemer.arity"), "lower+1")
    add("fc07-accept", "FC07", "gift-simple", "success-unit", "FC07")
    add("fc07-wrong-beneficiary", "FC07", "gift-simple", "validator-failure", "FC07", patch(datum_path(0), CREDENTIALS["ben"], CREDENTIALS["other"], "datum.beneficiary"))
    add("fc07-wrong-signer", "FC07", "gift-simple", "validator-failure", "FC07", patch(SIGNERS_PATH, L(CREDENTIALS["ben"]), L(CREDENTIALS["other"]), "tx.signatories"))
    add("fc07-missing-signer", "FC07", "gift-simple", "validator-failure", "FC07", patch(SIGNERS_PATH, L(CREDENTIALS["ben"]), L(), "tx.signatories"))
    add("fc07-wrong-redeemer", "FC07", "gift-simple", "success-unit", "FC07", patch(REDEEMER, C(0), C(1), "context.redeemer"))
    add("fc07-unrelated-txid-noninterference", "FC07", "gift-simple", "success-unit", "FC07", patch(txfield(11), B("22" * 32), B("33" * 32), "tx.tx_id"))
    return cases


CASES = _cases()


def parse_context(raw):
    validate_data(raw)
    fields = expect_constr(raw, 0, 3)
    tx_fields = expect_constr(fields[0], 0, 16)
    expect_list(tx_fields[0]); expect_list(tx_fields[1]); expect_list(tx_fields[2]); expect_int(tx_fields[3])
    expect_map(tx_fields[4]); expect_list(tx_fields[5]); expect_map(tx_fields[6]); parse_interval(tx_fields[7])
    for signer in expect_list(tx_fields[8]): expect_bytes(signer, 28)
    expect_map(tx_fields[9]); expect_map(tx_fields[10]); expect_bytes(tx_fields[11], 32); expect_map(tx_fields[12]); expect_list(tx_fields[13])
    parse_treasury_field(tx_fields[14]); parse_treasury_field(tx_fields[15])
    for item in expect_list(tx_fields[0]): parse_txin(item)
    for item in expect_list(tx_fields[1]): parse_txin(item)
    for item in expect_list(tx_fields[2]): parse_txout(item)
    parse_value(tx_fields[4])
    return fields[0], fields[1], fields[2]


def parse_treasury_field(raw):
    """Parse canonical Maybe Lovelace (Just=Constr 0; Nothing=Constr 1)."""
    fields = expect_constr(raw, fields=None)
    if raw[1] == 1:
        if fields: fail("SHAPE-TREASURY-NOTHING")
    elif raw[1] == 0:
        if len(fields) != 1: fail("SHAPE-TREASURY-JUST")
        expect_int(fields[0])
    else:
        fail("SHAPE-TREASURY")


def parse_interval(raw):
    lower, upper = expect_constr(raw, 0, 2)
    parse_bound(lower, 1)  # canonical lower closure: True
    parse_bound(upper, 0)  # canonical upper closure: False


def parse_bound(raw, closure_tag):
    extended, closure = expect_constr(raw, 0, 2)
    fields = expect_constr(extended, fields=None)
    if extended[1] == 1:
        if len(fields) != 1: fail("SHAPE-EXTENDED-FINITE")
        expect_int(fields[0])
    elif extended[1] in (0, 2):
        if fields: fail("SHAPE-EXTENDED-INFINITE")
    else:
        fail("SHAPE-EXTENDED")
    expect_constr(closure, closure_tag, 0)


def parse_txin(raw):
    fields = expect_constr(raw, 0, 2)
    expect_constr(fields[0], 0, 2)
    parse_txout(fields[1])


def parse_value(raw):
    for key, inner in expect_map(raw):
        expect_bytes(key); pairs = expect_map(inner)
        for token, quantity in pairs: expect_bytes(token); expect_int(quantity)


def parse_txout(raw):
    fields = expect_constr(raw, 0, 4)
    address_fields = expect_constr(fields[0], 0, 2)
    expect_bytes(expect_constr(address_fields[0], 0, 1)[0], 28)
    expect_constr(address_fields[1], 1, 0)  # staking Nothing
    parse_value(fields[1])
    # Canonical OutputDatum: NoOutputDatum=0[], Hash=1[h], Inline=2[d].
    od = expect_constr(fields[2], fields=None)
    if fields[2][1] == 0:
        if len(od) != 0: fail("SHAPE-OUTPUT-DATUM")
    elif fields[2][1] == 1:
        if len(od) != 1: fail("SHAPE-OUTPUT-DATUM")
        expect_bytes(od[0])  # OutputDatumHash
    elif fields[2][1] == 2:
        if len(od) != 1: fail("SHAPE-OUTPUT-DATUM")
    else:
        fail("SHAPE-OUTPUT-DATUM-TAG")
    # reference script Maybe: Nothing = Constr 1 [] (canonical + legacy fixtures)
    expect_constr(fields[3], 1, 0)
    return fields


def parse_script(raw, expected):
    if expected == "spending":
        fields = expect_constr(raw, 1, 2)
        expect_constr(fields[0], 0, 2)
        maybe = fields[1]
        values = expect_constr(maybe, fields=None)
        if maybe[1] == 0 and len(values) == 1:
            pass  # Just Datum; validate_data already checked its payload.
        elif maybe[1] == 1 and len(values) == 0:
            pass  # Nothing
        else:
            fail("SHAPE-SCRIPTINFO-DATUM")
        return fields
    fields = expect_constr(raw, 0, 1); expect_bytes(fields[0], 28); return fields


def data_bytes(value): return expect_bytes(value)
def data_int(value): return expect_int(value)
def data_fields(value, tag=None, arity=None): return expect_constr(value, tag, arity)
def signer_set(raw): return set(expect_list(raw))


def script_datum(script_fields):
    return expect_constr(script_fields[1], 0, 1)[0]


def lower_validity(tx):
    tx_fields = expect_constr(tx, 0, 16)
    interval_fields = expect_constr(tx_fields[7], 0, 2)
    finite = expect_constr(interval_fields[0], 0, 2)
    return data_int(expect_constr(finite[0], 1, 1)[0])


def address_credential(output):
    address_fields = expect_constr(expect_constr(output, 0, 4)[0], 0, 2)
    return expect_bytes(expect_constr(address_fields[0], 0, 1)[0], 28)


def total_paid_to(raw, credential_data):
    tx, _, _ = parse_context(raw)
    total = 0
    for output in expect_list(expect_constr(tx, 0, 16)[2]):
        fields = parse_txout(output)
        if address_credential(output) != expect_bytes(credential_data, 28): continue
        for currency, tokens in expect_map(fields[1]):
            if currency == B(ADA_POLICY_HEX):
                for token, quantity in expect_map(tokens):
                    if token == B(ADA_TOKEN_HEX): total += data_int(quantity)
    return total


def total_current_policy_tokens(raw):
    tx, _, script = parse_context(raw)
    policy = data_bytes(expect_constr(script, 0, 1)[0])
    entries = []
    for key, tokens in expect_map(expect_constr(tx, 0, 16)[4]):
        if data_bytes(key) == policy: entries.extend(expect_map(tokens))
    return len(entries)


def has_signer(tx, credential_data):
    return credential_data in expect_list(expect_constr(tx, 0, 16)[8])


def evaluate(policy, variant, raw):
    """Pure normalized evaluator. It consumes only policy, variant, raw Data, and frozen constants."""
    try:
        if policy not in POLICIES or variant not in BASE_FOR_VARIANT: return "validator-failure"
        tx, redeemer, script = parse_context(raw)
        expected_script = POLICIES[policy]["script"]
        script_fields = parse_script(script, expected_script)
        datum = script_datum(script_fields) if expected_script == "spending" else None
        if policy == "FC00": return "success-unit"
        if policy == "FC01":
            fields = data_fields(datum, 0, 2)
            credential_data, deadline = fields
            if variant == "vesting-claim":
                data_fields(redeemer, 0, 0)
                return "success-unit" if credential_data == CREDENTIALS["ben"] and has_signer(tx, credential_data) and lower_validity(tx) >= data_int(deadline) else "validator-failure"
            if variant == "vesting-refund":
                data_fields(redeemer, 1, 0)
                return "success-unit" if credential_data == CREDENTIALS["cust"] and has_signer(tx, credential_data) else "validator-failure"
            return "validator-failure"
        if policy == "FC02":
            owner = data_fields(datum, 0, 1)[0]
            return "success-unit" if data_bytes(redeemer) == bytes.fromhex(HELLO_HEX) and has_signer(tx, owner) else "validator-failure"
        if policy == "FC03":
            data_fields(datum, 0, 0); data_fields(redeemer, 0, 0)
            signers = expect_list(expect_constr(tx, 0, 16)[8])
            if len(signers) > 8: return "validator-failure"
            authorized = [CREDENTIALS[name] for name in AUTHORIZED_SET]
            return "success-unit" if len({cjson(item) for item in signers if item in authorized}) >= 2 else "validator-failure"
        if policy == "FC04":
            script_fields = parse_script(script, "minting")
            data_fields(redeemer, 0, 0)
            inputs = expect_list(expect_constr(tx, 0, 16)[0]); authority = outref()
            matching = [item for item in inputs if expect_constr(item, 0, 2)[0] == authority]
            if len(matching) != 1: return "validator-failure"
            current = data_bytes(script_fields[0]); entries = []
            for key, tokens in expect_map(expect_constr(tx, 0, 16)[4]):
                if data_bytes(key) == current: entries = expect_map(tokens)
            return "success-unit" if len(entries) == 1 and data_int(entries[0][1]) == 1 else "validator-failure"
        if policy == "FC05":
            fields = data_fields(datum, 0, 4)
            ben, cust, deadline, minimum = fields
            action = expect_constr(redeemer, fields=None)
            if redeemer[1] == 0 and len(action) == 0:
                return "success-unit" if has_signer(tx, ben) and lower_validity(tx) >= data_int(deadline) and total_paid_to(raw, ben) >= data_int(minimum) else "validator-failure"
            if redeemer[1] == 1 and len(action) == 0:
                return "success-unit" if has_signer(tx, cust) else "validator-failure"
            return "validator-failure"
        if policy == "FC06":
            # One qualifying variant only. Claim/Refund dispatch is redeemer-only:
            # Claim = Constr 0 [preimage bytes]; Refund = Constr 1 []; else reject.
            if variant != "htlc-hashlock":
                return "validator-failure"
            seller, buyer, hashlock, deadline = data_fields(datum, 0, 4)
            action = expect_constr(redeemer, fields=None)
            if redeemer[1] == 0 and len(action) == 1:
                preimage = action[0]
                return "success-unit" if data_bytes(hashlock) == hashlib.sha256(data_bytes(preimage)).digest() and has_signer(tx, buyer) else "validator-failure"
            if redeemer[1] == 1 and len(action) == 0:
                return "success-unit" if has_signer(tx, seller) and lower_validity(tx) > data_int(deadline) else "validator-failure"
            return "validator-failure"
        if policy == "FC07":
            beneficiary = data_fields(datum, 0, 1)[0]
            return "success-unit" if has_signer(tx, beneficiary) else "validator-failure"
        return "validator-failure"
    except (ValueError, IndexError, KeyError, TypeError):
        # DEF-G-11: only the Data-shape failure class counts as the contract
        # rejecting — expect_*/fail raise ValueError, malformed indices raise
        # IndexError/KeyError/TypeError. A bug in the oracle itself (NameError,
        # AttributeError, …) must surface instead of masquerading as
        # "validator-failure".
        return "validator-failure"


def materialize(case):
    tree = clone(BASES[case.base])
    if case.change:
        change = case.change
        if get(tree, change["path"]) != change["before"]: fail(f"PATCH-BEFORE:{case.id}")
        if change["after"] == change["before"]: fail(f"PATCH-NOOP:{case.id}")
        put(tree, change["path"], change["after"])
    validate_data(tree)
    return tree


def patch_transcript(change):
    return change if change else {"dimension": "base", "path": [], "before": None, "after": None}


def semantic_rows():
    rows = []
    for case in CASES:
        tree = materialize(case)
        observed = evaluate(case.policy, case.variant, tree)
        rows.append({"id": case.id, "policy": case.policy, "variant": case.variant,
                     "base": case.base, "expected": case.expected, "observed": observed,
                     "boundary": case.boundary, "dimension": patch_transcript(case.change)["dimension"],
                     "patch": patch_transcript(case.change), "input_sha256": digest("c32.input", tree)})
    return rows


def abi_transform(tree, category):
    transformed = clone(tree)
    if category == "wrong-known-purpose":
        old = get(transformed, SCRIPTINFO)
        new = (C(0, B(CURRENT_POLICY_HEX)) if old[1] == 1
               else C(1, outref(), maybe_just(C(0))))
        return [], old, new, SCRIPTINFO
    if category == "unknown-scriptinfo-tag":
        old = get(transformed, SCRIPTINFO); return [], old, C(99), SCRIPTINFO
    if category == "short-scriptinfo-fields":
        old = get(transformed, SCRIPTINFO); return [], old, C(old[1]), SCRIPTINFO
    if category == "long-scriptinfo-fields":
        old = get(transformed, SCRIPTINFO); return [], old, C(old[1], *old[2], C(0)), SCRIPTINFO
    if category == "malformed-outer-scriptcontext": return [], clone(transformed), text_bytes("bad"), []
    old = get(transformed, TXINFO); return [], old, text_bytes("bad"), TXINFO


def abi_rows():
    rows = []
    for variant_entry in VARIANTS:
        _, variant = variant_entry.split(":")
        base = BASE_FOR_VARIANT[variant]
        tree = clone(BASES[base])
        policy = variant_entry.split(":")[0]
        if evaluate(policy, variant, tree) != "success-unit": fail(f"ABI-BASE:{variant}")
        for category in ABI_CATEGORIES:
            _, before, after, path = abi_transform(tree, category)
            transformed = clone(tree)
            if path: put(transformed, path, after)
            else: transformed = clone(after)
            observed = evaluate(variant_entry.split(":")[0], variant, transformed)
            rows.append({"id": f"abi-{variant}-{category}", "variant": variant, "base": base,
                         "category": category, "expected": "validator-failure", "observed": observed,
                         "base_input_sha256": digest("c32.input", tree), "input_sha256": digest("c32.input", transformed),
                         "transform": {"category": category, "path": list(path), "before": before, "after": after}})
    return rows


def all_vector_rows(): return semantic_rows() + abi_rows()


VECTOR_SCHEMA = {"constructors": ["B", "I", "Constr", "List", "Map"],
                 "script_context": {"outer": ["Constr", 0, ["TxInfo16", "Redeemer", "ScriptInfo"]],
                                    "spending": ["Constr", 1, ["TxOutRef", "Maybe Datum"]],
                                    "minting": ["Constr", 0, ["CurrencySymbol"]]},
                 "selectors": {"datum": DATUM_PATH, "redeemer": REDEEMER, "txinfo": TXINFO,
                               "signatories": SIGNERS_PATH, "lower": LOWER_PATH, "mint": MINT_PATH,
                               "paid_to": OUTPUT_ADA_AMOUNT_PATH},
                 "case_fields": ["id", "policy", "variant", "base", "expected", "observed", "boundary", "dimension", "patch", "input_sha256"],
                 "outcomes": ["success-unit", "validator-failure"], "resource_taxonomy": ["cpu", "memory", "none"],
                 "abi_categories": ABI_CATEGORIES}


def policy_roots(policies=POLICIES): return [digest("c32.policy", policies[f"FC{i:02d}"]) for i in range(8)]
def bases_root(): return digest("c32.bases", [{"base": spec.base, "policy": spec.policy, "variant": spec.variant, "input": BASES[spec.base]} for spec in BASE_SPECS])


def semantic_root_for(semantic, abi, policies=POLICIES):
    vector_root = digest("c32.vector", {"semantic": semantic, "abi": abi})
    abi_root = digest("c32.abi", abi)
    return digest("c32.semantic", {"policy_roots": policy_roots(policies), "policy_table_root": digest("c32.policy-table", policies),
                                    "schema_root": digest("c32.vector-schema", VECTOR_SCHEMA), "bases_root": bases_root(),
                                    "vector_root": vector_root, "abi_root": abi_root,
                                    "abi_categories": ABI_CATEGORIES, "variants": VARIANTS})


def root_bundle(semantic=None, abi=None):
    semantic = semantic if semantic is not None else semantic_rows()
    abi = abi if abi is not None else abi_rows()
    return {"policy_roots": policy_roots(), "policy_table_root": digest("c32.policy-table", POLICIES),
            "vector_schema_root": digest("c32.vector-schema", VECTOR_SCHEMA), "bases_root": bases_root(),
            "vector_root": digest("c32.vector", {"semantic": semantic, "abi": abi}),
            "abi_root": digest("c32.abi", abi), "semantic_root": semantic_root_for(semantic, abi),
            "semantic_case_ids_sha256": digest("c32.semantic-case-ids", [row["id"] for row in semantic]),
            "abi_case_ids_sha256": digest("c32.abi-case-ids", [row["id"] for row in abi])}


def check_semantic_lock(manifest):
    rows = semantic_rows(); abi = abi_rows(); bundle = root_bundle(rows, abi); assertion = manifest["semantic_assertion"]
    if EXPECTED_SEMANTIC_ROOT != bundle["semantic_root"]: fail("CHECKER-ROOT-STALE")
    if assertion.get("semantic_cases") != 77 or assertion.get("abi_cases") != 54 or assertion.get("total_cases") != 131: fail("SEMANTIC-ASSERTION")
    for key, expected in bundle.items():
        if assertion.get(key) != expected: fail(f"SEMANTIC-LOCK:{key}")
    if assertion.get("expected_semantic_root") != bundle["semantic_root"]: fail("SEMANTIC-EXPECTED-ROOT")
    if any(row["observed"] != row["expected"] for row in rows + abi): fail("OUTCOME-MISMATCH")
    return bundle


CONJUNCT_CONTROLS = [
    ("FC01", "vesting-claim", [("fc01-claim-early", "validator-failure"), ("fc01-claim-wrong-signer", "validator-failure")]),
    ("FC02", "hello-owner", [("fc02-message-wrong", "validator-failure"), ("fc02-owner-signer", "validator-failure")]),
    ("FC03", "multisig-threshold", [("fc03-a1-a1-reject", "validator-failure"), ("fc03-more-than-eight-reject", "validator-failure")]),
    ("FC04", "nft-mint-one-shot", [("fc04-missing-authority", "validator-failure"), ("fc04-mint-current-extra-zero", "validator-failure")]),
    ("FC05", "vault-claim-cancel", [("fc05-claim-underpayment", "validator-failure"), ("fc05-cancel-wrong-custodian", "validator-failure")]),
    ("FC06", "htlc-hashlock", [("fc06-wrong-preimage", "validator-failure"), ("fc06-wrong-hash", "validator-failure"), ("fc06-missing-buyer", "validator-failure")]),
    ("FC07", "gift-simple", [("fc07-wrong-beneficiary", "validator-failure"), ("fc07-missing-signer", "validator-failure")]),
]


def tracked_files():
    try:
        raw = subprocess.check_output(
            ["git", "ls-files", "-z"], cwd=ROOT, stderr=subprocess.DEVNULL
        )
    except (FileNotFoundError, subprocess.CalledProcessError):
        # A clean `git archive` has no repository metadata.  The census only
        # consumes tracked paths below examples/ and comparison/, so those two
        # archive-owned trees are the complete deterministic fallback.  Do not
        # mask a broken Git checkout: fallback is valid only when .git is absent.
        if (ROOT / ".git").exists():
            raise
        inventory = []
        for relative_root in ("examples", "comparison"):
            directory = ROOT / relative_root
            if directory.exists():
                inventory.extend(
                    path.relative_to(ROOT).as_posix()
                    for path in directory.rglob("*")
                    if path.is_file() or path.is_symlink()
                )
        return sorted(inventory)
    return [item.decode() for item in raw.split(b"\0") if item]


# Trees below examples/ that the family census does not own.  The idiomatic
# corpus (examples/corpus-idiomatic, 620 translated sources added 2026-09-22
# after the last census pin) is a separate artifact set with its own parse-state
# ledgers and gates (corpus-idiomatic/cardano-2026-08-29/coverage.jsonl); it carries
# no family policy, route profile or level, so it has no census row.
CENSUS_EXCLUDED_TREES = ("examples/corpus-idiomatic/",)


def source_paths(tracked):
    paths = [p for p in tracked if p.startswith("examples/") and Path(p).suffix in LANG_EXT
             and not p.startswith(CENSUS_EXCLUDED_TREES)]
    paths += [p for p in tracked if p.startswith("examples/family/contracts/") and p.endswith("/CABOL.md")]
    return sorted(paths)


def derived_identity(path):
    if path.endswith("/CABOL.md"): return "CABOL", "reference", "cabol"
    ext = Path(path).suffix
    if ext not in LANG_EXT: fail("PATH-EXT")
    return LANG_EXT[ext], "frontend", ext[1:]


def fc_for_path(path):
    match = re.search(r"(?:^|/)FC(\d\d)-([A-Za-z0-9-]+)(?:/|$)", path)
    return "FC" + match.group(1) if match else None


def karda_lex(text):
    statements, current = [], []
    i = 0
    def finish():
        nonlocal current
        if current: statements.append(current)
        current = []
    while i < len(text):
        ch = text[i]
        if ch in "#%":
            while i < len(text) and text[i] != "\n": i += 1
            continue
        if ch in "\n;":
            finish(); i += 1; continue
        if ch.isspace(): i += 1; continue
        if ch == '"':
            i += 1; buffer = []
            while i < len(text):
                if text[i] == '"': i += 1; break
                if text[i] == "\\" and i + 1 < len(text) and text[i + 1] in {'"', "\\"}:
                    buffer.append(text[i + 1]); i += 2; continue
                buffer.append(text[i]); i += 1
            current.append(("STRING", "".join(buffer))); continue
        if ch.isalpha() or ch == "_":
            start = i; i += 1
            while i < len(text) and (text[i].isalnum() or text[i] in "_-"): i += 1
            current.append(("WORD", text[start:i].upper())); continue
        if ch == "(": current.append(("LPAREN", ch)); i += 1; continue
        if ch == ")": current.append(("RPAREN", ch)); i += 1; continue
        current.append(("OTHER", ch)); i += 1
    finish()
    return statements


def karda_table_tokens(text): return karda_lex(text)


def is_karda_table(path, data):
    if not path.endswith(".karda"): return False
    statements = karda_lex(data)
    retired = {"TABLE", "ROW", "SCHEMA", "THRESHOLD", "CONSTRAINT"}
    for tokens in statements:
        # A canonical Karda binding is `name: expr`, and every binding starts a
        # statement, so a retired word followed by a colon is an ordinary name.
        # The retired table forms never carried a colon. Mirrors the same rule
        # in src/karda/migration.ml; both had this false positive until
        # 2026-08-18, so `row:` was classified tabular while `rows:` was not.
        if tokens and tokens[0][0] == "WORD" and tokens[0][1] in retired \
           and not (len(tokens) > 1 and tokens[1] == ("OTHER", ":")): return True
        if tokens and tokens[0] == ("WORD", "ASSERT"):
            # R5: `ASSERT <value> IN SIGNERS` is Karda vector syntax for ANY
            # value, matching the shipped language boundary in
            # src/karda/migration.ml. The earlier census froze the exemption to
            # the literal "ben" fixture, which wrongly retired real signer
            # syntax for every other credential. Any other ASSERT form, arity,
            # or trailing token remains the retired table form.
            # Shape, not token count: this lexer starts identifiers on letters,
            # so a hex PKH beginning with a digit lexes as several tokens and a
            # fixed 4-token match rejected `ASSERT 0011ff IN SIGNERS` while
            # accepting `ASSERT ab11ff IN SIGNERS` -- about 6 in 16 real PKHs.
            # A retired keyword inside the credential is still table form.
            credential = tokens[1:-2]
            if len(tokens) >= 4 and tokens[-2] == ("WORD", "IN") \
               and tokens[-1] == ("WORD", "SIGNERS") and credential \
               and not any(t[0] == "WORD" and (t[1] in retired or t[1] == "SUM")
                           for t in credential): continue
            return True
        for a, b, c, d in zip(tokens, tokens[1:], tokens[2:], tokens[3:]):
            if [a, b, c, d] == [("WORD", "SUM"), ("LPAREN", "("), ("WORD", c[1]), ("RPAREN", ")")]: return True
    return False


# STABLE CENSUS-ID RULE (family-wide, 2026-11-26, lane-99 r33 B1).
# Census source ids are assigned ONCE and never renumbered: positional ids
# broke other languages' tests every time a lane enrolled rows (Karda
# test_enrolled_bounds_purpose pins e.g. FC00/always-accept = source-038).
# The committed map test/family/family_contract_coverage_ids.json is the
# authority: path -> id, seeded from the 2026-11-25 inventory.
# To enroll a NEW source: append its path to the map with the next free id
# (one past the current maximum; never reuse a retired id), append its row
# at the END of source_rows, and keep the rows listed in ascending numeric
# id order. Never reorder, delete, or reassign an existing row: the checker
# below (`source_rows`) rejects any drift, and the Karda enrolled-bounds
# suite pins the cross-language oracle ids.
def load_source_id_map():
    try:
        mapping = json.loads(SOURCE_ID_MAP.read_text())
    except OSError:
        fail("SOURCE-ID-MAP-MISSING")
    if not isinstance(mapping, dict): fail("SOURCE-ID-MAP-SHAPE")
    seen = set()
    for path, sid in mapping.items():
        if not isinstance(path, str) or not isinstance(sid, str) \
           or not re.fullmatch(r"source-\d{3}", sid): fail("SOURCE-ID-MAP-SHAPE")
        if sid in seen: fail("SOURCE-ID-MAP-DUP")
        seen.add(sid)
    return mapping


def source_rows(manifest, tracked):
    expected = source_paths(tracked); rows = manifest["source_rows"]
    id_map = load_source_id_map()
    if not isinstance(rows, list) or len(rows) != len(expected): fail("SOURCE-ROWS")
    if set(id_map) != set(expected): fail("SOURCE-ID-MAP-COVERAGE")
    paths, result, prev_num = [], [], -1
    for n, row in enumerate(rows):
        if not isinstance(row, list) or len(row) != 14: fail("SOURCE-WIDTH")
        sid, path, byte_count, sha, classification, policy, variants, true_form, group, route, invalid, artifact, level, gate = row
        if path in paths or id_map.get(path) != sid: fail("SOURCE-ID-PATH")
        number = int(sid[len("source-"):])
        if number <= prev_num: fail("SOURCE-ID-ORDER")
        prev_num = number
        actual = (ROOT / path).read_bytes(); lang, scope, kind = derived_identity(path)
        if len(actual) != byte_count or hashlib.sha256(actual).hexdigest() != sha: fail("SOURCE-DIGEST")
        if path.endswith("/CABOL.md") and (scope != "reference" or classification != "reference"): fail("CABOL-CLASS")
        if lang == "Karda":
            table = is_karda_table(path, actual.decode(errors="replace"))
            if table and (classification, policy, variants, true_form, level) != ("deprecated", None, [], False, "L0"): fail("KARDA-TABLE-OWNERSHIP")
            if not table and classification == "deprecated": fail("KARDA-COMPAT-OWNERSHIP")
        paths.append(path); result.append((path, lang, scope, kind, row))
    if set(paths) != set(expected): fail("SOURCE-INVENTORY")
    return result


def aiken_rows(manifest, tracked):
    expected = sorted(p for p in tracked if p.startswith("comparison/") and p.endswith(".ak")); rows = manifest["reference_rows"]
    # 2026-08-23: the count is derived from the tracked inventory rather than
    # hardcoded; the comparison fold (443483967) added four .ak files and the
    # pinned constant silently rotted into an AIKEN-INVENTORY failure.
    if len(rows) != len(expected): fail("AIKEN-COUNT")
    seen = []
    for n, row in enumerate(rows):
        if not isinstance(row, list) or len(row) != 9: fail("REFERENCE-WIDTH")
        rid, path, size, sha, policy, status, prov, qual, gate = row
        if rid != f"aiken-{n:02d}" or path in seen or path not in expected: fail("AIKEN-PATH")
        data = (ROOT / path).read_bytes()
        if len(data) != size or hashlib.sha256(data).hexdigest() != sha: fail("AIKEN-DIGEST")
        seen.append(path)
    if sorted(seen) != expected: fail("AIKEN-INVENTORY")
    return rows


def equality_check(manifest, src):
    actual = {}
    for path, _, _, _, _ in src:
        actual.setdefault(hashlib.sha256((ROOT / path).read_bytes()).hexdigest(), []).append(path)
    actual = {key: sorted(value) for key, value in actual.items() if len(value) > 1}; rows = manifest["equivalence_rows"]
    # Post surface-retirement (2026-08-27): family FC05 ports migrated to typed
    # canonical syntax; legacy vault teaching files moved under examples/*/legacy/.
    # No two tracked frontend sources share a byte-identical digest anymore.
    if len(rows) != 0: fail("EQUALITY-COUNT")
    seen, got = set(), {}
    for n, row in enumerate(rows):
        if not isinstance(row, list) or len(row) != 4: fail("EQUALITY-WIDTH")
        eid, sha, canonical, members = row
        if eid != f"eq-{n:02d}" or not isinstance(members, list) or len(members) < 2 or members != sorted(members): fail("EQUALITY-SHAPE")
        if canonical != members[0] or set(members) & seen: fail("EQUALITY-SYMMETRY")
        if hashlib.sha256((ROOT / canonical).read_bytes()).hexdigest() != sha: fail("EQUALITY-HASH")
        got[sha] = members; seen.update(members)
    if got != actual: fail("EQUALITY-MISMATCH")


def check_manifest_shape(manifest):
    root = {"schema", "columns", "source_rows", "equivalence_rows", "implementation_rows", "cell_rows", "reference_rows", "route_profiles", "artifact_profiles", "semantic_assertion", "inventory_assertion", "legacy_snapshot", "karda_boundary"}
    if set(manifest) != root or manifest["schema"] != {"name": "cabol.family-contract-coverage", "version": 5}: fail("SCHEMA-ROOT")
    if manifest.get("columns", {}).get("implementations") != [
            "policy", "language", "variant", "source_bindings",
            "declared_level", "first_gate"]:
        fail("SCHEMA-IMPLEMENTATION-COLUMNS")
    if len(cjson(manifest).encode()) > 180000 or len(cjson(manifest).splitlines()) > 3300: fail("SCHEMA-CAP")
    if "vector_rows" in cjson(manifest) or "vectors" in manifest: fail("VECTOR-AUTHORITY")


def live_inventory_counts(manifest, src):
    frontend = {language: 0 for language in LANG_DIR}
    showcase = {language: 0 for language in LANG_DIR}
    cabol_total = 0
    for _, language, scope, _, row in src:
        if scope == "reference":
            cabol_total += 1
        elif row[4] == "showcase":
            showcase[language] += 1
        else:
            frontend[language] += 1
    return {
        "frontend_by_language": frontend,
        "frontend_total": sum(frontend.values()),
        "showcase_by_language": showcase,
        "cabol_total": cabol_total,
        "source_total": len(src),
        "aiken_total": len(manifest["reference_rows"]),
        "equality_group_total": len(manifest["equivalence_rows"]),
        "implementation_total": len(manifest["implementation_rows"]),
        "cell_total": len(manifest["cell_rows"]),
    }


def check_inventory_assertion(manifest, src):
    # Count frontend and showcase ownership separately. These are source roles,
    # not an equal-per-language quota: a retired public source moves from the
    # frontend census to showcase history without creating a fake peer source.
    # The protected inventory assertion records the exact approved live counts.
    live = live_inventory_counts(manifest, src)
    if manifest["inventory_assertion"] != live:
        fail("INVENTORY-ASSERTION")
    if live["implementation_total"] != 40 or live["cell_total"] != 32:
        fail("EXPECTED-TOPOLOGY")


LEVEL_ORDER = ["L0", "L1", "L2", "L3", "L4"]


def derived_implementation_gates(manifest, *, promotion=None):
    """Map (policy, language, variant) → (level, first_gate) from evidence."""
    rows, _ = promotion_rows(manifest) if promotion is None else promotion
    return {
        (policy, language, variant): (level, reason)
        for policy, language, variant, _, level, reason in rows
    }


def primary_implementation_variant(policy, language, manifest):
    """Canonical cell face for (policy, language).

    Manifest topology names the cell face explicitly:
    - binding role ``primary`` (FC00/FC02–FC04/FC07 port bindings);
    - else declared variant ``port`` (FC01 claim/port/refund set);
    - else binding role ``action-dispatch`` (combined FC05/FC06);
    - else the sole enrolled variant.

    Never invents a lexicographic tie-break among claim/refund siblings."""
    impls = [
        row for row in manifest["implementation_rows"]
        if row[0] == policy and row[1] == language
    ]
    if not impls:
        fail(f"CELL-PRIMARY-MISSING:{policy}/{language}")
    for row in impls:
        for _source_id, role in row[3]:
            if role == "primary":
                return row[2]
    for row in impls:
        if row[2] == "port":
            return row[2]
    for row in impls:
        for _source_id, role in row[3]:
            if role == "action-dispatch":
                return row[2]
    if len(impls) == 1:
        return impls[0][2]
    fail(f"CELL-PRIMARY-AMBIGUOUS:{policy}/{language}:"
         f"{sorted(row[2] for row in impls)}")


def derived_cell_gates(manifest, *, promotion=None):
    """Map (policy, language) → (level, first_gate) from evidence.

    Level is the minimum across every enrolled implementation (weakest
    program). The first_gate is the gate of the primary cell face among
    implementations that share that minimum level — not a lexical pick of
    claim before port."""
    derived_impl = derived_implementation_gates(manifest, promotion=promotion)
    by_cell = {}
    for (policy, language, variant), (level, reason) in derived_impl.items():
        by_cell.setdefault((policy, language), []).append(
            (variant, level, reason))
    out = {}
    for (policy, language), items in by_cell.items():
        min_level = min(
            (level for _, level, _ in items),
            key=lambda level: LEVEL_ORDER.index(level))
        at_min = {
            variant: reason for variant, level, reason in items
            if level == min_level
        }
        primary = primary_implementation_variant(policy, language, manifest)
        if primary in at_min:
            reason = at_min[primary]
        elif "port" in at_min:
            reason = at_min["port"]
        elif len(at_min) == 1:
            reason = next(iter(at_min.values()))
        else:
            fail(f"CELL-GATE-AMBIGUOUS:{policy}/{language}:"
                 f"{sorted(at_min)}")
        out[(policy, language)] = (min_level, reason)
    return out


def check_declared_levels(manifest, cells):
    """Declared levels and first_gate must match what the recorded evidence supports.

    This used to read `if any(row[2] != "L0")`, which asserted the answer
    instead of computing it: the census could not have reported a promotion
    even if one had been earned, and could not have caught a cell declared
    above its evidence either. Both directions matter now.

    A cell's level is the lowest of its implementations. A cell is a claim
    about a language handling a policy, and it is only as good as its weakest
    program -- FC05 is not "vault claim/cancel" if cancel qualifies and claim
    does not. The cell's first_gate is the primary cell face's gate among
    those minimum-level implementations (binding role ``primary``, else
    variant ``port``, else sole / action-dispatch) — never a lexical
    claim/refund tie-break."""
    rows, _ = promotion_rows(manifest)
    if not rows:
        # No evidence recorded: the census cannot derive anything, so it holds
        # everything at L0 / census-only rather than trusting the declaration.
        # Implementations must be checked too — otherwise a row can claim L4
        # "published" with no evidence file at all.
        if any(row[2] != "L0" or row[3] != "census-only" for row in cells):
            fail("CELL-LEVEL")
        for row in manifest["implementation_rows"]:
            key = (row[0], row[1], row[2])
            if row[4] != "L0":
                fail(f"IMPLEMENTATION-LEVEL:{key} declared {row[4]} derived L0")
            if row[5] != "census-only":
                fail(f"IMPLEMENTATION-GATE:{key} declared {row[5]!r} derived 'census-only'")
        return
    derived_impl = derived_implementation_gates(manifest)
    for row in manifest["implementation_rows"]:
        key = (row[0], row[1], row[2])
        if key not in derived_impl:
            fail(f"IMPLEMENTATION-LEVEL-MISSING:{key}")
        level, reason = derived_impl[key]
        if row[4] != level:
            fail(f"IMPLEMENTATION-LEVEL:{key} declared {row[4]} derived {level}")
        if row[5] != reason:
            fail(f"IMPLEMENTATION-GATE:{key} declared {row[5]!r} derived {reason!r}")
    derived_cell = derived_cell_gates(manifest)
    for row in cells:
        key = (row[0], row[1])
        if key not in derived_cell:
            fail(f"CELL-LEVEL-MISSING:{key}")
        level, reason = derived_cell[key]
        if row[2] != level:
            fail(f"CELL-LEVEL:{key} declared {row[2]} derived {level}")
        if row[3] != reason:
            fail(f"CELL-GATE:{key} declared {row[3]!r} derived {reason!r}")


def check_cell_purpose_registry(manifest):
    for policy, purpose in CELL_PURPOSE_REGISTRY.items():
        if POLICIES[policy]["script"] != purpose:
            fail(f"POLICY-PURPOSE:{policy}")
    languages = ["PasCard", "AdaBasic", "Karda", "CardaLog"]
    for i in range(8):
        policy = f"FC{i:02d}"
        for language in languages:
            if (policy, language) not in {(row[0], row[1]) for row in manifest["cell_rows"]}:
                fail(f"CELL-IDENTITY-MISSING:{policy}/{language}")


def check_implementation_source_topology(manifest, src):
    """Bind every implementation to its own canonical frontend sources.

    Source IDs are positional census handles. They can still resolve after an
    inventory insertion while silently pointing at another policy, language,
    or showcase. Qualification therefore checks semantic ownership and exact
    one-to-one coverage, not only that an ID exists.
    """
    by_id = {row[4][0]: row for row in src}
    canonical_ids = {
        row[4][0] for row in src
        if row[4][4] == "frontend" and row[4][5] is not None
    }
    owners = {source_id: [] for source_id in canonical_ids}

    for implementation in manifest["implementation_rows"]:
        policy, language, variant, bindings = implementation[:4]
        identity = f"{policy}/{language}/{variant}"
        resolved_bindings = []
        if not isinstance(bindings, list) or not bindings:
            fail(f"IMPLEMENTATION-SOURCE-EMPTY:{identity}")
        if not all(isinstance(binding, list) and len(binding) == 2
                   and all(isinstance(item, str) for item in binding)
                   for binding in bindings):
            fail(f"IMPLEMENTATION-SOURCE-SHAPE:{identity}")
        source_ids = [binding[0] for binding in bindings]
        if len(source_ids) != len(set(source_ids)):
            fail(f"IMPLEMENTATION-SOURCE-DUPLICATE:{identity}")

        for source_id, role in bindings:
            source = by_id.get(source_id)
            if source is None:
                fail(f"IMPLEMENTATION-SOURCE-UNKNOWN:{identity}:{source_id}")
            path, source_language, scope, _, source_row = source
            classification, source_policy, variants = source_row[4:7]
            if scope != "frontend":
                fail(f"IMPLEMENTATION-SOURCE-CLASS:{identity}:{path}")
            if source_policy != policy or fc_for_path(path) != policy:
                fail(f"IMPLEMENTATION-SOURCE-POLICY:{identity}:{path}")
            if source_language != language:
                fail(f"IMPLEMENTATION-SOURCE-LANGUAGE:{identity}:{path}")
            compatible_variants = {variant}
            if policy == "FC06" and variant == "htlc-hashlock":
                compatible_variants.update(("htlc-claim", "htlc-refund"))
            if not compatible_variants.intersection(variants):
                fail(f"IMPLEMENTATION-SOURCE-VARIANT:{identity}:{path}")
            if policy == "FC01" and Path(path).stem != variant:
                fail(f"IMPLEMENTATION-SOURCE-STEM:{identity}:{path}")
            stem = Path(path).stem
            allowed_role = False
            if policy in ("FC00", "FC02", "FC03", "FC04", "FC07"):
                allowed_role = (role == "primary" and stem == "port"
                                and classification == "frontend")
            elif policy == "FC01":
                allowed_role = (role == variant and stem == variant
                                and classification == "frontend")
            elif policy == "FC05":
                allowed_role = (
                    (role == "claim-support" and stem == "claim"
                     and classification == "frontend")
                    or (role == "cancel-support" and stem == "cancel"
                        and classification == "frontend")
                    or (role == "action-dispatch"
                        and stem in FC05_DISPATCH_STEMS
                        and classification in ("frontend", "showcase")))
            elif policy == "FC06":
                allowed_role = (
                    (role == "claim-support" and stem in FC06_CLAIM_STEMS
                     and classification in ("frontend", "showcase"))
                    or (role == "refund-support" and stem == "refund"
                        and classification in ("frontend", "showcase"))
                    or (role == "action-dispatch"
                        and stem in FC06_DISPATCH_STEMS
                        and classification in ("frontend", "showcase")))
            if not allowed_role:
                fail(f"IMPLEMENTATION-SOURCE-ROLE:{identity}:{role}:{path}")
            resolved_bindings.append({
                "source_id": source_id,
                "path": path,
                "role": role,
            })
            owners.setdefault(source_id, []).append(identity)

        blocker = required_topology_blocker(policy, resolved_bindings)
        if blocker:
            fail(f"IMPLEMENTATION-SOURCE-DISPATCH:{identity}:{blocker}")

    invalid_ownership = {
        source_id: source_owners
        for source_id, source_owners in owners.items()
        if (source_id in canonical_ids and len(source_owners) != 1)
        or len(source_owners) > 1
    }
    if invalid_ownership:
        fail(f"IMPLEMENTATION-SOURCE-OWNERSHIP:{invalid_ownership}")


def check_implementation_identities(manifest):
    languages = ["PasCard", "AdaBasic", "Karda", "CardaLog"]
    impl = manifest["implementation_rows"]
    if len(impl) != 40 or any(not isinstance(row, list) or len(row) != 6 for row in impl): fail("IMPLEMENTATION-SHAPE")
    expected = []
    for i in range(8):
        variants = ["always-accept"] if i == 0 else (["claim", "port", "refund"] if i == 1 else [FC_NAMES[i]])
        for language in languages:
            for variant in variants: expected.append((f"FC{i:02d}", language, variant))
    if sorted((row[0], row[1], row[2]) for row in impl) != sorted(expected): fail("IMPLEMENTATION-SET")


def check_topology(manifest, src):
    languages = ["PasCard", "AdaBasic", "Karda", "CardaLog"]; cells = manifest["cell_rows"]
    if len(cells) != 32 or any(not isinstance(row, list) or len(row) != 4 for row in cells): fail("CELL-SHAPE")
    if sorted((row[0], row[1]) for row in cells) != sorted((f"FC{i:02d}", language) for i in range(8) for language in languages): fail("CELL-SET")
    check_cell_purpose_registry(manifest)
    check_implementation_identities(manifest)
    check_implementation_source_topology(manifest, src)
    check_declared_levels(manifest, cells)



def check_semantics(manifest):
    semantic = semantic_rows(); abi = abi_rows()
    if len(semantic) != 77 or len(abi) != 54: fail("VECTOR-COUNT")
    expected_counts = {f"FC{i:02d}": count for i, count in enumerate([3, 10, 8, 8, 12, 13, 17, 6])}
    if {policy: sum(row["policy"] == policy for row in semantic) for policy in expected_counts} != expected_counts: fail("SEMANTIC-COUNTS")
    if {row["category"] for row in abi} != set(ABI_CATEGORIES) or len({row["variant"] for row in abi}) != 9: fail("ABI-MATRIX")
    for row in semantic + abi:
        if not re.fullmatch(r"[0-9a-f]{64}", row["input_sha256"]): fail("VECTOR-DIGEST")
    check_semantic_lock(manifest)


EVIDENCE = ROOT / "test/family/cell_evidence.json"
REVIEW = ROOT / "test/family/cell_review.json"
FROZEN_CASES = ROOT / "test/family/frozen_semantic_cases.json"
OVERLAY = ROOT / "test/family/l4_facts_overlay.json"

# What each policy must do on each shared vector, read off the SPEC rather
# than off the ports. The census owns this table on purpose: a port that
# declared its own expected outcomes would be marking its own homework, and
# the whole point of the vector suite is to state the policy independently of
# any implementation of it.
#
# Keyed by the source stem, because FC01 and FC05 ship more than one program
# per cell and they are not interchangeable -- FC05 claim requires payment
# where cancel does not, and conflating them hides exactly that.
_SPEND = ["signed-late-paid", "unsigned-late-paid", "signed-early-paid",
          "signed-late-unpaid", "two-of-three", "empty", "redeemer-hello-owner",
          "redeemer-preimage-buyer", "redeemer-wrong-buyer"]
_MINT = ["mint-one-with-authority", "mint-two-with-authority",
         "mint-one-without-authority"]
CELL_VECTORS = _SPEND + _MINT


def _expect(accepting):
    """Expected verdict per vector: named vectors accept, the rest reject."""
    return {vector: (vector in accepting) for vector in CELL_VECTORS}


# FC00 accepts every SPENDING vector and rejects the MINTING ones: the S-02
# purpose gate is the one decision it makes, so it is not vacuous.
# FC07 is signature-only, so it ignores time and payment: all three [ben]
# vectors accept. FC01 claim adds the deadline; FC05 claim adds payment on
# top, which is what separates its row from FC01's.
CELL_EXPECTATIONS = {
    ("FC00", "port"): _expect(_SPEND),
    ("FC01", "claim"): _expect(["signed-late-paid", "signed-late-unpaid"]),
    ("FC01", "port"): _expect(["signed-late-paid", "signed-late-unpaid"]),
    ("FC01", "refund"): _expect(["unsigned-late-paid"]),
    ("FC02", "port"): _expect(["redeemer-hello-owner"]),
    ("FC03", "port"): _expect(["two-of-three"]),
    ("FC04", "port"): _expect(["mint-one-with-authority"]),
    ("FC05", "cancel"): _expect(["unsigned-late-paid"]),
    ("FC05", "claim"): _expect(["signed-late-paid"]),
    ("FC05", "dispatch"): _expect(["signed-late-paid"]),
    ("FC05", "port"): _expect([]),
    ("FC05", "vault"): _expect(["signed-late-paid"]),
    ("FC06", "claim"): _expect(["redeemer-preimage-buyer"]),
    ("FC06", "dispatch"): _expect(["redeemer-preimage-buyer"]),
    ("FC06", "port"): _expect(["redeemer-preimage-buyer"]),
    ("FC06", "refund"): _expect([]),
    ("FC07", "port"): _expect(["signed-late-paid", "signed-early-paid",
                               "signed-late-unpaid"]),
}


def source_digest(text):
    """The emitter's source digest, recomputed independently.

    Domain-separated the same way `emit_cell_evidence.ml` does it, so the two
    sides agree by construction rather than by convention."""
    return hashlib.sha256(b"cabol.family.source\x1f" + text).hexdigest()


def load_evidence():
    """Machine facts from test/family/emit_cell_evidence.ml, or None.

    The recorded source digests are recomputed here rather than trusted. A
    stale evidence file is the one way this pipeline could quietly certify
    something that no longer exists: edit a port, skip the emitter, and every
    downstream fact -- artifact digest, vector outcomes, located route --
    would describe the previous program while appearing current. Checking the
    bytes makes that a loud failure instead of a silent one."""
    if not EVIDENCE.exists(): return None
    authority = frozen_authority()
    checker_root = authority["semantic_root"]
    data = loads_strict_json(EVIDENCE.read_text(), "EVIDENCE")
    if data.get("schema") != "cabol.family.cell_evidence/1": fail("EVIDENCE-SCHEMA")
    if data.get("vector_ids") != CELL_VECTORS: fail("EVIDENCE-VECTORS")
    for row in data["implementations"]:
        if row.get("semantic_root") != checker_root:
            fail(f"EVIDENCE-SEMANTIC-ROOT:{row['policy']}/{row['language']}/{row['variant']}")
        stem = row["variant"]
        policy = row["policy"]
        sem_variant = semantic_variant_for(policy, stem)
        validate_execution_rows(
            row.get("semantic_results"),
            required_semantic_ids(policy, sem_variant),
            authority["by_id"],
            f"EVIDENCE-SEMANTIC:{row['policy']}/{row['language']}/{stem}")
        abi_variant = abi_variant_for_stem(policy, stem, sem_variant)
        validate_execution_rows(
            row.get("abi_results"),
            required_abi_ids(abi_variant),
            authority["by_id"],
            f"EVIDENCE-ABI:{row['policy']}/{row['language']}/{stem}")
    for row in data["implementations"]:
        path = ROOT / row["source_path"]
        if not path.exists(): fail(f"EVIDENCE-SOURCE-MISSING:{row['source_path']}")
        actual = source_digest(path.read_bytes())
        if actual != row["source_root"]:
            fail(f"EVIDENCE-STALE:{row['source_path']} — re-run "
                 "`dune exec test/family/emit_cell_evidence.exe`")
        if row["source_bytes"] != [row["source_root"]]: fail("EVIDENCE-SOURCE-BYTES")
    seen = set()
    for row in data["implementations"]:
        key = (row["policy"], row["language"], row["variant"])
        if key in seen: fail(f"EVIDENCE-DUPLICATE:{key}")
        seen.add(key)
    # Every source the tree ships must be measured; an unmeasured port would
    # otherwise be indistinguishable from one that does not exist.
    on_disk = set()
    for contract in sorted((ROOT / "examples/family/contracts").iterdir()):
        if not contract.is_dir(): continue
        for language, suffix in (("pascard", ".pascard"), ("adabasic", ".abas"),
                                 ("cardalog", ".clog"), ("karda", ".karda")):
            directory = contract / language
            if not directory.exists(): continue
            for source in sorted(directory.iterdir()):
                if source.suffix == suffix:
                    on_disk.add(str(source.relative_to(ROOT)))
    recorded = {row["source_path"] for row in data["implementations"]}
    if on_disk != recorded:
        fail(f"EVIDENCE-COVERAGE: unmeasured {sorted(on_disk - recorded)}, "
             f"stale {sorted(recorded - on_disk)}")
    return data


def load_l4_facts_overlay(manifest=None):
    if not OVERLAY.exists():
        return {}
    data = loads_strict_json(OVERLAY.read_text(), "OVERLAY")
    if not isinstance(data, dict):
        fail("OVERLAY-SHAPE")
    if manifest is not None:
        allowed = declared_implementation_keys(manifest)
        for path in data:
            key = overlay_entry_key(path)
            if key not in allowed:
                fail(f"OVERLAY-UNDECLARED:{path}")
        if data and len(data) != len(allowed):
            fail(f"OVERLAY-COUNT:{len(data)}")
    return data


def check_review_ledger_overlay(manifest):
    """When publication facts exist, ledger and overlay must agree exactly."""
    overlay = load_l4_facts_overlay(manifest)
    if not REVIEW.exists():
        if overlay:
            fail("OVERLAY-WITHOUT-REVIEW")
        return
    data = loads_strict_json(REVIEW.read_text(), "REVIEW")
    if data.get("schema") != "cabol.family.cell_review/1":
        fail("REVIEW-SCHEMA")
    ledger = {}
    seen = set()
    for entry in data.get("accepted", []):
        if not isinstance(entry, dict):
            fail("REVIEW-ENTRY-SHAPE")
        key = (entry.get("policy"), entry.get("language"), entry.get("variant"))
        if key in seen:
            fail("REVIEW-DUPLICATE")
        seen.add(key)
        if "l4_facts" in entry:
            ledger[key] = entry["l4_facts"]
    if not ledger and not overlay:
        return
    selected = publication_source_bindings(manifest)
    route_for_source = {binding["review_key"]: route
                        for route, binding in selected.items()}
    for source_key, facts in ledger.items():
        if source_key not in route_for_source:
            fail("LEDGER-UNSELECTED-SOURCE:" + "/".join(source_key))
        path = "/".join(route_for_source[source_key])
        if path not in overlay:
            fail(f"LEDGER-WITHOUT-OVERLAY:{path}")
        if overlay[path] != facts:
            fail(f"LEDGER-OVERLAY-MISMATCH:{path}")
    for path in overlay:
        source_key = selected[overlay_entry_key(path)]["review_key"]
        if source_key not in ledger:
            fail(f"OVERLAY-WITHOUT-LEDGER:{path}")


def load_accepted_roots():
    """Independent review sign-off, keyed the way derive_level expects.

    Absent or empty is the normal state and not an error: it means nothing has
    been independently reviewed, which is a fact about the project rather than
    a fault in the census."""
    if not REVIEW.exists(): return {}
    data = loads_strict_json(REVIEW.read_text(), "REVIEW")
    if data.get("schema") != "cabol.family.cell_review/1": fail("REVIEW-SCHEMA")
    roots = {}
    for entry in data.get("accepted", []):
        if not isinstance(entry, dict):
            fail("REVIEW-ENTRY-SHAPE")
        key = (entry.get("policy"), entry.get("language"), entry.get("variant"))
        if key in roots: fail("REVIEW-DUPLICATE")
        if sum(1 for field in entry if field == "l4_facts") > 1:
            fail(f"REVIEW-DUPLICATE-L4-FACTS:{key[0]}/{key[1]}/{key[2]}")
        roots[key] = entry
    return roots


def evidence_for(evidence, policy, language, variant, declared_variants,
                 bindings):
    """Find the sources that implement a declared variant.

    Returns a list, because a declared variant is not always one program.
    FC05's "vault-claim-cancel" is claim and cancel together: they are
    separate sources with different policies -- claim requires payment, cancel
    does not -- and the cell claims both. Reporting either one alone would
    describe half a policy as if it were all of it, so the variant qualifies
    only when every source under it does.

    After the frozen dispatch repair, prefer the enrolled dispatch stem(s)
    over legacy separate claim/cancel programmes when they exist."""
    qualifying = bindings
    if policy == "FC05" and variant == "vault-claim-cancel":
        dispatch = [binding for binding in bindings
                    if binding["role"] == "action-dispatch"]
        qualifying = dispatch or [binding for binding in bindings
                                  if binding["role"] in
                                  ("claim-support", "cancel-support")]
    elif policy == "FC06" and variant == "htlc-hashlock":
        dispatch = [binding for binding in bindings
                    if binding["role"] == "action-dispatch"]
        qualifying = dispatch or [binding for binding in bindings
                                  if binding["role"] in
                                  ("claim-support", "refund-support")]
    qualifying_paths = {binding["path"] for binding in qualifying}
    rows = [row for row in evidence["implementations"]
            if row["policy"] == policy and row["language"] == language
            and row.get("source_path") in qualifying_paths]
    exact = [row for row in rows if row["variant"] == variant]
    if exact:
        return exact
    if policy == "FC05" and variant == "vault-claim-cancel":
        dispatch = [row for row in rows if row["variant"] in FC05_DISPATCH_STEMS]
        if dispatch:
            return dispatch
        # These sources are supporting L0-L2 evidence only. The topology cap
        # below prevents the pair from substituting for action dispatch.
        paired = [row for row in rows if row["variant"] in ("claim", "cancel")]
        if paired:
            return paired
    if policy == "FC06" and variant == "htlc-hashlock":
        claim = [row for row in rows if row["variant"] in FC06_CLAIM_STEMS]
        refund = [row for row in rows if row["variant"] == "refund"]
        if claim and refund:
            return claim + refund
        if claim:
            return claim
    if len(declared_variants) == 1:
        port = [row for row in rows if row["variant"] == "port"]
        if port:
            return port
        if rows:
            return rows
    return []


def implementation_bindings(manifest):
    by_id = {row[0]: row[1] for row in manifest["source_rows"]}
    bound = {}
    for row in manifest["implementation_rows"]:
        key = (row[0], row[1], row[2])
        try:
            bound[key] = [
                {"source_id": source_id, "path": by_id[source_id], "role": role}
                for source_id, role in row[3]
            ]
        except KeyError as error:
            fail(f"IMPLEMENTATION-SOURCE-UNKNOWN:{key}:{error.args[0]}")
    return bound


def implementation_bound_paths(manifest):
    return {
        key: {binding["path"] for binding in bindings}
        for key, bindings in implementation_bindings(manifest).items()
    }


def publication_source_bindings(manifest):
    """Join declared public routes to their manifest-selected source reviews.

    This is the live runner's sole-source/action-dispatch selection. Legacy
    support sources remain separate evidence and cannot supply L4 route facts.
    Validate source ownership and roles before constructing either key map.
    """
    check_implementation_identities(manifest)
    src = source_rows(manifest, tracked_files())
    check_implementation_source_topology(manifest, src)
    selected = {}
    review_keys = set()
    for route, bindings in implementation_bindings(manifest).items():
        candidates = bindings if len(bindings) == 1 else [
            binding for binding in bindings if binding["role"] == "action-dispatch"]
        if len(candidates) != 1:
            fail("PUBLICATION-SOURCE-AMBIGUOUS:" + "/".join(route))
        binding = candidates[0]
        review_key = (route[0], route[1], Path(binding["path"]).stem)
        if review_key in review_keys:
            fail("PUBLICATION-REVIEW-KEY-DUPLICATE:" + "/".join(review_key))
        review_keys.add(review_key)
        selected[route] = dict(binding, review_key=review_key)
    return selected


def promotion_rows(manifest):
    """Derive a level for every declared implementation.

    Returns (rows, notes). Each row is (policy, language, variant, declared,
    derived, reason). Nothing here can raise a level on its own: derived
    levels come from derive_level, which needs an independent reviewer."""
    evidence = load_evidence()
    accepted = load_accepted_roots()
    notes = []
    if evidence is None:
        return ([], ["No cell evidence recorded; run `dune exec "
                     "test/family/emit_cell_evidence.exe`."])
    bound = implementation_bindings(manifest)
    selected = publication_source_bindings(manifest)
    evidence_path_counts = {}
    for source in evidence["implementations"]:
        evidence_key = (source["policy"], source["language"],
                        source.get("source_path"))
        evidence_path_counts[evidence_key] = evidence_path_counts.get(
            evidence_key, 0) + 1
    for (policy, language, variant), bindings in bound.items():
        for binding in bindings:
            evidence_key = (policy, language, binding["path"])
            if evidence_path_counts.get(evidence_key) != 1:
                fail("EVIDENCE-BOUND-SOURCE:"
                     f"{policy}/{language}/{variant}:{binding['path']}")
    rows = []
    for row in manifest["implementation_rows"]:
        policy, language, variant, declared = row[0], row[1], row[2], row[4]
        key = (policy, language, variant)
        binding = selected[key]
        found = [source for source in evidence["implementations"]
                 if (source["policy"], source["language"], source.get("source_path"))
                 == (policy, language, binding["path"])]
        if any(source["variant"] != binding["review_key"][2] for source in found):
            fail("EVIDENCE-SOURCE-KEY:" + "/".join(key))
        if not found:
            rows.append((policy, language, variant, declared, "L0",
                         "no source matches this declared variant"))
            continue
        required = [{"id": vector} for vector in CELL_VECTORS]
        outcomes = []
        for source in found:
            expectations = CELL_EXPECTATIONS.get((policy, source["variant"]))
            if expectations is None:
                outcomes.append(("L0", "no policy expectation recorded for "
                                 f"source {source['variant']}"))
                continue
            # The emitter supplies `observed`; the expectation comes from the
            # policy table above. Joining them here is what keeps a port from
            # ever stating what it was supposed to do.
            merged = dict(source)
            merged["results"] = [dict(item, expected=expectations[item["id"]])
                                 for item in source["results"]]
            review = accepted.get((policy, language, source["variant"]), {})
            merged["review_verdict"] = review.get("review_verdict")
            merged["reviewer"] = review.get("reviewer")
            merged["l4_facts"] = review.get("l4_facts")
            implementation = {"policy": policy, "language": language,
                              "variant": source["variant"]}
            sem_variant = semantic_variant_for(policy, source["variant"], variant)
            level, reason = derive_level(implementation, source["source_bytes"],
                                         merged, accepted, required,
                                         declared_variant=variant,
                                         semantic_variant=sem_variant)
            outcomes.append((level, reason if len(found) == 1
                             else f"{reason} ({source['variant']})"))
        level, reason = min(outcomes, key=lambda o: LEVEL_ORDER.index(o[0]))
        level, reason = apply_topology_cap(
            level, reason, required_topology_blocker(policy, bound[key]))
        rows.append((policy, language, variant, declared, level, reason))
    matched = {(row["policy"], row["language"], row["variant"])
               for row in evidence["implementations"]}
    used = {binding["review_key"] for binding in selected.values()}
    for policy, language, variant in sorted(matched - used):
        notes.append(f"{policy}/{language}/{variant}: compiled and measured, "
                     "but is not selected as qualifying implementation evidence")
    return (rows, notes)


L4_FACTS_SCHEMA = "cabol.family.l4-facts/v1"
DIAGNOSTIC_SCHEMA = "cabol.family.diagnostic/v1"


def is_sha256_hex(value):
    return (isinstance(value, str) and len(value) == 64
            and all(character in "0123456789abcdef" for character in value))


def validate_diagnostic_span(span):
    if not isinstance(span, dict):
        return False
    for key in ("line_start", "column_start", "line_end", "column_end"):
        if key not in span or not isinstance(span[key], int) or span[key] < 0:
            return False
    return span["line_start"] >= 1 and span["line_end"] >= 1


def validate_l4_facts(facts):
    if not isinstance(facts, dict):
        return (False, "invalid l4_facts object")
    if facts.get("schema") != L4_FACTS_SCHEMA:
        return (False, "invalid l4_facts schema")
    for key in ("publication_input_root", "reproducibility_root"):
        if not is_sha256_hex(facts.get(key, "")):
            return (False, f"invalid {key}")
    diagnostic = facts.get("diagnostic")
    if not isinstance(diagnostic, dict):
        return (False, "invalid diagnostic object")
    if diagnostic.get("schema") != DIAGNOSTIC_SCHEMA:
        return (False, "invalid diagnostic schema")
    code = diagnostic.get("code")
    if not isinstance(code, str) or not code or len(code) > 64:
        return (False, "invalid diagnostic code")
    if not validate_diagnostic_span(diagnostic.get("span")):
        return (False, "invalid diagnostic span")
    if not isinstance(facts.get("route_enrolled"), bool):
        return (False, "route_enrolled must be boolean")
    if facts.get("publication_provenance") != L4_FACTS_TRUSTED_PROVENANCE:
        return (False, "synthetic l4_facts retired pending exact public route execution")
    return (True, "")


def check_semantic_evidence_review(root, checker_root, sem_rows, abi_rows_ev):
    """Gate L3 on independent semantic/ABI review roots — never demote L2 route evidence to L0."""
    if not root.get("semantic_root"):
        return ("L2", "semantic evidence review missing")
    if root.get("semantic_root") != checker_root:
        return ("L2", "semantic evidence review stale")
    if not root.get("semantic_execution_root"):
        return ("L2", "semantic evidence review missing")
    if isinstance(sem_rows, list):
        expected_sem_exec = execution_results_root(
            "cabol.family.semantic-execution", sem_rows)
        if root.get("semantic_execution_root") != expected_sem_exec:
            return ("L2", "semantic evidence review stale")
    if not root.get("abi_execution_root"):
        return ("L2", "abi evidence review missing")
    if isinstance(abi_rows_ev, list):
        expected_abi_exec = execution_results_root(
            "cabol.family.abi-execution", abi_rows_ev)
        if root.get("abi_execution_root") != expected_abi_exec:
            return ("L2", "abi evidence review stale")
    return None


def derive_level(implementation, validated_sources, evidence, accepted_roots,
                 required_vectors, declared_variant=None, semantic_variant=None):
    if not isinstance(implementation, dict) or not isinstance(validated_sources, list) or not isinstance(evidence, dict): return ("L0", "invalid snapshot")
    key = (implementation.get("policy"), implementation.get("language"), implementation.get("variant"))
    if key not in accepted_roots: return ("L0", "no accepted source review")
    root = accepted_roots[key]
    if evidence.get("source_root") != root.get("source_root") or evidence.get("policy_root") != root.get("policy_root") or evidence.get("vector_root") != root.get("vector_root"): return ("L0", "root mismatch")
    if evidence.get("review_verdict") != "PASS" or evidence.get("reviewer") in {None, "worker", "self"}: return ("L0", "independent review missing")
    if evidence.get("source_bytes") != validated_sources: return ("L1", "source review only")
    if not evidence.get("parser_located") or not evidence.get("checker_located") or not evidence.get("artifact_digest"): return ("L1", "L2 facts missing")
    if evidence.get("artifact_digest") != root.get("artifact_digest"): return ("L1", "artifact mismatch")
    results = evidence.get("results", []); ids = [item.get("id") for item in results]
    if sorted(ids) != sorted(item["id"] for item in required_vectors) or len(ids) != len(set(ids)): return ("L2", "vector set incomplete")
    if any(item.get("artifact_digest") != evidence["artifact_digest"] for item in results): return ("L2", "artifact drift")
    if any(item.get("observed") != item.get("expected") for item in results): return ("L2", "outcome mismatch")
    if evidence.get("adapter_root") != root.get("adapter_root"): return ("L2", "adapter mismatch")
    checker_root = current_semantic_root()
    if not evidence.get("semantic_root"):
        return ("L2", "semantic root missing")
    if evidence.get("semantic_root") != checker_root:
        return ("L2", "semantic root mismatch")
    authority = frozen_authority()
    policy = implementation.get("policy")
    sem = evidence.get("semantic_results")
    if not isinstance(sem, list):
        return ("L2", "semantic execution missing")
    required_sem = required_semantic_ids(policy, semantic_variant)
    present_sem = [item.get("id") for item in sem]
    if len(present_sem) != len(set(present_sem)):
        return ("L2", "semantic case duplicate id")
    if set(present_sem) != required_sem:
        return ("L2", "semantic case set incomplete")
    expectations = expected_semantic_outcomes()
    for item in sem:
        if item.get("artifact_digest") != evidence["artifact_digest"]:
            return ("L2", "semantic artifact drift")
        auth = authority["by_id"].get(item["id"])
        if auth is None or item.get("input_sha256") != auth["input_sha256"]:
            return ("L2", f"semantic input hash mismatch ({item.get('id')})")
        expected = expectations.get(item["id"])
        observed = "success-unit" if item.get("observed") else "validator-failure"
        if expected is None or observed != expected:
            return ("L2", f"semantic outcome mismatch ({item.get('id')})")
    abi = evidence.get("abi_results")
    if declared_variant is None:
        return ("L2", "abi execution missing declared variant")
    if not isinstance(abi, list):
        return ("L2", "abi execution missing")
    # FC01's public route names are claim/port/refund; the frozen ABI law
    # names the corresponding semantics vesting-claim/vesting-refund.
    abi_variant = (abi_variant_for_stem(policy, declared_variant)
                   if policy == "FC01" and declared_variant in ("claim", "port", "refund")
                   else declared_variant)
    required_abi = required_abi_ids(abi_variant)
    present_abi = [item.get("id") for item in abi]
    if len(present_abi) != len(set(present_abi)):
        return ("L2", "abi case duplicate id")
    if set(present_abi) != required_abi:
        return ("L2", "abi case set incomplete")
    for item in abi:
        if item.get("artifact_digest") != evidence["artifact_digest"]:
            return ("L2", "abi artifact drift")
        auth = authority["by_id"].get(item["id"])
        if auth is None or item.get("input_sha256") != auth["input_sha256"]:
            return ("L2", f"abi input hash mismatch ({item.get('id')})")
        if item.get("observed") is not False:
            return ("L2", f"abi outcome mismatch ({item.get('id')})")
    blocker = frozen_policy_blocker(
        policy, implementation.get("language"), implementation.get("variant"))
    if blocker:
        return ("L2", blocker)
    review_block = check_semantic_evidence_review(
        root, checker_root, sem, abi)
    if review_block:
        return review_block
    if not evidence.get("l4_facts"): return ("L3", "publication facts missing")
    ok, reason = validate_l4_facts(evidence["l4_facts"])
    if not ok: return ("L3", reason)
    if not evidence["l4_facts"]["route_enrolled"]:
        return ("L3", "route not enrolled for publication")
    return ("L4", "published")


def check_inventory(manifest, tracked):
    source = source_rows(manifest, tracked); aiken_rows(manifest, tracked); equality_check(manifest, source)
    check_inventory_assertion(manifest, source); check_topology(manifest, source)
    return source


def audit():
    try:
        manifest = load_manifest(); check_manifest_shape(manifest); tracked = tracked_files(); source = check_inventory(manifest, tracked); check_semantics(manifest); check_review_ledger_overlay(manifest)
        if EVIDENCE.exists():
            validate_frozen_cases_file()
        if manifest.get("karda_boundary") != {"public_parser_accepts_table_syntax": False, "claim": "retired in R5; public route rejects the tabular dialect with KARD-E1008"}: fail("KARDA-BOUNDARY")
        print("family contract coverage audit: PASS")
        live = live_inventory_counts(manifest, source)
        print(f"inventory={live['source_total']} sources, aiken={live['aiken_total']}, "
              f"equality-groups={live['equality_group_total']}, "
              f"implementations={live['implementation_total']}, cells={live['cell_total']}")
        cell_dist = {}
        for row in manifest["cell_rows"]:
            cell_dist[row[2]] = cell_dist.get(row[2], 0) + 1
        cell_summary = ",".join(f"{level}={cell_dist[level]}"
                                for level in LEVEL_ORDER if level in cell_dist)
        print(f"semantic=77, abi=54, total=131, declared={cell_summary}")
        return 0
    except (OSError, ValueError, KeyError, json.JSONDecodeError, subprocess.CalledProcessError) as error:
        print(f"AUDIT-ERROR: {error}"); return 2


def completeness():
    code = audit()
    if code: return code
    # The census is complete only when every declared implementation reaches
    # L4 (reviewed AND published). Anything below that is reported honestly
    # from the recorded evidence instead of a pinned constant.
    manifest = load_manifest()
    rows, _ = promotion_rows(manifest)
    counts = {}
    for row in rows:
        counts[row[4]] = counts.get(row[4], 0) + 1
    summary = ",".join(f"{level}={counts.get(level, 0)}" for level in LEVEL_ORDER)
    declared = declared_implementation_keys(manifest)
    observed = [tuple(row[:3]) for row in rows]
    if (len(declared) == 40 and len(observed) == len(declared)
            and set(observed) == declared
            and all(row[4] == "L4" for row in rows)):
        print(f"EXPECTED-COMPLETE: {summary}")
        return 0
    print(f"EXPECTED-INCOMPLETE: {summary}")
    return 1


def qualification_boundary_text(manifest, *, promotion=None):
    promotion, _ = promotion_rows(manifest) if promotion is None else promotion
    if not promotion:
        return ("- Qualification boundary: no declared implementation evidence "
                "is recorded.")
    counts = {}
    for row in promotion:
        counts[row[4]] = counts.get(row[4], 0) + 1
    summary = ", ".join(
        f"{counts.get(level, 0)} {level}"
        for level in LEVEL_ORDER if counts.get(level))
    reasons = {}
    for row in promotion:
        reasons[row[5]] = reasons.get(row[5], 0) + 1
    gates = ", ".join(
        f"{count} at {reason}"
        for reason, count in sorted(reasons.items(), key=lambda item: -item[1])[:4])
    return (
        "- Qualification boundary: declared implementation levels are "
        f"evidence-derived ({summary}). First missing gates: {gates}."
    )


def generated_block(manifest, *, promotion=None):
    live = live_inventory_counts(manifest, source_rows(manifest, tracked_files()))
    cell_dist = {}
    for row in manifest["cell_rows"]:
        cell_dist[row[2]] = cell_dist.get(row[2], 0) + 1
    cell_summary = "/".join(f"{level}×{cell_dist[level]}"
                            for level in LEVEL_ORDER if level in cell_dist)
    qualification = qualification_boundary_text(manifest, promotion=promotion)
    return "\n".join([BLOCK_BEGIN, "<!-- Generated by the C32 checker; manual text is outside this block. -->",
        f"- Census: {live['cell_total']} cells ({cell_summary}); sources: {live['source_total']}; Aiken references: {live['aiken_total']}.", f"- Frontend sources by language: PasCard {live['frontend_by_language']['PasCard']}, AdaBasic {live['frontend_by_language']['AdaBasic']}, Karda {live['frontend_by_language']['Karda']}, CardaLog {live['frontend_by_language']['CardaLog']}; showcases {live['showcase_by_language']['PasCard']}/{live['showcase_by_language']['AdaBasic']}/{live['showcase_by_language']['Karda']}/{live['showcase_by_language']['CardaLog']}.",
        "- Semantic kernel: 77 semantic cases + 54 derived ABI cases.",
        qualification, BLOCK_END])


def r3_route_vector_rows(manifest):
    """Derive each enrolled route variant's exact R3 case law."""
    semantic = semantic_rows()
    abi = abi_rows()
    registered = sorted({(row[0], row[2])
                         for row in manifest["implementation_rows"]})
    rows = []
    for policy, route_variant in registered:
        semantic_variant = semantic_variant_for(
            policy, route_variant, route_variant)
        abi_variant = abi_variant_for_stem(
            policy, route_variant, semantic_variant)
        cases = [row for row in semantic
                 if row["policy"] == policy
                 and row["variant"] == semantic_variant]
        cases += [row for row in abi if row["variant"] == abi_variant]
        if not cases:
            fail(f"R3-ROUTE-VECTORS-EMPTY:{policy}:{route_variant}")
        rows.append((policy.lower(), route_variant,
                     [(row["id"], row["expected"]) for row in cases]))
    return rows


def r3_route_vector_block(manifest):
    lines = [R3_BEGIN,
             "  let generated_required_vectors =",
             "    [|"]
    for cell, route_variant, cases in r3_route_vector_rows(manifest):
        lines += [f'      ("{cell}", "{route_variant}",', "       [|"]
        for case_id, expected in cases:
            constructor = "Accept" if expected == "success-unit" else "Reject"
            lines.append(f'         ("{case_id}", {constructor});')
        lines.append("       |]);")
    lines += ["    |]", R3_END]
    return "\n".join(lines)


def replace_r3_block(block):
    text = R3_AUTHORITY.read_text()
    pattern = re.compile(re.escape(R3_BEGIN) + r".*?" + re.escape(R3_END),
                         re.DOTALL)
    if len(pattern.findall(text)) != 1:
        fail("R3-GENERATED-MARKERS")
    R3_AUTHORITY.write_text(pattern.sub(block, text))


def check_r3_block(manifest):
    text = R3_AUTHORITY.read_text()
    expected = r3_route_vector_block(manifest)
    pattern = re.compile(re.escape(R3_BEGIN) + r".*?" + re.escape(R3_END),
                         re.DOTALL)
    matches = pattern.findall(text)
    if matches != [expected]:
        fail("R3-GENERATED-DRIFT")


def replace_block(path, block):
    old = path.read_text() if path.exists() else ""
    if BLOCK_BEGIN in old:
        path.write_text(old.split(BLOCK_BEGIN, 1)[0] + block + old.split(BLOCK_END, 1)[1])
    else: path.write_text(old.rstrip() + "\n\n" + block + "\n")


def manual_bytes(path):
    text = path.read_text()
    if BLOCK_BEGIN in text: text = text.split(BLOCK_BEGIN, 1)[0] + text.split(BLOCK_END, 1)[1]
    return text.encode()


def check_manual_hashes():
    for relative, expected in MANUAL_HASHES.items():
        if hashlib.sha256(manual_bytes(ROOT / relative)).hexdigest() != expected: fail("GENERATED-MANUAL")


def boundary_text(manifest, *, promotion=None):
    """State the boundary from the evidence rather than from a constant."""
    rows, _ = promotion_rows(manifest) if promotion is None else promotion
    if not rows:
        return ("All 32 family cells remain declared L0. No cell evidence is "
                "recorded, so this census proves source inventory only.")
    counts = {}
    for row in rows: counts[row[4]] = counts.get(row[4], 0) + 1
    summary = ", ".join(f"{counts[level]} {level}"
                        for level in LEVEL_ORDER if level in counts)
    return ("Declared implementation levels are derived from recorded "
            f"evidence, not asserted: {summary}. Every level above L0 "
            "requires an independent review entry in "
            "`test/family/cell_review.json`; the census cannot raise one on "
            "its own.")


def promotion_text(manifest, *, promotion=None, observations=None):
    """Report what each cell has earned and what is holding it back."""
    rows, notes = promotion_rows(manifest) if promotion is None else promotion
    if not rows:
        return ["All FC00-FC07 x PasCard/AdaBasic/Karda/CardaLog cells are L0 "
                "(no evidence recorded)."]
    reasons = {}
    for row in rows: reasons.setdefault(row[5], []).append(row)
    lines = []
    for reason in sorted(reasons, key=lambda r: -len(reasons[r])):
        group = reasons[reason]
        levels = sorted({row[4] for row in group})
        lines.append(f"- {len(group)} implementations at {'/'.join(levels)}: {reason}.")
    evidence = load_evidence() if observations is None else observations
    if evidence is not None:
        located = sum(1 for row in evidence["implementations"]
                      if row["parser_located"] and row["checker_located"])
        lines += ["",
                  f"Machine facts recorded for {len(evidence['implementations'])} "
                  f"sources: {located} reach their policy through a route that "
                  "rejects malformed and semantically invalid input with a "
                  "located diagnostic, and each carries an artifact digest and "
                  f"{len(CELL_VECTORS)} vector outcomes checked against the "
                  "policy the census owns."]
    if notes:
        lines += [""] + [f"- {note}." for note in notes]
    return lines


def report_text(manifest, *, promotion=None, observations=None):
    live = live_inventory_counts(manifest, source_rows(manifest, tracked_files()))
    return "\n".join(["# Family contract coverage census (C32)", "", "This report is generated from the compact census and checker-owned semantic law.", "", "## Boundary", "", boundary_text(manifest, promotion=promotion), "", "## Inventory", "", f"- Frontend sources by language (canonical family ports and current public samples): PasCard {live['frontend_by_language']['PasCard']}, AdaBasic {live['frontend_by_language']['AdaBasic']}, Karda {live['frontend_by_language']['Karda']}, CardaLog {live['frontend_by_language']['CardaLog']}.", f"- Language showcases (native demos and historical sources): PasCard {live['showcase_by_language']['PasCard']}, AdaBasic {live['showcase_by_language']['AdaBasic']}, Karda {live['showcase_by_language']['Karda']}, CardaLog {live['showcase_by_language']['CardaLog']}.", f"- Frontend sources total: {live['frontend_total']}.", f"- CABOL references: {live['cabol_total']}; Aiken references: {live['aiken_total']}; total source rows: {live['source_total']}.", f"- Equality groups: {live['equality_group_total']}; implementations: {live['implementation_total']}; cells: {live['cell_total']}.", "", "## Semantic kernel", "", "77 semantic cases and 54 derived ABI cases (9 variants × 6 categories). Inputs are raw Plutus Data trees with ScriptContext Constr 0, 16-field TxInfo, Spending Constr 1, Minting Constr 0, and nested-map Value.", "", "## Karda boundary", "", "R5 retired the tabular dialect. The public Karda route — library and CLI — rejects TABLE, ROW, SCHEMA, THRESHOLD, CONSTRAINT, table-form ASSERT, and SUM(column) at the first significant tabular token with the located code KARD-E1008, and no table parser or compiler remains callable. `ASSERT <value> IN SIGNERS` is Karda vector syntax and stays valid for any credential. FC00 uses the enrolled unconditional always-accept route (`require_always_accept`); it must accept materially different valid Spending contexts and reject malformed and wrong-purpose inputs through the shared ABI boundary.", "", "## Declared cells", "", *promotion_text(manifest, promotion=promotion, observations=observations), ""])


def generate():
    manifest = load_manifest(); check_manifest_shape(manifest); check_manual_hashes(); REPORT.write_text(report_text(manifest)); block = generated_block(manifest)
    for path in DOCS: replace_block(path, block)
    replace_r3_block(r3_route_vector_block(manifest))
    print("generated family contract coverage: PASS"); return 0


def check_generated():
    manifest = load_manifest(); expected = generated_block(manifest); check_manual_hashes()
    if REPORT.read_text() != report_text(manifest): print("AUDIT-ERROR: GENERATED: primary report drift"); return 2
    for path in DOCS:
        text = path.read_text()
        if text.count(BLOCK_BEGIN) != 1 or text.count(BLOCK_END) != 1: print(f"AUDIT-ERROR: GENERATED: {path}"); return 2
        if text.split(BLOCK_BEGIN, 1)[1].split(BLOCK_END, 1)[0].strip() != expected.split(BLOCK_BEGIN, 1)[1].split(BLOCK_END, 1)[0].strip(): print(f"AUDIT-ERROR: GENERATED: {path}"); return 2
    check_r3_block(manifest)
    print("generated family contract coverage: PASS"); return 0


def self_test():
    rows = semantic_rows(); abi = abi_rows()
    assert len(rows) == 77 and len(abi) == 54
    assert all(row["observed"] == row["expected"] for row in rows + abi)
    assert all(evaluate(spec.policy, spec.variant, BASES[spec.base]) == "success-unit" for spec in BASE_SPECS)
    route_vectors = r3_route_vector_rows(load_manifest())
    assert len(route_vectors) == 10
    assert [len(cases) for _, _, cases in route_vectors] == [9, 11, 11, 11, 14, 14, 18, 19, 23, 12]
    assert sum(len(cases) for _, _, cases in route_vectors) == 142
    claim = next(cases for cell, variant, cases in route_vectors
                 if (cell, variant) == ("fc01", "claim"))
    port = next(cases for cell, variant, cases in route_vectors
                if (cell, variant) == ("fc01", "port"))
    refund = next(cases for cell, variant, cases in route_vectors
                  if (cell, variant) == ("fc01", "refund"))
    assert claim == port and claim != refund
    assert evaluate("FC03", "multisig-threshold", materialize(next(c for c in CASES if c.id == "fc03-a1-a1-a2-accept"))) == "success-unit"
    assert evaluate("FC03", "multisig-threshold", materialize(next(c for c in CASES if c.id == "fc03-more-than-eight-reject"))) == "validator-failure"
    assert evaluate("FC04", "nft-mint-one-shot", materialize(next(c for c in CASES if c.id == "fc04-missing-authority"))) == "validator-failure"
    assert evaluate("FC06", "htlc-hashlock", materialize(next(c for c in CASES if c.id == "fc06-refund-lower-equal"))) == "validator-failure"
    # R5: signer membership is vector syntax for any credential, not just the
    # old "ben" fixture. Other ASSERT forms stay retired table syntax.
    assert not is_karda_table("x.karda", 'ASSERT "ben" IN SIGNERS')
    assert not is_karda_table("x.karda", 'ASSERT "other" IN SIGNERS')
    assert not is_karda_table("x.karda", 'ASSERT "cust" IN SIGNERS')
    assert is_karda_table("x.karda", 'ASSERT "ben" IN SIGNERS EXTRA')
    assert is_karda_table("x.karda", 'ASSERT enough SUM(val) >= 25')
    assert is_karda_table("x.karda", "TABLE t")
    assert not is_karda_table("x.karda", "% TABLE t\nASSERT \"ben\" IN SIGNERS")
    assert derive_level({}, [], {}, {}, []) == ("L0", "no accepted source review")
    synthetic = {
        "schema": L4_FACTS_SCHEMA,
        "publication_input_root": "a" * 64,
        "reproducibility_root": "b" * 64,
        "route_enrolled": True,
        "diagnostic": {
            "schema": DIAGNOSTIC_SCHEMA,
            "code": "PASC-E1001",
            "span": {"line_start": 1, "column_start": 1,
                     "line_end": 1, "column_end": 1},
        },
    }
    root = {"source_root": "s", "policy_root": "p", "vector_root": "v",
            "artifact_digest": "a", "adapter_root": "d"}
    authority = authority_frozen_cases()
    sem_ids = required_semantic_ids("FC07", "gift-simple")
    abi_ids = required_abi_ids("gift-simple")
    expectations = expected_semantic_outcomes()
    semantic_results = [
        {"id": sid,
         "observed": expectations[sid] == "success-unit",
         "artifact_digest": "a",
         "input_sha256": authority["by_id"][sid]["input_sha256"]}
        for sid in sem_ids]
    abi_results = [
        {"id": aid, "observed": False,
         "artifact_digest": "a",
         "input_sha256": authority["by_id"][aid]["input_sha256"]}
        for aid in abi_ids]
    checker_root = current_semantic_root()
    signed_root = dict(root,
                       semantic_root=checker_root,
                       semantic_execution_root=execution_results_root(
                           "cabol.family.semantic-execution", semantic_results),
                       abi_execution_root=execution_results_root(
                           "cabol.family.abi-execution", abi_results))
    evidence = {"source_root": "s", "policy_root": "p", "vector_root": "v",
                "semantic_root": checker_root,
                "review_verdict": "PASS", "reviewer": "independent",
                "source_bytes": [], "parser_located": True,
                "checker_located": True, "artifact_digest": "a",
                "adapter_root": "d",
                "results": [{"id": "signed-late-paid", "observed": True,
                             "expected": True, "artifact_digest": "a"}],
                "semantic_results": semantic_results,
                "abi_results": abi_results,
                "l4_facts": synthetic}
    level, reason = derive_level(
        {"policy": "FC07", "language": "PasCard", "variant": "port"},
        [], evidence,
        {("FC07", "PasCard", "port"): signed_root},
        [{"id": "signed-late-paid"}],
        declared_variant="gift-simple",
        semantic_variant="gift-simple")
    assert level == "L3" and "synthetic l4_facts retired" in reason
    try:
        loads_strict_json('{"a":1,"a":2}', "SELF-TEST")
        raise AssertionError("duplicate keys must fail")
    except ValueError as error:
        assert "SELF-TEST-DUPLICATE-KEY" in str(error)
    merged = merge_l4_facts_field({"l4_facts": {"old": 1}, "reviewer": "x"},
                                  {"new": 2})
    assert merged == {"reviewer": "x", "l4_facts": {"new": 2}}
    assert merge_l4_facts_field(merged, {"new": 2}) == merged
    self_test_frozen_trust()
    self_test_semantic_mutants()
    self_test_promotion()
    self_test_cell_purpose_registry()
    print("family contract coverage self-tests: PASS"); return 0


def self_test_cell_purpose_registry():
    assert CELL_PURPOSE_REGISTRY["FC04"] == "minting"
    for policy in (f"FC{i:02d}" for i in range(8) if i != 4):
        assert CELL_PURPOSE_REGISTRY[policy] == "spending"
        assert POLICIES[policy]["script"] == CELL_PURPOSE_REGISTRY[policy]
    manifest = load_manifest()
    check_cell_purpose_registry(manifest)
    tracked = tracked_files()
    source = source_rows(manifest, tracked)
    check_implementation_source_topology(manifest, source)
    bound = implementation_bindings(manifest)
    for language in ("PasCard", "AdaBasic", "Karda", "CardaLog"):
        assert required_topology_blocker(
            "FC05", bound[("FC05", language, "vault-claim-cancel")]) is None
        fc06_bindings = bound[("FC06", language, "htlc-hashlock")]
        assert required_topology_blocker("FC06", fc06_bindings) is None
        assert required_topology_blocker(
            "FC06",
            [binding for binding in fc06_bindings
             if binding["role"] != "action-dispatch"],
        ) == "frozen FC06 action-dispatch source missing"


def self_test_frozen_trust():
    validate_frozen_cases_file()
    bad = loads_strict_json(FROZEN_CASES.read_text(), "FROZEN")
    bad["semantic_root"] = "0" * 64
    try:
        validate_frozen_cases(bad)
        raise AssertionError("semantic root mutant must fail")
    except ValueError as error:
        assert "FROZEN-SEMANTIC-ROOT" in str(error)


def self_test_semantic_mutants():
    """Killed mutants must hit distinct semantic/ABI conjuncts, not a substring."""
    authority = authority_frozen_cases()
    root = {"source_root": "s", "policy_root": "p", "vector_root": "v",
            "artifact_digest": "a", "adapter_root": "d"}
    implementation = {"policy": "FC00", "language": "Karda", "variant": "always-accept"}
    vectors = [{"id": "signed-late-paid", "observed": True,
                "expected": True, "artifact_digest": "a"}]
    required = [{"id": "signed-late-paid"}]
    sem_ids = required_semantic_ids("FC00", "always-accept")
    abi_ids = required_abi_ids("always-accept")
    expectations = expected_semantic_outcomes()
    semantic = [{"id": sid,
                 "observed": expectations[sid] == "success-unit",
                 "artifact_digest": "a",
                 "input_sha256": authority["by_id"][sid]["input_sha256"]}
                for sid in sem_ids]
    abi = [{"id": aid, "observed": False,
            "artifact_digest": "a",
            "input_sha256": authority["by_id"][aid]["input_sha256"]}
           for aid in abi_ids]
    checker_root = current_semantic_root()
    signed_root = dict(root,
                       semantic_root=checker_root,
                       semantic_execution_root=execution_results_root(
                           "cabol.family.semantic-execution", semantic),
                       abi_execution_root=execution_results_root(
                           "cabol.family.abi-execution", abi))
    signed_empty = dict(root,
                        semantic_root=checker_root,
                        semantic_execution_root=execution_results_root(
                            "cabol.family.semantic-execution", []),
                        abi_execution_root=execution_results_root(
                            "cabol.family.abi-execution", []))
    accepted = {("FC00", "Karda", "always-accept"): signed_root}
    accepted_empty = {("FC00", "Karda", "always-accept"): signed_empty}
    base = {"source_root": "s", "policy_root": "p", "vector_root": "v",
            "semantic_root": checker_root,
            "review_verdict": "PASS", "reviewer": "independent", "source_bytes": [],
            "parser_located": True, "checker_located": True, "artifact_digest": "a",
            "adapter_root": "d", "results": vectors, "l4_facts": None}
    level, reason = derive_level(
        implementation, [], base, accepted, required,
        declared_variant="always-accept", semantic_variant="always-accept")
    assert (level, reason) == ("L2", "semantic execution missing")
    level, reason = derive_level(
        implementation, [], dict(base, semantic_results=[], abi_results=[]),
        accepted_empty, required,
        declared_variant="always-accept", semantic_variant="always-accept")
    assert (level, reason) == ("L2", "semantic case set incomplete")
    wrong = [dict(semantic[0], observed=not semantic[0]["observed"])] + semantic[1:]
    signed_wrong = dict(root,
                        semantic_root=checker_root,
                        semantic_execution_root=execution_results_root(
                            "cabol.family.semantic-execution", wrong),
                        abi_execution_root=execution_results_root(
                            "cabol.family.abi-execution", abi))
    accepted_wrong = {("FC00", "Karda", "always-accept"): signed_wrong}
    level, reason = derive_level(
        implementation, [], dict(base, semantic_results=wrong, abi_results=abi),
        accepted_wrong, required,
        declared_variant="always-accept", semantic_variant="always-accept")
    assert level == "L2" and reason.startswith("semantic outcome mismatch (")


def self_test_promotion():
    """The promotion pipeline must be a measurement, not a constant.

    Two properties are worth pinning, and they pull in opposite directions.

    The first is that L0 today is a finding: every recorded fact except the
    independent review holds, so supplying a review must promote every
    declared implementation. Without this a pipeline that had quietly stopped
    reading its evidence -- or one whose evidence had gone empty -- would look
    exactly like the honest answer it currently gives.

    The second is that the review is load-bearing. `derive_level` refuses a
    reviewer of None, "worker" or "self"; if that ever softened, the project
    could certify its own output, which is the single thing the ladder exists
    to prevent."""
    global load_accepted_roots
    manifest = load_manifest()
    evidence = load_evidence()
    if evidence is None:
        return
    signed, unsigned = {}, {}
    for row in evidence["implementations"]:
        key = (row["policy"], row["language"], row["variant"])
        roots = {name: row[name] for name in
                 ("source_root", "policy_root", "vector_root",
                  "artifact_digest", "adapter_root")}
        signed[key] = dict(roots, review_verdict="PASS", reviewer="self-test")
        unsigned[key] = dict(roots, review_verdict="PASS", reviewer="self")
    original = load_accepted_roots
    try:
        load_accepted_roots = lambda: signed
        rows, _ = promotion_rows(manifest)
        assert rows, "promotion produced no rows"
        levels = {row[4] for row in rows}
        assert "L4" not in levels, "publication facts must not promote without trusted provenance"
        assert levels <= {"L0", "L1", "L2", "L3"}, f"signed review without publication facts: {levels}"
        karda_fc00 = next(row for row in rows
                          if row[0] == "FC00" and row[1] == "Karda")
        assert karda_fc00[4] in {"L0", "L2", "L3"}, "Karda FC00 must not self-promote to L4"
        fc05 = [row for row in rows if row[0] == "FC05"]
        assert fc05 and all(row[4] in {"L0", "L1", "L2", "L3"} for row in fc05), "FC05 must stay below L4"
        fc06 = [row for row in rows if row[0] == "FC06"]
        assert fc06 and all(row[4] in {"L0", "L1", "L2", "L3"} for row in fc06), "FC06 must stay below L4"
        assert all(row[4] != "L3" for row in rows), "stale semantic review must block L3"
        assert any(row[4] == "L2" for row in rows), "route evidence must remain at L2"
        load_accepted_roots = lambda: unsigned
        rows, _ = promotion_rows(manifest)
        assert {row[4] for row in rows} == {"L0"}, "self-review must not promote"
    finally:
        load_accepted_roots = original


def main():
    parser = argparse.ArgumentParser(); parser.add_argument("--audit", action="store_true"); parser.add_argument("--completeness", action="store_true"); parser.add_argument("--generate", action="store_true"); parser.add_argument("--check-generated", action="store_true"); parser.add_argument("--export-frozen-cases", action="store_true"); parser.add_argument("--self-test", action="store_true"); args = parser.parse_args()
    try:
        if args.self_test: return self_test()
        if args.export_frozen_cases: return export_frozen_cases()
        if args.generate: return generate()
        if args.check_generated: return check_generated()
        if args.completeness: return completeness()
        return audit()
    except Exception as error:
        print(f"AUDIT-ERROR: {error}"); return 2


if __name__ == "__main__": sys.exit(main())
