# Lane 49 (PasCard WP1) review r2 — `git diff 550708fd3..6cef0f4c3`

Reviewer: Claude Fable (claude-fable-5-1), substituting for gpt-6.1-sol by user decision. Read-only review of the worktree; no build, no commit, no lake/Lean. Exes: HEAD `l49-6cef0f4c3/pascard.exe` (md5 a0d4b12920e69896ec0649c7c2ceb74c, verified), R1 `l49-aaf1e3023/pascard.exe` (28334d6d…), MAIN `main-3b46a4858/{pascard,cabol}.exe` (af753464…, 60e1b281…). Fixed pluc `/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc`. Probe files, runner and logs: `.../codex/eq/paswp-probes/r2/` (`p/`, `out/`, `w1/`, `cabol/`, `spot/`, `probes-rerun.txt`, `probes-new.txt`, `spot.txt`, `fixtures-check.txt`).

## VERDICT: ACCEPT

Both round-1 BLOCKING findings are closed at every probed position and at both optimization levels; no tracked program flips; the five W1 re-spells keep their policy at value level against the CABOL translations; the CABOL CU-032/CU-144 defect the author reports is real and reproduced (details in item 4, for the CABOL lane); the test diff only adds assertions; protected paths are untouched. The NONBLOCKING notes below are message/backlog items, none of them a silent-bytes path.

## 1. B1/B2 closed (BLOCKING round 1)

Rerun of the round-1 probes (`run.sh`, HEAD vs R1 vs MAIN; HEAD also at `-O 1`, identical diagnostics at both levels):

| probe | R1 / MAIN | HEAD (default and -O 1) |
|---|---|---|
| p02 `Sha256(deadbeef)` | rc=0 silent, `#deadbeef` | rc=1 `4:35 [PASC-P5-E005] undeclared hexadecimal Sha256 digest identifier "deadbeef" must be a quoted hex literal or a declared constant …` |
| p03 `Sha256(cafe)` | rc=0 silent | rc=1 E005 at 4:35 naming `cafe` |
| p04 `Sha256(abc)` (odd) | rc=1 generic E022 at 4:3 | rc=1 E005 at 4:35 naming `abc`; no E022 |
| p05 `Sha256(<64 hex>)` | rc=0 silent | rc=1 E005 at 4:35 |
| p24 case-arm `Sha256(<64 hex>)` | rc=0 silent | rc=1 E005 at 6:50 |
| p06 `AuthoritySpent(mytxid, 0)` | rc=0, constant `#6d7974786964` | rc=1 `5:37 [PASC-P5-E010] unknown authority TxId "mytxid": the TxId is a quoted 64-hex literal or a declared constant (PAS-11)` |
| p07 `AuthoritySpent(<unquoted 64 hex>, 0)` | rc=0, 64 ASCII bytes | rc=1 `5:37 [PASC-P5-E005] … must be a quoted 64-hex literal (quote it); unquoted hex must not become ASCII bytes` |
| p25 quoted 64-hex TxId | rc=0 md5 76a974b2… | rc=0, same md5 76a974b2… at default (59f75e6b… at -O 1), zero W001 |

`pascard check` carries the same refusals (p06 → E010, p02 → E005, rc 1).

New operand-position probes on HEAD (`probes-new.txt`), looking for a remaining silent bytes path:

- TxId slot: p31 declared 56-hex `PaymentKeyHash` const → `6:37 E010 declared constant "tx" is 28 bytes, not the 32-byte authority TxId` (MAIN: rc=0, silently 28 bytes); p32 declared `Integer` const → E010 `declared constant "n" is not a 32-byte authority TxId`; p33 unquoted UPPERCASE 64 hex → E005; p34 `abc` → E005; p35 `deadbeef` → E005; p36 `Datum.owner` → E010 `expected an authority tx id literal` (unchanged); p48 the same name inside a `case` arm → E010 at 7:51 naming `mytxid` (MAIN only gave the generic E022 for the case shape). MAIN accepted p31–p35 silently; HEAD refuses all, located.
- Digest slot: p38 `Sha256(DEADBEEF)` → E005 (MAIN: rc=0 `#deadbeef`); p39 declared PKH const → bytes resolved then the pre-existing E022; p37 declared `Integer` const → W001 + E022 (see N2).
- Remaining W001 (not silent) positions are the documented teaching-atom slots waiting for FAM-2: p40 `SignedBy(cafeb)` (odd hex) W001 4:31, p41 `ValuePaidToAtLeast(deadbeef, 5)` W001 4:41, p42 `MintsAssetAtLeast(<sym>, abc, 1)` W001 4:100 — each prints the located warning; UPLC identical to MAIN.
- Era route (`plutus v3 … ScriptContext of D`): p44 `SignedBy(deadbeef)` / p46 `SignedBy(bob)` → `PASC-E2308`; p45 `Sha256(deadbeef)` → `PASC-E2001`; p47 `ValuePaidToAtLeast(cafe, 5)` → `PASC-E2306`. No bare name reaches bytes there.
- Code read: every bytes-shaped operand in `resolve_requirement` (`surface_resolve.ml:1824-2260`) goes through `expect_bytes_operand` (W001 / hex-shaped E005), `expect_asset_bytes_operand` (even-hex E005 / W001), `expect_digest_operand` (now hex E005 / W001), `resolve_set_member` (W001 / E005) or the new `resolve_txid_name`; int slots refuse E005. `resolve_expr:245` (script-record surface) still maps a bare name to a PKH literal, but that surface is behind `PASC-CLI-LEGACY-RETIRE` (all 16 legacy fixtures refuse it through `check` and `compile`, `fixtures-check.txt`).

**TxId const path (order item 1):** not demonstrable, because no declarable constant can hold 32 bytes: `surface_resolve.ml:1070-1097` admits a `PaymentKeyHash` const only as a quoted 56-hex literal (`decode_quoted_pkh … ~hex_len:56 ~byte_len:28`). p30 `const tx: PaymentKeyHash = "<64 hex>"` → `4:28 [PASC-P5-E005] quoted PaymentKeyHash must be exactly 56 hexadecimal characters (28 bytes)` plus a cascading `6:37 E010 unknown authority TxId "tx"` (HEAD and MAIN refuse the const; HEAD additionally refuses the slot). So the const branch of `resolve_txid_name` (`:1896-1904`) is reachable only in its refusing form (p31). That matches the controller's law (a const "must decode to 32 bytes, else E010") and leaves no silent path; see N1 for the message.

## 2. No tracked program flips

Author survey `paswp/r2/survey/rows.tsv` re-tallied: 558 rows = 279 tracked `.pascard` × {def, -O 1}; 294 `rc=0/0 bytes=SAME`, 264 `rc=1/1`, no other class. Independent spot-check (`spot.sh`: every 17th tracked file, offset 3; 17 files × {def, -O 1} × {HEAD, R1}; rc, UPLC md5 and the set of `[PASC-…]` codes compared): 34/34 `SAME` (20 accept pairs byte-identical, 14 refuse pairs with identical code sets, 0 rc flips). The five re-spelled units: old content (`git show 550708fd3:…`) refuses `PASC-E2504` on HEAD and MAIN; new content compiles rc=0 with identical bytes on HEAD, R1 and MAIN (CU-032 = CU-148 md5 8ec974fb…, CU-231 = CU-235 e8fc6284…, CU-236 8843bc53…), zero W001.

## 3. W1 value evidence

Compiled the five units with HEAD into `w1/`; Data from the author's generator (`paswp/r2/gen_vectors.exe`, source read: production `Sc_fixture` shapes, datum `Just (Constr 0 [B key])`, ScriptInfo `Constr 1 [TxOutRef, Constr 0 [datum]]`); `diff` of the accept vs reject Data shows the only change is the signatories list (`(List [(B #82fdbc…0b)])` → `(List [(B #070aaa…f3)])`). pluc `--timeout 15 --arg "<data>" <uplc>` (`w1/pluc.txt`):

| unit (PasCard, HEAD exe) | signed by datum key | other signer |
|---|---|---|
| CU-148 | rc=0 `(program 1.1.0 (con unit ()))` cpu 8572016 mem 27115 | rc=6 `Evaluation error: Encountered error term` |
| CU-236 | rc=0 unit | rc=6 eval error |
| CU-032, CU-231, CU-235 | rc=0 unit | rc=6 eval error |

Discriminating extra: datum key = other, signer = datum key (CU-148) → rc=6 (the datum field is read, not the signer alone). CABOL translations compiled with the MAIN `cabol.exe` and run on the same Data: CU-148 and CU-236 accept rc=0 / reject rc=6 — the one-field `Constr 0 [B]` datum is the same wire shape on both sides. All five units are single-`SignedBy` legs (read); no other leg exists. Register note `sections/pascard.md:1659-1661` is an appended amendment; older rows untouched.

## 4. CABOL CU-032 / CU-144 defect: REPRODUCED (for the CABOL lane; MAIN cabol.exe 60e1b281…, 2 min 18 s of probing)

Programs: `examples/corpus-idiomatic/cardano-2026-08-29/CU-032-cardano-foundation-template-simple-walle/CU-032-….cabol` (md5 of UPLC a06215e6…) and `CU-144-plutus-apps-use-case-multisig/CU-144-….cabol` (d5a9fda3…), both `WALLET-DATUM/MULTISIG-DATUM USAGE DATA TAG 0 OPTIONAL` with `04 OWNER PIC X(28) USAGE PAYMENT-KEY-HASH OCCURS 5 TIMES` + `04 REQUIRED-SIGNERS USAGE INTEGER`, count loop `IF SIGNATORY CONTAINS OWNER(WS-IDX)`.

`cabol cps CU-032….cabol` (`cabol/cu032.cps`): the S-02A datum gate (`:379-416`) requires the `Just` payload to be `Constr 0` with exactly two fields, field 0 `chooseData … == 4` (B) with `lengthOfByteString == 28` (`"invalid Spending WALLET-DATUM OWNER"`), field 1 `chooseData … == 3` (I) (`"… REQUIRED-SIGNERS"`), any third field → `"… arity"`. The loop body (`:529`) then evaluates `unListData(WALLET-DATUM.OWNER)`. A B never unlists, so no datum satisfies both.

Vectors (1-of-1: owner1 = key 82fdbc…0b, `required = 1`, signatories `[key]`, V3 context from the author's `gen_cu032.exe` with the datum swapped; `cabol/d_*.txt`), pluc on `cabol/cu032.uplc` and `cu144.uplc`:

| datum (`Just …`) | CU-032 | CU-144 |
|---|---|---|
| L0 flat `Constr 0 [B×5, I 1]` | rc=6 error term at uplc 604:69 (arity) | same |
| L1 `Constr 0 [List [B×5], I 1]`, L2 `Constr 0 [Constr 0 [B×5], I 1]`, L6 list of 6, L4 list of 4, L1 with `required = 0` | rc=6 error term at 613:69 (field-0 kind gate) | same |
| single `Constr 0 [B key, I 1]` | rc=6 `Type mismatch: unListData((B #82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b)) failed: expected List (array), got major type 2 (bytestring)` | same |

So the gate is passed only by a single 28-byte owner, which the loop then unlists; the OCCURS-5 table under a `USAGE DATA TAG` group is lowered inconsistently (shape gate: scalar; reader: list). The FC03 anchor (`examples/family/contracts/FC03-multisig-threshold/cabol/ref.cabol:44`) declares its table without `USAGE DATA TAG`, so it does not exercise this path. Author's description is accurate; the refinement is that the gate accepts two fields of kinds [B(28), I], not a specific layout, and the failure is in the reader.

## 5. Tests and protected paths

`git diff 550708fd3..6cef0f4c3 -- test/`: additions only. `test_undeclared_ident_atoms.ml` +9 cells, each asserted at default and `-O 1` (no artifacts, the exact code, line, identifier named, message fragments; the quoted-TxId control asserts no error, zero warnings, artifact present); `test_rt_p1_legacy_retire.ml` +1 loop over the 15 files (count pinned, artifacts None, retire code at line 1, no generic E010, `check_source` agreement). The only removed lines are the old dune `libraries` line (now adds `cabol.common` for `Optimization_level`) and a comment continuation. The 15 names are exactly `git ls-files test/pascard/fixtures` (19) minus `require_chain.pascard` (L31 fence) and the three current `vesting_*` fixtures. R3: `pascard check --help` prints the four-line usage without the flag sentence, rc 0; `check --checked=all FILE` → `Usage: pascard check FILE.pascard`, rc 1. Protected paths: `git diff --stat 550708fd3..6cef0f4c3 -- 'src/midnight*' test/golden/midnight 'examples/midnight*' '*.compact' test/family/locked_fc01` → 0 bytes.

## NONBLOCKING

- N1. `surface_resolve.ml:1888-1891` E010 text "the TxId is a quoted 64-hex literal or a declared constant" advertises a constant no declaration can provide (PKH consts are 28 bytes, `:1070-1097`); and for a declared-but-undecodable const (p30) the cascade reads `unknown authority TxId "tx"` although `tx` is declared. Either drop "or a declared constant" until a 32-byte const type exists, or say "no declarable constant is 32 bytes yet".
- N2. `expect_digest_operand` (`:1605-1636`) does not consult `find_int_constant`/`find_constant`: `Sha256(n)` with `const n: Integer` (p37) warns W001 "undeclared identifier "n"" (it is declared) before the E022; `expect_bytes_operand:1379-1383` refuses the same case with E005. Cosmetic; it still refuses.
- N3. Teaching-atom W001 positions (p40/p41/p42) remain accepted with a warning per the T8 law, pending FAM-2 — unchanged scope, recorded for the controller.
- N4. Item 4 above is a CABOL-side defect (OCCURS table under `USAGE DATA TAG … OPTIONAL`): route to a CABOL lane with the vectors in `cabol/`.
- N5. Round-1 backlog items still open and untouched by this lane: digest length never validated (quoted `Sha256("deadbeef")` compiles); era-route `AuthoritySpent` bare operand gives the misleading `PC-PARSE … ValuePaidToAtLeast` message (p20).

## Commands (abridged; logs in the probe directory)

```
run.sh p/pNN.pascard [ -O 1 ]            # HEAD/R1/MAIN compile, rc, uplc md5, non-STRUCT-W stderr -> probes-rerun.txt, probes-new.txt
spot.sh                                   # 17 tracked files x {def,-O 1} x {HEAD,R1} -> spot.txt: 34 SAME
awk tally paswp/r2/survey/rows.tsv        # 294 rc=0/0 SAME, 264 rc=1/1
w1compile.sh                              # 5 units: old content E2504 on HEAD/MAIN; new content rc=0 identical md5 on HEAD/R1/MAIN
pluc --timeout 15 --arg "$(cat w1/data_{accept,reject,swap}.txt)" w1/<unit>.HEAD.uplc   # w1/pluc.txt
cabol compile|cps CU-032/CU-144 (MAIN cabol.exe); pluc --arg "$(cat cabol/d_{L0,L1,L2,L4,L6,R0,single}.txt)" cabol/cu0{32,144}.uplc
HEAD check --help ; HEAD check --checked=all FILE ; HEAD check test/pascard/fixtures/*.pascard
git diff 550708fd3..6cef0f4c3 -- test/ ; -- <protected paths>
```

No background processes started; nothing written outside `.../codex/eq/paswp-probes/r2/`; the worktree and main checkout were only read.
