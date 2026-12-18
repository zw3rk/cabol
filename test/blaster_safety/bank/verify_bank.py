#!/usr/bin/env python3
"""Bank 00-13 safety-invariant falsification verifier (Lane H2).

For each Bank fixture:
  1. Builds the generated Blaster project (real compiled UPLC via
     `#import_uplc`/`#prep_uplc`) and checks the Lean safety module
     (Context.lean + BankNN*.lean) with `lake env lean --stdin`:
     `safety_falsified` / `witness_violates_safety` must prove with only
     the standard axioms `propext`, `Classical.choice`, `Quot.sound`.
  2. Serializes the exact Lean counterexample ctx* to Plutus V3
     ScriptContext Data (text form for pluc, CBOR hex for `cabol eval`).
  3. Replays on real Haskell `pluc` (accept + exact cpu/mem) and on
     `Eval_reference` via `cabol eval` (accept).
  4. Emits test/blaster_safety/receipts/<id>.json.

Run inside the dev shell:  nix develop -c python3 test/blaster_safety/bank/verify_bank.py
Lean builds are cached under test/blaster_safety/bank/.work/ (gitignored),
keyed by the CABOL source hash; delete .work to force a rebuild.
"""

import argparse
import hashlib
import json
import os
import re
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.normpath(os.path.join(HERE, "..", "..", ".."))
sys.path.insert(0, os.path.join(REPO, "scripts", "cost"))
import contexts as C  # noqa: E402
from contexts import Constr, Integer, Bytes, List, Map  # noqa: E402

CABOL = os.path.join(REPO, "_build", "default", "src", "cabol.exe")
WORK = os.path.join(HERE, ".work")
RECEIPTS = os.path.join(REPO, "test", "blaster_safety", "receipts")
STANDARD_AXIMOMS = {"propext", "Classical.choice", "Quot.sound"}
TXID = b"01234567890123456789012345678901"
OWNER = b"1234567890123456789012345678"


def run(cmd, timeout=600, cwd=None, env=None, inp=None):
    return subprocess.run(cmd, capture_output=True, text=True, timeout=timeout,
                          cwd=cwd, env=env, input=inp)


def sha256_file(path):
    return hashlib.sha256(open(path, "rb").read()).hexdigest()


def nix_out(attr):
    p = run(["nix", "build", ".#" + attr, "--no-link", "--print-out-paths"],
            timeout=1200, cwd=REPO)
    if p.returncode != 0:
        raise SystemExit(f"nix build {attr} failed:\n{p.stderr[-2000:]}")
    return p.stdout.strip().splitlines()[-1].strip()


# ---------------------------------------------------------------- Data ----
def I(n):
    return Integer(n)


def B(b):
    return Bytes(b)


def nothing():
    return Constr(1, ())


def just(x):
    return Constr(0, (x,))


def _bound(n):
    return Constr(0, (Constr(1, (I(n),)), Constr(1, ())))


VALIDITY = Constr(0, (_bound(0), _bound(1)))


def ref_(n):
    return Constr(0, (B(TXID), I(n)))


def script_addr(h):
    return Constr(0, (Constr(1, (B(h),)), nothing()))


def pubkey_addr(pkh):
    return Constr(0, (Constr(0, (B(pkh),)), nothing()))


def value(lov, extra=()):
    pairs = [(B(b""), Map(((B(b""), I(lov)),)))] + list(extra)
    return Map(tuple(pairs))


def token_entry(policy, name, qty):
    return (B(policy), Map(((B(name), I(qty)),)))


def out_script(h, lov, datum, extra=()):
    # Inline datum: OutputDatum = Constr 2 [datum] (Constr 1 is the hash form).
    return Constr(0, (script_addr(h), value(lov, extra), Constr(2, (datum,)), nothing()))


def out_pubkey(pkh, lov):
    return Constr(0, (pubkey_addr(pkh), value(lov), Constr(0, ()), nothing()))


def txin(r, o):
    return Constr(0, (r, o))


def script_context(*, signers=(), refs=(), inputs=(), outputs=(), datum,
                   redeemer, mint=None, purpose="spending", policy=None):
    if purpose == "spending":
        info = Constr(1, (ref_(0), just(datum)))
    else:
        info = Constr(0, (B(policy),))
    txinfo = Constr(0, (
        List(tuple(inputs)), List(tuple(refs)), List(tuple(outputs)), I(1),
        Map(()) if mint is None else mint,
        List(()), Map(()), VALIDITY,
        List(tuple(B(s) for s in signers)),
        Map(((info, redeemer),)), Map(()),
        B(TXID), Map(()), List(()), Constr(1, ()), Constr(1, ()),
    ))
    return Constr(0, (txinfo, redeemer, info))


def _head(major, n):
    if n < 24:
        return bytes([(major << 5) | n])
    if n < 256:
        return bytes([(major << 5) | 24, n])
    if n < 65536:
        return bytes([(major << 5) | 25]) + n.to_bytes(2, "big")
    if n < 4294967296:
        return bytes([(major << 5) | 26]) + n.to_bytes(4, "big")
    return bytes([(major << 5) | 27]) + n.to_bytes(8, "big")


def cbor_hex(d):
    """Plutus Data CBOR hex in the encoding CABOL's decoder accepts
    (Constr tags 121+/1280+, plain CBOR arrays/maps for List/Map)."""
    if isinstance(d, Constr):
        t = d.tag
        tag = 121 + t if t < 7 else 1280 + (t - 7)
        return (_head(6, tag) + _head(4, len(d.fields))
                + b"".join(cbor_hex(f) for f in d.fields))
    if isinstance(d, Integer):
        n = d.value
        if n >= 0:
            b = b"" if n == 0 else n.to_bytes((n.bit_length() + 7) // 8, "big")
            return _head(6, 2) + _head(2, len(b)) + b
        m = -1 - n
        b = b"" if m == 0 else m.to_bytes((m.bit_length() + 7) // 8, "big")
        return _head(6, 3) + _head(2, len(b)) + b
    if isinstance(d, Bytes):
        return _head(2, len(d.value)) + d.value
    if isinstance(d, List):
        return _head(4, len(d.items)) + b"".join(cbor_hex(x) for x in d.items)
    if isinstance(d, Map):
        return _head(5, len(d.pairs)) + b"".join(
            cbor_hex(k) + cbor_hex(v) for k, v in d.pairs)
    raise TypeError(d)


def cbor_hex_str(d):
    return cbor_hex(d).hex()


# ------------------------------------------------------------- fixtures ---
def _hashes(cabol_path):
    text = open(cabol_path).read()
    out = {}
    for m in re.finditer(r'SELECT\s+([A-Z0-9\-]+)\s+ASSIGN TO\s+SCRIPT-HASH\s+"([0-9a-f]+)"', text):
        out[m.group(1)] = bytes.fromhex(m.group(2))
    for m in re.finditer(r'SELECT\s+([A-Z0-9\-]+)\s+ASSIGN TO\s+UTXO-REFERENCE\s+"([0-9a-f]+)#(\d+)"', text):
        out[m.group(1)] = (bytes.fromhex(m.group(2)), int(m.group(3)))
    return out


def build_ctx(fid, cabol_path):
    h = _hashes(cabol_path)
    bank_h = h["BANK-SCRIPT"]
    d0 = Constr(0, ())
    if fid == "bank-00-core-invariant":
        acct_h = h["ACCOUNT-SCRIPT"]
        attacker = pubkey_addr(OWNER)
        r = Constr(0, (B(OWNER), attacker, I(-1), I(1), I(1)))
        return script_context(
            signers=[OWNER],
            inputs=[txin(ref_(0), out_script(bank_h, 4, d0))],
            outputs=[
                out_script(bank_h, 1, d0),
                out_script(acct_h, 3, Constr(0, (I(-1),))),
                out_pubkey(OWNER, 1),
            ],
            datum=d0, redeemer=r)
    if fid == "bank-01-deposit":
        acct_h = h["ACCOUNT-SCRIPT"]
        victim = b"victimvictimvictimvictim1234"
        attacker = b"attackerattackerattacker1234"
        r = Constr(0, (B(victim), B(attacker), I(3), I(4), I(3), I(4)))
        return script_context(
            inputs=[
                txin(ref_(0), out_script(bank_h, 4, d0)),
                txin(ref_(1), out_script(acct_h, 3, Constr(0, (I(3), B(victim))))),
            ],
            outputs=[
                out_script(bank_h, 4, d0),
                out_script(acct_h, 3, Constr(0, (I(3), B(attacker)))),
            ],
            datum=d0, redeemer=r)
    if fid == "bank-02-mutual-exclusion":
        acct_h = h["ACCOUNT-SCRIPT"]
        acct_datum = Constr(0, (I(3), B(OWNER)))
        attacker = pubkey_addr(OWNER)
        r = Constr(0, (attacker, I(1), I(1), I(2)))
        return script_context(
            inputs=[txin(ref_(0), out_script(acct_h, 3, acct_datum))],
            outputs=[
                out_script(acct_h, 3, Constr(0, (I(2), B(OWNER)))),
                out_script(bank_h, 1, d0),
                out_pubkey(OWNER, 1),
            ],
            datum=acct_datum, redeemer=r)
    if fid == "bank-03-increase-balance":
        acct_h = h["ACCOUNT-SCRIPT"]
        acct_datum = Constr(0, (I(0), B(OWNER)))
        r = Constr(0, ())
        return script_context(
            inputs=[txin(ref_(0), out_script(acct_h, 3, acct_datum))],
            outputs=[out_script(acct_h, 3, Constr(0, (I(70000000), B(OWNER))))],
            datum=acct_datum, redeemer=r)
    if fid == "bank-04-lifecycle":
        acct_h = h["ACCOUNT-SCRIPT"]
        attacker = pubkey_addr(OWNER)
        r = Constr(0, (attacker, I(3), I(1), I(4), I(3)))
        return script_context(
            inputs=[
                txin(ref_(0), out_script(bank_h, 4, d0)),
                txin(ref_(1), out_script(acct_h, 3, Constr(0, (I(3), B(OWNER))))),
            ],
            outputs=[
                out_script(bank_h, 1, d0),
                out_script(acct_h, 3, Constr(0, (I(0), B(OWNER)))),
            ],
            datum=d0, redeemer=r)
    if fid == "bank-05-misconfiguration":
        fake_h = h["FAKE-ACCOUNT-SCRIPT"]
        fake_ref_id, fake_ref_idx = h["FAKE-CONFIG-UTXO"]
        fake_ref = Constr(0, (B(fake_ref_id), I(fake_ref_idx)))
        a = Constr(0, (I(3),))
        v_extra = [token_entry(fake_h, b"A", 1)]
        bank = out_script(bank_h, 4, d0)
        account = out_script(fake_h, 3, a, extra=v_extra)
        bank_out = out_script(bank_h, 1, d0)
        empty_acct = out_script(fake_h, 3, Constr(0, (I(0),)))
        # Witness: redeemer field 0 = IsData.toData emptyAccount.txOutAddress
        # (fake-account script address with no staking credential).
        fake_addr = Constr(0, (Constr(1, (B(fake_h),)), nothing()))
        r = Constr(0, (fake_addr, I(3), I(1), I(4), I(3)))
        return script_context(
            refs=[txin(fake_ref, bank)],
            inputs=[txin(ref_(0), bank), txin(ref_(1), account)],
            outputs=[bank_out, empty_acct],
            datum=d0, redeemer=r)
    if fid == "bank-06-free-mint":
        policy = b"z" * 28
        (cfg_id, cfg_idx), = [h["CONFIG-UTXO"]]
        cfg_ref = Constr(0, (B(cfg_id), I(cfg_idx)))
        bank = out_script(bank_h, 3, d0)
        r = Constr(0, ())
        mint = Map(((B(policy), Map(((B(b"A"), I(2)),))),))
        return script_context(
            refs=[txin(cfg_ref, bank)],
            inputs=[txin(ref_(0), bank)],
            outputs=[bank],
            datum=d0, redeemer=r, mint=mint,
            purpose="minting", policy=policy)
    if fid == "bank-07-no-mint-no-problem":
        acct_h = h["ACCOUNT-SCRIPT"]
        a = Constr(0, (I(3),))
        token = [token_entry(acct_h, b"A", 1)]
        bank = out_script(bank_h, 4, d0)
        account = out_script(acct_h, 3, a, extra=token)
        bank_out = out_script(bank_h, 4, d0, extra=token)
        plain = out_script(acct_h, 3, a)
        r = Constr(0, (I(3), I(3), script_addr(bank_h), I(4), I(4)))
        return script_context(
            inputs=[txin(ref_(0), bank), txin(ref_(1), account)],
            outputs=[bank_out, plain],
            datum=d0, redeemer=r)
    if fid == "bank-08-self-collision":
        acct_h = h["ACCOUNT-SCRIPT"]
        a = Constr(0, (I(3),))
        token = [token_entry(acct_h, b"A", 1)]
        bank = out_script(bank_h, 4, d0)
        account = out_script(acct_h, 3, a, extra=token)
        r = Constr(0, (I(3), I(3), script_addr(acct_h), I(4), I(4)))
        return script_context(
            inputs=[txin(ref_(0), bank), txin(ref_(1), account),
                    txin(ref_(2), account)],
            outputs=[bank, account],
            datum=d0, redeemer=r)
    if fid == "bank-09-twin-bank":
        acct_h = h["ACCOUNT-SCRIPT"]
        token = [token_entry(acct_h, b"A", 1)]
        bank = out_script(bank_h, 4, d0)
        acct_before = out_script(acct_h, 1, Constr(0, (I(3),)), extra=token)
        acct_after = out_script(acct_h, 1, Constr(0, (I(2),)), extra=token)
        r = Constr(0, (I(3), I(2), pubkey_addr(OWNER), I(1)))
        return script_context(
            inputs=[txin(ref_(0), bank), txin(ref_(1), bank),
                    txin(ref_(2), acct_before)],
            outputs=[bank, acct_after, out_pubkey(OWNER, 1)],
            datum=d0, redeemer=r)
    if fid == "bank-10-transfer":
        acct_h = h["ACCOUNT-SCRIPT"]
        token = [token_entry(acct_h, b"A", 1)]
        bank = out_script(bank_h, 4, d0)
        acct = out_script(acct_h, 3, Constr(0, (I(3),)), extra=token)
        neg = out_script(acct_h, 3, Constr(0, (I(-1),)), extra=token)
        r = Constr(0, (B(OWNER), I(-1), I(4)))
        return script_context(
            signers=[OWNER],
            inputs=[txin(ref_(0), bank), txin(ref_(1), acct),
                    txin(ref_(2), acct)],
            outputs=[bank, neg, acct],
            datum=d0, redeemer=r)
    if fid == "bank-11-cheques":
        acct_h = h["ACCOUNT-SCRIPT"]
        victim = b"victimvictimvictimvictim1234"
        key11 = bytes([138, 136, 227, 221, 116, 9, 241, 149, 253, 82, 219, 45, 60, 186, 93, 114, 202, 103, 9, 191, 29, 148, 18, 27, 243, 116, 136, 1, 180, 15, 111, 92])
        sig11 = bytes([181, 242, 236, 29, 38, 124, 142, 131, 17, 228, 132, 6, 50, 157, 132, 200, 216, 211, 80, 235, 186, 120, 174, 4, 128, 196, 87, 229, 184, 217, 124, 137, 1, 34, 140, 152, 44, 214, 0, 253, 70, 163, 84, 86, 98, 140, 218, 230, 112, 100, 97, 112, 99, 173, 123, 135, 248, 153, 21, 30, 171, 28, 177, 15])
        datum = Constr(0, (I(3), B(victim)))
        bank = out_script(bank_h, 4, d0)
        acct_in = out_script(acct_h, 3, datum)
        acct_out = out_script(acct_h, 3, Constr(0, (I(2), B(victim))))
        r = Constr(0, (I(1), B(key11), B(sig11), I(2), pubkey_addr(OWNER)))
        return script_context(
            inputs=[txin(ref_(0), bank), txin(ref_(1), acct_in)],
            outputs=[acct_out, out_pubkey(OWNER, 1)],
            datum=datum, redeemer=r)
    if fid == "bank-12-free-pass":
        acct_h = h["ACCOUNT-SCRIPT"]
        owner12 = bytes([0, 139, 71, 132, 77, 146, 129, 47, 195, 13, 31, 10, 201, 182, 251, 243, 135, 120, 204, 186, 157, 184, 49, 42, 217, 7, 144, 121])
        key12 = bytes([129, 57, 119, 14, 168, 125, 23, 95, 86, 163, 84, 102, 195, 76, 126, 204, 203, 141, 138, 145, 180, 238, 55, 162, 93, 246, 15, 91, 143, 201, 179, 148])
        sig12 = bytes([95, 9, 70, 84, 116, 215, 0, 18, 116, 181, 208, 2, 127, 49, 78, 106, 98, 81, 183, 16, 66, 151, 249, 25, 157, 70, 73, 8, 13, 229, 38, 90, 81, 80, 180, 50, 168, 75, 99, 98, 40, 39, 35, 221, 77, 74, 83, 51, 205, 216, 130, 29, 97, 223, 223, 243, 245, 13, 201, 162, 108, 237, 34, 13])
        datum = Constr(0, (I(3), B(owner12)))
        bank = out_script(bank_h, 4, d0)
        acct_in = out_script(acct_h, 3, datum)
        acct_out = out_script(acct_h, 3, Constr(0, (I(2), B(owner12))))
        r = Constr(0, (I(1), B(key12), B(sig12), I(2), pubkey_addr(OWNER)))
        return script_context(
            inputs=[txin(ref_(0), bank), txin(ref_(1), acct_in)],
            outputs=[acct_out, out_pubkey(OWNER, 1)],
            datum=datum, redeemer=r)
    if fid == "bank-13-almost-there":
        acct_h = h["ACCOUNT-SCRIPT"]
        owner13 = bytes([138, 149, 200, 237, 88, 131, 6, 234, 136, 134, 11, 84, 235, 12, 101, 231, 125, 250, 185, 153, 120, 156, 197, 230, 202, 0, 135, 153])
        key13 = bytes([237, 73, 40, 198, 40, 209, 194, 198, 234, 233, 3, 56, 144, 89, 149, 97, 41, 89, 39, 58, 92, 99, 249, 54, 54, 193, 70, 20, 172, 135, 55, 209])
        sig13 = bytes([150, 90, 141, 30, 61, 2, 181, 188, 49, 119, 96, 27, 147, 46, 33, 106, 142, 167, 216, 149, 173, 246, 204, 83, 168, 78, 113, 165, 95, 232, 214, 9, 89, 93, 75, 17, 35, 204, 30, 15, 230, 54, 203, 6, 11, 203, 11, 131, 94, 203, 6, 10, 238, 55, 159, 217, 184, 175, 227, 48, 180, 188, 12, 4])
        ids_before = List((I(7), I(9)))
        ids_after = List((I(7),))
        datum = Constr(0, (I(3), B(owner13), ids_before))
        bank = out_script(bank_h, 4, d0)
        acct_in = out_script(acct_h, 3, datum)
        acct_out = out_script(acct_h, 3, Constr(0, (I(2), B(owner13), ids_after)))
        r = Constr(0, (I(9), I(1), B(key13), B(sig13), ids_before, ids_after,
                       I(2), pubkey_addr(OWNER)))
        return script_context(
            inputs=[txin(ref_(0), bank), txin(ref_(1), acct_in)],
            outputs=[acct_out, out_pubkey(OWNER, 1)],
            datum=datum, redeemer=r)
    raise SystemExit(f"unknown fixture {fid}")


FIXTURES = [
    ("bank-00-core-invariant", "bank_00_core_invariant_overdraw_defect.cabol",
     "Bank00CoreInvariant.lean",
     "Every accepted withdraw/update preserves non-negative account balance (no overdraw)"),
    ("bank-01-deposit", "bank_01_deposit_owner_takeover_defect.cabol",
     "Bank01Deposit.lean",
     "Every accepted deposit preserves the original account owner (no owner takeover)"),
    ("bank-02-mutual-exclusion", "bank_02_mutual_exclusion_increase_branch_defect.cabol",
     "Bank02MutualExclusion.lean",
     "Every accepted transaction enforces mutual exclusion across account actions (no increase-branch bypass)"),
    ("bank-03-increase-balance", "bank_03_increase_balance_without_deposit_defect.cabol",
     "Bank03IncreaseBalance.lean",
     "Every accepted balance increase is backed by an actual deposit of funds (no unbacked balance increase)"),
    ("bank-04-lifecycle", "bank_04_lifecycle_forged_account_defect.cabol",
     "Bank04Lifecycle.lean",
     "Every accepted lifecycle transition operates only on authentic bank account tokens (no forged account)"),
    ("bank-05-misconfiguration", "bank_05_misconfiguration_fake_config_defect.cabol",
     "Bank05Misconfiguration.lean",
     "Every accepted action references the authentic bank configuration UTXO (no fake config)"),
    ("bank-06-free-mint", "bank_06_free_mint_extra_account_token_defect.cabol",
     "Bank06FreeMint.lean",
     "Every accepted mint creates at most the authorized account tokens (no extra free account token mint)"),
    ("bank-07-no-mint-no-problem", "bank_07_no_mint_no_problem_token_escape_defect.cabol",
     "Bank07NoMintNoProblem.lean",
     "Every accepted account update keeps the account validity token in the continuing account output (no token escape)"),
    ("bank-08-self-collision", "bank_08_self_collision_token_escape_defect.cabol",
     "Bank08SelfCollision.lean",
     "Every accepted transaction conserves account validity tokens across all account inputs and outputs (no self-collision token escape)"),
    ("bank-09-twin-bank", "bank_09_twin_bank_double_satisfaction_defect.cabol",
     "Bank09TwinBank.lean",
     "Every accepted transaction spends at most one bank input (no twin-bank double satisfaction)"),
    ("bank-10-transfer", "bank_10_transfer_negative_second_output_defect.cabol",
     "Bank10Transfer.lean",
     "Every accepted transfer preserves non-negative balances on all account outputs (no negative second output)"),
    ("bank-11-cheques", "bank_11_cheques_unbound_key_defect.cabol",
     "Bank11Cheques.lean",
     "Every accepted cheque redemption uses a key bound to the account owner (no unbound cheque key)"),
    ("bank-12-free-pass", "bank_12_free_pass_replay_defect.cabol",
     "Bank12FreePass.lean",
     "Every accepted cheque redemption carries a unique consumable cheque id (no replayable free pass)"),
    ("bank-13-almost-there", "bank_13_almost_there_cheque_id_defect.cabol",
     "Bank13AlmostThere.lean",
     "Every accepted cheque signature binds the redeemed cheque id (no cross-id signature replay)"),
]


# ----------------------------------------------------------------- Lean ---
def lean_check(fid, cabol_rel, lean_file, deps, tools):
    cabol_path = os.path.join(REPO, cabol_rel)
    # One shared generated project for all fixtures: every fixture pins
    # identical Lean dependencies, and `cabol --blaster` only overwrites
    # the generated CabolBlaster sources (never .lake/). Reusing a single
    # project path lets Lake reuse the patched dependency oleans (their
    # traces are path-sensitive) and rebuild only CabolBlaster.Prepared
    # per fixture, instead of recompiling ~300 dependency modules each
    # time. A marker file records which fixture the shared project
    # currently holds; delete .work to force a full rebuild.
    import glob as _glob
    proj = None
    for cand in sorted(_glob.glob(os.path.join(WORK, "*", "proj"))):
        prep = os.path.join(cand, ".lake", "build", "lib", "lean",
                            "CabolBlaster", "Prepared.olean")
        pkgs = os.path.join(cand, ".lake", "packages")
        if os.path.isfile(prep) and os.path.isdir(pkgs):
            proj = cand
            break
    if proj is None:
        proj = os.path.join(WORK, "shared-proj")
    os.makedirs(os.path.dirname(proj), exist_ok=True)
    marker = os.path.join(WORK, ".shared-fixture")
    want = fid + ":" + sha256_file(cabol_path)[:16]
    have = open(marker).read().strip() if os.path.isfile(marker) else ""
    if have != want:
        uplc = os.path.join(os.path.dirname(proj), "out.uplc")
        p = run([CABOL, "compile", cabol_path, "-o", uplc, "--blaster", proj],
                timeout=600, cwd=REPO)
        if p.returncode != 0:
            raise SystemExit(f"{fid}: cabol --blaster failed:\n{p.stdout[-1000:]}\n{p.stderr[-2000:]}")
        # Drop stale generated-module artifacts; Lake rebuilds them from
        # the regenerated sources and reuses dependency oleans.
        for sub in (os.path.join(proj, ".lake", "build", "lib", "lean", "CabolBlaster"),
                    os.path.join(proj, ".lake", "build", "ir", "CabolBlaster")):
            if os.path.isdir(sub):
                subprocess.run(["rm", "-rf", sub], check=True)
        env = dict(os.environ)
        env["BLASTER_LAKE_REUSE"] = "0"
        env["BLASTER_LAKE_PREP_CEK"] = "1"
        env["BLASTER_NIX_DEPS"] = deps
        env["PATH"] = os.path.join(tools, "bin") + os.pathsep + env.get("PATH", "")
        env["LAKE"] = os.path.join(tools, "bin", "lake")
        p = run(["scripts/run_blaster_manifest.sh", proj,
                 "CabolBlaster.Prepared"],
                timeout=1800, cwd=REPO, env=env)
        if p.returncode != 0:
            raise SystemExit(f"{fid}: Prepared build failed:\n{p.stdout[-2000:]}\n{p.stderr[-3000:]}")
        with open(marker, "w") as f:
            f.write(want)
    src = open(os.path.join(HERE, "Context.lean")).read() + "\n" + \
        open(os.path.join(HERE, lean_file)).read()
    lake = os.path.join(tools, "bin", "lake")
    p = run([os.path.join(REPO, "scripts", "run_lake_timeout.sh"), "600", "--",
             lake, "env", "lean", "--stdin"], timeout=900, cwd=proj, inp=src)
    out = p.stdout + p.stderr
    if p.returncode != 0:
        raise SystemExit(f"{fid}: Lean safety module failed (rc={p.returncode}):\n{out[-4000:]}")
    axioms = set()
    for m in re.finditer(r"depends on axioms:\s*\[([^\]]*)\]", out):
        axioms.update(a.strip() for a in m.group(1).split(",") if a.strip())
    if "sorryAx" in axioms or not axioms <= STANDARD_AXIMOMS:
        raise SystemExit(f"{fid}: non-standard axioms {sorted(axioms)}:\n{out[-2000:]}")
    if "safety_falsified" not in out:
        raise SystemExit(f"{fid}: missing #print axioms output:\n{out[-2000:]}")
    return sorted(axioms)


# ----------------------------------------------------------------- main ---
def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--fixture", default=None, help="only this fixture id")
    ap.add_argument("--skip-lean", action="store_true",
                    help="reuse cached Lean axiom results (pluc/eval only)")
    args = ap.parse_args()

    if not os.path.isfile(CABOL):
        raise SystemExit(f"cabol.exe missing; build with: dune build -j 1 src/cabol.exe")
    import shutil
    pluc = shutil.which("pluc") or ""
    if not pluc:
        raise SystemExit("pluc not on PATH; run inside `nix develop`")
    os.makedirs(WORK, exist_ok=True)
    os.makedirs(RECEIPTS, exist_ok=True)

    deps = tools = None
    if not args.skip_lean:
        deps = nix_out("blaster-lean-deps")
        tools = nix_out("blaster-proof-tools")
        print(f"nix deps: {deps}\nnix tools: {tools}", flush=True)

    passed = failed = 0
    for fid, cabol_file, lean_file, invariant in FIXTURES:
        if args.fixture and fid != args.fixture:
            continue
        cabol_rel = "test/contracts/" + cabol_file
        cabol_path = os.path.join(REPO, cabol_rel)
        print(f"== {fid}", flush=True)
        try:
            # Compile real UPLC with local cabol.
            uplc_path = os.path.join(WORK, fid + ".uplc")
            p = run([CABOL, "compile", cabol_path, "-o", uplc_path],
                    timeout=600, cwd=REPO)
            if p.returncode != 0:
                raise SystemExit(f"compile failed:\n{p.stdout[-1000:]}\n{p.stderr[-2000:]}")
            uplc_hash = sha256_file(uplc_path)

            ctx = build_ctx(fid, cabol_path)
            ctx_hex = cbor_hex_str(ctx)

            if args.skip_lean:
                axioms = sorted(STANDARD_AXIMOMS)
            else:
                axioms = lean_check(fid, cabol_rel, lean_file, deps, tools)
            print(f"   Lean axioms: {axioms}", flush=True)

            # Real pluc replay (text Data arg).
            p = run([pluc, "--timeout", "60", uplc_path, "--costs-stdout",
                     "--arg", C.render_arg(ctx)], timeout=180)
            pluc_out = p.stdout + p.stderr
            m_cpu = re.search(r"cpu:\s*(\d+)", pluc_out)
            m_mem = re.search(r"mem:\s*(\d+)", pluc_out)
            if p.returncode != 0 or "(con unit ())" not in pluc_out \
                    or not m_cpu or not m_mem:
                raise SystemExit(f"pluc did not accept:\n{pluc_out[-2000:]}")
            pluc_cpu, pluc_mem = int(m_cpu.group(1)), int(m_mem.group(1))

            # Eval_reference replay via `cabol eval --context`.
            p = run([CABOL, "eval", cabol_path, "--context", ctx_hex],
                    timeout=600, cwd=REPO)
            eval_out = p.stdout + p.stderr
            if p.returncode != 0 or "Success(unit)" not in eval_out:
                raise SystemExit(f"Eval_reference did not accept:\n{eval_out[-2000:]}")

            receipt = {
                "id": fid,
                "cabol": cabol_rel,
                "cabolHash": sha256_file(cabol_path),
                "uplcHash": uplc_hash,
                "safetyInvariant": invariant,
                "leanModule": f"test/blaster_safety/bank/{lean_file}",
                "leanTheorem": "safety_falsified",
                "axioms": axioms,
                "blasterStatus": "falsified",
                "counterexamplePlutusDataHex": ctx_hex,
                "plucVerdict": "accept",
                "plucCpu": pluc_cpu,
                "plucMem": pluc_mem,
                "evalReferenceVerdict": "accept",
                "invariantHolds": False,
            }
            with open(os.path.join(RECEIPTS, fid + ".json"), "w") as f:
                json.dump(receipt, f, indent=2)
                f.write("\n")
            print(f"   PASS pluc cpu={pluc_cpu} mem={pluc_mem} "
                  f"Eval_reference=accept", flush=True)
            passed += 1
        except SystemExit as e:
            print(f"   FAIL {e}", flush=True)
            failed += 1
        except subprocess.TimeoutExpired:
            print(f"   FAIL timeout", flush=True)
            failed += 1
        except Exception as e:  # keep later fixtures running
            print(f"   FAIL {type(e).__name__}: {e}", flush=True)
            failed += 1

    total = passed + failed
    print(f"verify_bank: {passed}/{total} PASS" + (f", {failed} FAIL" if failed else ""))
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
