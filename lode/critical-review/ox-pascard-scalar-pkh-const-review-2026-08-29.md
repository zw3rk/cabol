# PasCard scalar `PaymentKeyHash` constants — GPT-5.6-sol xhigh review

**Date:** 2026-08-29  
**Reviewer:** fresh read-only GPT-5.6-sol xhigh agent
**Reviewed worktree:** `cabol-pascard-ox-scalar-const`  
**Reviewed range:** `966dc018c..c8854989e`  
**Verdict:** **REJECT**

The response below is preserved verbatim. The repair requirements are frozen
in `lode/language-family/m8/WO-OX-PASCARD-SCALAR-PKH-CONST.md`.

---

REJECT.

Material blockers:

- HIGH — FC05 does not support scalar constants in active `PaymentKeyHash` operands. Resolution decodes the constant correctly at [surface_resolve.ml:848](/Users/angerman/Projects/zw3rk/cabol-pascard-ox-scalar-const/src/pascard/surface_resolve.ml:848), but FC05 then applies `valid_identifier` to the 28 decoded bytes at [canonical_v2.ml:504](/Users/angerman/Projects/zw3rk/cabol-pascard-ox-scalar-const/src/pascard/canonical_v2.ml:504) and [canonical_v2.ml:537](/Users/angerman/Projects/zw3rk/cabol-pascard-ox-scalar-const/src/pascard/canonical_v2.ml:537). A canonical Claim/Cancel program using scalar constants for beneficiary and custodian produced `artifacts=None` with `PASC-P5-E019`.

- HIGH — bounded-set member positions do not resolve scalar names. [surface_resolve.ml:877](/Users/angerman/Projects/zw3rk/cabol-pascard-ox-scalar-const/src/pascard/surface_resolve.ml:877) copies every bare `Payment_key_hash_literal` directly into the set. It does not call `find_pkh_constant`, unlike predicate operands at [surface_resolve.ml:981](/Users/angerman/Projects/zw3rk/cabol-pascard-ox-scalar-const/src/pascard/surface_resolve.ml:981). A direct probe showed that `set(ben)` and `set("<ben’s 56-hex value>")` both compile but produce different UPLC. The first still means the teaching bytes `"ben"`.

- MEDIUM — the typed core loses the required reference/use span. `Bytes_lit` contains only a string at [pascore.ml:230](/Users/angerman/Projects/zw3rk/cabol-pascard-ox-scalar-const/src/pascard/pascore.ml:230), and resolution returns only decoded bytes. Provenance and source-map collection therefore retain only the enclosing predicate span at [canonical_v2.ml:696](/Users/angerman/Projects/zw3rk/cabol-pascard-ox-scalar-const/src/pascard/canonical_v2.ml:696). FC01 lowering also maps the signer site to the whole predicate at [canonical_v2.ml:1016](/Users/angerman/Projects/zw3rk/cabol-pascard-ox-scalar-const/src/pascard/canonical_v2.ml:1016).

- MEDIUM — related declaration evidence is discarded from public diagnostics. The resolver attaches it at [surface_resolve.ml:914](/Users/angerman/Projects/zw3rk/cabol-pascard-ox-scalar-const/src/pascard/surface_resolve.ml:914), but [canonical_v2.ml:176](/Users/angerman/Projects/zw3rk/cabol-pascard-ox-scalar-const/src/pascard/canonical_v2.ml:176) converts only code, message, and primary span. The backend supports `notes` at [diagnostic.ml:26](/Users/angerman/Projects/zw3rk/cabol-pascard-ox-scalar-const/src/backend/diagnostic.ml:26). Probe result: surface `related=Some`, public diagnostic `notes=[]`.

The committed tests miss these failures. Their value, rename, and behavior checks use only the one-signer teaching route at [test_scalar_pkh_const.ml:34](/Users/angerman/Projects/zw3rk/cabol-pascard-ox-scalar-const/test/pascard/test_scalar_pkh_const.ml:34), which dispatches through [canonical_v2.ml:919](/Users/angerman/Projects/zw3rk/cabol-pascard-ox-scalar-const/src/pascard/canonical_v2.ml:919). The diagnostic helper checks only code and primary line at [test_scalar_pkh_const.ml:90](/Users/angerman/Projects/zw3rk/cabol-pascard-ox-scalar-const/test/pascard/test_scalar_pkh_const.ml:90). The unused-constant test does not pin the route stamp or malformed-context behavior, and its map assertion allows `None = None`.

Verification:

- `timeout 300 nix develop -c dune exec test/pascard/test_scalar_pkh_const.exe -- -runner sequential` — 18/18 OK.
- Requested `test_contract_context_fc00010207.exe` — executable absent on this base.
- `timeout 300 nix develop -c dune exec test/pascard/test_contract_context_fc0506.exe -- -runner sequential` — 9/9 OK.
- `timeout 1200 nix develop -c make test-pascard` — exit 0.
- `timeout 600 nix develop -c make test-family-portfolio` — 27/27 OK.
- `git diff --check 966dc018c..c8854989e` — clean.
- ACL — all changed files are under `src/pascard` or `test/pascard`.
- Both commits are trailer-free; worktree is clean.

Residual: undeclared bare names still compile as teaching bytes, as explicitly approval-gated.

---

The post-repair review will be appended after the repair branch is clean and
the full required gates have completed.

---

## Post-repair review of `966dc018c..099370c02`

**Reviewer:** fresh read-only GPT-5.6-sol xhigh agent
**Verdict:** **REJECT**

The response below is preserved verbatim.

---

REJECT

Findings:

- MEDIUM — exact `PaymentKeyHash` use spans are still discarded at operand-specific source-map sites.

  - FC01 drops the beneficiary span at [canonical_v2.ml:253](/Users/angerman/Projects/zw3rk/cabol-pascard-ox-scalar-const/src/pascard/canonical_v2.ml:253) and maps `paid.filter` to the whole predicate at [canonical_v2.ml:1021](/Users/angerman/Projects/zw3rk/cabol-pascard-ox-scalar-const/src/pascard/canonical_v2.ml:1021).
  - FC05 drops the beneficiary span at [canonical_v2.ml:514](/Users/angerman/Projects/zw3rk/cabol-pascard-ox-scalar-const/src/pascard/canonical_v2.ml:514) and maps `claim.paid.filter` to `claim_paid_span` at [canonical_v2.ml:612](/Users/angerman/Projects/zw3rk/cabol-pascard-ox-scalar-const/src/pascard/canonical_v2.ml:612).
  - The updated tests explicitly pin the wrong whole-predicate location at [test_recovery_vault_v2.ml:394](/Users/angerman/Projects/zw3rk/cabol-pascard-ox-scalar-const/test/pascard/test_recovery_vault_v2.ml:394) and [test_threshold_v2.ml:594](/Users/angerman/Projects/zw3rk/cabol-pascard-ox-scalar-const/test/pascard/test_threshold_v2.ml:594).
  - Direct FC05 map probe produced:
    `claim.signer -> 9:33`, `claim.paid.loop -> 11:5`, `claim.paid.filter -> 11:5`, `cancel.signer -> 15:33`.
    The loop location is legitimate. The beneficiary token is at `11:43`, so the filter site is not.

- MEDIUM — `set(ben)` loses its exact member-reference span in the typed core and source map.

  - `set_value.elements` remains `string list` at [pascore.ml:213](/Users/angerman/Projects/zw3rk/cabol-pascard-ox-scalar-const/src/pascard/pascore.ml:213).
  - `resolve_set_member` returns only decoded strings at [surface_resolve.ml:873](/Users/angerman/Projects/zw3rk/cabol-pascard-ox-scalar-const/src/pascard/surface_resolve.ml:873).
  - FC03 maps membership to the whole constant declaration at [canonical_v2.ml:991](/Users/angerman/Projects/zw3rk/cabol-pascard-ox-scalar-const/src/pascard/canonical_v2.ml:991).
  - Direct probe produced `signatories -> 7:3` and `membership -> 5:1`; the `ben` member reference is at `5:40`. The first is a legitimate whole-clause loop site. The second violates the required exact use span.

- LOW — required negative regression coverage is incomplete. Tests at [test_scalar_pkh_const.ml:312](/Users/angerman/Projects/zw3rk/cabol-pascard-ox-scalar-const/test/pascard/test_scalar_pkh_const.ml:312) cover unsupported declared types, not `PaymentKeyHash` initialized with an integer or Boolean. There is also no committed extra-token test. Direct probes confirmed current behavior is correctly located: integer → `PASC-P5-E005`, Boolean → `PASC-P5-E010`, extra token → `PASC-P5-E010`.

Confirmed working:

- FC05 Claim, beneficiary payment, and Cancel use decoded 28-byte constants correctly. Direct runtime probe: `claim_ok=true`, wrong signer/beneficiary both `false`, `cancel_ok=true`, wrong custodian `false`.
- `acceptable_pkh_operand` correctly admits decoded 28-byte values while retaining the approved `valid_identifier` teaching residual.
- `set(ben)` and quoted hex have equal typed values, UPLC, and behavior.
- Scalar/set duplicate detection reports the second declaration and relates the first in both declaration orders. Parameter collisions retain related spans.
- Quoted pretty round-trip, one-nibble sensitivity, rename invariance, unused-constant route/mode/artifact/map/runtime/malformed-context behavior, and residual unknown-name characterization pass.
- No family-source migration, ACL breach, attribution trailer, or dirty-tree change.

Verification:

- `timeout 300 nix develop -c dune exec test/pascard/test_scalar_pkh_const.exe -- -runner sequential` — 23/23 OK.
- FC00/01/02/07 executable check — absent from `test/pascard/dune`.
- `timeout 300 nix develop -c dune exec test/pascard/test_contract_context_fc0506.exe -- -runner sequential` — 9/9 OK.
- `timeout 1200 nix develop -c make test-pascard` — exit 0.
- `timeout 600 nix develop -c make test-family-portfolio` — 27/27 OK.
- `git diff --check 966dc018c..099370c02` — exit 0.
- `git status --porcelain=v1` — empty.
- ACL check over `966dc018c..099370c02` — all 13 changed files are under `src/pascard` or `test/pascard`.
- Trailer scan across all four commits — no matches.

---

## Final exact-span repair review of `099370c02..0a1554534`

**Reviewer:** fresh read-only GPT-5.6-sol xhigh agent
**Verdict:** **REJECT**

The response below is preserved verbatim.

---

REJECT.

Findings:

- HIGH — decoded `PaymentKeyHash` bytes are normalized with identifier case-folding. [`key`](/Users/angerman/Projects/zw3rk/cabol-pascard-ox-scalar-const/src/pascard/surface_resolve.ml:23) is `String.lowercase_ascii`, and [`normalize`](/Users/angerman/Projects/zw3rk/cabol-pascard-ox-scalar-const/src/pascard/surface_resolve.ml:833) applies it to decoded member bytes. A direct `set(upper, lower)` probe with distinct 28-byte hashes starting with `0x41` and `0x61` collapsed them to one member and failed with:
  `PASC-P5-E009` at `8:75`.
  Thus distinct scalar PKHs can silently alias in a supported authorization set. Use exact byte equality for decoded PKHs; reserve case-folding for nominal identifiers.

- MEDIUM — “first member” is not sufficient for FC03 source mapping. [`canonical_v2.ml:997`](/Users/angerman/Projects/zw3rk/cabol-pascard-ox-scalar-const/src/pascard/canonical_v2.ml:997) discards all retained member spans except the head before calling the single-site fragment API. FC03 explicitly supports three members in [`test_threshold_v2.ml:176`](/Users/angerman/Projects/zw3rk/cabol-pascard-ox-scalar-const/test/pascard/test_threshold_v2.ml:176), and the typed test confirms cardinality three at line 359. A direct three-scalar map probe had members at columns 40, 46, and 52. Every generated `fc03.membership` mapping pointed to column 40; none pointed to columns 46 or 52. The typed IR preserves each span, but lowering drops N−1 spans. The fragment interface or lowering must provide honest per-member mapping, or explicitly use an aggregate set-expression site.

- LOW — the new initializer negatives do not pin exact locations as required. [`assert_located_refusal`](/Users/angerman/Projects/zw3rk/cabol-pascard-ox-scalar-const/test/pascard/test_scalar_pkh_const.ml:94) checks only code and start line. It does not check columns, end positions, or messages. Current behavior is correctly located:
  - integer: `PASC-P5-E005`, `3:29`
  - Boolean: `PASC-P5-E010`, `3:29`
  - extra token: `PASC-P5-E010`, `3:88`

Confirmed working:

- FC01 `paid.filter` and FC05 `claim.paid.filter` use the beneficiary token span. Loop, projection, sum, threshold, and overflow retain whole-clause spans.
- Single scalar, quoted scalar, and `set(ben)` values decode to the intended 28 bytes. `set(ben)` and quoted hex have equal artifacts and runtime behavior.
- Correct/wrong signer and beneficiary paths reject or accept as intended outside the multi-member alias defect.
- Duplicate scalar/set declarations report the second declaration and relate the first in both orders. Parameter collisions retain `2:8-2:15` related evidence.
- Pretty round-trip, idempotence, rename invariance, one-nibble sensitivity, unused-constant invariance, malformed-context behavior, and approval-gated bare teaching names pass.
- FC05 pin is genuine: fingerprint `a1eeaf891eba4b7f5a488bfae46c07a9`, pretty `221841`, compact `100935`, map `40357`. UPLC/fingerprint did not drift; only intended map bytes changed.
- Public PasCore API changes are consistently adapted across PasCard. No ACL breach, attribution trailer, or dirty worktree.

Verification:

- `timeout 300 nix develop -c dune exec test/pascard/test_scalar_pkh_const.exe -- -runner sequential` — 27/27 OK.
- `test_contract_context_fc00010207.exe` — absent from `test/pascard/dune`.
- `timeout 300 nix develop -c dune exec test/pascard/test_contract_context_fc0506.exe -- -runner sequential` — 9/9 OK.
- `timeout 300 nix develop -c dune exec test/pascard/test_threshold_v2.exe -- -runner sequential` — 17/17 OK.
- `timeout 300 nix develop -c dune exec test/pascard/test_recovery_vault_v2.exe -- -runner sequential` — 22/22 OK.
- `timeout 1200 nix develop -c make test-pascard` — exit 0.
- `timeout 600 nix develop -c make test-family-portfolio` — 27/27 OK.
- `git diff --check 099370c02..0a1554534` and full-range check — exit 0.
- ACL and trailer scans — clean.
- `git status --porcelain=v1` — empty.

---

## Aggregate-map repair review of `966dc018c..7b009c4c1`

**Reviewer:** fresh read-only GPT-5.6-sol xhigh agent
**Verdict:** **REJECT**

The response below is preserved verbatim.

---

REJECT.

Material blockers:

- HIGH — `7b009c4c1` introduces an unapproved source-breaking public API change. [`Surface_ast.Set_members`](/Users/angerman/Projects/zw3rk/cabol-pascard-ox-scalar-const/src/pascard/surface_ast.mli:173) changed from `expr list` to `expr list * span`. Existing constructor calls and patterns no longer compile. `Surface_ast` belongs to the public `cabol.pascard` library at [`dune:9`](/Users/angerman/Projects/zw3rk/cabol-pascard-ox-scalar-const/src/pascard/dune:9), and `Canonical_v2.parse` exposes it at [`pascard.mli:18`](/Users/angerman/Projects/zw3rk/cabol-pascard-ox-scalar-const/src/pascard/pascard.mli:18). The work order authorizes an additive scalar binding, not this breaking surface-AST change. Project rules require explicit user approval for breaking changes.

  A non-breaking design exists: keep `Set_members of expr list`. Have the bridge retain the exact `set(...)` span in private parse metadata, then pass that sidecar through a new additive resolver entry point into `Pascore.set_value.span`. Keep the existing public bridge/resolver functions unchanged.

- MEDIUM — the latest history does not provide a valid RED for the chosen aggregate-map contract. `e1efcc7d4` asserted one `fc03.membership` site at every member token. `7b009c4c1`, labeled GREEN, rewrote that failing test to expect one aggregate `set(...)` site. Aggregate semantics are permitted by the work order and match the production lowering at [`canonical_v2.ml:997`](/Users/angerman/Projects/zw3rk/cabol-pascard-ox-scalar-const/src/pascard/canonical_v2.ml:997), but changing the contract test inside GREEN loses the red→green proof. A separate test-only corrected RED was required. It should expect the aggregate site while still failing against `0a1554534`.

- MEDIUM — the revised aggregate-map regression is weak and still makes false per-member claims. At [`test_scalar_pkh_const.ml:708`](/Users/angerman/Projects/zw3rk/cabol-pascard-ox-scalar-const/test/pascard/test_scalar_pkh_const.ml:708), the test first proves `set_expr_span.column < first.column`. Its later “must not collapse” assertion at [line 715](/Users/angerman/Projects/zw3rk/cabol-pascard-ox-scalar-const/test/pascard/test_scalar_pkh_const.ml:715) requires those columns to be equal inside a conjunction, so it passes regardless of whether a first-member mapping also exists. The function and suite names still say “maps all member tokens” at [line 618](/Users/angerman/Projects/zw3rk/cabol-pascard-ox-scalar-const/test/pascard/test_scalar_pkh_const.ml:618) and [line 1094](/Users/angerman/Projects/zw3rk/cabol-pascard-ox-scalar-const/test/pascard/test_scalar_pkh_const.ml:1094). The one-member test has the same stale “maps member token” name at [line 970](/Users/angerman/Projects/zw3rk/cabol-pascard-ox-scalar-const/test/pascard/test_scalar_pkh_const.ml:970).

  Smallest test repair: decode all mappings with the FC03 membership stable name and assert that their original-site set is exactly the aggregate `set(...)` start for both one- and three-member programs. Explicitly assert that no declaration or member-token column appears. Rename the tests accordingly.

Confirmed correct:

- Distinct `0x41`/`0x61` PKHs survive scalar and set typing and authorize only exact signer bytes.
- One- and three-member FC03 lowering currently uses one honest aggregate site in production.
- Exact negative codes, full spans, stable messages, no artifacts, formatter round-trip, rename/source sensitivity, FC01/FC05 beneficiary pins, and FC05 retained identity remain correct.
- Mixed-case, hyphenated, underscore-prefixed, and hex-looking constant-name probes compiled; a case-only duplicate failed with `PASC-P5-E001` and the related declaration span.
- The latest ordinary FC03 change is map-only: the lowering changes only the site span. Exact-byte normalization changes UPLC only for configurations previously collapsed by case-folding. FC05 remains pinned at fingerprint `a1eeaf891eba4b7f5a488bfae46c07a9`, pretty `221841`, compact `100935`, map `40357`.

Verification:

- Focused scalar: 29/29.
- FC05/06: 9/9.
- Threshold: 17/17.
- Recovery vault: 22/22.
- `timeout 1200 nix develop -c make test-pascard`: exit 0.
- `timeout 600 nix develop -c make test-family-portfolio`: 27/27.
- FC00/01/02/07 executable: absent.
- Full/latest `git diff --check`, ACL, trailer scan, and worktree cleanliness: clean.

---

## Final compatibility-repair review of `966dc018c..07ef3fe0f`

**Reviewer:** fresh read-only GPT-5.6-sol xhigh agent
**Verdict:** **APPROVE**

The response below is preserved verbatim.

---

APPROVE

No blocking findings.

Reviewed range: `b2c6ec6ca2d0a47cd985f0abc296e07f9bd8a423..07ef3fe0fda128a3adab6c072580e4dea583956e`.

The actual lane/controller dispatch base is `966dc018ca59874aeca24a17d93ad6c71dbbda55`, which is also the merge-base with current `master` (`4c769021dbfa2df3b83f9513af6e2894288028b8`). The requested lower floor includes three already-landed controller commits before the ten PasCard lane commits.

Key evidence:

- Public source compatibility is restored. [`Surface_ast.Set_members`](/Users/angerman/Projects/zw3rk/cabol-pascard-ox-scalar-const/src/pascard/surface_ast.mli:173) is exactly `Set_members of expr list`. `Surface_ast` is part of public `cabol.pascard` at [`src/pascard/dune:9`](/Users/angerman/Projects/zw3rk/cabol-pascard-ox-scalar-const/src/pascard/dune:9), and parsed public results expose it at [`pascard.mli:16`](/Users/angerman/Projects/zw3rk/cabol-pascard-ox-scalar-const/src/pascard/pascard.mli:16).

- Existing APIs remain unchanged. `of_string` and `of_v2_string` remain at [`surface_bridge.mli:16`](/Users/angerman/Projects/zw3rk/cabol-pascard-ox-scalar-const/src/pascard/surface_bridge.mli:16) and [`surface_bridge.mli:23`](/Users/angerman/Projects/zw3rk/cabol-pascard-ox-scalar-const/src/pascard/surface_bridge.mli:23). `resolve` and `resolve_v2` remain at [`surface_resolve.mli:3`](/Users/angerman/Projects/zw3rk/cabol-pascard-ox-scalar-const/src/pascard/surface_resolve.mli:3). The bridged result and span-aware resolver are additive at [`surface_bridge.mli:26`](/Users/angerman/Projects/zw3rk/cabol-pascard-ox-scalar-const/src/pascard/surface_bridge.mli:26) and [`surface_resolve.mli:10`](/Users/angerman/Projects/zw3rk/cabol-pascard-ox-scalar-const/src/pascard/surface_resolve.mli:10).

- There is no hidden global span state. The parser constructs the exact span from the `set` token through `)` at [`surface_bridge.ml:440`](/Users/angerman/Projects/zw3rk/cabol-pascard-ox-scalar-const/src/pascard/surface_bridge.ml:440). Each `of_v2_bridged` call accumulates its own local sidecar at [`surface_bridge.ml:577`](/Users/angerman/Projects/zw3rk/cabol-pascard-ox-scalar-const/src/pascard/surface_bridge.ml:577). `Canonical_v2.parse` passes that result directly to the additive resolver at [`canonical_v2.ml:24`](/Users/angerman/Projects/zw3rk/cabol-pascard-ox-scalar-const/src/pascard/canonical_v2.ml:24). The resolver stores it in `Pascore.set_value.span` at [`surface_resolve.ml:922`](/Users/angerman/Projects/zw3rk/cabol-pascard-ox-scalar-const/src/pascard/surface_resolve.ml:922), and FC03 lowering uses that aggregate site at [`canonical_v2.ml:1000`](/Users/angerman/Projects/zw3rk/cabol-pascard-ox-scalar-const/src/pascard/canonical_v2.ml:1000).

- The corrected map helper is non-vacuous. It first collects every matching stable-name mapping without a source filter at [`test_scalar_pkh_const.ml:619`](/Users/angerman/Projects/zw3rk/cabol-pascard-ox-scalar-const/test/pascard/test_scalar_pkh_const.ml:619), then requires nonempty exact filename provenance and an exact singleton aggregate-site set at [`test_scalar_pkh_const.ml:638`](/Users/angerman/Projects/zw3rk/cabol-pascard-ox-scalar-const/test/pascard/test_scalar_pkh_const.ml:638). It separately rejects all member-token and declaration sites at lines 665–678. Both three-member and one-member cases call this helper at [`test_scalar_pkh_const.ml:680`](/Users/angerman/Projects/zw3rk/cabol-pascard-ox-scalar-const/test/pascard/test_scalar_pkh_const.ml:680) and [`test_scalar_pkh_const.ml:991`](/Users/angerman/Projects/zw3rk/cabol-pascard-ox-scalar-const/test/pascard/test_scalar_pkh_const.ml:991).

- Decoded PKHs remain opaque bytes. Deduplication compares exact decoded values at [`surface_resolve.ml:833`](/Users/angerman/Projects/zw3rk/cabol-pascard-ox-scalar-const/src/pascard/surface_resolve.ml:833). The regression checks scalar and set cardinality, exact first bytes `0x41`/`0x61`, and both scalar and FC03 runtime behavior at [`test_scalar_pkh_const.ml:474`](/Users/angerman/Projects/zw3rk/cabol-pascard-ox-scalar-const/test/pascard/test_scalar_pkh_const.ml:474).

- Negative paths suppress artifacts and pin diagnostics. The exact helper checks no artifact, no success stamp, code, stable message, and full start/end coordinates at [`test_scalar_pkh_const.ml:119`](/Users/angerman/Projects/zw3rk/cabol-pascard-ox-scalar-const/test/pascard/test_scalar_pkh_const.ml:119). Integer, Boolean, and extra-token initializers are pinned at lines 430–472. Duplicate declarations retain the complete related declaration note at [`test_scalar_pkh_const.ml:907`](/Users/angerman/Projects/zw3rk/cabol-pascard-ox-scalar-const/test/pascard/test_scalar_pkh_const.ml:907).

- FC01/FC05 source and identity pins remain intact. FC01 signer and paid-filter sites use their operand tokens at [`test_threshold_v2.ml:576`](/Users/angerman/Projects/zw3rk/cabol-pascard-ox-scalar-const/test/pascard/test_threshold_v2.ml:576). FC05 enforces signer/paid-beneficiary value identity at [`canonical_v2.ml:505`](/Users/angerman/Projects/zw3rk/cabol-pascard-ox-scalar-const/src/pascard/canonical_v2.ml:505), uses the beneficiary token for `paid.filter` at [`canonical_v2.ml:619`](/Users/angerman/Projects/zw3rk/cabol-pascard-ox-scalar-const/src/pascard/canonical_v2.ml:619), and retains exact fingerprint/size/map pins at [`test_recovery_vault_v2.ml:285`](/Users/angerman/Projects/zw3rk/cabol-pascard-ox-scalar-const/test/pascard/test_recovery_vault_v2.ml:285).

RED/GREEN proof:

- Corrected RED command:

  `git archive 40792dd3a | tar -x -C "$review_tmp"` followed by
  `timeout 600 nix develop "$review_tmp" -c dune build --root "$review_tmp" test/pascard/test_set_members_source_compat.exe`

  Outcome: exit `1`, with:

  `Error: The constructor "S.Set_members" expects 2 argument(s), but is applied here to 1 argument(s)`

  at `test_set_members_source_compat.ml:22`.

- GREEN command:

  `timeout 300 nix develop -c dune exec test/pascard/test_set_members_source_compat.exe`

  Outcome: exit `0`; 1 test, OK.

- The external installed client was also genuine: after `timeout 1200 nix develop -c dune build @install`, I copied the compatibility client to `/tmp`, compiled it with `ocamlfind ocamlopt` against only `_build/install/default/lib/cabol/pascard`, and ran it. Outcome: exit `0`; 1 test, OK. The only warnings were a harmless temporary filename/module-name warning and duplicate `digestif.cmi` search-path warning.

Other exact gates:

- `timeout 600 nix develop -c dune exec test/pascard/test_scalar_pkh_const.exe` — exit `0`; 29 tests, OK.
- `timeout 600 nix develop -c dune exec test/pascard/test_threshold_v2.exe` — exit `0`; 17 tests, OK.
- `timeout 600 nix develop -c dune exec test/pascard/test_recovery_vault_v2.exe` — exit `0`; 22 tests, OK.
- `timeout 1200 nix develop -c make test-pascard` — exit `0`; full PasCard gate passed.
- `timeout 600 nix develop -c make test-family-portfolio` — exit `0`; 27 tests, OK.
- `timeout 600 nix develop -c make test-family-native-identity` — exit `0`; 4 tests, including PasCard FC03/FC05, OK.
- `timeout 1200 nix develop -c dune build @install` — exit `0`.

An initial attempt to run three focused Dune executables concurrently caused ordinary `_build/.lock` exits. I did not count those as product results; all were rerun sequentially and passed.

Commit and ACL hygiene:

- Worktree remained clean: `## family/pascard-ox-scalar-const`.
- All ten commits after the actual lane base modify only `src/pascard` or `test/pascard`.
- `git diff --check 966dc018ca..07ef3fe0f` passed.
- Full-range and lane commit-message scans found no attribution trailers.
- `git diff --check b2c6ec6ca..07ef3fe0f` reports Markdown trailing spaces in two controller work orders from the three pre-lane commits. Those commits are already on controller `master`; they are not part of the PasCard lane delta and do not block this integration.

Residual risks are nonblocking:

- The compatibility route `of_v2_string` followed by `resolve_v2` intentionally falls back to the declaration span because the old API cannot carry private aggregate metadata. Public compiler semantics use the additive bridged route and retain the exact `set(...)` span.
- The private sidecar is keyed by normalized declaration name. Duplicate or case-colliding declarations fail before artifacts, so an artifact-producing program has an unambiguous association.
- Current controller `master` has advanced beyond the dispatch base. Integration should rerun the same gates after merge, but I found no semantic or ACL defect in this reviewed lane range.

Validated repair invariant: keep `Set_members of expr list` public; keep exact aggregate `set(...)` provenance in per-parse metadata; pass it only through additive APIs into the typed set value; never replace it with global state or a guessed source search.

---

## Controller adjudication after the full-language audit

The focused approval is not the final integration verdict. The later
four-language GPT-5.6-sol xhigh audit compared the candidate to the actual
dispatch base and found a separate installed-source compatibility break:

- `966dc018c:src/pascard/surface_ast.mli` exposes
  `v2_const_decl.elements : expr list`;
- integrated `2c7c50816:src/pascard/surface_ast.mli` replaces that field with
  `init : v2_const_init`;
- the approved `Set_members` client tests a constructor introduced during the
  same lane, so it does not protect the pre-lane record API.

This finding is verified against the two revisions and is material. It does
not invalidate the scalar PKH semantics, exact byte behavior, maps, or gate
results. It means the slice remains open until the original public record
shape is restored through a non-breaking internal representation. The repair
requirements are frozen in
`lode/language-family/m8/WO-OX-PASCARD-SCALAR-PKH-CONST.md`.

---

## Final full-audit repair review of `8885d16b6..d85adc1dd`

**Reviewer:** fresh read-only GPT-5.6-sol xhigh agent
**Integrated merge:** `df2ee09a3`
**Verdict:** **APPROVE**

The response below is preserved verbatim.

---

APPROVE

No blocking findings in `8885d16b6..d85adc1dd` or its merge at `df2ee09a3`.

Key review results:

- Public API matches `966dc018c`: `v2_const_decl.elements : expr list` is restored exactly. Only additive public declarations remain at [surface_ast.mli](/Users/angerman/Projects/zw3rk/cabol/src/pascard/surface_ast.mli:175).
- Scalar and set syntax are classified during parsing. Forward named set declarations are validated against the final set table at [surface_bridge.ml](/Users/angerman/Projects/zw3rk/cabol/src/pascard/surface_bridge.ml:385).
- Action and unknown named types return exact `PASC-P5-E004`; they never reach `SURFACE_OK`.
- The explicit `set_expr_spans` sidecar preserves aggregate `set(...)` provenance without global state.
- Formatter selection uses the final declared set table at [canonical_v2.ml](/Users/angerman/Projects/zw3rk/cabol/src/pascard/canonical_v2.ml:108).
- Oversized authority indices stop before `Z.to_int`, return the located diagnostic, and produce no artifacts at [surface_resolve.ml](/Users/angerman/Projects/zw3rk/cabol/src/pascard/surface_resolve.ml:1147).
- The integrated FE patch has the same stable patch ID as the reviewed lane: `1f664cb664bbfd0865c99618a8dd0693c47abf28`.
- ACL, whitespace, trailers, and lane cleanliness are clean.

TDD history was reproduced independently:

- `db2a747eb`: missing `elements` fails to compile; positive and negative overflow cases raise the pinned `Z.Overflow` failures.
- `ee226210b`: API 2/2, installed client 1/1, overflow 6/6 pass.
- `2280a759c`: `Set_members` is unbound; action and unknown named-set tests fail 2/2 as intended.
- `336f82ac8`: compatibility 1/1, installed clients 2/2, named-set refusal 2/2 pass.
- `860f6107b`: forward set case fails 1/3 with premature `PASC-P5-E004`.
- `d85adc1dd`: forward-declaration suite passes 3/3.

Current-master gates:

- `dune build @install`: pass.
- API/install/classification/forward/overflow/scalar suites: 2/2, 1/1, 2/2, 2/2, 3/3, 6/6, 29/29.
- FC05/06: 9/9.
- Threshold v2: 17/17.
- Family portfolio: 27/27.
- Native identity: 4/4.
- `git diff --check`: pass.

`make test-pascard` still reports the known FC05 source-map size pin: expected `40357`, actual `40202`. I reproduced the identical failure at lane base `8885d16b6`; this repair did not introduce it.
