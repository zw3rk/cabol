# REVIEW — Wave 4 wire (`purpose` typed, `cabol.kernel` dep)

**Reviewer:** adversarial pass against `WIRE-KERNEL-PLAN.md` (D13) + live HEAD.
**Scope:** the *intended* Wave 4 first-PR — (1) type `Backend_input.purpose`
as `Script_context.purpose option`, (2) add `cabol.kernel` to
`src/backend/dune`, (3) migrate string call sites. Risks for **Class A**
(the CABOL product path: driver, batch, LSP, blaster/theorems), call-site
inventory, and test gaps.

**Verdict:** the plan is *directionally right* but **ships against a stale
HEAD** — its headline "Step 0 prerequisite" is already done and already
tested — and it **ignores a dual-ADT variant-order swap** that is the one
real hazard in this migration. Both are fixable before the PR opens; neither
is currently called out.

---

## 1. The plan is stale: `purpose_of_string` already exists *and is tested*

`WIRE-KERNEL-PLAN.md` §1, §4-Step0 and `D13.log:10` both state the inverse
parser is **missing** and is a blocking prerequisite:

> Blocker found: the string→purpose inverse doesn't exist
> (`purpose_of_string` is missing; only `purpose_to_string` is there)

This was true when D13 was written; it is **false at HEAD**:

- `src/kernel/script_context.ml:44` — `purpose_of_string` implemented
  (case-insensitive: `"spending"`, `"SPENDING"`, `"Spending"` all resolve).
- `src/kernel/script_context.mli:87` — in the interface, with the
  roundtrip law documented.
- `test/kernel/test_kernel.ml:530` — `test_script_context_purpose_of_string`,
  *including* the case-insensitivity cases (`"MINTING"`, `"ReWaRdInG"`) and
  the negative cases (`""`, `"not-a-purpose"`, and crucially `"spend"`/`"mint"`
  → `None`, which guards against the CIP-57 alias trap — see §3).
- Registered in the suite at `test_kernel.ml:990`.

**Impact on Wave 4:** "Step 0 — prerequisite (kernel side, tiny)" is a no-op.
The real first diff is just `dune` + the field type + call-site migration.
Whoever executes the brief should **not** add `purpose_of_string` again.
Re-landing it (copy-paste from the plan) would be a duplicate-definition
compile error. **Action:** strike Step 0 from the brief before handing it
out; note the inverse shipped already.

---

## 2. The real hazard: two parallel purpose ADTs with swapped variant order

This is the issue the plan does not mention and which cannot be caught by
the compiler. There are **two independent six-variant ADTs** for the same
six Conway purposes:

| type | module | variant order (positions 0–5) |
|---|---|---|
| `Ast.script_purpose` | `cabol.common` (`src/common/ast.ml:461`) | Spending, Minting, **Certifying, Rewarding**, Voting, Proposing |
| `Script_context.purpose` | `cabol.kernel` (`src/kernel/script_context.ml:8`) | Spending, Minting, **Rewarding, Certifying**, Voting, Proposing |

Positions 2 and 3 are **swapped**. The OCaml type system treats these as
unrelated types (different declarations, no sharing constraint), so:

- **No compiler help.** `match (p : Ast.script_purpose) with Certifying -> …`
  will not warn when ported to `match (p : Script_context.purpose) with
  Certifying -> …`, even though "Certifying" now occupies the *Rewarding*
  branch's old position. Pattern matching is by constructor *name*, so a
  verbatim port is semantically safe **only if names are kept**; the danger
  is anyone who ports by *position* or ordinal (e.g. a `Hashtbl` keyed by
  `Obj.extension_slot` / polymorphic compare, or a commented "2nd variant"
  assumption). The blaster path in particular is ordinal-heavy.
- **There is no bridge function.** `grep` shows **no**
  `Ast.script_purpose → Script_context.purpose` (or inverse) converter
  anywhere in `src/`. `script_context.mli:38` only *documents* that the two
  name the same six purposes. So Class A code that today holds an
  `Ast.script_purpose` (the parsed `PROGRAM-ID … SPENDING` value, at
  `prog.identification.node.script_purpose`) **cannot** hand it to the new
  typed `Backend_input.purpose` field without a hand-written six-arm match.
- **The CABOL driver doesn't even try today** — see §4: every site hardcodes
  `purpose = None`.

**Why this matters for Class A specifically.** The blaster/theorem path
(`src/blaster_gen.ml`) is the most ordinal- and purpose-sensitive code in
the tree: `predicate_required_purpose`, `validate_theorem_purposes`,
`validate_theorem_predicate_purposes`, the per-purpose transparent guards
(`transparent_singleton_spending_input_guard`, …). None of these touch
`Backend_input.t` today (confirmed: `grep Backend_input src/blaster_gen.ml
src/cps/transform.ml` is empty), so the Wave 4 PR is **not** load-bearing
for the blaster. The hazard arrives the moment a *later* slice wires the
parsed purpose through to the backend or to a kernel slice — that is the
point at which the swapped order bites. Flagging now so the bridge is added
**once, correctly**, rather than rediscovered per-slice.

**Recommended mitigations (for the brief, not this PR):**
1. Add a single canonical bridge in `cabol.kernel`:
   `val purpose_of_ast : Ast.script_purpose -> Script_context.purpose`
   (and inverse), implemented by a six-arm name-mapped match — never by
   ordinal. Unit-test it with all six purposes.
2. Assert the variant orders agree at the boundary, or document the swap
   in a comment block at both declaration sites so a future reader does not
   "fix" one to match the other and silently flip Certifying↔Rewarding.
3. Prefer `Script_context.script_info_tag` (the wire tag) over any ordinal
   whenever a purpose is compared or indexed — the wire tag is the
   invariant the kernel already owns and tests.

---

## 3. CIP-57 alias trap (lowercase short forms) — guarded, but only in the kernel

`src/common/cip57.ml:222` prints purposes as `"spend"` / `"mint"` /
`"publish"` / `"withdraw"` / `"vote"` / `"propose"` — the CIP-57 enum.
`Script_context.purpose_to_string` prints the long forms
`"Spending"` / `"Minting"` / …. These are **different strings for the same
purpose**.

The good news: `purpose_of_string` is case-insensitive on the **long** form
only, and explicitly returns `None` for `"spend"` / `"mint"` — and that
exact assertion is tested (`test_kernel.ml:556-558`). So a CIP-57 short-form
string flowing into the new typed field via the legacy-string bridge would
yield `None`, not a silent misclassification. **This is correct behaviour
and is covered.**

The residual gap: there is no test asserting that *no* caller currently
feeds a CIP-57 short form into `Backend_input.purpose`. Today none can
(every site is `None`), but once the typed field lands and a CLI/JSON path
starts parsing a purpose string, the short-form → `None` → dropped-silently
path needs a **diagnostic**, not a silent `None`. The plan's §4-Step3 says
"with a diagnostic" in passing but does not specify the diagnostic code or
where it is emitted. **Action:** specify the diagnostic (e.g. a `BE-E0xx`
"unknown script purpose" `Error`) at the migration site, and add a
golden/integration test that a `"spend"` input is rejected with that code.

---

## 4. Call sites to update — complete inventory

Every `Backend_input.t` literal in the tree, with what the typed migration
demands:

| File:line | Today | Migration |
|---|---|---|
| `src/cabol.ml:313` | `purpose = None` | **Should be typed from the parsed AST.** The CABOL driver has the real purpose — `prog.identification.node.script_purpose` is read elsewhere (e.g. `src/cps/transform.ml:5490`). Passing `None` defeats the whole point of typing the field. Needs the §2 bridge. |
| `src/batch_compile.ml:110` | `purpose = None` | Same as above — batch path also has the parsed `program` in scope (`build_source_map_locs ~program`). Should thread the AST purpose, not stay `None`. |
| `src/lsp/compile_helper.ml:794` | `purpose = None` | Same — LSP has `cps_prog` but not obviously the original `Ast` purpose in this scope; may need threading. Lower priority (LSP preview only). |
| `test/backend/test_backend.ml:33` | `make_input ?(purpose = None)` | Helper default becomes `Script_context.purpose option`; the `?purpose` parameter type changes. No test currently passes `~purpose:(Some _)`, so no existing call breaks — but see §5. |

**Critical observation:** the plan's §4-Step3 says "each is a one-line
change" and implies migrating `Some "spending"` literals. **There are no
`Some "spending"` literals.** Every site is `None`. So Step 3 as written is
vacuous at HEAD — there is nothing to migrate to the typed form unless the
brief *also* decides to stop passing `None` and start threading the real
purpose. That is a separate, larger decision (it changes what metadata
flows to the backend, and eventually what the kernel can cross-check), and
the brief should say so explicitly rather than presenting it as a
mechanical string→ADT swap.

**The only mandatory code change for "type the field + add the dep" is:**
- `src/backend/dune`: `+ cabol.kernel`
- `src/backend/backend_input.{mli,ml}`: `string option` →
  `Cabol_kernel.Script_context.purpose option`, plus the type must be
  spelled with the `Cabol_kernel` qualifier (the backend does not `open
  Cabol_kernel`). Note `backend_input.ml:25` has the *implementation* copy
  of the field too — both must change or it won't compile.
- The four call sites above are all `None`, which is already well-typed
  under the new field type — **zero edit required** at the sites for the
  minimal wire.

So the "minimal first PR" is genuinely a 3-file diff (`dune`, `.mli`,
`.ml`), and the call-site migration is an *optional follow-on* that the
plan conflates with the wire.

---

## 5. Test gaps

1. **No test exercises a non-`None` purpose through `compile_from_cps`.**
   `grep '~purpose:' test/` is empty. The typed field will land with **zero
   coverage of the non-`None` path**. Since `compile.ml` never reads
   `purpose` (confirmed: `grep -n purpose src/backend/compile.ml` is empty),
   this is currently unobservable — but it means the typed field is, at
   HEAD, pure dead metadata. A test should construct a `Backend_input.t`
   with `purpose = Some Script_context.Spending` and assert the outcome is
   unchanged, so the field is at least *spelled correctly* through one
   compile. Without it, a typo in the type (e.g. qualifying against the
   wrong module) could slip past CI.

2. **No test guards the dual-ADT swap (§2).** There is no test anywhere
   asserting that `Ast.script_purpose` and `Script_context.purpose` agree
   on the meaning of "Certifying" vs "Rewarding" *across types*, because
   there is no bridge to exercise. This is the gap most likely to cause a
   silent on-chain misclassification later. Add it when the bridge lands.

3. **The `purpose_of_string` roundtrip is well-tested** in
   `test/kernel/test_kernel.ml` — including the CIP-57-short-form `None`
   cases. No gap there; this is the one part of the plan that is already
   done *and* covered. The brief should not re-task it.

4. **No integration test asserts the `cabol.kernel` dependency actually
   links from the backend.** Today the kernel is a zero-consumer leaf
   (confirmed against D13's own claim; `grep 'Kernel\.\|cabol_kernel'
   src/` outside `src/kernel/` is empty). Adding it to `src/backend/dune`
   makes it live, but if the first PR only adds the dep and changes the
   field *type* without ever *constructing* a non-`None` value, a stale
   `.merlin`/link error could hide until the next consumer. The
   `compile_from_cps`-with-`Some` test from gap (1) doubles as the link
   smoke test.

---

## 6. Summary of recommended brief corrections

Before handing Wave 4 to an implementer:

- **Strike Step 0.** `purpose_of_string` shipped; it is tested. Re-adding
  it is a compile error.
- **Add the dual-ADT swap as an explicit risk** and scope a single
  name-mapped bridge (`purpose_of_ast` / inverse) with a six-purpose unit
  test. Do not let this be rediscovered slice-by-slice.
- **Re-scope Step 3 honestly.** There are no `Some "spending"` literals to
  migrate; every site is `None`. The minimal wire is `dune` + `.mli` + `.ml`
  (and `backend_input.ml:25`, the impl-side field). Threading the *real*
  parsed purpose through `cabol.ml` / `batch_compile.ml` is a **separate,
  larger** decision and should be its own follow-up, not bundled as "one-line
  changes."
- **Add one test** that builds `Backend_input.t` with
  `purpose = Some Script_context.Spending` and compiles, to cover the
  non-`None` path and link the kernel from the backend.
- **Specify the rejection diagnostic** for unknown/short-form purpose
  strings at whatever site eventually parses a string, so the
  short-form → `None` path is not silent.

The wire itself (type the field, add the dep) is sound and low-risk; the
bulk of the risk is in the *follow-on* slices the plan runs together with
it. Separate them and the first PR is genuinely tiny and safe.
