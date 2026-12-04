# Senior review — CU-131-littercoin × pascard (W3 round 1)

VERDICT: ACCEPT (a6_confirmed: true; route parse clean at the baseline pin —
not an accepted-pending-route case; plain accept)

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-131-littercoin/CU-131-littercoin.pascard`
- sha256 verified: `33283386239f8e3694b58af88e0830deb1e47ff2cc0240cc58b5fdbfeaab2f62` (shasum -a 256, this session)
- Corpus source: `repositories/lley154/littercoin/1e5a9a71d27d/src/lcValidator.hl`, read in full this session;
  sha256 verified `85592aafe041018bd6dda5e75898a57fec6118672a883a528623df8ffbd5ab80` (shasum -a 256, this session)
- Reviewer identity: model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning max —
  review provider per the user's 2026-09-28 direction after the Kimi allowance was exhausted (CLAUDE.md
  "Fourth review-provider substitution"; packet §2 fallback law). Date 2026-09-27 review window.
  Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; W3 round 1 (plan T-21).
- Rubric: `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md` (six classes, A1–A12 hooks).
  Bias control honored: no translator self-report read or reconstructed; SOURCE.md/LIMITATIONS.md treated as
  claims-to-audit, credited none as proof.

## Checks run (all this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` on artifact and source — both match the values pinned in the ask and the artifact header.
2. Full read of `src/lcValidator.hl` (175 lines) and of the artifact (96 lines); line-by-line audit of every
   policy leg, literal, and constructor against the translation and LIMITATIONS.
3. Parse gate reproduced exactly as the ask names it:
   `_build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-131-littercoin/CU-131-littercoin.pascard`
   → stdout `name: Littercoin` / `params: [Context]` / `body: [case]`, **exit 0**. Matches VERIFICATION.md's
   recorded exit 0 / parsed-clean / first diagnostic `name: Littercoin`.
4. Owner-hash equality: extracted source `OWNER_PKH` hex (:54) and artifact `const owner` hex (artifact:75) —
   both 56 hex chars, exact string match.
5. Policy-hash byte lengths: source :25/:34/:42/:50 each 56 hex = 28 bytes, as LIMITATIONS states.
6. Style-authority audit: `sections/pascard.md` (PAS-01..PAS-21), locked fixture
   `test/family/locked_fc01/family_vesting_claim.pascard`, canonical FC05/FC07 (read this session), accepted
   precedents CU-019/CU-041 (pilot), CU-021 (W1), CU-210 (W2), CU-035 (W3 sibling, precedent citation audited).

## Class 1 — Fidelity (blocking): PASS

Every source leg is either expressed or recorded; nothing silently dropped:

- Expressed: owner-signature legs LCV9 (:108) and LCV21 (:153) — `require Context.Tx.SignedBy(owner);` on Mint
  (artifact:87) and Burn (artifact:91); `const owner` is the exact source `OWNER_PKH :54` value (check 4), a
  real value, not a placeholder, and the header says exactly that (artifact:50-52).
- Redeemer ABI preserved: source enum order AddAda=0, Mint=1, Burn=2 (:12-19) → `type LittercoinAction =
  (AddAda, Mint, Burn);` (artifact:80) — PAS-18 satisfied; Burn payload {pkhBA, tnBA} dropped with the
  PAS-15(3)/PAS-13 citation, correctly (no constructor payload binding on this surface).
- Datum ABI preserved: source field order/spelling adaAmount, lcAmount (:3-10) → record fields (artifact:77-78).
- Recorded drops, every line citation verified against my own read: continuing-output scan (:62-87/:90-115/
  :118-156, PAS-15(6)/(8)); value equalities LCV1/LCV7/LCV20 (:79/:106/:152, PAS-15(12)/(11)); minted
  equalities LCV3/LCV8/LCV16 (:81/:107/:148 + lcBurnVal *(-1) :125, PAS-11 DON'T); datum-delta arithmetic and
  floors LCV2/LCV6/LCV10/LCV13/LCV14/LCV15 (:80/:105/:109/:145/:146/:147) and get_ratio (:7-9 consumed
  :126-127, PAS-15(11)); merchant legs LCV17/LCV18/LCV19 (:130,149/:150/:151); minAda (:21-22) and the four
  28-byte policy hashes + token names (:25/:34/:42/:50, 27-47); trace labels LCV1-LCV23; deployment consts
  LC_DATUM / VAL_*_REDEEMER (:167-174). No unexpressed leg has a surface form (merchant key is redeemer-carried
  hence unbindable; ValuePaidToAtLeast cannot express exact-equality first-two-outputs-to-merchant semantics;
  MintsExactlyOne is the wrong shape for exact multi-quantity mint/burn equalities).
- AddAda bare accept (artifact:83-85): disclosed fail-open deviation, header (artifact:55-59) and LIMITATIONS
  (:23). AddAda has zero spellable source evidence (all five legs are output-scan/value/arithmetic/mint forms),
  the constructor cannot be dropped (PAS-18 would shift the wire ABI), and any `require` added there would
  fabricate policy the source's public donation path does not have. No fail-closed spelling exists on a surface
  with no reject statement (PAS-15(4)). Posture confirmed by review per PAS-19: rung (a) expressible-subset on
  Mint/Burn, documented fail-open on AddAda — the maximal non-fabricating spelling. Not a fidelity break: the
  rubric keys on drops *without* a limitations entry; this drop is recorded exhaustively.
- Net-relation claim "strictly weaker on every branch; no constraint added anywhere" verified semantically:
  artifact constraint set ⊆ source set on Mint/Burn ({SignedBy(owner)} ⊂ source conjuncts incl. LCV9/LCV21);
  ∅ ⊂ source set on AddAda. Honest.
- Purpose preserved: source `spending validator` (:1) → `purpose spending` (artifact:74). No purpose swap.

## Class 2 — Surface legality (blocking): PASS

Judged by sanction, not route acceptance. Every form is route-register sanctioned (style guide's two registers):

- Shell: PAS-17 shell 2 exactly — `program Littercoin;` / `params Context` / `purpose spending` / `const` /
  `type` ×2 / `begin … end.` (artifact:72-95), const-before-type matching accepted CU-021:55-63 and CU-210:85-98.
- `const owner: PaymentKeyHash = "<56-hex>";` — PAS-08/PAS-14/PAS-21(3) route form (FC02:3, FC01-refund:3).
- `type … record … end;` — PAS-04 (FC01-claim:3-6); field types `Integer` only, as evidenced.
- `type … = (…);` action enum — PAS-04 (FC05:13, FC06:14).
- `case Context.Redeemer of` with bare labels, per-branch `begin…end`, non-final `end;`, final bare `end`,
  case-closing bare `end`, program `end.` — PAS-06 exact (FC05:15-26); verified in artifact:82-95.
- `require Context.Tx.SignedBy(owner);` + final bare `accept` — PAS-07/PAS-08 (FC01-claim:8-10).
- No dossier-only forms (no unit/interface/implementation, no validator-on, no data variant, no reject, no
  if/then/else, no loops, no functions, no arithmetic/boolean infix, no Option, no PosixTime), no cross-language
  leakage, no invented helpers. W3 mint-shell hazard inapplicable: spending purpose, no `plutus v3` pragma,
  no FC04 mint forms.

## Class 3 — Idiomaticity (quality): PASS

- Reads like the canonical case-dispatch artifacts: identical shape and layout to accepted CU-021 (W1) and
  CU-210 (W2) — same clause order, same case punctuation, same header structure and net-relation paragraph.
- PAS-14 naming honored: PascalCase `Littercoin` / `LittercoinDatum` / `LittercoinAction` (slug-derived),
  lowercase `owner`, camelCase datum fields preserving the source spelling (CU-210 camelCase precedent).
- Considered and cleared: the `LittercoinDatum` record is declared but never dereferenced (no surviving leg
  reads the input datum alone). This is legal (shell 2 optional type declarations), disclosed in LIMITATIONS
  (:32) with the CU-035 counter-precedent named, and preserves the datum wire ABI documentation — a defensible
  judgment call, not a rewrite demand. Recorded here as a note, not a finding.

## Class 4 — Honesty (blocking): PASS

Audited every testable claim in SOURCE.md / LIMITATIONS.md / VERIFICATION.md:

- VERIFICATION.md pascard: exit 0 / parsed-clean / first diagnostic `name: Littercoin` — reproduced exactly (check 3).
- All LIMITATIONS line citations verified correct (Class 1 list); "28-byte" hash lengths verified (check 5);
  "no PolicyId/AssetClass/ByteArray const forms (CU-035 precedent)" verified against CU-035's own header
  ("no PolicyId or ByteArray const forms"); "real source value (OWNER_PKH :54), not a placeholder" verified
  (check 4); datum-order and enum-order claims verified; net-relation claim verified semantically.
- SOURCE.md pascard section (artifact path, purpose spending, provenance) matches reality.
- The AddAda posture is flagged by the lane as sitting at the PAS-19(b)/(c) boundary rather than claimed as
  clean rung (c) — an honest framing, and the header's "recorded deviation, not a silence" is accurate.

## Class 5 — License/provenance (blocking): PASS

Header (artifact:2-13) carries all A1 fields: unit-id, corpus-row CC-0131, repo, commit, path, source sha256
(verified), license Apache-2.0 (matches corpus row; permissive, no A8 issue), purpose, base-commit, date,
lane `w3-cu-0131-pascard` (matches the w1-cu-XXXX/w2-cu-XXXX/w3-cu-XXXX campaign convention — CU-021:52,
CU-210:12, CU-035:13). Reviewer field `queued` — correct: this is the artifact's first review round, so
queued-plus-reviewer-id is not yet due (PAS-21(1)).

## Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md records the mechanical gate (exit 0, parsed-clean, `name: Littercoin`); I reproduced the exact
command and got the same exit and first diagnostic line (check 3). No failure to log.

## A6 determination

a6_confirmed = true: every locked-surface form in the artifact is authority-sanctioned (Class 2), and the parse
run is clean and reproduced — there is no route rejection to log, so the artifact records as plain ACCEPT, not
accepted-pending-route. Parsing clean here is consistent with route-register composition (style-guide
parse-gate note), and the A3 audit above was done by sanction, not by trusting the route.

## What I did NOT check

- No dune build / make was run (ask forbids); the pre-existing `_build/install/default/bin/pascard` binary was
  used as-is. Whether it is bit-current with HEAD was not verified — for the parse-gate reproduction only.
- The artifact's semantic compilation to UPLC, route behavior beyond `parse`, and execution: not run (ask's
  gate is parse only; corpus code never executed).
- Campaign ledgers (review-log.jsonl, coverage.jsonl, STATUS.md, etc.) were not read for verdict inputs and not
  touched; sibling-language artifacts (.abas/.cabol/.clog/.karda) were not reviewed beyond the pascard section
  of SOURCE/LIMITATIONS.
- The Helios compiler's enum-tag-numbering claim (AddAda=0/Mint=1/Burn=2) was accepted from declaration order
  in the pinned source (the ABI fact that matters for PAS-18) and the cardalog section's recorded compiler
  finding; I did not execute the Helios compiler (forbidden).
