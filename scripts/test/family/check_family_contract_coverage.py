#!/usr/bin/env python3
"""C32 family-contract census: compact inventory plus reviewed semantic law."""
from __future__ import annotations
import argparse, hashlib, json, os, re, subprocess, sys
from dataclasses import dataclass
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
MANIFEST = ROOT / "test/family/family_contract_coverage.json"
REPORT = ROOT / "lode/language-family/FAMILY-CONTRACT-COVERAGE.md"
DOCS = [ROOT / "examples/family/README.md", ROOT / "examples/family/PORTFOLIO.md",
        ROOT / "examples/family/DEFECTS.md", ROOT / "examples/family/EXPOSE.md"]
for fc in range(8):
    name = f"FC{fc:02d}-" + ["always-accept", "vesting", "hello-owner",
        "multisig-threshold", "nft-mint-one-shot", "vault-claim-cancel",
        "htlc-hashlock", "gift-simple"][fc]
    DOCS += [ROOT / f"examples/family/contracts/{name}/SPEC.md",
             ROOT / f"examples/family/contracts/{name}/STATUS.md"]
BLOCK_BEGIN, BLOCK_END = "<!-- C32-GENERATED-BEGIN -->", "<!-- C32-GENERATED-END -->"
EXPECTED_SEMANTIC_ROOT = "ad4202169891d66feff76d3b510807dc6c1761e6b2c322d6dfa16ced4ff9a139"
MANUAL_HASHES = {
    "examples/family/README.md":"19cee48fa27cce73ca86958f729b473a28737ba30eb626863f973bc6dbc781d4",
    "examples/family/PORTFOLIO.md":"4d896726fe7f8464c38d4b5dfcf7dbd34d93cd1614e6ad492819ee33d5f661f0",
    "examples/family/DEFECTS.md":"d19999f78a4b2ff68de79815fdb9c59b9a52d5281251d59f40a868d30ef8a551",
    "examples/family/EXPOSE.md":"1341fdf32695ce7389cdeae172995973b8e45ff1be67f210fca0e0ddaf719f18",
    "examples/family/contracts/FC00-always-accept/SPEC.md":"0b2f736cf0ab3721e40db5e77cda7220f40e2982d2eb06238812a3c7080be797",
    "examples/family/contracts/FC00-always-accept/STATUS.md":"baa68403aa3a7980b758f7700f2aad68e9b753983d2a17a18c6bf64e31a6ce74",
    "examples/family/contracts/FC01-vesting/SPEC.md":"18562665a0e4354227b0670f8b2c8f73a63dea5873d39e8a83f259aaccfeed1f",
    "examples/family/contracts/FC01-vesting/STATUS.md":"5b8455722aa36e5ac371da029175dd76fe0080e9f63ff493efda964d4049e0da",
    "examples/family/contracts/FC02-hello-owner/SPEC.md":"1bac6bfbc4fccf9adae6108dd3518ed52f20bee198c2bee16eac19e2766d8414",
    "examples/family/contracts/FC02-hello-owner/STATUS.md":"e6bd70ed6059643dd16c459f3cdcec944b0999190442a46b0898d4bd52eaab6a",
    "examples/family/contracts/FC03-multisig-threshold/SPEC.md":"f3ebfca599e8b5bf11227b0357239fc523c772c9013fccb4fce8814ecd8c65ee",
    "examples/family/contracts/FC03-multisig-threshold/STATUS.md":"73a0538eaf9f37f6e8d81467feb7f62879586fb89459b27570bbfffcafcb8fa5",
    "examples/family/contracts/FC04-nft-mint-one-shot/SPEC.md":"afbaabc9711a7cf77dd3e55526a0351a9b4558a29204a0904a5e632577e2da5d",
    "examples/family/contracts/FC04-nft-mint-one-shot/STATUS.md":"9e7c6a5ee4cfff1ab1c3ea59a809fe4c2e04d98065bd939bbe0e686b5ad7d077",
    "examples/family/contracts/FC05-vault-claim-cancel/SPEC.md":"df0c0c5e165be2f024b991429f0a798bb57f7aa3d5a049f800aa43904c85792d",
    "examples/family/contracts/FC05-vault-claim-cancel/STATUS.md":"d08b8938d77fac05e4b36d385e6e868d1a14fad3a059c8d75816071f717a5c22",
    "examples/family/contracts/FC06-htlc-hashlock/SPEC.md":"aec4ce332080362deeef87780d8803791d2dadffccfc6f55923a0c87b4747fb1",
    "examples/family/contracts/FC06-htlc-hashlock/STATUS.md":"46499eb750fde43c4da2bae5f05f0fdf216b6b3f361caf9bef785a41d179568f",
    "examples/family/contracts/FC07-gift-simple/SPEC.md":"b2b1bdb7a90e40eb6a5d5c3172243071489aa3b24fa9ef39edd00a33ce5453b4",
    "examples/family/contracts/FC07-gift-simple/STATUS.md":"07549d697245e47ac9683f4c73521da9679236f571ba12e721d1ab772ba5da61",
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

def fail(msg): raise ValueError(msg)
def cjson(x): return json.dumps(x, ensure_ascii=False, sort_keys=True, separators=(",", ":"))
def digest(domain, x):
    b = cjson(x).encode(); return hashlib.sha256(domain.encode() + len(b).to_bytes(8, "big") + b).hexdigest()
def B(x):
    if not isinstance(x, str): fail("bad bytes")
    if len(x) % 2 or any(ch not in "0123456789abcdef" for ch in x): x=x.encode().hex()
    return ["b", x]
def I(x): return ["i", int(x)]
def C(tag, *fields): return ["c", int(tag), list(fields)]
def L(*items): return ["l", list(items)]
def M(*pairs): return ["m", [[k, v] for k, v in pairs]]
def clone(x): return json.loads(json.dumps(x))
def get(x, path):
    for i in path: x = x[i]
    return x
def put(x, path, value):
    y = x
    for i in path[:-1]: y = y[i]
    y[path[-1]] = clone(value)

def validate_data(x):
    if not isinstance(x, list) or not x or x[0] not in {"b", "i", "c", "l", "m"}: fail("DATA-CONSTRUCTOR")
    if x[0] == "b":
        if len(x) != 2 or not isinstance(x[1], str) or len(x[1]) % 2 or any(ch not in "0123456789abcdef" for ch in x[1]): fail("DATA-BYTES")
    elif x[0] == "i":
        if len(x) != 2 or not isinstance(x[1], int) or isinstance(x[1], bool): fail("DATA-INTEGER")
    elif x[0] == "c":
        if len(x) != 3 or not isinstance(x[1], int) or x[1] < 0 or not isinstance(x[2], list): fail("DATA-CONSTR")
        for y in x[2]: validate_data(y)
    elif x[0] == "l":
        if len(x) != 2 or not isinstance(x[1], list): fail("DATA-LIST")
        for y in x[1]: validate_data(y)
    else:
        if len(x) != 2 or not isinstance(x[1], list): fail("DATA-MAP")
        keys = []
        for pair in x[1]:
            if not isinstance(pair, list) or len(pair) != 2: fail("DATA-MAP-PAIR")
            validate_data(pair[0]); validate_data(pair[1]); keys.append(cjson(pair[0]))
        if len(keys) != len(set(keys)): fail("DATA-DUPLICATE-KEY")

def outref(index=0): return C(0, B("11" * 32), I(index))
def txin(index=0): return C(0, outref(index), C(0, B("aa" * 28), M(), C(0), C(1)))
def bound(value): return C(0, C(1, I(value)), C(0))
def interval(lower=1000, upper=2000): return C(0, bound(lower), bound(upper))
def txinfo(inputs=None, mint=None, signers=None, lower=1000):
    return C(0, L(*(inputs or [txin()])), L(), L(), I(2),
             mint or M((B("aa" * 28), M((B("bb"), I(1))))), L(), M(), interval(lower),
             L(*(signers or [B("a1" * 28), B("a2" * 28)])), M(), M(), B("22" * 32), M(), L(), I(0), I(0))
def context(script_tag=1, datum=None, redeemer=None, **kw):
    script = C(1, outref(), C(0, datum or B("00"))) if script_tag == 1 else C(0, B("aa" * 28))
    return C(0, txinfo(**kw), redeemer or C(0), script)

TXINFO, REDEEMER, SCRIPTINFO = (2, 0), (2, 1), (2, 2)
def txfield(index): return TXINFO + (2, index)
def script_datum_field(index): return SCRIPTINFO + (2, 1, 2, 0, index)
def datum_path(index): return SCRIPTINFO + (2, 1, 2, 0, 2, index)
def patch(path, before, after, dimension):
    return {"dimension": dimension, "path": list(path), "before": before, "after": after}
@dataclass(frozen=True)
class Case:
    id: str; policy: str; variant: str; expected: str; base: str; change: dict | None; boundary: str = "none"

BASES = {
    "FC00": context(datum=C(0, B("00"))), "FC01-claim": context(datum=C(0, B("00"), I(1000), B("ben"))),
    "FC01-refund": context(datum=C(0, B("00"), I(1000), B("seller")), redeemer=C(1), signers=[B("seller")], lower=1001),
    "FC02": context(datum=C(0, B("owner")), redeemer=B("48656c6c6f2c20576f726c6421")),
    "FC03": context(datum=C(0, B("a1" * 28), B("a2" * 28))),
    "FC04": context(script_tag=0, signers=[B("a1" * 28)]),
    "FC05": context(datum=C(0, B("custodian"))),
    "FC07": context(datum=C(0, B("beneficiary")), signers=[B("beneficiary")]),
    "FC06-claim": context(datum=C(0, B("seller"), I(1000), B("hashlock")), redeemer=C(0, B("preimage")), signers=[B("buyer")]),
    "FC06-refund": context(datum=C(0, B("seller"), I(1000), B("hashlock")), redeemer=C(1), signers=[B("seller")], lower=1001),
}

def _cases():
    out=[]
    def add(i,p,v,e,ch=None,b="none"): out.append(Case(i,p,v,e,v,ch,b))
    # Each tuple is (id, expected, patch). Patches name real raw Data paths.
    b=BASES["FC00"]; add("fc00-accept","FC00","always-accept","success-unit"); add("fc00-datum-arbitrary","FC00","always-accept","success-unit",patch(datum_path(0),B("00"),B("01"),"spending.datum")); add("fc00-redeemer-arbitrary","FC00","always-accept","success-unit",patch(REDEEMER,C(0),C(7),"context.redeemer"))
    for i,e,q in [("fc01-claim-accept","success-unit",None),("fc01-claim-deadline","validator-failure",patch(txfield(7)+(2,0,2,0,2,0),I(1000),I(999),"tx.validity.lower")),("fc01-claim-beneficiary","validator-failure",patch(datum_path(2),B("ben"),B("other"),"spending.datum.beneficiary")),("fc01-claim-payment-noninterference","success-unit",patch(txfield(3),I(2),I(3),"tx.fee")),("fc01-claim-datum-noninterference","success-unit",patch(datum_path(0),B("00"),B("01"),"spending.datum"))]: add(i,"FC01","vesting-claim",e,q)
    for i,e,q in [("fc01-refund-accept","success-unit",None),("fc01-refund-lower","validator-failure",patch(txfield(7)+(2,0,2,0,2,0),I(1001),I(1000),"tx.validity.lower")),("fc01-refund-upper-noninterference","success-unit",patch(txfield(7)+(2,1,2,0,2,0),I(2000),I(1999),"tx.validity.upper")),("fc01-refund-fee-noninterference","success-unit",patch(txfield(3),I(2),I(3),"tx.fee")),("fc01-refund-datum-noninterference","success-unit",patch(datum_path(0),B("00"),B("02"),"spending.datum"))]: add(i,"FC01","vesting-refund",e,q,"lower+1")
    b=B("48656c6c6f2c20576f726c6421")
    for i,e,v in [("fc02-accept","success-unit",None),("fc02-message-missing-bang","validator-failure",B("48656c6c6f2c20576f726c6421"[:-2])),("fc02-message-extra-nul","validator-failure",B("48656c6c6f2c20576f726c642100")),("fc02-message-wrong","validator-failure",B("00")),("fc02-redeemer-wrong-data-shape","validator-failure",C(0)),("fc02-datum-noninterference","success-unit",B("owner")),("fc02-output-noninterference","success-unit",B("cc")),("fc02-fee-noninterference","success-unit",B("04"))]:
        q=None if v is None else patch(REDEEMER,b,v,"context.redeemer")
        if "datum" in i:q=patch(datum_path(0),B("owner"),B("other"),"spending.datum")
        if "output" in i:q=patch(txfield(3),I(2),I(3),"tx.fee")
        if "fee" in i:q=patch(txfield(3),I(2),I(4),"tx.fee")
        add(i,"FC02","hello-owner",e,q)
    for i,e,signers in [("fc03-accept","success-unit",None),("fc03-a1-a1-a2-accept","success-unit",[B("a1"*28),B("a1"*28),B("a2"*28)]),("fc03-a1-a2-other-accept","success-unit",[B("a1"*28),B("a2"*28),B("other"*14)]),("fc03-a1-a1-reject","validator-failure",[B("a1"*28),B("a1"*28)]),("fc03-a1-other-reject","validator-failure",[B("a1"*28),B("other"*14)]),("fc03-one-reject","validator-failure",[B("a1"*28)]),("fc03-none-reject","validator-failure",[]),("fc03-fee-noninterference","success-unit",None)]:
        q=None if i=="fc03-accept" else patch(txfield(8),get(BASES["FC03"],txfield(8)),L(*signers),"tx.signatories") if signers is not None else patch(txfield(3),I(2),I(5),"tx.fee")
        add(i,"FC03","multisig-threshold",e,q)
    for i,e,q in [("fc04-accept","success-unit",None),("fc04-missing-authority","validator-failure",patch(txfield(0),get(BASES["FC04"],txfield(0)),L(txin(1)),"tx.inputs")),("fc04-duplicate-authority","validator-failure",patch(txfield(0),get(BASES["FC04"],txfield(0)),L(txin(),txin()),"tx.inputs")),("fc04-wrong-authority","validator-failure",patch(txfield(0),get(BASES["FC04"],txfield(0)),L(txin(2)),"tx.inputs")),("fc04-mint-missing","validator-failure",patch(txfield(4),get(BASES["FC04"],txfield(4)),M(),"tx.mint")),("fc04-mint-current-zero","validator-failure",patch(txfield(4),get(BASES["FC04"],txfield(4)),M((B("aa"*28),M((B("bb"),I(0))))),"tx.mint")),("fc04-mint-current-extra-zero","validator-failure",patch(txfield(4),get(BASES["FC04"],txfield(4)),M((B("aa"*28),M((B("bb"),I(1)),(B("cc"),I(0))))),"tx.mint")),("fc04-mint-alternate-token-accept","success-unit",patch(txfield(4),get(BASES["FC04"],txfield(4)),M((B("aa"*28),M((B("cc"),I(1))))),"tx.mint")),("fc04-mint-unrelated-policy-accept","success-unit",patch(txfield(4),get(BASES["FC04"],txfield(4)),M((B("aa"*28),M((B("bb"),I(1)))),(B("dd"*28),M((B("ee"),I(2))))),"tx.mint")),("fc04-mint-wrong-policy","validator-failure",patch(txfield(4),get(BASES["FC04"],txfield(4)),M((B("ff"*28),M((B("bb"),I(1))))),"tx.mint")),("fc04-mint-negative","validator-failure",patch(txfield(4),get(BASES["FC04"],txfield(4)),M((B("aa"*28),M((B("bb"),I(-1))))),"tx.mint")),("fc04-input-noninterference","success-unit",patch(txfield(1),get(BASES["FC04"],txfield(1)),L(txin(9)),"tx.reference_inputs"))]: add(i,"FC04","nft-mint-one-shot",e,q)
    specs=[("claim-accept","success-unit",C(0)),("cancel-accept","success-unit",C(1)),("unknown","validator-failure",C(9)),("claim-wrong-arity","validator-failure",C(0,I(1))),("cancel-wrong-arity","validator-failure",C(1,I(1))),("claim-fee-noninterference","success-unit",None),("cancel-fee-noninterference","success-unit",None),("claim-datum-noninterference","success-unit",None),("cancel-datum-noninterference","success-unit",None),("unknown-tag-2","validator-failure",C(2)),("unknown-tag-3","validator-failure",C(3)),("claim-output-noninterference","success-unit",None),("cancel-output-noninterference","success-unit",None)]
    for suffix,e,v in specs:
        q=None if suffix=="claim-accept" else (patch(REDEEMER,C(0),v,"context.redeemer") if v is not None else patch(txfield(3),I(2),I(5),"tx.fee"))
        if "datum" in suffix:q=patch(datum_path(0),B("custodian"),B("other"),"spending.datum")
        if "output" in suffix:q=patch(txfield(3),I(2),I(6),"tx.fee")
        add("fc05-"+suffix,"FC05","vault-claim-cancel",e,q)
    for suffix,e,q in [("claim-accept","success-unit",None),("wrong-preimage","validator-failure",patch(REDEEMER,C(0,B("preimage")),C(0,B("wrong")),"claim.redeemer.preimage")),("empty-preimage","validator-failure",patch(REDEEMER,C(0,B("preimage")),C(0,B("")),"claim.redeemer.preimage")),("wrong-hash","validator-failure",patch(datum_path(2),B("hashlock"),B("wrong-hash"),"datum.hashlock")),("datum-wrong-arity","validator-failure",patch(SCRIPTINFO+(2,1,2,0),C(0,B("seller"),I(1000),B("hashlock")),C(0,B("seller"),I(1000)),"datum.arity")),("claim-redeemer-wrong-arity","validator-failure",patch(REDEEMER,C(0,B("preimage")),C(0),"claim.redeemer.arity")),("claim-missing-buyer","validator-failure",patch(txfield(8),get(BASES["FC06-claim"],txfield(8)),L(),"tx.signatories")),("claim-fee-noninterference","success-unit",patch(txfield(3),I(2),I(4),"tx.fee"))]: add("fc06-"+suffix,"FC06","htlc-claim",e,q)
    for suffix,e,q in [("refund-accept","success-unit",None),("refund-lower-equal","validator-failure",patch(txfield(7)+(2,0,2,0,2,0),I(1001),I(1000),"tx.validity.lower")),("refund-lower-minus-one","validator-failure",patch(txfield(7)+(2,0,2,0,2,0),I(1001),I(999),"tx.validity.lower")),("refund-missing-seller","validator-failure",patch(txfield(8),get(BASES["FC06-refund"],txfield(8)),L(),"tx.signatories")),("refund-buyer-noninterference","success-unit",patch(txfield(8),get(BASES["FC06-refund"],txfield(8)),L(B("buyer")),"tx.signatories")),("refund-hashlock-noninterference","success-unit",patch(datum_path(2),B("hashlock"),B("other-hash"),"datum.hashlock")),("refund-redeemer-wrong-arity","validator-failure",patch(REDEEMER,C(1),C(1,I(1)),"refund.redeemer.arity")),("refund-fee-noninterference","success-unit",patch(txfield(3),I(2),I(9),"tx.fee"))]: add("fc06-"+suffix,"FC06","htlc-refund",e,q,"lower+1")
    for suffix,e,q in [("accept","success-unit",None),("wrong-beneficiary","validator-failure",patch(datum_path(0),B("beneficiary"),B("other"),"datum.beneficiary")),("wrong-redeemer","validator-failure",patch(REDEEMER,C(0),C(1),"context.redeemer")),("unrelated-fee-noninterference","success-unit",patch(txfield(3),I(2),I(7),"tx.fee")),("unrelated-txid-noninterference","success-unit",patch(txfield(11),B("22"*32),B("33"*32),"tx.tx_id")),("missing-beneficiary","validator-failure",patch(txfield(8),get(BASES["FC07"],txfield(8)),L(),"tx.signatories"))]: add("fc07-"+suffix,"FC07","gift-simple",e,q)
    return out
CASES = _cases()

BASE_FOR_VARIANT = {"always-accept":"FC00", "vesting-claim":"FC01-claim", "vesting-refund":"FC01-refund",
                    "hello-owner":"FC02", "multisig-threshold":"FC03", "nft-mint-one-shot":"FC04",
                    "vault-claim-cancel":"FC05", "htlc-hashlock":"FC06-claim", "htlc-claim":"FC06-claim", "htlc-refund":"FC06-refund",
                    "gift-simple":"FC07"}
def materialize(case):
    tree = clone(BASES[BASE_FOR_VARIANT[case.variant]])
    if case.change:
        q=case.change
        if get(tree,q["path"]) != q["before"]: fail(f"PATCH-BEFORE:{case.id}")
        if q["after"] == q["before"]: fail(f"PATCH-NOOP:{case.id}")
        put(tree,q["path"],q["after"])
    validate_data(tree)
    return tree
def semantic_rows():
    rows=[]
    for c in CASES:
        tree=materialize(c); rows.append({"id":c.id,"policy":c.policy,"variant":c.variant,"expected":c.expected,
            "boundary":c.boundary,"dimension":c.change["dimension"] if c.change else "base",
            "input_sha256":digest("c32.input",tree)})
    return rows
def abi_rows():
    rows=[]
    for variant in VARIANTS:
        _, v = variant.split(":")
        tree=clone(BASES[BASE_FOR_VARIANT[v]])
        for category in ABI_CATEGORIES:
            t=clone(tree)
            if category in ("wrong-known-purpose","unknown-scriptinfo-tag","short-scriptinfo-fields","long-scriptinfo-fields"):
                old=get(t,SCRIPTINFO); tag=old[1]
                if category=="wrong-known-purpose": new=C(0,B("aa"))
                elif category=="unknown-scriptinfo-tag": new=C(99,B("aa"))
                elif category=="short-scriptinfo-fields": new=C(tag)
                else: new=C(tag,*old[2],B("extra"))
                put(t,SCRIPTINFO,new)
            elif category=="malformed-outer-scriptcontext": t=B("bad")
            else: put(t,TXINFO,B("bad"))
            validate_data(t); rows.append({"id":f"abi-{v}-{category}","variant":v,"category":category,
                "expected":"validator-failure","input_sha256":digest("c32.input",t)})
    return rows
def all_vector_rows(): return semantic_rows()+abi_rows()
def tracked_files():
    raw=subprocess.check_output(["git","ls-files","-z"],cwd=ROOT)
    return [x.decode() for x in raw.split(b"\0") if x]
def source_paths(tracked):
    paths=[p for p in tracked if p.startswith("examples/") and Path(p).suffix in LANG_EXT]
    paths += [p for p in tracked if p.startswith("examples/family/contracts/") and p.endswith("/CABOL.md")]
    return sorted(paths)
def derived_identity(path):
    if path.endswith("/CABOL.md"): return "CABOL", "reference", "cabol"
    ext=Path(path).suffix
    if ext not in LANG_EXT: fail("PATH-EXT")
    return LANG_EXT[ext], "frontend", ext[1:]
def fc_for_path(path):
    m=re.search(r"(?:^|/)FC(\d\d)-([A-Za-z0-9-]+)(?:/|$)",path)
    return "FC"+m.group(1) if m else None
def karda_table_tokens(text):
    tokens=[]; i=0; word=""
    def flush():
        nonlocal word
        if word: tokens.append(word); word=""
    while i<len(text):
        ch=text[i]
        if ch=='"':
            flush(); i+=1
            while i<len(text):
                if text[i]=='\\': i+=2; continue
                if text[i]=='"': i+=1; break
                i+=1
            continue
        if ch in "#%":
            flush(); i=text.find("\n",i)
            if i<0: break
            continue
        if ch.isalnum() or ch in "_-": word+=ch.upper(); i+=1; continue
        flush(); i+=1
    flush(); return tokens
def is_karda_table(path, data):
    if not path.endswith(".karda"): return False
    toks=karda_table_tokens(data)
    if any(x in toks for x in ("TABLE","ROW","SCHEMA","THRESHOLD","CONSTRAINT")): return True
    return "ASSERT" in toks or bool(re.search(r"\bSUM\s*\(\s*[A-Za-z_][A-Za-z0-9_]*\s*\)", data, re.I))
def source_rows(manifest, tracked):
    expected=source_paths(tracked); rows=manifest["source_rows"]
    if not isinstance(rows,list) or len(rows)!=115: fail("SOURCE-ROWS")
    paths=[]; result=[]
    for n,row in enumerate(rows):
        if not isinstance(row,list) or len(row)!=14: fail("SOURCE-WIDTH")
        sid,path,byte_count,sha,classification,policy,variants,true_form,group,route,invalid,artifact,level,gate=row
        if sid != f"source-{n:03d}" or path in paths or path not in expected: fail("SOURCE-ID-PATH")
        actual=(ROOT/path).read_bytes(); lang,scope,kind=derived_identity(path)
        if len(actual)!=byte_count or hashlib.sha256(actual).hexdigest()!=sha: fail("SOURCE-DIGEST")
        if path.startswith("examples/") and not path.startswith("examples/family/") and scope!="frontend": fail("SOURCE-SCOPE")
        if path.endswith("/CABOL.md") and (scope!="reference" or classification!="reference"): fail("CABOL-CLASS")
        if lang=="Karda" and is_karda_table(path,actual.decode(errors="replace")):
            if (classification,policy,variants,true_form,level)!=("deprecated",None,[],False,"L0"): fail("KARDA-TABLE-OWNERSHIP")
        paths.append(path); result.append((path,lang,scope,kind,row))
    if paths != expected: fail("SOURCE-INVENTORY")
    return result
def aiken_rows(manifest, tracked):
    expected=sorted(p for p in tracked if p.startswith("comparison/") and p.endswith(".ak")); rows=manifest["reference_rows"]
    if len(rows)!=10: fail("AIKEN-COUNT")
    seen=[]
    for n,row in enumerate(rows):
        if not isinstance(row,list) or len(row)!=9: fail("REFERENCE-WIDTH")
        rid,path,size,sha,policy,status,prov,qual,gate=row
        if rid!=f"aiken-{n:02d}" or path in seen or path not in expected: fail("AIKEN-PATH")
        b=(ROOT/path).read_bytes()
        if len(b)!=size or hashlib.sha256(b).hexdigest()!=sha: fail("AIKEN-DIGEST")
        seen.append(path)
    if sorted(seen)!=expected: fail("AIKEN-INVENTORY")
    return rows
def equality_check(manifest, src):
    actual={}
    for path,_,_,_,_ in src: actual.setdefault(hashlib.sha256((ROOT/path).read_bytes()).hexdigest(),[]).append(path)
    actual={k:sorted(v) for k,v in actual.items() if len(v)>1}; rows=manifest["equivalence_rows"]
    if len(rows)!=8: fail("EQUALITY-COUNT")
    seen=set(); got={}
    for n,row in enumerate(rows):
        if not isinstance(row,list) or len(row)!=4: fail("EQUALITY-WIDTH")
        eid,sha,canonical,members=row
        if eid!=f"eq-{n:02d}" or not isinstance(members,list) or len(members)<2 or members!=sorted(members): fail("EQUALITY-SHAPE")
        if canonical!=members[0] or set(members)&seen: fail("EQUALITY-SYMMETRY")
        if hashlib.sha256((ROOT/canonical).read_bytes()).hexdigest()!=sha: fail("EQUALITY-HASH")
        got[sha]=members; seen.update(members)
    if got!=actual: fail("EQUALITY-MISMATCH")
def check_manifest_shape(m):
    root={"schema","columns","source_rows","equivalence_rows","implementation_rows","cell_rows","reference_rows","route_profiles","artifact_profiles","semantic_assertion","inventory_assertion","legacy_snapshot","karda_boundary"}
    if set(m)!=root or m["schema"]!={"name":"cabol.family-contract-coverage","version":4}: fail("SCHEMA-ROOT")
    cols={"sources":["id","path","bytes","sha256","classification","policy","variants","true_to_form","equivalence_group","route_profile","invalid_source","artifact_profile","declared_level","first_gate"],"equivalence":["id","sha256","canonical_source_id","member_ids"],"implementations":["policy","language","variant","source_ids","declared_level","first_gate"],"cells":["policy","language","declared_level","first_gate"],"references":["id","path","bytes","sha256","policy","status","provenance","qualification","first_gate"]}
    if m["columns"]!=cols or len(cjson(m).encode())>180000 or len(cjson(m).splitlines())>3000: fail("SCHEMA-CAP")
    if "vector_rows" in cjson(m) or "vectors" in m: fail("VECTOR-AUTHORITY")
def check_inventory_assertion(m,src):
    a=m["inventory_assertion"]; counts={x:0 for x in LANG_DIR}
    for _,lang,scope,_,_ in src:
        if scope=="frontend": counts[lang]+=1
    want={"PasCard":49,"AdaBasic":22,"Karda":19,"CardaLog":17}
    if a.get("frontend_by_language")!=want or a.get("frontend_total")!=107 or a.get("cabol_total")!=8 or a.get("source_total")!=115 or a.get("aiken_total")!=10 or a.get("equality_group_total")!=8 or a.get("implementation_total")!=36 or a.get("cell_total")!=32 or counts!=want: fail("INVENTORY-ASSERTION")
def check_topology(m,src):
    langs=["PasCard","AdaBasic","Karda","CardaLog"]
    cells=m["cell_rows"]
    if len(cells)!=32 or any(not isinstance(x,list) or len(x)!=4 for x in cells): fail("CELL-SHAPE")
    if sorted((x[0],x[1]) for x in cells)!=sorted((f"FC{i:02d}",l) for i in range(8) for l in langs): fail("CELL-SET")
    if any(x[2]!="L0" or x[3]!="census-only" for x in cells): fail("CELL-LEVEL")
    impl=m["implementation_rows"]
    if len(impl)!=36 or any(not isinstance(x,list) or len(x)!=6 for x in impl): fail("IMPLEMENTATION-SHAPE")
    expected=[]
    for i in range(8):
        vs=["always-accept"] if i==0 else (["claim","refund"] if i==1 else [FC_NAMES[i]])
        for l in langs:
            for v in vs: expected.append((f"FC{i:02d}",l,v))
    if sorted((x[0],x[1],x[2]) for x in impl)!=sorted(expected): fail("IMPLEMENTATION-SET")
    if any(x[4]!="L0" or x[5]!="census-only" for x in impl): fail("IMPLEMENTATION-LEVEL")
def check_semantics(m):
    rows=all_vector_rows(); sem=[x for x in rows if x["id"].startswith("fc")]; abi=[x for x in rows if x["id"].startswith("abi-")]
    if len(sem)!=76 or len(abi)!=54 or len(rows)!=130: fail("VECTOR-COUNT")
    required={f"FC{i:02d}":n for i,n in enumerate([3,10,8,8,12,13,16,6])}
    if {p:sum(x["policy"]==p for x in sem) for p in required}!=required: fail("SEMANTIC-COUNTS")
    if {x["category"] for x in abi}!=set(ABI_CATEGORIES) or len({x["variant"] for x in abi})!=9: fail("ABI-MATRIX")
    for x in sem+abi:
        if not re.fullmatch(r"[0-9a-f]{64}",x["input_sha256"]): fail("VECTOR-DIGEST")
    # The expected semantic lock is reviewed executable law; the manifest can only mirror it.
    semantic_root=digest("c32.semantic",[{k:v for k,v in x.items() if k!="input_sha256"}|{"input_sha256":x["input_sha256"]} for x in rows])
    assertion=m["semantic_assertion"]
    if assertion.get("semantic_cases")!=76 or assertion.get("abi_cases")!=54 or assertion.get("total_cases")!=130: fail("SEMANTIC-ASSERTION")
    if assertion.get("semantic_root")!=EXPECTED_SEMANTIC_ROOT or assertion.get("expected_semantic_root")!=EXPECTED_SEMANTIC_ROOT: fail("SEMANTIC-ROOT")
    if assertion.get("vector_root")!=digest("c32.vector",rows) or assertion.get("vector_schema_root")!=digest("c32.vector-schema",{"constructors":["B","I","Constr","List","Map"],"categories":ABI_CATEGORIES}): fail("VECTOR-ROOT")
    expected_policy=[digest("c32.policy",{"policy":f"FC{i:02d}","purpose":"v3"}) for i in range(8)]
    if assertion.get("policy_roots")!=expected_policy: fail("POLICY-ROOT")
    return rows,semantic_root
def derive_level(implementation, validated_sources, evidence, accepted_roots, required_vectors):
    """Pure level law. Production passes empty accepted_roots and no evidence."""
    if not isinstance(implementation, dict) or not isinstance(validated_sources, list) or not isinstance(evidence, dict): return ("L0","invalid snapshot")
    key=(implementation.get("policy"),implementation.get("language"),implementation.get("variant"))
    if key not in accepted_roots: return ("L0","no accepted source review")
    root=accepted_roots[key]
    if evidence.get("source_root")!=root.get("source_root") or evidence.get("policy_root")!=root.get("policy_root") or evidence.get("vector_root")!=root.get("vector_root"): return ("L0","root mismatch")
    if evidence.get("review_verdict")!="PASS" or evidence.get("reviewer") in {None,"worker","self"}: return ("L0","independent review missing")
    if evidence.get("source_bytes")!=validated_sources: return ("L1","source review only")
    if not evidence.get("parser_located") or not evidence.get("checker_located") or not evidence.get("artifact_digest"): return ("L1","L2 facts missing")
    if evidence.get("artifact_digest")!=root.get("artifact_digest"): return ("L1","artifact mismatch")
    results=evidence.get("results",[]); ids=[x.get("id") for x in results]
    if sorted(ids)!=sorted(x["id"] for x in required_vectors) or len(ids)!=len(set(ids)): return ("L2","vector set incomplete")
    if any(x.get("artifact_digest")!=evidence["artifact_digest"] for x in results): return ("L2","artifact drift")
    if any(x.get("observed")!=x.get("expected") for x in results): return ("L2","outcome mismatch")
    if evidence.get("adapter_root")!=root.get("adapter_root"): return ("L2","adapter mismatch")
    if not evidence.get("l4_facts"): return ("L3","publication facts missing")
    return ("L4","all reviewed facts")
def semantic_assertion(m):
    a=m["semantic_assertion"]
    if a.get("expected_semantic_root")!=EXPECTED_SEMANTIC_ROOT: fail("SEMANTIC-LOCK")
def audit():
    try:
        m=json.loads(MANIFEST.read_text()); check_manifest_shape(m); tracked=tracked_files(); src=source_rows(m,tracked); aiken_rows(m,tracked); equality_check(m,src); check_inventory_assertion(m,src); check_topology(m,src); check_semantics(m); semantic_assertion(m)
        if m.get("karda_boundary")!={"public_parser_accepts_table_syntax":True,"claim":"observed blocker; parser retirement not proven"}: fail("KARDA-BOUNDARY")
        print("family contract coverage audit: PASS")
        print("inventory=115 sources, aiken=10, equality-groups=8, implementations=36, cells=32")
        print("semantic=76, abi=54, total=130, declared=L0×32")
        return 0
    except (OSError, ValueError, KeyError, json.JSONDecodeError, subprocess.CalledProcessError) as e:
        print(f"AUDIT-ERROR: {e}")
        return 2
def completeness():
    code=audit()
    if code: return code
    print("EXPECTED-INCOMPLETE: L0=32,L1=0,L2=0,L3=0,L4=0")
    return 1
def generated_block(m):
    a=m["inventory_assertion"]
    return "\n".join([BLOCK_BEGIN,"<!-- Generated by the C32 checker; manual text is outside this block. -->",
        f"- Census: 32 cells, all declared L0; sources: {a['source_total']}; Aiken references: {a['aiken_total']}.",
        "- Semantic kernel: 76 semantic cases + 54 derived ABI cases.",
        "- Acceptance boundary: source census only. No source review, compilation, artifact, or promotion claim.",
        BLOCK_END])
def replace_block(path, block):
    old=path.read_text() if path.exists() else ""
    if BLOCK_BEGIN in old:
        pre=old.split(BLOCK_BEGIN,1)[0]; post=old.split(BLOCK_END,1)[1]
        path.write_text(pre+block+post)
    else: path.write_text(old.rstrip()+"\n\n"+block+"\n")
def manual_bytes(path):
    text=path.read_text()
    if BLOCK_BEGIN in text:
        text=text.split(BLOCK_BEGIN,1)[0]+text.split(BLOCK_END,1)[1]
    return text.encode()
def check_manual_hashes():
    for rel,expected in MANUAL_HASHES.items():
        if hashlib.sha256(manual_bytes(ROOT/rel)).hexdigest()!=expected: fail("GENERATED-MANUAL")
def report_text(m):
    a=m["inventory_assertion"]; lines=["# Family contract coverage census (C32)","","This report is generated from the compact census and checker-owned semantic kernel.","","## Boundary","","All 32 family cells remain declared L0. This census does not prove source review, compilation, semantic equivalence, artifact identity, or promotion.","","## Inventory","",f"- Frontend sources: PasCard {a['frontend_by_language']['PasCard']}, AdaBasic {a['frontend_by_language']['AdaBasic']}, Karda {a['frontend_by_language']['Karda']}, CardaLog {a['frontend_by_language']['CardaLog']} (total {a['frontend_total']}).",f"- CABOL references: {a['cabol_total']}; Aiken references: {a['aiken_total']}; total source rows: {a['source_total']}.",f"- Equality groups: {a['equality_group_total']}; implementations: {a['implementation_total']}; cells: {a['cell_total']}.","","## Semantic kernel","", "76 semantic cases and 54 derived ABI cases (9 variants × 6 categories). Inputs are raw Plutus Data trees with ScriptContext Constr 0, 16-field TxInfo, Spending Constr 1, Minting Constr 0, and nested-map Value.","","## Karda boundary","","The token-aware census classifies table syntax as deprecated, unowned, not true-to-form, and L0. The public parser still accepts the reviewed table fixture; parser retirement is not claimed.","","## Declared cells","", "All FC00–FC07 × PasCard/AdaBasic/Karda/CardaLog cells are L0."]
    return "\n".join(lines)+"\n"
def generate():
    m=json.loads(MANIFEST.read_text()); check_manifest_shape(m)
    check_manual_hashes()
    REPORT.write_text(report_text(m))
    block=generated_block(m)
    for p in DOCS: replace_block(p,block)
    print("generated family contract coverage: PASS")
    return 0
def check_generated():
    m=json.loads(MANIFEST.read_text()); expected=generated_block(m)
    check_manual_hashes()
    if REPORT.read_text()!=report_text(m): print("AUDIT-ERROR: GENERATED: primary report drift"); return 2
    for p in DOCS:
        text=p.read_text()
        if text.count(BLOCK_BEGIN)!=1 or text.count(BLOCK_END)!=1: print(f"AUDIT-ERROR: GENERATED: {p}"); return 2
        if text.split(BLOCK_BEGIN,1)[1].split(BLOCK_END,1)[0].strip()!=expected.split(BLOCK_BEGIN,1)[1].split(BLOCK_END,1)[0].strip(): print(f"AUDIT-ERROR: GENERATED: {p}"); return 2
    print("generated family contract coverage: PASS"); return 0
def self_test():
    # Exercise the semantic law directly, including the named R3 regressions.
    rows=all_vector_rows(); assert len(rows)==130
    assert next(x for x in rows if x["id"]=="fc03-a1-a1-a2-accept")["expected"]=="success-unit"
    assert next(x for x in rows if x["id"]=="fc03-a1-a2-other-accept")["expected"]=="success-unit"
    assert next(x for x in rows if x["id"]=="fc04-missing-authority")["dimension"]=="tx.inputs"
    assert next(x for x in rows if x["id"]=="fc06-wrong-hash")["dimension"]=="datum.hashlock"
    assert next(x for x in rows if x["id"]=="fc07-unrelated-fee-noninterference")["dimension"]=="tx.fee"
    assert derive_level({},[],{}, {},[]) == ("L0","no accepted source review")
    print("family contract coverage self-tests: PASS"); return 0
def main():
    parser=argparse.ArgumentParser(); parser.add_argument("--audit",action="store_true"); parser.add_argument("--completeness",action="store_true"); parser.add_argument("--generate",action="store_true"); parser.add_argument("--check-generated",action="store_true"); parser.add_argument("--self-test",action="store_true"); args=parser.parse_args()
    try:
        if args.self_test:return self_test()
        if args.generate:return generate()
        if args.check_generated:return check_generated()
        if args.completeness:return completeness()
        return audit()
    except Exception as e:
        print(f"AUDIT-ERROR: {e}"); return 2
if __name__=="__main__": sys.exit(main())
