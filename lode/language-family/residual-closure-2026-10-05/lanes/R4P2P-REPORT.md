# R4-P2/pascard — parameterization re-expression (the PAS-26 consumers): LANE REPORT

lane: R4P2P (residual-closure 2026-10-05, stage R4-P2)
worktree: `/Users/angerman/Projects/zw3rk/cabol-r4p2p-res01`, branch
`family/r4p2p-res01`, base `483e2800d` (controller HEAD at dispatch).
binding design: `R4-parameterization-design/DESIGN-REVIEW.md` SS1 taxonomy
method + SS4 R4-P2 mandate; common laws `work-orders/COMMON-LAWS.md`;
landed surface ground truth `lanes/R4P1P-REPORT.md` (PAS-26 typed `params`
header, SUB-PARAM-1 substrate — both LANDED at this base; this lane
introduces NO new surface).

Revise round (2026-10-13, responding to the REVISE review at
`lode/critical-review/residual-closure-r4/r4p2p/REVIEW.md`): F1 — the
CU-201 refreshed note's blocker history corrected at every site
(dispositions JSON, §2a, finding 4, the unit LIMITATIONS bullet +
VERIFICATION provenance): ONE standing R1 blocker (the TxId decoder), the
mint-view blocker retired at R3 per the ledger's own R3-exit update, and
the first-error class honestly stated as changed (E2001@36:39 →
P5-E010@37:37), with inline correction markers where round-1 text is
reversed; F2 — the SS1 mesh-edge disclosure added to §1 and the item-3
sharpening-scope question explicitly deferred to the controller.
Documentation only (report/dispositions/LIMITATIONS/VERIFICATION text);
zero artifact, src, or test bytes. Gates re-run at the revise HEAD: build
exit 0, pascard sweep HOLD 154 / IMPROVE 0 / REGRESS 0, fixture pins
byte-identical to §7 (§5a records the revise-round runs; §4-§7 round-1
evidence stands as run then).

---

## 0. Summary

No row flipped, and that is the derived-and-measured outcome, not a
shortfall: pascard's only two recorded-gap rows (CU-201-nft-mint,
CU-012-crowdfund-sc) keep recorded-gap with notes REFRESHED to name — with
probe-measured evidence — why the landed parameter channel does not reach
them, and every SS1-derived direct-beneficiary bullet lives in an ACCEPTED
unit, where the protection law (goal §0.7) forbids artifact byte changes:
those rows' LIMITATIONS bullets are sharpened to name the new form where
the shape maps onto it, or a named residual reason where it does not.
Zero artifact bytes changed anywhere; zero ledger states changed (the
controller flips from `R4P2P-dispositions.json`, which carries the two
recorded-gap entries). Nine units touched, LIMITATIONS.md + VERIFICATION.md
only, each with a `## R4-P2 R4P2P provenance` heading.

## 1. SS1 derivation (before any edit; dossier §1 method)

Method as the dossier states it: every `- ` bullet in every pascard section
of the 154 unit LIMITATIONS.md files; gate on the parameter-subject regex
(validator/policy/script/compile-time/build-time/applied/contract
parameter; the pascard relocation-law cite PAS-21; `payeesData`/
`apply_parameters`/`typedValidator`/`DataParameterizedValidator`;
parameter+{relocat|placeholder|deployment|instantiat|curry|no surface
form}); exclude governance-action noise (`ParameterChange`,
`UpdatePoolParameters`, unused-positional `_redeemer` arity notes);
sub-shape precedence (b) > (c) > (a); homes inside (a).

Counts (my regex mesh, classifier script run over all 154 sections):

| stage | count |
|---|---|
| pascard bullets total (census r1-exit) | 1679 |
| parameter-subject gated | 129 |
| (a) compile-time script parameters | 109 |
| (b) higher-order callbacks | 2 |
| (c) config-data carriers | 18 |

vs the dossier's pascard mesh: (a) 106, (b) 9, (c) 23. Same magnitude,
regex-edge divergence (the dossier itself: "same phenomenon, wider mesh";
classes are frequency signals, not partitions). The (b)/(c) deltas are
mesh edges, not disagreements about units — no (b)/(c) bullet is in my
row list.

Homes inside the 109 (a) bullets:

| home class | bullets |
|---|---|
| datum/redeemer-home (already dispositioned; NOT this lane) | 91 |
| contract-param / other remainder (incl. 2 obvious regex false-positives: CU-150's parse-gate note, CU-230's reviewer-identity note, caught by the PAS-21 cite) | 10 |
| **direct beneficiaries — (a) with placeholder/instantiation/parametric-hash homes, no datum/redeemer home, not identity-blocked** | **6** |
| identity-literal-blocked (WO excludes; sharpened anyway, disclosed) | 1 + 1 identity-only |

**Derived row list (the per-unit list the WO orders recorded):**

| unit | bullet (subject) | homes | verdict |
|---|---|---|---|
| CU-019-cardano-foundation-template-factory-aike | owner validator parameter → 56-zero const, "must be substituted at instantiation" | placeholder, instantiation | accepted row — bullet sharpened: the new form serves this shape (probe-measured) |
| CU-033-cardano-foundation-template-storage-aike | 56-zero PaymentKeyHash const, fail-closed device | placeholder | accepted row — bullet sharpened: channel exists; the fail-closed posture IS the policy (caveat recorded) |
| CU-056-cardano-swaps | beacon_script's dapp_hash: ScriptHash parameter, header-recorded only | instantiation | accepted row — bullet sharpened: named residual (ScriptHash outside the PAS-26 type set; parameter unconsumed) |
| CU-111-opshin-example-simple-script | script tree parameter, statically instantiated | instantiation | accepted row — bullet sharpened: split verdict (tree shape stays structure-valued; leaf signer value is the PAS-26 shape) |
| CU-137-plutus-apps-use-case-currency | OneShotCurrency lifted parameter → all-zero 64-hex TxId + index 0 | placeholder | accepted row — bullet sharpened: named residual (no TxOutRef-parameter consuming leg; minting purpose) |
| CU-227-scalus-starter-hello-cardano | parametric policy rendered as one instantiation | instantiation, parametric-hash | accepted row — bullet sharpened: named residual (minting purpose refuses the params line, PASC-E2303) |
| CU-057-fluidswaps (identity-excluded per WO) | external_user_chain_pubkey parameter not instantiated | placeholder, instantiation, identity-literal | accepted row — bullet sharpened: named residual (33-byte secp256k1 key outside the type set; FAM-2) |

Counts vs the dossier's expectation: the dossier's sub-shape-(a) total for
pascard is 106 (my mesh 109) — the WO names it an upper bound including
datum-home and identity-blocked bullets. Measured split at this base:
91 of 109 (a) bullets are datum/redeemer-home (already terminal by
relocation), leaving 18; of those, exactly 6 are direct beneficiaries
(placeholder/instantiation/parametric-hash, no identity block), 2 are
identity-bound (CU-057 external_user_chain_pubkey; CU-213
stewardshipContractHash, which additionally lives in the reference-input
class), and 10 are the contract-param/other remainder (the dossier's
"contract-param-only 45" class, pascard share). **Pascard's direct
beneficiaries are 6 bullets in 6 units under this lane's datum-home sort
— the narrow end of the defensible mesh; the dossier's plain
placeholder-home reading admits ~20 units (mesh-edge disclosure below) —
all in ACCEPTED rows either way, and the ledger reality line in the WO
(2 recorded-gap rows) is the complete set of flippable rows, neither of
which is in the direct-beneficiary class under ANY mesh variant:**

- CU-201-nft-mint gates NO parameter-subject bullet (its pinned-TxId
  bullet is identity/instantiation material — the SS1 gate does not admit
  it; it is processed per-row below anyway, as the WO's ledger-reality
  line directs).
- CU-012-crowdfund-sc's one gated bullet (campaign-id script parameter,
  no surface form, PAS-21) is contract-param-remainder — the parameter
  belongs to a policy the artifact does not contain.

**Mesh-edge disclosure (R4-P2 revise round, review F2): the home split
above (91/10/6/2) is the narrow end of the defensible mesh, and the
load-bearing edge is this.** The homes sort absorbs into datum-home every
gated bullet that names the placeholder device (56-zero const, 64-hex /
64-zero TxId) but cites PAS-21(3) in its parens form or mentions
relocation/datum anywhere in the bullet. The dossier's homes table
(DESIGN-REVIEW.md §1a) counts exactly these as the placeholder home —
"WS / const placeholder (VALUE SPACES, 56-zero, 64-hex) | fail-closed
until deployment substitutes — the class a real carrier unlocks" — and
the design text (§0.5) states the placeholder spelling is the relocation
law's disclosed-placeholder ALTERNATIVE branch, not datum relocation. The
reviewer's re-derivation over the base text puts the direct-beneficiary
class at 27 bullets / 23 units under a loose wide reading and 9 / 8 with
a relocation-cite reading — vs this report's 6 / 6. The difference
concentrates in ~14 further ACCEPTED units whose base bullets name the
placeholder device with a PAS-21(3) cite or a datum/relocation mention:
CU-021 (the clearest: "56-zero const secret: PaymentKeyHash placeholder
(PAS-21(3)/CU-019 route) ... datum relocation was rejected"), CU-008,
CU-051, CU-053, CU-061, CU-092, CU-103, CU-143, CU-161, CU-162, CU-165,
CU-166, CU-203, CU-232 — all 14 verified pascard-`accepted` in the
ledger this round. Materiality is bounded: under EVERY mesh variant the
two recorded-gap rows (CU-201, CU-012) stay outside the class (CU-201
gates zero parameter-subject bullets at base; CU-012's gated bullet is
contract-param-remainder), so the outcome above — no flip possible, both
gaps refreshed — is unaffected; the effect is confined to item-3
sharpening coverage, where those ~14 units keep their R1-era wording.
**Item-3 scope deferral (the lane's pick, and why):**
the lane does NOT sharpen those ~14 bullets in this round, and records
the question for the controller: whether WO item 3's "(the 717)" scope
adopts the dossier's plain placeholder-home reading (sharpen ~20 units)
or the lane's datum-home sort (sharpen the 6 derived units). Deferral
justification: (1) the divergence is a dossier-interpretation question —
the WO's derived per-unit row list IS the narrow reading's list — so the
scope ruling belongs above the lane; (2) every round-1 sharpening was
shape/probe-verified per row (review checks B4) — adding 14 more bullet
edits in a docs-only revise round would trade verified honesty for
coverage, with no reviewer pass over the new text; (3) the R1-era
wording those units carry is truthful (it does not claim the landed
channel cannot reach them), so deferral records no falsehood. If the
controller rules the wide reading, the 14 named units are the bounded
follow-up list.

## 2. Per-row verdicts

### 2a. The two recorded-gap rows (re-expression candidates; neither re-expresses)

**CU-201-nft-mint — recorded-gap stands, note refreshed.** The artifact is
a one-shot MINT policy. R4-P2 findings, each measured this session:

- The pinned TxOutRef (the source's `#abc123` placeholder) is the one-shot
  policy's identity anchor: identity-literal material — FAM-2 unchanged;
  SUB-PARAM-1 forbids a parameter standing in for what the script IS.
- The PAS-26 channel is mechanically unreachable for this artifact three
  times over:
  1. the PAS-26 params line refuses every non-Spending purpose — probe
     (`/tmp/r4p2p/probe/locked_mint.pascard`: typed params +
     `purpose minting` + `plutus v3`): `2:8: error: [PASC-E2303] the
     locked surface reads the spending datum, but the declared purpose is
     Minting` (refusing code path: `src/pascard/parser.mly:1531-1536`,
     the `!purpose <> Spending` check inside the Locked_param branch);
  2. the Canonical_v2 route this artifact parses on admits no parameters
     at all — typed params items require the era-clause surface
     (`src/pascard/parser.mly:1483-1487`: `!target = None` → PASC-E2321
     "the locked surface requires a declared era"); probe
     (`canon_params.pascard`: bare `params Context;` + `owner:
     PaymentKeyHash;`): `2:17: error: [PASC-P5-E010] expected
     type/const/function declarations or begin`;
  3. the consuming leg has no parameter form: the PAS-26 consuming legs
     are SignedBy-over-PaymentKeyHash and StartsAtOrAfter-over-Integer
     only (`src/pascard/parser.mly:714-800`, `locked_require_param_stmt`
     handles exactly `signedby`/`startsatorafter`); `AuthoritySpent` has
     no parameter twin.
- Route re-measured at lane HEAD:
  `dune exec pascard -- parse examples/.../CU-201-nft-mint.pascard` →
  `37:37: error: [PASC-P5-E010] quoted authority TxId must be exactly 64
  hexadecimal characters (32 bytes)` — the first-and-only error; line
  36's `require Context.Tx.MintsExactlyOne();` now parses. **Correction
  (R4-P2 revise round, mandatory):** the round-1 text here said "(R1
  recorded 36:39 — same refusal class, site drift noted). Both R1
  blockers (mint-view dotted requires on the locked route; the TxId
  decoder) are untouched by any parameter spelling" — that history is
  FALSE. The ledger's R1 record names two blocking forms, and the
  ledger's own R3-exit update (2026-10-12) retired the first: the
  no-operand mint-view parse refusal [PASC-E2001 — the R1-recorded
  36:39 first error] — "this row's named R3 blocker is retired" (the R3
  purpose wave landed the mint+governance combinators). The measured
  first error changed class E2001@36:39 → PASC-P5-E010@37:37 precisely
  because the parse now gets past line 36 — a different refusal class,
  not site drift within one. ONE R1 blocker stands: the TxId decoder —
  honest unblocking requires a controller/register decision on
  non-64-hex source-TxId encoding (or R4 positional-I/O
  reference-input access); padding or fabricating bytes is invented
  value. What survives unchanged: the standing blocker is untouched by
  any parameter spelling.

**CU-012-crowdfund-sc — recorded-gap stands, note refreshed.** The unit's
parameterization bullet is the campaign-id of the DonationMintingPolicy,
which is NOT in the artifact (one program per file, PAS-01 — R1 note
unchanged); the mapped spending validator never consumes a campaign-id.
Declaring one anyway would be sidecar-applied-but-unread: raw `Data`
parameters have no consuming leg — probe
(`/tmp/r4p2p/probe/rawdata.pascard`: `campaignId: Data;` +
`require(SignedBy(ctx.TxInfo, campaignId));`): `6:32: error: [PASC-E2323]
parameter campaignId is raw Data: no locked-surface leg reads a Data
parameter yet (consume typed parameters — PaymentKeyHash through SignedBy,
Integer through StartsAtOrAfter; raw-Data consumption is the R4-P2
config-carrier work)`. The row's real blocker is orthogonal to
parameterization — route re-measured at lane HEAD:
`123:13: error: [PASC-P5-E010] unknown v2 requirement "Datum"` (the bare
two-datum-field comparison), byte-identical in class to the R1 record.
Re-spelling the artifact onto the locked route to reach the parameter
channel would still refuse at that require (it is not a PAS-26 leg), and
removing it would weaken the record — refused.

### 2b. The seven accepted rows (bullet sharpening ONLY — zero artifact bytes)

The flip path is closed by the protection law for every direct-beneficiary
row: all live in accepted units (goal §0.7 — disclosed deviations stand as
history). What the landed channel DOES serve was proven by probe, so the
sharpened bullets name it precisely instead of gesturing:

- **Probe-proven shape mapping** (`/tmp/r4p2p/probe/locked_spend.pascard`:
  `params ctx: PlutusV3.ScriptContext; owner: PaymentKeyHash; purpose
  spending; plutus v3; require(SignedBy(ctx.TxInfo, owner)); accept`,
  compiled with sidecar `{"params":[{"name":"owner","data":"581c` + 56
  zeros `}]}` — full Plutus-Data CBOR, 28-byte bytestring): compile exit
  0, `stamp=[RESIDUAL-SC] ok`, applied instance contains
  `(con data (b #00000000000000000000000000000000000000000000000000000000))`,
  zero `lam owner` binders (only `ctx` remains as the value binder), and
  the decoded-once fragment `decode_owner_bytes_1637` consumes the
  constant. The CU-019/CU-033/CU-111-leaf shape (PaymentKeyHash placeholder
  consumed by SignedBy) maps onto PAS-26 exactly.
- **CU-019** — sharpened: the sanctioned substitution channel now exists
  (PAS-26 on the era-clause route + SUB-PARAM-1 sidecar; probe cited);
  the frozen artifact keeps the 56-zero const as its recorded
  instantiation template.
- **CU-033** — sharpened: the channel reaches this shape, but here the
  placeholder's unsatisfiability IS the rendered policy (the source's
  spend arm is a hard fail); a substituted value changes the acceptance
  relation the row records; accept-nothing is preservable only by a
  never-witnessed sidecar key. Posture stands as history.
- **CU-056** — sharpened: named residual — `ScriptHash` is outside the
  PAS-26 evidenced type set (`PaymentKeyHash`, `Integer`, raw `Data`;
  PASC-E2322 names the set at the item), and the parameter is never
  consumed by the mapped validator (raw-`Data` applies-but-unread,
  PASC-E2323).
- **CU-111** — sharpened: split verdict — the tree-shape parameter stays
  structure-valued (SUB-PARAM-1 carries decoded Data only; CC-0238
  posture), but the leaf's signer value is exactly the PAS-26 shape.
- **CU-137** — sharpened: named residual — no TxOutRef-parameter consuming
  leg exists (no AuthoritySpent parameter twin; params line refuses the
  minting purpose, PASC-E2303; raw-`Data` PASC-E2323); the fail-closed
  placeholder instance stands.
- **CU-227** — sharpened: named residual — the admin leg is a PAS-26 shape
  but composes with `MintsExactlyOne` under `purpose minting`; PASC-E2303
  refuses the params line; the Canonical_v2 route admits no parameters;
  per-instantiation posture stands, FAM-2 unchanged.
- **CU-057** (identity-excluded from the derived list per the WO;
  sharpened for honesty, disclosed) — named residual: the parameter's
  true type (33-byte secp256k1 public key) is outside the PAS-26 set and
  a PaymentKeyHash parameter would misstate the identity — exactly the
  misstatement the bullet already refuses; FAM-2 unchanged.

## 3. Semantics of new forms

None. This lane introduces no surface, no grammar, no lowering, no
diagnostic change (additive-only trivially satisfied — no compiler file is
touched). All form semantics cited in the sharpenings are the LANDED
PAS-26/SUB-PARAM-1 semantics, re-proven by probe at this base (§2b), not
redefined.

## 4. Test evidence (commands run this session)

No lane-owned test file exists to extend: no executable surface changed.
Evidence is probe + gate + sweep, all run at lane HEAD unless stated:

- Route probes (tails verbatim in §2): PASC-E2303 minting refusal;
  PASC-P5-E010 canonical-route typed-params refusal; PASC-E2323 raw-Data
  leg refusal; PASC-P5-E010 TxId-length on CU-201 (37:37); PASC-P5-E010
  `unknown v2 requirement "Datum"` on CU-012 (123:13).
- Applied-instance probe: sidecar CBOR `581c` + 28 zero bytes → compile
  exit 0, `stamp=[RESIDUAL-SC] ok`, instance carries the 28-byte `con
  data` constant, no parameter binder (grep `lam owner` → 0), only `ctx`.
  First probe attempt with a bare 56-hex value (no CBOR header) refused
  `BE-PARAM-DATA` ("not Plutus Data CBOR") — the sidecar carries full
  Data CBOR; recorded because it corrects a plausible misreading of the
  P1 report's `b(...)` print form.
- Route sweep: `python3 scripts/test/family/route_sweep.py --langs
  pascard --out /tmp/r4p2p-sweep-pascard.jsonl`:
  ```
  sweep: 154 rows  HOLD 154  IMPROVE 0  REGRESS 0
    pascard   HOLD 154  IMPROVE   0  REGRESS   0
  ```
  All nine lane units verified per-row in the sweep output: the 7 accepted
  rows exit 0 (HOLD), the 2 recorded-gap rows exit 1 (HOLD — their
  recorded refusal classes). IMPROVE 0 is the correct posture: no row
  flipped, so nothing can classify IMPROVE.

## 5. Gates

- Build: `DUNE_CACHE=enabled direnv exec . dune build -j 1` — exit 0 (no
  compiler file changed; cache-warm no-op rebuild).
- Fixture pins BEFORE (base, `/tmp/r4p2p-pins-before.txt`) — see §7.
- Five route exits BEFORE (base, `/tmp/r4p2p-routes-before.txt`) — all 0.
- Full-suite failure-set gate (`--force`): see §7 for both runs and the
  discrimination.
- Fixture pins + five route exits AFTER (lane HEAD) — see §7.

### 5a. Revise-round gates (re-run at the revise HEAD, this round)

Scope per the revise WO for a docs-only diff: build + the lane's sweep +
fixture pins; the full-suite failure-set gate stands as run in round 1
(§7) — this round's diff contains zero executable inputs (verified below),
so the round-1 forced evidence remains the record for the identical
binary set.

- Build: `DUNE_CACHE=enabled direnv exec . dune build -j 1` — exit 0.
- Sweep: `direnv exec . python3 scripts/test/family/route_sweep.py
  --langs pascard --out /tmp/r4p2p-res01-sweep.jsonl` —
  ```
  sweep: 154 rows  HOLD 154  IMPROVE 0  REGRESS 0
    pascard   HOLD 154  IMPROVE   0  REGRESS   0
  ```
- Fixture pins at the revise HEAD — byte-identical to the §7 record
  (all five shasum-256 values reproduced exactly; diff vs the recorded
  block empty).
- CU-201 route re-measured this round (the F1 subject):
  `dune exec pascard -- parse examples/.../CU-201-nft-mint.pascard` →
  exit 1, first-and-only error `37:37: error: [PASC-P5-E010] quoted
  authority TxId must be exactly 64 hexadecimal characters (32 bytes)`;
  line 36 (`require Context.Tx.MintsExactlyOne();`) parses — matching
  §2a's corrected blocker history.
- Dispositions contract re-validated after the F1 note edit (read-only
  replication of `apply-dispositions.py`'s validation loop): JSON array,
  both entries carry unit_id/artifact/disposition/note/provenance,
  terminal dispositions, no bare honest-residual marker, artifacts
  normalize to ledger keys, unit_ids match, both rows flippable
  recorded-gap, no duplicates — `valid dispositions: 2 (accepted 0,
  recorded-gap 2)`.
- ACL at the revise HEAD: the diff vs the round-1 dossier commit touches
  only the report, the dispositions JSON, and CU-201's LIMITATIONS.md +
  VERIFICATION.md (all .md/.json docs; zero src/test/artifact bytes).

## 6. Findings, uncertainties, disclosed limitations

1. **No flip is possible inside this lane's ACL, by derivation and by
   measurement.** The ledger reality (2 recorded-gap rows) is fully
   processed per-row: CU-201's parameter is identity material on a
   purpose the channel cannot reach; CU-012's parameter belongs to a
   policy absent from the artifact, and its blocker is a non-parameter
   form. The direct-beneficiary class (6 rows) is entirely inside
   accepted units, where goal §0.7 freezes artifacts. An honest
   recorded-gap refresh + accepted-row sharpening is this lane's terminal
   posture — per the WO ("rows whose parameter is genuinely identity
   (FAM-2) or whose shape does not parameterize keep recorded-gap with
   the note REFRESHED") and COMMON-LAWS (a correct refusal naming the law
   is finished work).
2. **Raw `Data` parameters still have no consuming leg** (PASC-E2323 names
   "R4-P2 config-carrier work" as its future). My WO forbids new surface,
   so that consuming leg remains future work — the (c) config-carrier
   class is NOT closed by this wave on pascard; the sharpened bullets say
   so explicitly rather than implying closure.
3. **Regex-mesh honesty**: my SS1 mesh diverges from the dossier's
   pascard per-shape counts (109/2/18 vs 106/9/23). The dossier publishes
   the method, not the code; my classifier (regex gate + precedence +
   homes) is disclosed in §1 and the gated set is reproducible. Two
   remainder-class bullets are evident regex false-positives (CU-150,
   CU-230) — disclosed, excluded by hand from any work. **Revised at the
   revise round (F2):** the divergence extends inside the (a) home split —
   the 91/10/6/2 datum/remainder/direct/identity sort is the narrow end of
   the defensible mesh; the placeholder-device/PAS-21(3)-cite edge moves
   ~14 further accepted units into the direct-beneficiary class under the
   dossier's plain placeholder-home reading, and the item-3 sharpening
   scope is deferred to the controller with the unit list named (§1
   mesh-edge disclosure). Round-1's "exactly 6" was this lane's sort, not
   the unique defensible value.
4. **CU-201 blocker history — corrected at the revise round** (reverses
   the round-1 text, which read "Diagnostic-site drift on CU-201 (ledger
   36:39 → measured 37:37, same PASC-P5-E010 TxId-length class)"): the
   ledger's 36:39 record is PASC-E2001 (the mint-view parse refusal),
   not PASC-P5-E010 — the classes differ, so "same class, site drift"
   was false. The true history: the R1 record names two blocking forms;
   the ledger's R3-exit update (2026-10-12) retired the first ("this
   row's named R3 blocker is retired"); today's measured first-and-only
   error is PASC-P5-E010 at 37:37 because line 36 now parses. ONE R1
   blocker stands (the 64-hex TxId decoder); the dispositions note and
   the LIMITATIONS bullet state that history.
5. **The dispositions file carries exactly the two flippable rows.**
   `apply-dispositions.py` refuses entries for non-recorded-gap rows, so
   the seven accepted-row sharpenings are NOT in it; they live in the
   LIMITATIONS.md files + VERIFICATION provenance headings, and their
   ledger rows stay untouched (no state change — correct per §0.7). I
   validated the file against the ledger with the script's own checks,
   read-only (the script writes the controller-owned ledger, so I did not
   execute it): both entries match their rows' `unit_id`, artifact
   spelling normalizes, both rows are `state=recorded-gap`, notes carry
   no bare marker string.
6. **The PASC-E2323 message text** promises "raw-Data consumption is the
   R4-P2 config-carrier work" — this wave did not deliver that consuming
   leg (WO forbids new surface). The message's forward promise now points
   at a stage whose pascard scope closed without it; flagged for the
   controller (the message text is landed P1 surface, not mine to edit).

## 7. Gate records (run during this ask)

Fixture pins — before (base `483e2800d`, `/tmp/r4p2p-pins-before.txt`)
and after (lane HEAD, `/tmp/r4p2p-pins-after.txt`); identical and equal to
the campaign record:

```
e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c  test/family/locked_fc01/family_vesting_claim.cabol
3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196  test/family/locked_fc01/family_vesting_claim.pascard
964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9  test/family/locked_fc01/family_vesting_claim.abas
ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153  test/family/locked_fc01/family_vesting_claim.karda
a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5  test/family/locked_fc01/family_vesting_claim.clog
```

Five route exits — before (base) and after (lane HEAD), identical, all 0:

```
cabol parse -> exit 0
pascard parse -> exit 0
adabasic parse -> exit 0
karda check -> exit 0
cardalog check -> exit 0
```

Full-suite failure-set gate (`--force`, two runs; NOTE: both ran while
four sibling R4-P2 lane suites executed concurrently on this host — the
recorded contention classes fire accordingly; the gate law counts
persistent NEW signatures):

- Run 1 (`/tmp/r4p2p-fulltest-run1.log`, 410 suite summaries): **all 17
  base signatures reproduce**, plus the driver-d2 route-timeout flake
  class (26 varying identities — the recorded process-wait class) and
  one candidate outside base: `reg-c07-lexer-columns:16`.
- Run 2 (`/tmp/r4p2p-fulltest-run2.log`, the discriminating rerun, same
  HEAD, 410 suite summaries): the same 17 base signatures; driver-d2 32 identities +
  driver-d3 24 identities (a driver suite that did NOT flake in run 1 —
  identities VARY across runs at the same HEAD, the flake class's
  signature; failure text: "route exceeded 2.000 seconds",
  `test/family_driver/test_driver_d3.ml:299`); reg-c07 candidate now
  reads `:15` (identity varied :16→:15 across runs at the same HEAD).
- Discrimination (the gate's "one rerun", plus base proofs):
  - `reg-c07-lexer-columns`: byte-identical test binaries at base
    `483e2800d` and lane HEAD (both `md5 c10b00b45a6a1febb732c36c649e1a63`
    — my lane's diff is 18 .md files, zero executable sources, so the
    binary CANNOT differ); runs at HEAD: FAILED/OK/OK across three quiet
    runs; runs at base: OK/OK/FAILED — the signature is nondeterministic
    per-process at BOTH commits with identical bits; not persistent, not
    lane-caused.
  - `driver-d3`: quiet targeted rerun at HEAD — OK (27/27). Contention-only.
  - `driver-d2`: quiet targeted reruns — 21/50 failures at HEAD, 4/50 at
    the base worktree (`/tmp/r4p2p-base-wt` at `483e2800d`, same host);
    R4P1P's base proof at the earlier dispatch base measured 37E+11F/50.
    The class is conclusively pre-existing, load-sensitive, and
    identity-varying at fixed HEAD.
- Gate verdict: **the persistent signature set at lane HEAD is exactly
  the base record's 17 — 0 NEW persistent signatures.**

## 8. REGISTER PROPOSAL

No new row: PAS-26 (proposed by R4P1P, landing reviewed at merge)
already sanctions every form this lane cites, and this lane introduces
none. One AMENDMENT to the proposed PAS-26 text, from facts measured on
corpus rows this session (controller owns final text/numbering; amends
the R4P1P-proposed PAS-26, whose tail assumption PAS-25 holds at this
branch):

**PAS-26 amendment (measured scope): the parameter channel is
era-clause-route and Spending-only.**

Append to PAS-26's DO: the typed `params` items parse only after the
locked dotted context binding with a declared era — `params ctx:
PlutusV3.ScriptContext; fee: PaymentKeyHash;` plus a `plutus v1|v2|v3`
line — and only under a Spending purpose (a program declaring any other
purpose refuses `PASC-E2303` at the params line; a canonical-route
program — no era line — cannot carry typed parameters at all). The
sidecar `data` value is full Plutus-Data CBOR hex (a 28-byte key hash is
`581c` + 56 hex chars), not the `b(...)` print form.

DON'T counter-examples (both probe-measured on corpus-shaped files this
session): `params ctx: PlutusV3.ScriptContext; admin: PaymentKeyHash;` +
`purpose minting` + `plutus v3;` refuses `PASC-E2303` at 2:8 — a
minting policy cannot carry parameters on this surface, and per-instantiation
mint postures (CU-227-class) stay per-instantiation; `params Context;
owner: PaymentKeyHash;` (bare legacy context binding, no era) refuses at
parse — the legacy Canonical_v2 surface has no parameter channel.

## 9. Dispositions

`lanes/R4P2P-dispositions.json` — 2 entries, both `recorded-gap`
(CU-201-nft-mint, CU-012-crowdfund-sc), notes carrying the refreshed
terminal text with this session's measured evidence, provenance naming
the LIMITATIONS bullet refresh + VERIFICATION provenance heading per
unit. The controller flips the ledger scripted from this file; no pascard
row changes state otherwise.
