# Senior review — CU-060-pyth-crosschain-cardano-components × pascard (W5 round 2, FINAL)

**Verdict: ACCEPT** (plain acceptance — the route parses this artifact clean; final at this
round per L-5).
**a6_confirmed: true** (every form the artifact uses is authority-sanctioned — FC00 body +
PAS-17 shell 1 + PAS-02 header + PAS-19(c) posture — and the mechanical gate is reproduced
by me: exit 0, no failure to log).
**Reviewer:** GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning
max — review provider per the user's 2026-09-28 fourth substitution direction after the Kimi
allowance was exhausted (CLAUDE.md). Date 2026-09-30. Campaign base commit
`2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`. Campaign plan T-21/L-5 (W5 review round 2).

Round-1 context: `reviews/w5-r1/CU-060-pyth-crosschain-cardano-components-pascard/REVIEW.md`
(verdict REVISE, one blocking finding F-1). This round verified the correction on the current
bytes, then re-scored all six rubric classes afresh. The revision did not introduce new
defects: `git diff c0069de32 b78835356` on the artifact shows exactly one hunk — the
prescribed sentence replacement in the header's snapshot-completeness passage — and the
working tree is clean against HEAD for the unit directory.

---

## 0. Corrections verified (round-1 findings on the current bytes)

Round-1 had exactly one finding (F-1) plus four explicitly non-blocking observations.

- **F-1 (class 5, wrong header data — the false `pyth_state`-not-in-snapshot claim):
  applied-exactly.** The round-1 correction prescribed replacing the artifact-header sentence
  (r1 bytes :56-59) with the accurate inventory (suggested wording given) and mirroring it in
  LIMITATIONS.md's pascard section. Verified on the current bytes:
  - Artifact `…CU-060-….pascard:52-61` now reads "the pinned snapshot's 12 Aiken files do not
    include the validator's pyth (the Pyth state record) or pyth/message (price-message
    verification) modules — both live in the aiken.lock-pinned external dependency
    pyth-network/pyth-lazer-cardano (carried by the corpus at
    repositories/pyth-network/pyth-lazer-cardano/217b5917228b/), so their bodies are known
    only at their use sites here; pyth_state IS in the snapshot —
    validators/pyth_state.ak:16-17 defines the imported config (state_nft: "Pyth State",
    owner_nft: "Pyth Ops"), whose values feed only the already-gapped state.find leg
    (PAS-15(6), (8))" — the prescribed wording essentially verbatim, adapted to the comment's
    typography.
  - LIMITATIONS.md:29 carries the mirrored correction, same content.
  - The correction's "No code change" instruction holds: the git diff between the wave
    authoring commit (`c0069de32`) and the revise commit (`b78835356`) shows the artifact
    changed in that one hunk only; the program body, shell, and all other header content are
    byte-identical to round 1.
  - I re-verified every factual clause of the replacement sentence myself (see §4): the
    12-file enumeration, `validators/pyth_state.ak` present with `config` at exactly :16-17,
    `lib/pyth.ak` + `lib/pyth/message.ak` present only in the dependency snapshot, and the
    aiken.lock pin.
- **O-1/O-2/O-3/O-4 (r1 non-blocking, "no action required"):** no action was required; O-1's
  disclosure (the dependency-snapshot path) is now inside the corrected sentence itself;
  O-2/O-3's optional sharpening clause ("which returns True for every RegisterCredential
  certificate") was already present in the r1 bytes at the same location (unchanged by the
  diff) and remains; O-4 (SOURCE.md:26 truncated quote) persists unchanged — controller-side
  blemish, re-noted below as O-C.

## 1. Checksums (verified myself with `shasum -a 256`)

- Artifact `examples/corpus-idiomatic/cardano-2026-08-29/CU-060-pyth-crosschain-cardano-components/CU-060-pyth-crosschain-cardano-components.pascard`:
  `499adced3d16d496a966e3a03854e89a77e8a23088a01344a2abc26562577416` — matches the ask's pin.
  Read in full (120 lines; header :1-114, blank :115, code :116-120). Differs from the r1
  hash `8c06fcab…` exactly as expected from the applied correction.
- Corpus source of record `…/repositories/pyth-network/pyth-crosschain/465e8dcb5592/lazer/contracts/cardano/validators/pyth_price.ak`:
  `e5f18e6d42b6b22d5ab40fee9b71fb626f2f32a5fa7b9848779266e02b90dbf9` — matches the expected
  pin. Read in full (215 lines).
- Companions: `SOURCE.md` `eed568b5…373f2` (unchanged from r1), `LIMITATIONS.md`
  `9975f95e…cf223` (changed by the mirror), `VERIFICATION.md` `00b6f48c…10ba7` (changed by
  the controller's re-gate note) — recorded in `SHA256SUMS` in this directory together with
  the corpus source checksum.

Corpus row cross-check (read-only): `manifest/contracts.jsonl` row `CC-0060` = "Pyth
crosschain — Cardano components", "Canonical use case: Oracle", "Category: Oracle / data
feed", Aiken, Primary URL `github.com/pyth-network/pyth-crosschain` — matching the ask and
the artifact header. `waves/W5-selection.md:60` carries the unit on row 60 with license
Apache-2.0.

## 2. Fidelity (class 1) — PASS

The pinned source is the Pyth Lazer price-update validator `pyth_price`, parameterized over
`pyth_id: StateId` (pyth_price.ak:16; `pub type StateId = PolicyId` at lib/state.ak:14-15 —
verified by my full read of state.ak). Three legs: `publish` (CERTIFYING — `_: Never`
redeemer, `certificate: Certificate` matched against `RegisterCredential { .. }`, then
`True`, :17-20), `withdraw` (REWARDING — the data-feed policy, :22-40), and `else(_) fail`
(:42-44). The purpose mapping is correct for Aiken handler-argument conventions: `publish`
takes the certificate position (:17), `withdraw` takes the credential position (:22).

The withdraw policy decomposes exactly as the header narrates, and I verified each reading
against the pinned tree and the aiken.lock-pinned dependency snapshot:

1. **State lookup** — `state.find(pyth_state.config, pyth_id, self.reference_inputs)`
   (pyth_price.ak:23-24) scans reference inputs for the output holding the state NFT
   (`assets.has_nft_strict`, Script credential, inline datum — lib/state.ak:17-33, read in
   full: exactly that `find` with `list.find_map`, `has_nft_strict`, `expect Script(_)`,
   `expect InlineDatum(state)`). Gapped in LIMITATIONS.md:25 with correct rule cites (no
   reference-input access, no collection iteration PAS-15(6), no Option plumbing PAS-15(8)) —
   all true against sections/pascard.md:355-368 and both registers.
2. **Withdraw-script currency** — `expect Script(hash) = credential` (:25) plus
   `is_active_withdraw_script` (:26, :47-58): `withdraw_script == hash || list.any(
   deprecated_withdraw_scripts, …deprecated == hash && interval.includes(validity, range))`.
   The "upgrade trail" attribution is exact: `GovernanceAction.UpgradeWithdrawScript {
   new_script, previous_validity }` at lib/pyth/governance.ak:20-24 (read in full; the
   artifact cites :21-24 — the record's fields — accurate). Gapped in LIMITATIONS.md:26 (hash
   equality + disjunction PAS-15(11) — only `>=` is evidenced, FC03:6; `list.any` over pairs
   PAS-15(6); interval-includes verb absent — PAS-10 evidences only the Validity endpoint
   checks; own-credential inspection has no form) — all verified true against the style
   guide.
3. **Price-update verification** — `message.parse_and_verify(update, pyth.trusted_signers,
   self.validity_range)` per update (:27-38). I read the dependency's
   `pyth-lazer-cardano/217b5917228b/lib/pyth/message.ak:43-57`: it parses the Solana-format
   message, verifies the ed25519 signature (`crypto.verify_ed25519_signature`), and checks
   `is_trusted(signers, key, current)` (key present in `TrustedSigners =
   Pairs<VerificationKey, ValidityRange>` with window including the current range,
   message.ak:12-23) — exactly the header's "parses and verifies a signed Lazer price message
   against the state's trusted signers within the validity range". Gapped in
   LIMITATIONS.md:27 (no byte-array type/decoding; list iteration PAS-15(6); no signature
   verb — PAS-13 evidences only `Context.Redeemer.Sha256`, FC06:18) — all true.

The fail-test inventory is exact: `validate_outdated_signer` (:137-151),
`validate_wrong_signer` (:169-188), `validate_no_signer_set` (:190-198),
`validate_missing_nft` (:200-214) — six `test` blocks :121-214 total, none expressible. The
32-byte (64-hex) verification-key claim at :84-85 checks: I counted the
`test_signer_pubkey` literal — 64 hex characters — with the validity window at :126
(`interval.before(1000)`).

No silent simplification: the body is the bare `accept`, and that is the recorded posture,
not a silence — header :86-92 ("documented fail-open (PAS-19(c) … a recorded deviation, not
a silence") with the net acceptance relation in LIMITATIONS.md:28. The net relation is
correct in direction: strictly weaker on the withdraw branch; weaker-or-equal everywhere
(the artifact accepts everything the source would reject on every leg). The residual
precision nit on the publish branch ("identical … within its purpose") is carried as
observation O-A below — non-blocking for the same reasons round-1 gave: the identity scope is
made explicit by the clause "which returns True for every RegisterCredential certificate",
the discrimination is unspellable and subsumed in the certifying-leg gap (LIMITATIONS.md:23),
and the only strict directional claim made is "strictly WEAKER", which is correct.

Purpose (A9): neither source purpose is spellable — `certifying`/`rewarding` are unexercised
(PAS-15(13), sections/pascard.md:367). The artifact writes no purpose clause (correct:
`purpose spending/minting` would swap the purpose, PAS-03 DON'T), carries the disclosure in
the header `purpose:` field (:110), and follows the accepted CU-085 device — I read
`CU-085-merkleized-validator.pascard:30-38,79` (same clauseless-shell-1 + header-disclosure
shape for an unspellable rewarding purpose) and its w4-r1 review
(`reviews/w4-r1/CU-085-merkleized-validator-pascard/REVIEW.md:3,11`: verdict ACCEPT, "this
review confirms the bare-accept fail-open posture") — so the header's CU-085-r1-review claim
is accurate. Dual-purpose handling per the ask's rule: both purposes recorded as gaps,
neither swapped.

Parameter and ABI handling: `pyth_id` takes the CU-025 treatment (neither instantiated nor
fabricated) — verified against CU-025 `.pascard:29-36`, which records the same "neither
instantiates it nor fabricates" choice for its validator parameter. PAS-21(3)'s default is
datum relocation; here no spending datum exists (the Pyth state is a reference-input inline
datum), and the typed-placeholder alternative would require a `PolicyId`-typed const —
`PolicyId` is not an evidenced field type (PAS-15(10)), so fabricating one would invent a
type. Recording the parameter as an end-to-end gap is the A7-safe choice. PAS-18: the
redeemers are `Never` and `List<ByteArray>` — no constructor order exists; "PAS-18 has
nothing to carry" is correct (verified :17, :22).

A7 (no fabrication): the artifact declares nothing beyond the shell — no signers, deadlines,
values, datum fields, or hash literals; the source's only literals (test fixtures
`test_signed_price` :81-82, `test_signer_pubkey` :84-85, `test_pyth_id` :116,
`test_withdraw_script_hash` :118-119) are test scaffolding, correctly not translated (header
:100-101).

## 3. Surface legality (class 2) — PASS

The file is exactly PAS-17 shell 1 (clauseless route register): `program
PythCrosschainCardanoComponents;` / `params Context` / `begin` / `accept` / `end.`
(artifact :116-120) — character-for-character the FC00 body shape
(`examples/family/contracts/FC00-always-accept/pascard/port.pascard:1-5`, read this session)
modulo the program name, with no era clause, no purpose clause, no `uses`, no type
declarations. The leading `(** … *)` header is the PAS-02 campaign form (FC05/FC06 and the
accepted corpus artifacts, including CU-085's identical tail block). No invented syntax, no
cross-language leakage (no Aiken/PlutusTx forms in code position; source identifiers appear
only inside the comment), no pseudo-imports, no embedded UPLC. The FC04 minting-forms
warning is not applicable (no `MintsExactlyOne`/`AuthoritySpent` present). The bare `accept`
is sanctioned (FC00; PAS-19(c); CU-084/CU-085 precedents). Judged by sanction, not by route
acceptance — and by sanction every form here traces to FC00 + PAS-02 + PAS-17(1).

## 4. Honesty (class 4) — PASS (every testable claim audited true this session)

I audited afresh every claim in SOURCE.md, LIMITATIONS.md, VERIFICATION.md and the artifact
header that I can test. Verified true by me:

- Both sha256 pins (§0).
- "12 Aiken files": I enumerated the pinned `lazer/contracts/cardano` subtree — exactly 12
  `.ak` files (3 `env/`, 6 `lib/` incl. `lib/pyth/governance.ak` and `lib/state.ak`, 3
  `validators/`), and `validators/pyth_state.ak` is among them — the corrected inventory's
  core fact.
- `validators/pyth_state.ak:16-17`: `pub const config = StateConfig { state_nft: "Pyth
  State", owner_nft: "Pyth Ops" }` — read directly; exact.
- `pyth` / `pyth/message` are NOT among the 12 and DO live in the aiken.lock-pinned
  dependency: the dependency snapshot dir
  `repositories/pyth-network/pyth-lazer-cardano/217b5917228b/lib/` carries exactly
  `parser.ak`, `pyth.ak`, `pyth/message.ak`, `types/*` (9 `.ak` files total, no
  `pyth_state`); `aiken.lock` (at `lazer/contracts/cardano/aiken.lock`) pins
  `pyth-network/pyth-lazer-cardano` as a requirement; `aiken.toml` declares it under
  `[[dependencies]]`.
- Module-root adjudication (why `use pyth_state.{config}` at pyth_price.ak:13 resolves
  in-tree): `validators/pyth_state.ak:14` does `use wormhole_state` and calls
  `wormhole_state.config` at :58 (both read by me), and `wormhole_state` exists only as
  `validators/wormhole_state.ak`; pyth_price.ak's own tests call `pyth_price.withdraw(...)` at
  :129 by bare module name; the stdlib pin `aiken-lang/stdlib v3.0.0` has no pyth modules.
- "whose values feed only the already-gapped state.find leg": in the validator body,
  `pyth_state.config` appears only at pyth_price.ak:24 (other uses are test scaffolding).
- `lib/state.ak (StateId, find)` and `lib/pyth/governance.ak
  (UpdateTrustedSigner(VerificationKey, Option<ValidityRange>), :18)` present — governance.ak
  read in full; :18 is exactly that constructor.
- `lib/secp256k1.ak:52-59` `verify_ecdsa` (read :45-70); DESIGN.md "we recover keys
  off-chain" at `lazer/contracts/cardano/DESIGN.md` (read :45-60; the sentence sits at the
  :50-51 boundary).
- Dependency `lib/pyth.ak:49` hard-codes `"Pyth State"` as the state-NFT asset name in
  `get_updates` (read :40-60) — the semantic cross-check that the snapshot `config` is the
  operative one.
- Every source-line citation listed in §1/:47-49/:84-85/:100-101; the 64-hex/32-byte count
  (ran `wc -c` on the literal: 64).
- Precedent claims: CU-085 artifact + its w4-r1 ACCEPT review (verdict line :3, posture
  confirmation :11); CU-025 `.pascard:29-36` ("neither instantiates it nor fabricates");
  CU-056 `.pascard:30` ("disclosed dropped alternative" wording).
- The parse evidence (§6, reproduced by me).
- VERIFICATION.md's pascard section: command, exit 0, mechanical state parsed-clean with the
  "re-gated post w5-r1-revise 2026-09-30" note, diagnostic — all consistent with my own run
  on the hashed bytes.
- The revision itself introduced no new false claim: the git diff (§0) shows the only new
  artifact bytes are the corrected sentence, each clause of which I verified above.

Not-verified items (ledgers I may not read, per the hard law) are listed in "What I did NOT
check". No class-4 trigger: nothing overstates fidelity (the artifact claims to translate
almost nothing), no limitation is missing, no verification datum is fabricated.

## 5. License / provenance (class 5) — PASS (F-1 corrected)

The A1 field block (artifact :103-114) carries every required field with correct values, each
independently verified: unit-id; corpus-row CC-0060 (manifest); source-repo/path/commit
(corpus tree, dir prefix `465e8dcb5592` + sha256 match); source-sha256 (§0); license
Apache-2.0 (`lazer/contracts/cardano/aiken.toml` `license = "Apache-2.0"`, the dependency's
own aiken.toml likewise, manifest row, W5-selection.md:60 license table); base-commit (the
ask's pin); date 2026-09-29 (translation date); lane `w5-cu-060-pascard` (short form
consistent with accepted `w4-cu-0085-pascard`, which I read on the CU-085 artifact itself);
`reviewer: queued (a senior review is pending; you never self-accept)` — queued-plus-prose,
correct for an unaccepted artifact at this round per the ask and PAS-21(1). A8: Apache-2.0 is
permissive; no GPL/AGPL hygiene issue.

## 6. Parse evidence (class 6) — PASS (reproduced)

VERIFICATION.md (pascard section) records: command `dune exec pascard -- parse <artifact>`
(executed via `_build/install/default/bin/pascard`, snapshot copy), exit 0, mechanical state
parsed-clean, first diagnostic line `name: PythCrosschainCardanoComponents`. I reproduced it
with the exact command the ask names, run from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-060-pyth-crosschain-cardano-components/CU-060-pyth-crosschain-cardano-components.pascard
name: PythCrosschainCardanoComponents
params: [Context]
body: [accept]
EXIT=0
```

Exit 0; diagnostic matches VERIFICATION.md's record exactly. No failure to log — the
artifact is route-register and parses, exactly as the style guide's parse-gate note
(sections/pascard.md:375-384) expects for shell-1 forms. I built nothing; the binary was
present and ran as found.

**A6 determination:** every form the artifact uses is authority-sanctioned (FC00 body +
PAS-17 shell 1 + PAS-02 header + PAS-19(c) posture — §3), and there is no parse failure to
reproduce; the clean parse is reproduced above. a6_confirmed = true. The route accepts, so
this is plain ACCEPT, not accepted-pending-route. The clean parse is not itself legality
evidence (the ask's caveat) — A3 was judged by sanction in §3, and the sanctioned set here
is the route register, which is what parses.

---

## Non-blocking observations (no action required; none affects acceptance)

- **O-A (carried from r1 O-2/O-3, unchanged by choice):** header :96-98 "identical on the
  publish branch within its purpose" is strictly exact only for RegisterCredential
  certificates; for a non-RegisterCredential certificate the source's `expect` fails while
  the artifact accepts (weaker), and the source's `else(_) fail` (:42-44) branch likewise.
  The identity scope is made explicit by the following clause, the discrimination is
  unspellable and subsumed in the certifying/rewarding gap entries (LIMITATIONS.md:23-24),
  and the only strict directional claim made ("strictly WEAKER" on withdraw) is correct with
  the artifact weaker-or-equal everywhere — PAS-19's requirement is met.
- **O-B (cosmetic, LIMITATIONS.md mirror):** line 29 spells the module "pyth_message"
  (underscore) where the artifact and source use "pyth/message" — separator variance in the
  controller-assembled mirror; the referent is unambiguous and the sentence's content is
  accurate.
- **O-C (controller-side blemish, not the artifact):** SOURCE.md:26 still truncates the
  pascard purpose-header value mid-sentence ("…certifying publish + rewarding withdraw; both
  ") — a quoting artifact of the controller's summary; it makes no false statement. Noted
  since SOURCE.md was under audit.
- **O-D (catalog-vs-file purpose wording):** the manifest row's coarse field reads "Script
  purpose: Spending / reference inputs" while the pinned file's handler purposes are
  certifying (certificate position, :17) and rewarding (credential position, :22). The
  artifact's reading is the one grounded in the pinned source of record; noted for the
  record only.
- **Revise-commit side effects outside this lane:** the same commit fixed a "locked locked"
  typo and corrected the module-location sentence in LIMITATIONS.md's cardalog section, and
  added one blank line before `## adabasic` — outside pascard scope, no semantic effect on
  this review.

## Checks run (all by me, this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` on the artifact (matches the ask's `499adced…`), the pinned corpus source
   (matches `e5f18e6d…`), and SOURCE.md / LIMITATIONS.md / VERIFICATION.md (SHA256SUMS).
2. Full reads: the artifact (120 lines), the pinned source `pyth_price.ak` (215 lines),
   SOURCE.md, LIMITATIONS.md, VERIFICATION.md, the rubric `REVIEW-RUBRIC.md`, the style guide
   `sections/pascard.md` (535 lines), the locked exemplar
   `test/family/locked_fc01/family_vesting_claim.pascard`, and the FC00 canonical
   (`examples/family/contracts/FC00-always-accept/pascard/port.pascard`).
3. `_build/install/default/bin/pascard parse <artifact>` — exit 0, output in §6.
4. Enumerated the pinned lazer subtree (`find lazer/contracts/cardano -name '*.ak'`): exactly
   12 files; full reads of `lib/state.ak`, `lib/pyth/governance.ak`,
   `validators/pyth_state.ak` (head through :70); reads of `lib/secp256k1.ak:45-70`,
   `DESIGN.md:45-60`, `lazer/contracts/cardano/aiken.toml`, `aiken.lock`; dependency
   snapshot: `aiken.toml`, lib listing (9 `.ak` files), `lib/pyth.ak:40-60`,
   `lib/pyth/message.ak:1-80`.
5. `git log --oneline -- <artifact>` (two commits) and `git diff c0069de32 b78835356 --`
   artifact + LIMITATIONS.md (the revise delta, §0); `git diff` working-tree-vs-HEAD for the
   unit directory (clean). Read-only, no branch switch, no writes outside this dossier.
6. Read-only manifest grep for `CC-0060` (full row); `waves/W5-selection.md` row 60.
7. Precedent reads: `CU-085-merkleized-validator.pascard` (head/tail) + its w4-r1 REVIEW.md
   (verdict + posture lines); CU-025 `.pascard:29-36`; CU-056 `.pascard:30`.
8. Hex-length check on `test_signer_pubkey` (`printf '%s' … | wc -c` → 64).

## What I did NOT check

- Campaign ledgers (`campaign.lock.json`, `catalogue-map.jsonl`, `units.jsonl`,
  `coverage.jsonl`, `review-log.jsonl`, `STATUS.md`) — not read, per the ask's hard law. So
  the header's quote of the units.jsonl split note ("multi-script; split at wave selection"),
  LIMITATIONS.md:34's "units.jsonl row 48" reference, and the "VAA byte-parsing budget" row
  flag (attributed to the units.jsonl row; the manifest row I did read does not carry it) are
  taken from the controller-assembled record, not independently verified. The gap that flag
  supports (no ByteArray decoding on this surface) is independently true per the style guide.
- The other four language artifacts of the unit (cabol/adabasic/karda/cardalog) and their
  VERIFICATION.md entries — out of scope; their gates were not run by me. Their LIMITATIONS
  sections were read for context only and were not audited (the cardalog-section corrections
  riding in the same commit were observed, not adjudicated).
- No builds (`dune build`/`make` forbidden by the ask); the pascard binary at
  `_build/install/default/bin/pascard` was used as found and produced the recorded result.
- No corpus code was executed (corpus root treated as read-only data).
- Aiken's own compiler sources were not consulted; module-root adjudication (§4) rests on the
  in-tree import/call evidence quoted there, which I judged decisive.
