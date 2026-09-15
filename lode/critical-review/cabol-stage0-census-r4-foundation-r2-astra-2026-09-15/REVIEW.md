**REJECT — corrected denominator/compiler-libs foundation.** The frozen inventory is accurate, but its checker and scoped resolver remain unreliable.

1. **P1 — The denominator checker accepts false evidence.** [denominator_check.py:4](/tmp/cabol-baseline-r4-denominator-foundation-r2-925020/denominator_check.py:4) never reconstructs the source inventory from Git. Its only Git read fetches the shared checker.

   In-memory mutations produced these results:

   | Mutation | Result |
   |---|---|
   | Replace one Git path with an invented path; sort and recompute digest | **Accepted** |
   | Replace one archive path coherently in both archive and Git indexes | **Accepted** |
   | Delete every archive path | **Accepted** |
   | Delete every open obligation | **Accepted** |
   | Duplicate all obligation IDs | **Accepted** |
   | Invent obligation row, host, and evidence identities | **Accepted** |
   | Remove required obligation fields | **Accepted** |
   | Falsify reported counts or supplied owned/shared digest fields | **Accepted** |

   False source/checker pins, checker hash, union count, and coherently replaced owned membership were rejected. Thus fixed owned/shared membership digests provide protection, but the broader independent-checking claim is false.

   With mutable checker dispatch replaced by the frozen reviewed checker, [test_denominators.py:3](/tmp/cabol-baseline-r4-denominator-foundation-r2-925020/test_denominators.py:3) also printed `PASS` for the invented Git path, deleted archive list, and deleted obligations.

2. **P1 — Make still ignores the candidate and crosses the snapshot boundary.** [Makefile:15](/tmp/cabol-baseline-r4-denominator-foundation-r2-925020/Makefile:15) checks that `CANDIDATE` exists, then runs:

   ```text
   python3 test_denominators.py
   ```

   The candidate is never passed. Moreover, even with an explicit frozen input, the test dispatches:

   ```text
   python3 /tmp/cabol-baseline-r4-work/denominator_check.py SNAPSHOT/inventory.json
   ```

   This was captured before executing the mutable tool. [verify.py:3](/tmp/cabol-baseline-r4-denominator-foundation-r2-925020/verify.py:3) also ignores explicit `REPO` and `PIN`, although `inventory.py` now honors them.

3. **P1 — The actual compiler-libs resolver still gives incorrect scope results.** [scope_driver.ml:13](/tmp/cabol-baseline-r4-denominator-foundation-r2-925020/scope_driver.ml:13) leaks local bindings; line 16 shares bindings between function cases and skips guards; line 22 omits top-level declarations and `Pstr_eval`.

   A byte-identical scratch copy was compiled and tested against OCaml’s own typing:

   | Source | Resolver | OCaml |
   |---|---|---|
   | `let result = let x = x in x` | Rejects | Rejects |
   | `let result = let f x = x in f 1` | Accepts | Accepts |
   | `let result = (let y = 1 in y), y` | **Accepts** | Rejects escaping `y` |
   | `let x = 1` followed by `let result = x` | **Rejects** | Accepts |
   | `missing;;` | **Accepts** | Rejects |
   | `let f = function x -> x \| _ -> x` | **Accepts** | Rejects escaping `x` |
   | `let f x = function y -> x` | **Rejects** | Accepts |

   Additional probes found skipped guards, optional defaults, and local-module bodies, plus missed tuple-pattern binders.

   The supplied parameter fixture parses as `Pstr_eval`, which the resolver ignores. The supplied “nested escape” fixture contains no escaping use. Consequently, all supplied fixtures still print `PASS`.

4. **P2 — Exact binding addresses are absent.** [scope_driver.ml:9](/tmp/cabol-baseline-r4-denominator-foundation-r2-925020/scope_driver.ml:9) stores names mapped to `()`. Successful resolutions produce no declaration links. Diagnostics contain only an unresolved name and start offset—not complete spans, host identities, structural paths, or resolved declaration addresses. The shadowing fixture cannot establish which declaration its use resolves to.

The prior discovery and inventory defects are repaired:

- Actual `inventory.py` discovery requested **3,104 pinned blobs**, excluding protected paths before reading them. Intercepted file reads found **zero checkout reads**.
- Independent Git reconstruction exactly matched all four frozen path lists.
- Counts reproduced: **4,896** tracked; **3,096** outside `lode`; **512 `.cabol`**, **14 `.cpy`**, **736 `.ml`**, **248 `.mli`**.
- Owned: **740 = 526 sources/copybooks + 214 consumers**.
- Shared: **714 = 545 artifacts + 169 consumers**.
- Disjoint union: **1,454**. Archives: **102 = 92 + 10**.
- The frozen document contains **526 distinct obligation IDs and row IDs**, with the previously missing fields present.
- Every unimplemented Make gate now exits **2**, including `freeze`.

Verified hashes:

```text
SHA256SUMS:
abb38983d615bd0823faa6e3b69ed3c8bc1348810732558a674459522ac531c0

Source path index:
c73a00137a396fba13945b8aea7a6ca868b544972f4b05d36b47db356f65b4b2

Owned paths:
7b41939532d3dd14aab36e14646b267066f2c663b79ea7493d09837baa7b4551

Shared paths:
fc801183935f580860ad3a5cab7871f8b1cceae641ead7aa3c15e4fa6997920d

Archive paths:
d01ac546ebd6c5bd4506699662b28f2f5444298f1e468c3b5a92bb7ae0014510

Frozen shared checker:
5fa1ea5d3ee41ad59476d4df40b50020d5d5a05ea1474accf603481c5867b99d
```

Commands and bounds included:

```text
python3 -B SNAPSHOT/verify.py
```

**120-second process-group bound; exit 0:** `{"ocaml_paths":984,"parsed":984,"compiler":"5.3.0"}`.

```text
ocamlfind ocamlc -package compiler-libs.common -linkpkg SCRATCH/scope_driver.ml -o SCRATCH/scope
SCRATCH/scope SCRATCH/fixture.ml
ocamlc -stop-after typing SCRATCH/fixture.ml
```

Compilation bound **20 seconds**; each fixture command bound **5 seconds**.

```text
make --no-print-directory -C SNAPSHOT TARGET
make --no-print-directory -C SNAPSHOT -n check CANDIDATE=SCRATCH/candidate.json
shasum -a 256 -c SHA256SUMS
```

Each Make invocation had a **10-second bound**. All ten snapshot hashes matched before and after review.

No repository or snapshot edits, protected-ledger/preflight reads, heavyweight builds, or candidate publication occurred. `census.py` remains negative evidence only.
