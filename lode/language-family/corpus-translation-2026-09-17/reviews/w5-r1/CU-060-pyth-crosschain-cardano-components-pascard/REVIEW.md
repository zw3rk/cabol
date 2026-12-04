# Senior review — CU-060-pyth-crosschain-cardano-components × pascard (W5 round 1)

**Verdict: REVISE** (one blocking class-5 finding — a false snapshot-completeness claim in
the artifact's provenance header, echoed in LIMITATIONS.md; exact correction below).
**a6_confirmed: true** (every form used is authority-sanctioned; the parse gate is clean and
was reproduced by me — no failure to log).
**Reviewer:** GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning
max — review provider per the user's 2026-09-28 fourth substitution direction after the Kimi
allowance was exhausted (CLAUDE.md). Date 2026-09-29. Campaign base commit
`2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`. Campaign plan T-21 (W5 review round 1).

The artifact's translation substance is sound: the expressible-subset analysis, the purpose
handling, the posture, and the parse evidence all check out against the pinned source and the
style authorities, and every source-line citation I tested was exact. The one blocking finding
is a checkable, false statement about what the pinned snapshot contains — wrong header data in
the class-5 register (rubric §1.5: "missing or wrong header data → REVISE"). It is **not** a
class-4 REJECT trigger: it does not overstate fidelity (it understates the available evidence),
no limitation is missing, and no verification datum is fabricated. The correction is one
sentence in the artifact header plus its LIMITATIONS mirror; the artifact then returns clean.

---

## 0. Checksums (verified myself with `shasum -a 256`)

- Artifact `examples/corpus-idiomatic/cardano-2026-08-29/CU-060-pyth-crosschain-cardano-components/CU-060-pyth-crosschain-cardano-components.pascard`:
  `8c06fcab7dd1fa6443545034cdaf5bbce0a69da845eac2a6eeff65af97d142a6` — matches the ask.
  Read in full (114 lines).
- Corpus source of record
  `…/repositories/pyth-network/pyth-crosschain/465e8dcb5592/lazer/contracts/cardano/validators/pyth_price.ak`:
  `e5f18e6d42b6b22d5ab40fee9b71fb626f2f32a5fa7b9848779266e02b90dbf9` — matches the expected
  pin. Read in full (215 lines).
- Companions: `SOURCE.md` `eed568b5…373f2`, `LIMITATIONS.md` `aa482127…76c60`,
  `VERIFICATION.md` `3d7f3f28…f4db` — recorded in `SHA256SUMS` in this directory together
  with the corpus source checksum.

Corpus row cross-check (read-only): `manifest/contracts.jsonl` row `CC-0060` = "Pyth crosschain
— Cardano components", "Canonical use case: Oracle", "Category: Oracle / data feed", Aiken —
matching the ask and the artifact header. `waves/W5-selection.md:60` carries the unit on row 60
with license Apache-2.0; the pinned project's own `aiken.toml` declares `license = "Apache-2.0"`.

## 1. Fidelity (class 1) — PASS

The pinned source is the Pyth Lazer price-update validator `pyth_price`, parameterized over
`pyth_id: StateId` (pyth_price.ak:16; `StateId = PolicyId` at lib/state.ak:14-15). Three legs:
`publish` (CERTIFYING — `_: Never` redeemer, `certificate: Certificate` matched against
`RegisterCredential { .. }`, then `True`, :17-20), `withdraw` (REWARDING — the data-feed
policy, :22-40), and `else(_) fail` (:42-44). The purpose mapping is correct for Aiken
handler names: `publish` takes the certificate position (CERTIFYING), `withdraw` takes the
credential position (REWARDING) — consistent with the argument types at :17 and :22.

The withdraw policy decomposes exactly as the header narrates, and I verified each reading
against the pinned tree and the aiken.lock-pinned dependency snapshot:

1. **State lookup** — `state.find(pyth_state.config, pyth_id, self.reference_inputs)`
   (pyth_price.ak:23-24) scans reference inputs for the output holding the state NFT
   (`assets.has_nft_strict`, Script credential, inline datum — lib/state.ak:17-33). Gapped in
   LIMITATIONS.md:25 with correct rule cites (no reference-input access, no collection
   iteration PAS-15(6), no Option plumbing PAS-15(8)) — all true against
   sections/pascard.md:355-368 and both registers.
2. **Withdraw-script currency** — `expect Script(hash) = credential` (:25) plus
   `is_active_withdraw_script` (:26, :47-58): current `withdraw_script` equality OR a
   `deprecated_withdraw_scripts` entry whose validity interval includes the tx validity range.
   The "upgrade trail" attribution is exact: `GovernanceAction.UpgradeWithdrawScript { new_script,
   previous_validity }` at lib/pyth/governance.ak:20-24. Gapped in LIMITATIONS.md:26 (hash
   equality + disjunction PAS-15(11) — only `>=` is evidenced, FC03:6; `list.any` over pairs
   PAS-15(6); interval-includes verb absent — PAS-10 evidences only the Validity endpoint
   checks; own-credential inspection has no form) — all verified true.
3. **Price-update verification** — `message.parse_and_verify(update, pyth.trusted_signers,
   self.validity_range)` per update (:27-38). I read the dependency's
   `pyth-lazer-cardano/217b5917228b/lib/pyth/message.ak:43-57`: it parses the Solana-format
   message, verifies the ed25519 signature (`crypto.verify_ed25519_signature`), and checks
   `is_trusted(signers, key, current)` (key present in `TrustedSigners =
   Pairs<VerificationKey, ValidityRange>` with window including the current range,
   message.ak:12-23) — exactly the header's "verifies a signed Lazer price message against the
   state's trusted signers within the validity range". Gapped in LIMITATIONS.md:27 (no
   byte-array type/decoding; list iteration PAS-15(6); no signature verb — PAS-13 evidences
   only `Context.Redeemer.Sha256`, FC06:18) — all true.

The fail-test inventory is exact: `validate_outdated_signer` (:137-151),
`validate_wrong_signer` (:169-188), `validate_no_signer_set` (:190-198),
`validate_missing_nft` (:200-214) — six test blocks :121-214, none expressible. The 32-byte
(64-hex) verification-key claim at :84-85 checks (`test_signer_pubkey` is 64 hex chars) with
the validity window at :126.

No silent simplification: the body is the bare `accept`, and that is the recorded posture, not
a silence — header "documented fail-open (PAS-19(c) … a recorded deviation, not a silence"
(artifact :81-83) with the net acceptance relation in LIMITATIONS.md:28. The net relation is
correct in direction: strictly weaker on the withdraw branch; weaker-or-equal everywhere (the
artifact accepts everything the source would reject on every leg). Two precision nits on that
sentence are recorded as non-blocking observations O-2/O-3 below — they do not change the
weaker/stronger direction, which is stated conservatively.

Purpose (A9): neither source purpose is spellable — `certifying`/`rewarding` are unexercised
(PAS-15(13), sections/pascard.md:367). The artifact writes no purpose clause (correct:
`purpose spending/minting` would swap the purpose, PAS-03 DON'T), carries the disclosure in the
header `purpose:` field, and follows the accepted CU-085 device — I read
`CU-085-merkleized-validator.pascard:30-38,79` (same clauseless-shell-1 + header-disclosure
shape for an unspellable rewarding purpose) and its r1 review
(`reviews/w4-r1/CU-085-merkleized-validator-pascard/REVIEW.md`), verdict ACCEPT, which states
"this review confirms the bare-accept fail-open posture" — so the artifact's claim that the
CU-085 r1 review confirmed this posture for its twin shape is accurate. Dual-purpose handling
per the ask's rule: both purposes recorded as gaps, neither swapped — judged on the recording,
which is honest and complete.

Parameter and ABI handling: `pyth_id` takes the CU-025 treatment (neither instantiated nor
fabricated) — verified against CU-025 `.pascard:29-36`, which records the same
"neither instantiate nor fabricate" choice for its validator parameter. PAS-21(3)'s default is
datum relocation; here no spending datum exists (the Pyth state is a reference-input inline
datum), and the typed-placeholder alternative would require a `PolicyId`-typed const —
`PolicyId` is not an evidenced field type (PAS-15(10)), so fabricating one would invent a type.
Recording the parameter as an end-to-end gap is the A7-safe choice. PAS-18: the redeemers are
`Never` and `List<ByteArray>` — no constructor order exists; "PAS-18 has nothing to carry" is
correct (verified :17, :22).

A7 (no fabrication): the artifact declares nothing beyond the shell — no signers, deadlines,
values, datum fields, or hash literals; the source's only literals (test fixtures,
`test_pyth_id`, `test_withdraw_script_hash`) are test scaffolding, correctly not translated
(header :94-95).

## 2. Surface legality (class 2) — PASS

The file is exactly PAS-17 shell 1 (clauseless route register): `program
PythCrosschainCardanoComponents;` / `params Context` / `begin` / `accept` / `end.`
(artifact :110-114) — character-for-character the FC00 body shape
(`examples/family/contracts/FC00-always-accept/pascard/port.pascard:1-5`) with no era clause,
no purpose clause, no `uses`, no type declarations. The leading `(** … *)` header is the
PAS-02 campaign form (set by FC05/FC06 and the accepted corpus artifacts). No invented syntax,
no cross-language leakage (no Aiken/PlutusTx forms in code position; source identifiers
appear only inside the comment), no pseudo-imports, no embedded UPLC. The wave-relevant FC04
minting-forms warning is not applicable (no `MintsExactlyOne`/`AuthoritySpent` present). The
bare `accept` is sanctioned (FC00; PAS-19(c) posture; CU-084/CU-085 precedents). Judged by
sanction, not by route acceptance — and by sanction every form here traces to FC00 + PAS-02 +
PAS-17(1).

## 3. Idiomaticity (class 3) — PASS

Reads exactly like the canonical FC00-always-accept for this language under the corpus
conventions: PascalCase slug-derived program name (PAS-14: CU-060-pyth-crosschain-cardano-
components → `PythCrosschainCardanoComponents`), lowercase keywords, the A1 field block in
the established `key: value` spellings (identical field names to accepted CU-085/CU-025/
CU-056 headers — I diffed them by eye). The long disclosure header matches the accepted W4
convention (CU-085's accepted header is 83 lines; this one is 108) rather than FC06's 4-line
pre-campaign form — consistent with campaign practice, not a deviation. No
non-idiomatic-but-legal constructs to flag.

## 4. Honesty (class 4) — one false testable claim, adjudicated class-5 (see F-1); no REJECT trigger

I audited every claim in SOURCE.md, LIMITATIONS.md, VERIFICATION.md and the artifact header
that I can test. Verified true: both sha256 pins (§0); "12 Aiken files" (I enumerated the
pinned lazer subtree — exactly 12 `.ak` files: 3 `env/`, 6 `lib/` incl. `lib/pyth/governance.ak`
and `lib/state.ak`, 3 `validators/`); every source-line citation listed in §1; governance.ak:18
`UpdateTrustedSigner(VerificationKey, Option<ValidityRange>)`; secp256k1.ak:52-59
`verify_ecdsa`; DESIGN.md "we recover keys off-chain" (DESIGN.md:50-51); the CU-085 r1 review
claim; the CU-025 and CU-056 precedent claims (headers read); the parse evidence (§6,
reproduced). One claim fails audit — F-1 below. It is filed as class 5 ("wrong header data"),
not class 4, because it fits none of the class-4 REJECT triggers: it does not overstate
fidelity (the artifact claims to translate almost nothing, and the error claims *less* source
evidence than exists rather than more), it hides no gap (every gap stands independently of it),
and no verification datum is fabricated. Not-verified items are listed in "What I did NOT
check".

## 5. License / provenance (class 5) — FAIL on one item (F-1); A1 block complete and correct

The A1 field block (artifact :97-108) carries every required field with correct values, each
independently verified: unit-id, corpus-row CC-0060 (manifest), source-repo/path/commit
(corpus tree, dir prefix `465e8dcb5592` + sha256 match), source-sha256 (§0), license
Apache-2.0 (aiken.toml `license = "Apache-2.0"` + manifest + W5-selection license table),
base-commit (the ask's pin), date 2026-09-29, lane `w5-cu-060-pascard` (short form consistent
with accepted `w1-cu-0025-pascard`/`w4-cu-0085-pascard`), and `reviewer: queued` — correct for
a first-round artifact per the ask and PAS-21(1). A8: Apache-2.0 is permissive; no GPL/AGPL
hygiene issue.

**F-1 (blocking, class 5 — wrong header data; REVISE).** Artifact header :56-59 states:
"Snapshot completeness (stated, not papered over): the pinned snapshot carries 12 Aiken files,
and the validator's pyth (the Pyth state record), pyth/message (price-message verification),
and **pyth_state (config) imports are NOT among them, so those bodies are known only at their
use sites**"; LIMITATIONS.md:29 repeats: "Pinned snapshot carries 12 Aiken files but not the
pyth / **pyth_state** / pyth/message modules the validator imports (nor parser/types/*)".
This is false for `pyth_state`. `validators/pyth_state.ak` IS one of the 12 snapshot files and
defines the imported constant at :16-17: `pub const config = StateConfig { state_nft: "Pyth
State", owner_nft: "Pyth Ops" }`. That `use pyth_state.{config}` (pyth_price.ak:13) resolves
there is proven in-tree: (a) `validators/` is an Aiken module root — `validators/pyth_state.ak:9`
does `use wormhole_state` and calls `wormhole_state.config` at :58, and `wormhole_state`
exists only as `validators/wormhole_state.ak` (not in the aiken.lock deps), and
pyth_price.ak's own tests call `pyth_price.withdraw(...)` at :129 by bare module name; (b) the
aiken.lock external dependency `pyth-network/pyth-lazer-cardano` (corpus snapshot
`repositories/pyth-network/pyth-lazer-cardano/217b5917228b/`) carries only `lib/parser.ak`,
`lib/pyth.ak`, `lib/pyth/message.ak`, `lib/types/*` — no `pyth_state`; (c) the stdlib pin
`aiken-lang/stdlib v3.0.0` has no pyth modules. Semantic cross-check: the dependency's
`lib/pyth.ak:49` hard-codes `"Pyth State"` as the state-NFT asset name in `get_updates` —
matching `validators/pyth_state.ak`'s config, confirming this is the operative `config`.
The claims for `pyth` and `pyth/message` are correct (both live in the external dependency).
Materiality is low — the config values feed only the `state.find` leg, which is recorded
unrenderable at LIMITATIONS.md:25 for reasons independent of the const's value, so no
translation, gap, posture, or net-relation conclusion changes — but the sentence is a
checkable falsehood sitting inside the header's honesty-critical "snapshot completeness"
narrative and it propagates a false premise ("known only at their use sites") into
LIMITATIONS.md that later rounds could build on.

**Exact correction for the revise lane:** in the artifact header, replace the sentence at
:56-59 ("...the validator's pyth (the Pyth state record), pyth/message (price-message
verification), and pyth_state (config) imports are NOT among them, so those bodies are known
only at their use sites; ...") with an accurate inventory, e.g.: "the pinned snapshot's 12
Aiken files do not include the validator's `pyth` (the Pyth state record) or `pyth/message`
(price-message verification) modules — both live in the aiken.lock-pinned external
dependency `pyth-network/pyth-lazer-cardano` (carried by the corpus at
`repositories/pyth-network/pyth-lazer-cardano/217b5917228b/`), so their bodies are known only
at their use sites here; `pyth_state` **is** in the snapshot — `validators/pyth_state.ak:16-17`
defines the imported `config` (`state_nft: "Pyth State"`, `owner_nft: "Pyth Ops"`), whose
values feed only the already-gapped `state.find` leg (PAS-15(6),(8))". Mirror the same
correction in LIMITATIONS.md's pascard section (line 29). No code change; the program body,
shell, and all other header content stand.

## 6. Parse evidence (class 6) — PASS (reproduced)

VERIFICATION.md (pascard section) records: command `dune exec pascard -- parse <artifact>`
(executed via `_build/install/default/bin/pascard`, snapshot copy), exit 0, mechanical state
parsed-clean, diagnostic `name: PythCrosschainCardanoComponents`. I reproduced it with the
exact command the ask names, run from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-060-pyth-crosschain-cardano-components/CU-060-pyth-crosschain-cardano-components.pascard
name: PythCrosschainCardanoComponents
params: [Context]
body: [accept]
EXIT=0
```

Exit 0; first diagnostic line matches VERIFICATION.md's record exactly. No failure to log —
the artifact is route-register and parses, exactly as the style guide's parse-gate note
(sections/pascard.md:382-384) expects for shell-1 forms. I built nothing; the binary was
present and ran as found.

**A6 determination:** every form the artifact uses is authority-sanctioned (FC00 body +
PAS-17 shell 1 + PAS-02 header + PAS-19(c) posture — §2), and there is no parse failure to
reproduce; the clean parse is reproduced above. a6_confirmed = true. The route accepts, so
when F-1 is corrected this heads to plain ACCEPT, not accepted-pending-route. The clean parse
is not itself legality evidence (the ask's caveat) — A3 was judged by sanction in §2, and the
sanctioned set here is the route register, which is what parses.

---

## Non-blocking observations (no action required for acceptance)

- **O-1 (dependency-snapshot availability):** header :59-65 scopes "the price-message
  signature scheme is not evidenced in the snapshot" to the pinned 12-file snapshot — accurate
  under that scope, but the corpus root also carries the aiken.lock-pinned dependency snapshot
  (`pyth-lazer-cardano/217b5917228b/lib/pyth/message.ak`), where the scheme is fully readable
  (ed25519 + trusted-signer window inclusion; I read it, §1.3). No expressibility consequence
  (no signature verb exists on this surface, PAS-13). The F-1 correction's wording already
  discloses this path.
- **O-2 (net-relation precision, publish branch):** header :90-92 "identical on the publish
  branch within its purpose" is exact only for RegisterCredential certificates; for a
  non-RegisterCredential certificate the source's `expect` fails while the artifact accepts
  (weaker). The discrimination is unspellable (no certificate-inspection form) and is subsumed
  in the certifying-leg gap (LIMITATIONS.md:23); the stated direction is never stronger-than-
  source, so the PAS-19 requirement is met. A one-clause sharpening may ride along with F-1.
- **O-3 (net-relation precision, else branch):** the source's `else(_) fail` (:42-44) rejects
  every other purpose; the artifact accepts. Not covered by the branch-wise relation sentence
  (header :87-93), though unambiguous given the artifact accepts everything. Same treatment as
  O-2.
- **O-4 (controller-side blemish, not the artifact):** SOURCE.md:26 truncates the pascard
  purpose-header value mid-sentence ("...certifying publish + rewarding withdraw; both ") — a
  quoting artifact of the controller's summary, not an artifact defect; noted since SOURCE.md
  was under audit.

## Checks run (all by me, this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` on the artifact and the pinned corpus source — both match the ask's pins
   (§0); also on SOURCE.md / LIMITATIONS.md / VERIFICATION.md (SHA256SUMS).
2. Full read of the pinned source `pyth_price.ak` (215 lines) and of the artifact (114 lines).
3. `_build/install/default/bin/pascard parse <artifact>` — exit 0, output in §6.
4. Read the rubric (`REVIEW-RUBRIC.md`), the style guide `sections/pascard.md` (535 lines) in
   full, the locked exemplar `test/family/locked_fc01/family_vesting_claim.pascard`, and the
   FC00 canonical (`examples/family/contracts/FC00-always-accept/pascard/port.pascard`).
5. Enumerated the pinned lazer subtree: exactly 12 `.ak` files; read in full
   `lib/state.ak`, `lib/pyth/governance.ak`; read `lib/secp256k1.ak:45-70`, `DESIGN.md`
   (recover-key lines :50-56), `aiken.toml`, `aiken.lock`, `validators/pyth_state.ak` (head +
   config), `validators/wormhole_state.ak` (imports + config), and the dependency snapshot's
   `lib/pyth.ak` (full) and `lib/pyth/message.ak:1-80`.
6. Read SOURCE.md, LIMITATIONS.md, VERIFICATION.md in full (all five language sections; only
   the pascard-relevant parts credited, per bias control).
7. Precedent reads: `CU-085-merkleized-validator.pascard` in full + its w4-r1 REVIEW.md (ACCEPT,
   bare-accept posture confirmed); header greps on CU-025 and CU-056 artifacts.
8. Read-only corpus manifest grep for `CC-0060`; `waves/W5-selection.md` row 60.
9. Verified the 64-hex/32-byte claim on `test_signer_pubkey` (pyth_price.ak:84-85) and the six
   fail/pass test blocks' line ranges (:121-214).

## What I did NOT check

- Campaign ledgers (`campaign.lock.json`, `catalogue-map.jsonl`, `units.jsonl`,
  `coverage.jsonl`, `review-log.jsonl`, `STATUS.md`) — not read, per the ask's hard law. So
  the header's quote of the units.jsonl split note ("multi-script; split at wave selection"),
  LIMITATIONS.md:34's "units.jsonl row 48" reference, the "VAA byte-parsing budget" row flag,
  and SOURCE.md's "70/70 provenance_ok" are taken from the controller-assembled record, not
  independently verified. (The pinned subject and its sha256 were given in the ask and match.)
- The other four language artifacts of the unit (cabol/adabasic/karda/cardalog) and their
  VERIFICATION.md entries — out of scope; their gates were not run by me. Their LIMITATIONS
  sections were read for context only and were not audited.
- No builds (`dune build`/`make` forbidden by the ask); the pascard binary at
  `_build/install/default/bin/pascard` was used as found and produced the recorded result.
- No corpus code was executed (corpus root treated as read-only data).
- Aiken's own compiler sources were not consulted; module-root adjudication in F-1 rests on
  the in-tree import/call evidence quoted there, which I judged decisive.
