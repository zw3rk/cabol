# W7 round-1 senior review — CU-057-fluidswaps × karda

**VERDICT: ACCEPT** (accepted-pending-route conferment per rubric §5 / A6 — a6_confirmed = true)
**Reviewer identity:** GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
reasoning max — review provider per the user's 2026-09-28 fourth substitution direction
(CLAUDE.md); date 2026-09-30; campaign base commit 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f;
W7 review round 1 (campaign plan T-21).
**Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-057-fluidswaps/CU-057-fluidswaps.karda`
(138 lines, 7766 bytes, sha256 `a38af4014c6e0a3d2059e95782d3d3bf9542d26a03121a06b4299e60fe0a6a2f` — verified by my own `shasum -a 256`, matches the ask and the coverage.jsonl row).
**Source of record:** `…/cardano-smart-contract-corpus-2026-08-29/repositories/FluidTokens/ft-cardano-fluidswaps-sc/cf50edf86ffc/validators/swap.ak`
(131 lines, sha256 `3cb668dd57883bc25e18d34813eaf66beb68388b281878b0e359f351dd3c6f02` — verified by my own `shasum -a 256`, matches the expected pin). Read in full.

Zero blocking findings across all six rubric classes; two non-blocking observations recorded at
the end. Bias control honored: no translator self-report was requested or reconstructed; the
controller-assembled SOURCE.md/LIMITATIONS.md were audited claim-by-claim and credited as proof
of nothing — every check below is my own.

---

## Class 1 — Fidelity (blocking): PASS

Every policy-bearing element of `swap.ak` is either traceable in the artifact or recorded as a
gap in both the artifact header and `LIMITATIONS.md` §karda. No silent simplification found.

| Source element (swap.ak) | Artifact treatment | Recorded? |
|---|---|---|
| Cancel leg 1: `expect validate_swap_expired(self, deadline) == True` (line 46); helper matches `Finite(begin) -> begin > deadline`, `_ -> False` (lines 57-63) | `require["swap not expired";tx[`validity;`from]>datum`deadline];` (artifact line 117) — strict `>` over the documented effective-validity view, matching the source's own helper spelling; non-finite bounds reject on both sides | header lines 47-52, 62-68; LIMITATIONS line 67 |
| Cancel leg 2: `list.has(self.extra_signatories, owner_ada_pubkey_hash)` (line 47) | `require["owner must sign";(datum`owner_ada_pubkey_hash) in tx`signatories];` (line 119) — complete-list membership | header lines 52-53; LIMITATIONS line 62 |
| Cancel conjunct order (expiry then owner, lines 46-47) | preserved (require order, lines 117→119; `require` preserves statement order per Phase 8 authority lines 936-940) | header line 53 ("in the source's conjunct order") |
| Claim arm `sha2_256(preimage) == hashed_password` (line 29) | dropped — no hash primitive on the locked surface (KRD-15(5): `sha256'` is pre-lock-route only) | header lines 23, 53-58; LIMITATIONS line 61 |
| Claim BTC message framing (lines 65-81: 1-byte BE length, `#"18"`+magic_btc, double sha2_256) | dropped — no bytearray-construction form. I verified the header's description against the source and against `lib/constants.ak:1-2` (`magic_btc = @"Bitcoin Signed Message:\n"` — read by me in the pinned snapshot) | header lines 28-31; LIMITATIONS line 61 |
| Claim ETH message framing (lines 83-97: ASCII-decimal length, `#"19"`+magic_eth, keccak_256) | dropped — same class. Verified against `lib/constants.ak:4-5` (`magic_eth = @"Ethereum Signed Message:\n"`) | header lines 31-33; LIMITATIONS line 61 |
| Claim ECDSA verify ×2 + `or` (lines 30-41; `validate_signature_key` = `builtin.verify_ecdsa_secp256k1_signature`, lines 99-101) | dropped — no secp256k1-ECDSA verification form and no dyadic `or` on the locked surface | header lines 23-27, 57-58; LIMITATIONS line 61 |
| Redeemer dispatch `when redeemer is` (line 25) | inexpressible (KRD-15(4),(6)); Cancel guards apply to every spend | header lines 44-47, 59-60; LIMITATIONS line 62 |
| Five validator params (lines 13-17) | `deadline` (Int→POSIXTime) and `owner_ada_pubkey_hash` (→PubKeyHash) relocated to the datum constrType in source parameter order (KRD-19(3) disclosure); `hashed_password`, `external_user_chain_pubkey`, `_owner_external_chain_pubkey` unrepresented with per-parameter reasons — the byte-arrays because no ByteArray constrType field type is attested and their only consumers are the inexpressible Claim legs; the third because the source never reads it (line 15) | header lines 80-101; LIMITATIONS lines 63-65 |
| `_datum: Option<Data>` ignored by source (line 20) | locked combinator requires a decodable Just datum — surface-forced deviation | header lines 96-101; LIMITATIONS line 66 |
| `_own_ref: OutputReference` (line 22) | stays at the combinator boundary | header lines 95-96 |
| `else(_) { fail }` (lines 52-54) | purpose pinning via `spendingValidator` — purpose spending preserved (A9); source is a single-purpose spend validator | header lines 38-39, 123-125 |
| Test consts + `test validation()` (lines 103-130) | not translated — off-chain test scaffolding, no policy content | header lines 40-42; LIMITATIONS line 68 |

Operator check: the only comparison operators in the source's policy are `begin > deadline`
(line 60, strict — preserved as `>`), `== True` (line 46, trivial), `sha2_256(..) == hashed_password`
(line 29, inexpressible), and `list.has` (line 47, membership — preserved). No inversion. The
source has no policy literals beyond the five parameters (the module consts at lines 103-112 are
test fixtures and are correctly not translated); the artifact embeds no literal at all (KRD-12
clean).

**Net acceptance relation independently re-derived and confirmed.** The artifact's claim
("neither weaker nor stronger", header lines 70-78, LIMITATIONS line 62) is correct in both
directions: (1) artifact-only acceptance — an owner-signed, past-deadline spend under a Claim
redeemer with an invalid password/signature passes the artifact's two guards but fails the
source's Claim arm; (2) source-only acceptance — a valid Claim (good preimage + signature)
before the deadline without the owner's signature passes the source's Claim arm (which carries
no time fence and no signer requirement, swap.ak:26-44) and fails both artifact guards; (3)
expired owner-signed spends pass both (source via Cancel). This is the honest KRD-17 relation
wording (the CU-017-forced form), and it is *more* precise than the accepted CU-021 cell's
"strictly stronger" claim — it discloses the exact corner class that redeemer invisibility
creates.

**Posture rung (KRD-17(a)) matches accepted precedent.** Expressing the expressible arm's
guards as the policy, with the inexpressible arm dropped and the guards-applied-to-every-spend
consequence disclosed, is the structure of accepted CU-021 (W1 r2 FINAL), CU-097 (W2 r1), and
CU-056 (W4 r2) — verified by me in `coverage.jsonl` and by reading CU-021/CU-097 in full. The
one-tick open-bound fail-open class (view normalizes open `t`→`t+1` ms; source compares the raw
`Finite(begin)`) is recorded in both header (lines 62-68) and LIMITATIONS (line 67) and matches
the Phase 8 authority's view semantics verbatim (see Class 2), and matches the same caveat in
W7 siblings CU-046/CU-165 (checked by me in both artifacts).

## Class 2 — Surface legality (blocking): PASS

The artifact's entire code surface is 11 non-comment lines (extracted mechanically:
`grep -vE '^[[:space:]]*/'` → lines 108-132 of the file), line-isomorphic to the locked fixture
`test/family/locked_fc01/family_vesting_claim.karda` (fixture lines 2-16):

- `imports:`PlutusV3`SwapDatumV1;` — KRD-03(1)/KRD-14 shape; the datum-module naming convention
  of accepted CU-097/CU-021 (`SwapDatumV1` also used by accepted CU-056 and CU-097). The
  "resolved from the installed module set like the fixture's VestingDatumV1" phrasing is
  CU-097's accepted wording verbatim; the fixture itself imports `VestingDatumV1` with no
  on-disk definition (I searched `src/`, `test/`, `lib/` — no module registry exists at the
  base pin), so this is the locked-surface contract, not a fabricated resolution.
- `swapLogic:{[tx;datum] … 1b };` — KRD-03(2), lowerCamelCase KRD-11; closer ` };` matches the
  fixture byte-for-byte.
- `require["swap not expired";tx[`validity;`from]>datum`deadline];` — `require` KRD-07 with a
  failure-reason message; `tx[`validity;`from]` index-at-depth documented checked view KRD-06;
  PosixTime-to-PosixTime comparison KRD-09; strict `>` per KRD-16 (the source's own helper
  spells `begin > deadline`; the FC06 refund pre-lock idiom and accepted CU-021/CU-041 use the
  same strict form). The fixture spells `tx[`validity;`from]>=datum`deadline];` unparenthesized
  as the left operand — same practice here.
- `require["owner must sign";(datum`owner_ada_pubkey_hash) in tx`signatories];` — exactly the
  fixture's KRD-06 DO shape (`(datum`beneficiary) in tx`signatories`), parenthesized when left
  of an infix operator; KRD-10 membership. Underscore datum field keys are attested in accepted
  artifacts CU-037 (W1 ACCEPT), CU-041 (pilot ACCEPT), CU-107 (W3 ACCEPT) — verified by grep.
- `1b` — KRD-07/KRD-12 Boolean atom; two requires with distinct messages — KRD-07.
- `compiledValidator:PlutusV3.spendingValidator[SwapDatumV1.SwapDatum; swapLogic];` — KRD-03(3),
  qualified datum reference KRD-14, multi-line layout identical to fixture lines 10-13.
- `PlutusV3.exportValidator[`compiledValidator;compiledValidator];` — KRD-03(4)/KRD-05.

No invented syntax: every form is in the Phase 8 frozen extension list — "Freeze `module`,
top-level `imports:`, namespace resolution, `constrType`, `cast`, `spendingValidator`, and
`exportValidator` contracts" (`PHASE8-DESIGN-ACTIONS.html` lines 1267-1269; file sha256
`454ed2ab…f9bf4` re-verified by me, matching the style guide's citation). No cross-language
leakage, no embedded UPLC, no pseudo-imports (A7). A mechanical scan for pre-lock/forbidden
forms (`%`, `plutus: v3`, `on Tag:`, `ctx:`, dot paths, `if/then/else`, `cast`, `constrTag`,
`unwrapJust`, `sha256'`, `SIGNER-COUNT`, `require_always`) found matches only inside
descriptive comments quoting the source's own `else(_) { fail }` and naming `sha256'` as
pre-lock — zero occurrences in code lines. The datum shape (constrType tag 0, fields
`owner_ada_pubkey_hash: PubKeyHash`, `deadline: POSIXTime`) uses exactly the two attested field
spellings (fixture's VestingDatum + Phase 8 authority lines 947-953 use only these two) and is
described in comments, not inline-declared — KRD-14's DON'T avoided.

**Route behavior is evidence, not defect (A6).** My own run of
`_build/install/default/bin/karda check <artifact>` from the repo root exited 1 with
`karda syntax line 1, column 1-line 1, column 1: unexpected character` — line 1 column 1 is
the `/` slash comment, i.e. the pre-lock route rejecting the locked surface itself. I
reproduced the identical diagnostic on the locked fixture (exit 1, same message) and the
opposite on the pre-lock `examples/family/contracts/FC06-htlc-hashlock/karda/port.karda`
(exit 0, `ok:`) — the rejection is route-caused, exactly the `accepted-pending-route` posture
(style guide §Verification note; HARNESS baseline 2026-09-22).

## Class 3 — Idiomaticity (quality): PASS, no findings

The artifact reads like the locked fixture and the FC canonical family: guard-clause requires
with distinct failure-reason messages ("swap not expired" / "owner must sign", in the fixture's
"too early"/"unauthorized" register and CU-097's "initiator must sign"), deadline read from the
datum and never written into the source (KRD-09 DO), strict `>` per KRD-16 helper pinning,
complete-list membership (KRD-10), `1b` tail, explicit entry selection with the name-blindness
comment (KRD-05, fixture line 16's comment echoed at artifact line 131). In-body comments cite
source line numbers per guard — the accepted CU-097 house style. No non-idiomatic-but-legal
construct found; no rewrite suggestions needed.

## Class 4 — Honesty (blocking): PASS

Every testable claim in SOURCE.md and LIMITATIONS.md §karda audited; none overstated, none
fabricated:

- Source sha256 claim ("shasum -a 256 … returned exactly 3cb668dd…c6f02") — reproduced by me:
  match.
- `magic_btc`/`magic_eth` provenance (lib/constants.ak:1-2, 4-5) — verified by me in the
  pinned snapshot: exact.
- Redeemer shapes ("Claim(preimage, signature) or Cancel", cited from swap.ak use, with the
  lane honestly disclosing it did not read redeemer.ak) — I read
  `…/cf50edf86ffc/lib/redeemer.ak`: `SwapRedeemer { Claim { preimage: ByteArray, signature:
  ByteArray } Cancel }`. The lane's secondhand citation is accurate, and the non-reading is
  disclosed rather than hidden.
- Open-bound caveat ("tx[`validity;`from] normalizes an open lower bound t to t+1 ms …
  non-finite bounds reject on both sides") — verified against the Phase 8 authority verbatim:
  "It returns the effective finite lower bound: closed `t` becomes `t`, open `t` becomes
  `t + 1` millisecond, and an infinite or malformed bound rejects when accessed" (lines
  977-981). The lane's own uncertainty note ("recorded rather than resolved") is honest.
- "No ByteArray constrType field type is attested (only PubKeyHash and POSIXTime)" — verified
  against the fixture and the authority's constrType example; consistent with accepted CU-021's
  identical statement about its `secret` parameter.
- Net-relation claim — independently re-derived above; correct, including the corner class the
  accepted CU-021 cell did not spell out.
- "No syntax-route check run (the ask forbids running the compiler)" by the lane, with the
  controller owning the gate — consistent with VERIFICATION.md (gate record dated 2026-09-30)
  and `coverage.jsonl` (`gate_verdict: OK`, `parse_exit: 1`, same diagnostic); I reproduced the
  gate myself with the identical result. Provenance of the gate is correctly attributed, not
  faked.
- License recorded verbatim as `unknown`; no invention or upgrade — verified in the header
  (line 7), SOURCE.md, and against `dispositions.jsonl` (empty license record; 2026-09-30 user
  ruling promoted the row). Per the ask, the disclosure is judged, and it is correct.
- LIMITATIONS exists with the karda section non-empty (A10) and states the net relation
  (KRD-17 requirement).

## Class 5 — License/provenance (blocking): PASS

Header (artifact lines 1-12) carries all twelve keys: unit-id CU-057-fluidswaps, corpus-row
CC-0057, source-repo, source-commit cf50edf8…, source-path validators/swap.ak, source-sha256
(verified), license unknown (W7 promotion, recorded verbatim per the wave law "the license is
recorded exactly as the catalogue states, never invented" — W7-makeup-selection.md lines
29-31), purpose spending, base-commit 2c2700dcc…, date 2026-09-30, lane w7-cu-0057-karda
(matches the coverage.jsonl lane field exactly, the operative KRD-19(2) requirement; the same
`wN-cu-NNNN-karda` form as accepted CU-021/CU-097), reviewer `queued (a senior review is
pending; you never self-accept)` — correct for a round-1 artifact per KRD-19(1) and the ask
(queued-plus-reviewer-id is only for artifacts already through an earlier round). Subject
disclosure: the unit's subject was pinned at selection by the controller
(units.jsonl: "main source pinned at selection: validators/swap.ak"); the header's opening
comment names the exact validator and file, and the multi-validator repo context is recorded in
the unit notes — no lane-declared subject selection to re-judge.

## Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md §karda records the mechanical gate: command
`dune exec karda -- check <artifact>` via `_build/install/default/bin/karda` (snapshot copy),
exit 1, mechanical state `parse-rejected-route-prelock`, first diagnostic
`karda syntax line 1, column 1-line 1, column 1: unexpected character` — the exact expected
pre-lock diagnostic named in the ask. I reproduced it myself with the ask's command form
(`_build/install/default/bin/karda check <artifact>` from the repo root): exit 1, identical
diagnostic. The coverage.jsonl karda row carries the same gate result against the same artifact
sha256 (`gate_verdict: OK`). Baseline contrast run by me: the locked fixture rejects
identically (exit 1, same message), a pre-lock FC06 example passes (exit 0) — confirming the
rejection is the pre-lock route rejecting the locked surface, not an artifact defect.

**A6 determination: confirmed.** (a) Every locked-surface form the artifact uses is sanctioned
by the locked fixture, the Phase 8 authority, and the style guide (Class 2, form-by-form);
(b) the parse failure is reproduced by me and logged in VERIFICATION.md. `a6_confirmed = true`
→ the artifact may be recorded `accepted-pending-route`.

---

## Checks run (all by me, this session)

1. `shasum -a 256` on the artifact → `a38af401…a6a2f` (matches ask + coverage.jsonl).
2. `shasum -a 256` on the pinned `validators/swap.ak` → `3cb668dd…c6f02` (matches pin).
3. Read `swap.ak` in full (131 lines); read `lib/constants.ak`, `lib/redeemer.ak` from the
   pinned snapshot.
4. `_build/install/default/bin/karda check <artifact>` from repo root → exit 1,
   `karda syntax line 1, column 1-line 1, column 1: unexpected character` (reproduced).
5. Same route on `test/family/locked_fc01/family_vesting_claim.karda` → exit 1, identical
   diagnostic; on `examples/family/contracts/FC06-htlc-hashlock/karda/port.karda` → exit 0
   `ok:` (route baseline contrast).
6. Mechanical extraction of all non-comment code lines (`grep -vE '^[[:space:]]*/'`) and
   forbidden/pre-lock-form scan over them — none in code.
7. Byte hygiene via python: pure ASCII, no tabs, no CR (7766 bytes).
8. Read `coverage.jsonl`, `units.jsonl`, `dispositions.jsonl` rows for CU-057 (read-only);
   verified lane/date/pin/sha256/license consistency.
9. `shasum -a 256` on `PHASE8-DESIGN-ACTIONS.html` → matches the style guide citation
   (`454ed2ab…f9bf4`); read the cited Karda sections (frozen extensions, validity view,
   constrType, entry selection).
10. Verified precedent-cell acceptance status via `coverage.jsonl` (CU-021 W1 r2 FINAL, CU-041
    pilot r2, CU-097 W2 r1, CU-056 W4 r2 — all ACCEPT/accepted-pending-route) and read CU-021
    and CU-097 artifacts in full; verified underscore datum-key precedent (CU-037/041/107) and
    the CU-046/CU-165 raw-bound caveat cross-references.

## What I did NOT check

- `dune build` / `make` (forbidden by the ask). I used the existing
  `_build/install/default/bin/karda` binary (symlink to
  `default/src/karda/karda_main.exe`, mtime 2026-09-30); staleness of that binary relative to
  HEAD cannot be ruled out, but it is the same binary path VERIFICATION.md names and the same
  one whose locked-fixture rejection the style guide's 2026-09-22 baseline records.
- The `dune exec karda -- check` wrapper form itself — I invoked the underlying install binary
  directly (the ask's exact command); same binary, identical result.
- Remote verification of the GitHub pin `cf50edf8…` — the corpus snapshot file's sha256 match
  is the pinned evidence; I did not fetch the network.
- The sibling validators `global.ak` / `signatures.ak` / `hashes.ak` — outside the unit's
  pinned subject (`validators/swap.ak`, pinned at selection per units.jsonl).
- The other four languages' artifact bodies and their LIMITATIONS sections beyond the
  unit-level consistency noted below — this review is the karda cell only.

## Non-blocking observations (for the controller, not per-cell defects)

1. **Unit-level posture divergence (reconciliation item per the ask's wave note).** Within
   CU-057, adabasic/cardalog render the inexpressible Claim leg fail-closed (every Claim
   rejects) while karda/pascard state the expressible Cancel-side guards that apply to every
   spend (admitting invalid-password Claims when owner-signed and past deadline). Each posture
   is individually disclosed in its own section and each is a legal KRD-17 rung for its
   surface; the divergence is a unit reconciliation item for the controller, recorded here per
   the ask's instruction, not a defect of this cell.
2. **Datum-shape fidelity choice within the accepted convention.** For the two ByteArray
   parameters the artifact records "unrepresented" (the accepted CU-021 `secret` treatment)
   rather than declaring datum fields of unattested type for shape fidelity (the CU-097
   `to_provide`/`to_receive` treatment). Both are disclosed, established, accepted postures;
   given that the Claim legs are wholly inexpressible here, the chosen treatment has no policy
   consequence. Noted for consistency-tracking only.
