#!/usr/bin/env python3
"""Generate the six W3 P3 work orders (X-R per-language + G-B cabol)."""
from pathlib import Path

OUT = Path(__file__).parent

XR = """# WORK ORDER — Lane X-R/{lang} (rewarding purpose first)

Stage W3 (P3, the goal §9 backlog's non-spending item; goal §2 X-R:
"rewarding first (withdrawals view + rewarding boundary)"). Worktree
`/Users/angerman/Projects/zw3rk/cabol-xr-{lang}`, branch
`family/xr-{lang}`; branch point = the post-Q-R HEAD (controller record).
Common laws: `work-orders/COMMON-LAWS.md` (binding — read it first).

## Mission

Give {lang} a sanctioned **rewarding** boundary: a policy for the
REWARDING script purpose that reads the reward recipient (the stake
credential the reward is paid to — the withdrawals view) and enforces a
policy over it. Second (only after rewarding is complete and green):
complete minting where your language's surface still has a partial
boundary (cabol has the MINTING-INFO boundary already; pascard has the
FC04 shell; the others have none — add only what your style guide's
register names as missing, per the census).

The census background (GAP-ANALYSIS §1): withdrawals/rewarding views =
224 limitation-bullet hits; every oracle-reward and staking row records
these legs as untranslatable purpose gaps. This lane retires the class's
rewarding half.

## Ground truth (read before designing)

1. Your language's style-guide section
   (`sections/{lang}.md`) — the locked register's purpose rows and the
   W2 stage additions (what already exists: the QR route-landing forms).
2. The substrate's purpose model: Plutus V3 ScriptInfo —
   RewardingScript = Constr 2 [Credential] (src/cps/transform.ml's
   Rewarding arm binds CURRENT-STAKE-CRED; your language's residual
   machinery reaches it through the S-02 family validations or your own
   residual builder, mirroring how SPENDING binds CURRENT-SPENDING-UTXO).
3. A withdrawals semantics note: a reward is claimed by a transaction
   whose withdrawing list carries the stake credential; the policy view
   is "the credential being rewarded" — identity-from-context only
   (FAM-2), never a literal.

## Design constraints (controller-set)

1. **Carrier**: follow your language's sanctioned purpose-boundary idiom
   exactly — cabol: a `REWARDING.` purpose declaration or the
   tagged-LINKAGE equivalent your route now accepts (QR landed the
   tagged boundary; the CALL/VALIDATE spellings are the surface);
   pascard: the PAS-15(13) row you flip (a `rewarding` purpose form on
   the locked shells); adabasic: the purpose-constrained context line
   (`REWARDING CONTEXT Ctx` mirroring `SPENDING CONTEXT`); karda: a
   `rewardingValidator`-class extension of the locked module form (the
   QR locked_surface owns the four-part form — extend it additively);
   cardalog: a reserved relation family for the rewarding purpose head.
2. **Minimum surface**: read the reward credential (typed); equality
   against a datum-declared credential; a pubkey/stake-key predicate
   if your W1/W2 identity forms generalize; withdrawals-side: presence
   or count probes if your language's value views extend naturally
   (census: the withdrawals VIEW is the 224-hit class). Rewarding
   policies on the staking side may also need the lovelace quantity —
   reuse your value probes.
3. **Fail-closed**: wrong-purpose or malformed ScriptInfo rejects
   located; the rewarding boundary never fabricates identity.
4. **Additive-only** (the standard law, no QR exception): existing
   programs' behavior byte-stable; the sweep must HOLD everything your
   language already parses (the QR flips are banked — do not regress
   them; run route_sweep --langs {lang} and compare against
   sweep-qr-final-reverification.jsonl).

## ACL (write only)

- `src/{lang}/`, `test/{lang}/`, and your report
  `lode/language-family/gap-closure-2026-10-03/lanes/XR{lang}-REPORT.md`

## Definition of done

Per COMMON-LAWS plus: (a) check/parse-positive tests for the rewarding
boundary incl. a value-level accept/reject on concrete V3 ScriptContext
fixtures (rewarding + spending fixtures both — the wrong-purpose case
rejects); (b) located diagnostics for malformed purpose shapes; (c) the
sweep-delta check above; (d) REGISTER PROPOSAL amending your section's
purpose rows. Do NOT edit register files.
"""

GB = """# WORK ORDER — Lane G-B/cabol (bitwise builtins — CC-0100 unlock)

Stage W3 (P3, the goal §9 backlog's bitwise item; goal §2 G-B: "Bitwise
builtins exposure (CC-0100 unlock; cabol FUNCTION carrier first)").
Worktree `/Users/angerman/Projects/zw3rk/cabol-gb-cabol-gap01`, branch
`family/gb-cabol-gap01`; branch point = the post-Q-R HEAD.
Common laws: `work-orders/COMMON-LAWS.md` (binding).

## Mission

Expose the UPLC bitwise builtins in cabol via the existing `FUNCTION`
carrier, unlocking the one CC-0100 corpus row (a policy that IS
`bytes_big_from_unsigned_int` + XOR/AND/OR over two 256-bit words).
This is a **substrate lane**: the FUNCTION catalogue is the surface; no
parser work beyond what the catalogue needs.

## Ground truth

1. The catalogue: `src/cps/transform.ml`'s builtin registry (~:3970s —
   the `("sha3_256", unary_primop ...)` / `("verify-ed25519-signature",
   ternary_primop ...)` shapes) is where each FUNCTION spelling maps to
   a primop. The FUNCTION CALL surface is already sanctioned (CBL-25's
   documented spellings; test/contracts/bank_11_cheques uses
   `FUNCTION VERIFY-ED25519-SIGNATURE(...)`).
2. The primops: check `src/kernel`/`src/uplc` for the bitwise primops
   (UPLC has `byteStringXor/And/Or`, `integerToByteString`,
   `byteStringToInteger` (big-endian/signed flags) — grep
   `PXor\|PByteStringAnd\|PIntegerToByteString` in src/; if the kernel
   lacks them, ADD the primop + codegen (that is this lane's substrate
   work; the WO's ACL covers kernel/uplc for exactly this).
3. CC-0100's shape (GAP-ANALYSIS §4.1): the policy computes
   `bytes_big_from_unsigned_int(256, x)` and applies XOR/AND/OR — your
   spellings must express that computation end-to-end.

## Design constraints (controller-set)

1. **Spellings** follow the catalogue's hyphenated convention:
   `FUNCTION BYTESTRING-XOR(a, b)`, `FUNCTION BYTESTRING-AND`,
   `FUNCTION BYTESTRING-OR`, `FUNCTION INTEGER-TO-BYTESTRING`,
   `FUNCTION BYTESTRING-TO-INTEGER` — exact arity/typing per the UPLC
   semantics (integerToByteString takes width+endian+signed+int in
   UPLC; choose the honest cabol arity and document it).
2. **Fail-closed**: XOR/AND/OR over mismatched-length bytestrings
   reject located (never truncate); width overflow on
   INTEGER-TO-BYTESTRING rejects (document UPLC's own failure mode
   honestly if it returns empty — if so, surface it as a diagnostic, do
   not paper over).
3. **CC-0100 demonstration**: a test program expressing the actual
   CC-0100 computation shape (two 32-byte words, XOR/AND/OR pipeline,
   integer conversion) with concrete expected bytes asserted.
4. **Additive-only** (standard law): sweep HOLD for cabol's 154 rows
   (130 banked IMPROVEs must not regress).

## ACL (write only)

- `src/cps/`, `src/kernel/`, `src/uplc/`, `test/test_call_cps.ml`,
  `test/test_call_statement.ml`, `test/test_features.ml` (extend
  additively; a new `test/test_gb_bitwise.ml` preferred + `test/dune`
  additively per the V-C ratification), and your report
  `lode/language-family/gap-closure-2026-10-03/lanes/GBcabol-REPORT.md`

## Definition of done

Per COMMON-LAWS plus: each new FUNCTION has (a) a value-level test with
concrete bytes/integers asserted through the full pipeline, (b) a
located diagnostic test (length mismatch, width overflow), (c) the
CC-0100-shape demonstration test. REGISTER PROPOSAL amends CBL-25's
catalogue sentence. Do NOT edit register files.
"""

LANGS = ["cabol", "pascard", "adabasic", "karda", "cardalog"]
for lang in LANGS:
    (OUT / f"WO-XR-{lang}.md").write_text(
        XR.replace("{lang}", lang))
    print(f"WO-XR-{lang}.md")
(OUT / "WO-GB-cabol.md").write_text(GB)
print("WO-GB-cabol.md")
