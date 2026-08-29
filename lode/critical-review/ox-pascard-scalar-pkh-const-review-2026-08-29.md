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
