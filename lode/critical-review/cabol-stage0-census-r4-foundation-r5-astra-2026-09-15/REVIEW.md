**REJECT — CABOL R4 foundation snapshot R5.** The denominator and tooling corrections pass. The resolver still emits incorrect or incomplete provenance for valid OCaml.

1. **P1 — Successful resolution can identify the wrong declaration.** [scope_driver.ml:74](/tmp/cabol-baseline-r4-foundation-r5-astra-hard-fix/scope_driver.ml:74) resolves constructor and label names through a single lexical map. OCaml can instead select their declarations from the expected type.

   Independent Typedtree probes found:

   | Valid source | Resolver declaration | Compiler declaration |
   |---|---|---|
   | `type a = A of int`<br>`type b = A of string`<br>`let result = (A 1 : a)` | Second `A`, span `[27,38]` | First `A`, span `[9,17]` |
   | `type a = {v:int}`<br>`type b = {v:string}`<br>`let result = ({v=1} : a)` | Second `v`, span `[27,35]` | First `v`, span `[10,15]` |
   | `type t = int`<br>`module M = struct type nonrec t = t end` | RHS `t` links to itself, `[31,48]` | RHS `t` links to outer declaration, `[0,12]` |

   **Both resolver and compiler exit 0 in all three cases.** The final type check therefore does not validate the emitted declaration links. The `Pstr_type` branch also ignores its recursion flag.

   [analyzer.py:69](/tmp/cabol-baseline-r4-foundation-r5-astra-hard-fix/analyzer.py:69) compares only source-origin **value** uses. It cannot detect these constructor, label or type errors. Extend the independent identity checks to every namespace the resolver claims to resolve.

2. **P2 — Qualified-name spans can point at different source bytes.** [scope_driver.ml:83](/tmp/cabol-baseline-r4-foundation-r5-astra-hard-fix/scope_driver.ml:83) calculates qualifier spans from flattened-name lengths. The identifier-expression branch supplies the enclosing expression location.

   These compiler-valid sources both return resolver exit 0:

   - In `let result = (M.x)`, the emitted module `M` span is `[43,44]`, whose source byte is **`(`**.
   - In `let result = A . B . x`, the emitted `A.B` span is `[65,68]`, whose bytes are **`A .`**. It excludes `B`.

   Preserve physical identifier and qualifier locations, including intervening whitespace. Range checks alone cannot prove an exact span.

3. **P2 — Unsupported analysis is still silently omitted or reported as a source error.** The structure/type branches omit relevant fields without emitting blockers.

   Independent examples:

   ```ocaml
   type u = int
   type 'a t = 'a constraint 'a = u
   let result = (1 : int t)
   ```

   Resolver and compiler both exit 0, but the resolver emits no use for the constraint’s `u` at `[44,45]`. Typedtree links it to `[0,12]`.

   Both `1 [@@foo];;` and an attributed module binding also exit 0 without any unsupported-attribute blocker. Other attribute locations explicitly block, so this is inconsistent.

   Conversely:

   ```ocaml
   module S = String
   let result = S.length ""
   ```

   compiles successfully but produces resolver exit 1 with `no-visible-declaration`: the external alias loses its member view. Resolve this supported alias form correctly, or identify the analysis limitation with a structured blocker.

The following corrections **are verified**:

- Independent Git reconstruction reproduced **4,896 tracked**, **3,096 outside `lode`**, **512 CABOL**, **14 copybooks**, **736 `.ml`**, and **248 `.mli`** paths.
- Exact denominator sets remain **740 owned**, **714 shared**, **1,454 union**, and **102 archive** paths.
- All **526 obligations** have distinct correct row/host/evidence references, required fields, empty occurrence lists and open semantic status.
- The checker reconstructs Git independently of the producer. Audited requests read the frozen checker and **3,104 permitted source blobs**, excluding protected ledger/preflight paths.
- All **38 original R3 mutations** are unchanged and rejected with their intended diagnostics. Independent replay also rejected all 38 between passing positive controls.
- Batch validation leaves the reconstructed reference unchanged. Candidate data cannot select the source pin or membership checker. Scalar `make check` still validates its explicit candidate.
- All **32 exact original scope sources plus 19 controls** pass their supplied typing and value-identity checks.
- Original and relocated packages work, including a directory with spaces, absent/empty settings, explicit valid `REPO`/`PIN`/`INPUT`/`OUT`, and rejected invalid paths, pins and candidates.
- All eight incomplete semantic targets still return **2**.
- Timers are default-off. Raw profile sums match the reports: classification consumed **101.583s** before; total checker-process time fell from **115.532s** to **5.864s** after sharing the pinned reconstruction. The original 38 mutation assertions remain, with additional bracketing positive controls.

Commands and results:

```text
timeout --kill-after=5s 150 make -j1 foundation-test INPUT=REVIEW_DIR/original inventory.json
```

Executed with the `INPUT=…` argument properly quoted: **exit 0, 33.95s**; **984/984** hosts parsed using OCaml **5.3.0**.

```text
timeout --kill-after=5s 150 python3 -B SNAPSHOT/test_tooling.py
```

**Exit 0**. Original `make check`: **6.13s**. Relocated foundation: **33.52s**. Negative configuration and incomplete gates returned their required nonzero statuses.

```text
timeout --kill-after=5s 150 python3 -B REVIEW_DIR/independent_denominators.py
timeout --kill-after=5s 150 python3 -B REVIEW_DIR/additional_scope.py
```

Both **exit 0**; the latter retains the independently reproduced defects above. Compiler builds used 20-second limits; follow-up fixture probes used 5-second limits.

Verified hashes:

```text
Manifest:
ca0c1bd60f0ca5a04ad1c16e650da9413917f7338a8a94caebe099b29b4387e7

Source commit:
e6827f7ef3aca40b685f08f7de10c36af280540e

Accepted checker commit:
4165d737020635cc9ba6d8843b897ef8ef87382a

Accepted checker SHA-256:
5fa1ea5d3ee41ad59476d4df40b50020d5d5a05ea1474accf603481c5867b99d

Inventory SHA-256:
aaf1fd2f20ec0d07c76c36a36e9f476afd5335ddd279fcda7e30d07c90d9556f

Scope driver SHA-256:
3aa58f91f2b8d0aeb4eb2ce93db8a1fc57e116cd38199819cd7b78f3a3819763
```

All **42 manifest-listed files** remain unchanged, with no generated additions. Independent evidence is retained in [the review directory](/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/cabol-r4-r5-independent-review-gkaiwto4); relocation logs are in [the replay directory](/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/cabol-r4-r5-replays-omr22sli).

This review covers only the bounded foundation. Full R4 semantic provenance and Stage 0 remain unqualified. No repository/snapshot changes, protected-ledger reads, candidate publication, push or deployment occurred.
