# REVIEW — CU-231-pluto-assembler-examples × cabol (W6 round 1)

**VERDICT: ACCEPT** (accepted-pending-route per A6: a6_confirmed = true and the
base-commit route rejects the sanctioned locked forms)

- **Unit:** CU-231-pluto-assembler-examples / corpus row CC-0231 (Pluto assembler
  examples, Apache-2.0)
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-231-pluto-assembler-examples/CU-231-pluto-assembler-examples.cabol`
  (181 lines, sha256 `7adb17d3c4c01e67dc14f02942177e8fa25acc94b748779a5d1bfb7dd2b16764`,
  re-verified this session)
- **Source of record:** `repositories/Plutonomicon/pluto/e0b326370232/examples/contracts/sample/validator.pluto`
  (sha256 `98ce993ea539a6fed24bfcdb8ffd7607de97e8b27c58d768468d403a6cf20b74`,
  re-verified this session; read in full, 63 lines)
- **Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28 fourth
  substitution after the Kimi allowance was exhausted (CLAUDE.md). Date 2026-09-30.
  Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`. W6 round 1
  (campaign plan T-21).
- **Six classes:** fidelity PASS · surface legality PASS · idiomaticity PASS ·
  honesty PASS · license/provenance PASS · parse evidence PASS. Two non-blocking
  notes below; zero blocking findings.

**Scope note.** The review ask carries generic W6 guidance (Marlowe yaml
`Initialize` sources judged against pinned Marlowe V1 semantics). That guidance
does not apply to this row: `waves/W6-selection.md:9` classes CC-0231 as one of
the "3 formal/compiler artifact collections (Pluto assembler, Purus, JuLC Java,
Hebi)", and the row's source of record is the pluto sample validator itself.
Fidelity was therefore judged against `validator.pluto` at the row pin, read in
full, plus its same-commit drivers (verified below). No `Semantics.hs` is cited
by this unit because none is relevant to it.

---

## Class 1 — Fidelity (blocking): PASS

Full policy trace from the source (line refs to `validator.pluto`, read in full):

| Source element | Artifact trace | Status |
|---|---|---|
| `\pkh _ ctx ->` (:50) — first arg = beneficiary key | `GIFT-DATUM`/`BENEFICIARY PIC X(28) USAGE PAYMENT-KEY-HASH` (.cabol:158-159); parameter relocation per CBL-30(3), disclosed in banner (:68-75) and LIMITATIONS | traced |
| Header comment `() -> PubKeyHash -> ScriptContext -> ()` (:49) contradicts binders (:50) | Banner (:30-35) records the contradiction and resolves it by binder order + both drivers — **verified**: `Haskell.hs:22-26` decodes arg 1 as `pkh`; `Offchain.hs:47` pays `Datum $ PlutusTx.toBuiltinData beneficiary`; `Offchain.hs:61` sends unit `Redeemer` | honestly recorded |
| `txInfo = atProduct 0 ctx` (:53) | `02 TX-INFO USAGE DATA TAG 0` under `01 SCRIPT-CONTEXT ... TAG 0` (.cabol:121-122) | traced |
| `txInfoSignatories = UnListData (atProduct 7 txInfo)` (:55, V1 position 7) | `03 SIGNATORY PIC X(28) USAGE PAYMENT-KEY-HASH OCCURS DYNAMIC` (.cabol:131-133); era note V1→V3 sixteen-field layout recorded in banner (:95-98) and LIMITATIONS | traced |
| `hasElem pkh txInfoSignatories` (:56, the membership policy) | `VALIDATE SIGNATURE OF BENEFICIARY OF GIFT-DATUM USING TX-INFO OF SCRIPT-CONTEXT` (.cabol:175-176); PHASE8 verbatim: "VALIDATE SIGNATURE tests whether the full beneficiary key hash is in that signatory list. It does not perform a new cryptographic signature operation." | traced, semantics-equivalent |
| `traceIfFalse "beneficiary's sig missing"` literal (:58) | Unattachable to VALIDATE (no ON-failure phrase; PHASE8 forbids borrowing ON INVALID); literal preserved in banner (:27-29, 57-63); recorded in LIMITATIONS | honestly recorded |
| `else Error ()` (:60) | Failure carried by VALIDATE SIGNATURE itself (LOCK:48 / CU-148:79-80 posture) — same fail-closed direction | traced |
| Redeemer `_` ignored (:50; unit redeemer, Offchain.hs:61) | `02 REDEEMER USAGE DATA.` opaque, comment at .cabol:142-144 | traced |
| `atIndex` out-of-bounds `()` quirk (:20-21) | Banner (:53-55): unreachable, malformed contexts reject at boundary decode (PHASE8 LD-C3: "Missing and extra fields reject" — verified verbatim) | honestly recorded |
| Dead bindings (compose :3, traceIfTrue :7, cons :12, nil :13, fst :39, snd :40) | Confirmed unreferenced by the validator body in my full read; recorded as dropped plumbing | honestly recorded |
| Debug traces Head/Tail (:14-15), "hasElem: empty"/"hasElem: eq" (:31, :33) | Dropped as observational; recorded in LIMITATIONS | honestly recorded |
| Purpose | spending (give funds a script UTxO, grab spends — Offchain.hs:42-65 read and confirmed); `SPENDING-INFO TAG 1` declaration + banner `* purpose: spending` (.cabol:8, 148) per CBL-04 locked rule | preserved (A9) |

The single encoding delta (source datum is a bare key-hash bytestring per
`Offchain.hs:47`; locked OPTIONAL present arm is `Just = Constr 0 [payload]`,
PHASE8 verified verbatim) is disclosed in banner (:89-94, 153-157) and
LIMITATIONS as boundary fail-closed, with the CBL-28 net-relation sentence
("neither weaker nor stronger as a policy relation ... with the encoding wrap as
the single disclosed boundary delta"). The CBL-30(3) parameter→datum relocation
and its trust-model shift are disclosed (banner :68-75; LIMITATIONS; CU-148
shape and pilot-t17 REVIEW.md:373 precedent — the CU-148 "parameter→datum
relocation ×4" line confirmed at exactly line 373).

Non-blocking note (class 1, no correction required): the net-relation
justification (banner :85-88, LIMITATIONS line 14) cites "the empty-list arm of
hasElem ... (validator.pluto:30-31)" as the source's absent-datum fail-closed
mechanism; that arm is in fact the empty-*signatory-list* arm. The direction
still holds — any datum whose key is not in the signatory list falsifies hasElem
and traceIfFalse raises Error (:58-61) — and the net-relation sentence itself is
accurate, so this is an imprecise supporting citation, not an overstated
fidelity claim.

## Class 2 — Surface legality (blocking): PASS

Every form in the code section (artifact lines 108-181) is sanctioned:

- Locked tagged LINKAGE block diffs against `test/family/locked_fc01/family_vesting_claim.cabol:10-43`
  with only two delta classes: (a) interleaved column-7 banner comments where
  LOCK has blank lines — the CU-148:36,58 posture; (b) single-field `GIFT-DATUM`
  instead of two-field `VESTING-DATUM` — byte-shape-identical to accepted
  CU-148:64-66 (`PUBKEY-DATUM`/`AUTHORIZED-PKH`).
- `USAGE DATA TAG 0/1`, `FILLER USAGE DATA` + `*>` tails, `POSIX-TIME-RANGE`,
  `PIC X(28) USAGE PAYMENT-KEY-HASH OCCURS DYNAMIC`, `USAGE DATA TAG 0 OPTIONAL`,
  `TX-ID PIC X(32) USAGE BYTE-STRING`, `TX-INDEX USAGE INTEGER` — all LOCK:10-42
  forms (CBL-09, CBL-22).
- `PROCEDURE DIVISION USING SCRIPT-CONTEXT.` (LOCK:45, CBL-06);
  `IF ... IS NOT OMITTED ... ELSE ... END-IF.` (LOCK:47-55, CBL-13);
  `VALIDATE SIGNATURE OF ... OF ... USING TX-INFO OF SCRIPT-CONTEXT`
  (LOCK:48-49, CBL-12/CBL-17); `ACCEPT` / `REJECT BECAUSE "..."` (LOCK:52-54,
  CBL-07); `END CONTRACT` (CBL-01).
- No `SCRIPT-PURPOSE.` — correct on the locked tagged LINKAGE (CBL-04; PHASE8
  verbatim "SCRIPT-PURPOSE cannot accompany this linkage description"); purpose
  stated in the banner instead.
- No invented syntax, no host-language paths, no embedded UPLC, no imports,
  single self-contained file (CBL-24/A7). Fixed columns verified byte-level:
  divisions at col 8, sentences at col 12+, comments at col 7; no tabs; no
  trailing whitespace; non-ASCII (em-dashes) confined to comment banner lines —
  a campaign-wide convention (75 corpus `.cabol` artifacts, incl. pilot-accepted
  CU-005 and CU-041).
- The pre-lock rejection at `121:36` is the `TAG 0` locked form — the identical
  form and column at which LOCK itself is rejected (`10:36`, style-guide A6
  caveat). The rejection stems from sanctioned forms, not from any illegality.

## Class 3 — Idiomaticity (quality): PASS

Reads exactly like the LOCK/CU-148 locked idiom (the byte-locked anchor for
locked-surface artifacts; FC07's pre-lock `SCRIPT-PURPOSE` shape is correctly
superseded here). Paragraph `GRAB-GIFT.` is verb-noun and traces to the source's
grab endpoint (CBL-20); datum named `GIFT-DATUM` traces to both the FC07
canonical and the source's give/grab gift contract; `BENEFICIARY` traces to the
source's own vocabulary (twin `Haskell.hs:27`, Offchain beneficiary); numbered
policy-step comments (.cabol:164-172) per FC04:49-70; long documented banner per
FC05:6-32/CBL-03; lane id `wave-<unit-slug>-cabol` per CBL-30(2); `CONTRACT-ID.
CU-231-PLUTO-SAMPLE-VALIDATOR` unit-derived like accepted CU-148's
`CU-148-PUBKEY`. No non-idiomatic-but-legal construct found. No deviation from
campaign precedent without justification.

## Class 4 — Honesty (blocking): PASS

Every testable SOURCE.md/LIMITATIONS.md claim was audited (bias control: none
credited as proof; all re-derived):

- Both sha256 pins re-verified by me (`shasum -a 256`, outputs below).
- Twin/driver claims verified by reading `Haskell.hs` and `Offchain.hs` at the
  pin (datum = `toBuiltinData beneficiary` at :47; unit redeemer at :61; twin
  arg-1 = pkh + `txSignedBy` policy at :22-29; V1 import at :29).
- All validator.pluto line citations checked against my full read (:2, :14-15,
  :17-26, :20-21, :30-31, :31, :33, :39-47, :49-50, :53, :55-56, :58-61) — all
  accurate.
- PHASE8 quotes verified verbatim (VALIDATE SIGNATURE membership semantics;
  `Just = Constr 0 [payload]`; LD-C3 successive-fields/missing-extra-reject;
  SCRIPT-PURPOSE exclusion).
- CU-148 precedent citations verified by reading CU-148:37-56, 63-66, 78-84;
  pilot-t17 REVIEW.md:373 confirmed as the CU-148 parameter→datum line.
- Guide/deviation entries are complete for everything dropped (trace literal,
  debug traces, dead plumbing, redeemer opacity, era note, encoding wrap,
  parameter relocation, parse-not-run). Nothing silent found.
- Process claims not independently testable from the repo ("5/5 provenance_ok",
  the lane's L-1 no-sibling-read assertion) are recorded below under "not
  checked"; the underlying hash facts they rest on were re-verified here.

## Class 5 — License/provenance (blocking): PASS

Header (.cabol:1-12) carries all A1 fields: unit-id, corpus-row CC-0231,
source-repo Plutonomicon/pluto, source-commit e0b326370232..., source-path,
source-sha256, license Apache-2.0 (permissive — no A8 issue), purpose spending,
base-commit 2c2700dcc... (matches campaign base), date 2026-09-30, lane
`wave-cu-231-pluto-assembler-examples-cabol`, reviewer `queued`. `queued` is
correct: this is the artifact's first review round. SOURCE.md carries the same
fields and matches the ask's row data (CC-0231, Apache-2.0). W6-selection.md:42
confirms the row/license.

## Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md (cabol section) records command, exit 1, mechanical state
`parse-rejected-route-prelock`, first diagnostic
`error: [CABOL-SYNTAX-ERROR] .../CU-231-pluto-assembler-examples.cabol:121:36`.
I reproduced the gate myself from `/Users/angerman/Projects/zw3rk/cabol`
(command and full output under Checks run): exit 1, byte-identical first
diagnostic line, `Error: Unknown keyword '0'` on the `TAG 0` locked form at
line 121 column 36 — matching the A6 caveat's LOCK reproduction at `10:36`.

## A6 determination

`a6_confirmed = true`: (a) every locked-surface form used by the artifact is
sanctioned by LOCK / the Phase 8 authority / the style guide (verified
line-by-line, class 2 above); (b) the parse failure is reproduced by me and
logged in VERIFICATION.md. The artifact may be recorded
**accepted-pending-route**.

---

## Checks run (all executed this session, from /Users/angerman/Projects/zw3rk/cabol unless noted)

1. `shasum -a 256 <artifact>` →
   `7adb17d3c4c01e67dc14f02942177e8fa25acc94b748779a5d1bfb7dd2b16764` (matches ask pin).
2. `shasum -a 256 <corpus>/repositories/Plutonomicon/pluto/e0b326370232/examples/contracts/sample/validator.pluto` →
   `98ce993ea539a6fed24bfcdb8ffd7607de97e8b27c58d768468d403a6cf20b74` (matches ask pin).
3. Read `validator.pluto` in full (63 lines); read the artifact in full (181 lines);
   read SOURCE.md, LIMITATIONS.md, VERIFICATION.md.
4. Read same-pin drivers: `examples/contracts/sample/src/Sample/Validator/Haskell.hs`,
   `src/Sample/Offchain.hs`; `GUIDE.md:900-920` (positional-decode idiom).
5. Read authorities: `test/family/locked_fc01/family_vesting_claim.cabol` (LOCK),
   `examples/corpus-idiomatic/.../CU-148-plutus-apps-use-case-pubkey/CU-148-....cabol`,
   `examples/family/contracts/FC07-*/cabol/ref.cabol`,
   `sections/cabol.md` (style guide), `reviews/pilot-t17/REVIEW.md:365-380`,
   `waves/W6-selection.md`.
6. PHASE8 authority extraction (python3 html-untext + grep) for: VALIDATE
   SIGNATURE semantics, OPTIONAL `Just = Constr 0 [payload]`, LD-C3
   successive-fields / missing-and-extra-reject, "SCRIPT-PURPOSE cannot
   accompany this linkage description", SpendingScript = Constr 1 [TxOutRef,
   Maybe Datum] — all verified verbatim in
   `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html`.
7. Parse gate reproduction (no dune, no make — prebuilt binary only):
   `_build/install/default/bin/cabol parse <artifact>` →
   exit 1; first diagnostic
   `error: [CABOL-SYNTAX-ERROR] /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-231-pluto-assembler-examples/CU-231-pluto-assembler-examples.cabol:121:36`;
   then `Error: Unknown keyword '0'` with the caret under the `0` of
   `01 SCRIPT-CONTEXT       USAGE DATA TAG 0.` — byte-identical to the
   VERIFICATION.md record.
8. Column/cleanliness scan (perl): no tabs, no trailing spaces, no CRLF;
   non-ASCII only in `      *` comment banner lines; divisions at col 8,
   sentences at col 12+ (cat -A inspection).
9. `diff` of artifact LINKAGE block (121-159) vs LOCK (10-43): only interleaved
   banner comments and the single-field datum delta (output quoted in analysis).
10. Campaign precedent survey: em-dash banner convention in 75 corpus `.cabol`
    artifacts including pilot-accepted CU-005/CU-041; CU-148 shape verified.

## What I did NOT check

- The four sibling-language artifacts in the unit (.pascard/.abas/.karda/.clog)
  and their VERIFICATION.md rows — out of scope for this cabol-only review.
- Controller-process claims not derivable from the repo: "5/5 provenance_ok",
  the lane's L-1 no-sibling-read assertion, and which lane wrote which
  companion line. The underlying verifiable facts (hashes, drivers, authority
  quotes) were re-derived here instead.
- Route behavior beyond the parse gate (no compiler build, no UPLC execution —
  barred by the ask; the binary used was the prebuilt `_build` snapshot).
- The Plutus V1 `TxInfo` ToData field order against a checked-out plutus tree
  (not present locally at this pin); the claim that position 7 = signatories
  rests on the source's own working decode (validator.pluto:55) and the V1
  import at Offchain.hs:29, and the artifact's LIMITATIONS records it as the
  source's reading, which is accurate.
