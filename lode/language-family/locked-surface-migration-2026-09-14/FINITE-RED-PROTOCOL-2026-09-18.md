# Finite red protocol — 2026-09-18

**Authority.** Controller instruction after the P22–P24 / A45–A47 / K31–K32
reject mill. This supersedes the P25 / A48 / K33 launch order in
`STAGE0-TEST-ARCHITECTURE-RESET-2026-09-18.md` and the Luna-author dispatch
block in `STAGE0-RED-CONTRACT-WORK-ORDERS-2026-09-18.md`.

**Stop condition.** A red is finite when a closed leaf table, measured on the
exact immutable base, is the whole contract. A reviewer may reject missing or
wrong table rows. A reviewer may not invent extra leaves.

## Law

1. **One seam, 8–16 leaves.** Pair each authentic positive with its intended
   semantic negative. Historical rejected IDs are provenance, not required
   coverage. Do not swallow a 125-leaf predecessor matrix.
2. **Measure before the work order.** Design Astra runs the exact base
   commands and records exit, stdout, stderr, and artifact hashes. Unmeasured
   expected stdout is an automatic reject, not a later finding.
3. **Astra authors the red.** Luna may copy an already-committed table. Luna
   may not invent oracles, mappings, or fixtures from prose.
4. **Copy the table.** The test asserts the committed rows. Invented stdout,
   placeholder controls, self-generated ID maps, and substituted source bytes
   fail preflight.
5. **Mechanical preflight, then a different Astra review.** No review until
   preflight is green. No green production ACL until that review records
   `ACCEPT` for the exact commit.
6. **Held tests stay held.** Do not apply
   `HELD-TEST-APPROVAL-PACKET-2026-09-18.md` without explicit user approval.
7. **CABOL R19 stays the only accepted Stage 0 pair.** Do not reopen it.

## Forbidden

- P25, A48, K33, or any “complete previous review” design.
- Dispatching Luna onto an unmeasured or unbounded WO.
- Counting setup failure, import error, timeout, missing tool, or empty leaf
  set as semantic red.
- Relabeling another host’s facts as a local result.
- Changing production ACLs, existing test oracles, or held fixtures.

## Leaf table (required design artifact)

Commit this table in the work order. Every cell is filled from a measured
base run. Empty cells mean the design is not done.

| ID | Polarity | Seam | Source path | Source SHA-256 | Command | Exit | Stdout SHA-256 | Stderr SHA-256 | Assertion | Base result |
|----|----------|------|-------------|----------------|---------|------|----------------|----------------|-----------|-------------|
| L01 | + | *named production function* | relative path | 64 hex | exact argv | int | 64 hex | 64 hex | exact field = measured value | `fail-for-defect` / `pass-control` |
| L02 | − | same seam | relative path | 64 hex | exact argv | int | 64 hex | 64 hex | intended semantic reason | `fail-for-defect` / `pass-control` |

Cap: 16 data rows. One header seam name, reused by every row. Attach the raw
command transcripts as retained evidence; do not paraphrase them into the
oracle.

## Preflight (author, before review)

Run in the author worktree against the immutable red commit:

1. Diff ACL is only the allowed Makefile target plus the new test file.
2. `git diff --check` is clean.
3. Registry IDs equal the table IDs, same order, no extras.
4. Every claimed-valid source compiles and runs with the table’s command.
5. Receipt JSON serializes; every leaf has expected, observed, and verdict.
6. No substring `placeholder`, empty mapping, or inferred form list.
7. Focused target is bounded and fails on the exact base for the named defect.

Fail any item → do not call Astra review. Fix the test or return the design.

## Review (fresh Astra, different agent)

Accept only if: the table is closed; preflight is true; positives hit the
named seam; negatives fail for the intended reason; claimed-valid sources
really ran; the base fails for that defect. Otherwise `REJECT` and keep the
production ACL closed. Do not enlarge the table in the reject note. Name the
broken row IDs.

## Next allowed Stage 0 package

At most **one** finite-red design, PasCard first:

- Base: `a8ed8a5e8313ae2452e4574fbc7dab092a62ff4f`
- Seam: real producer vs ownership validator on **one** ordinary
  destructuring pair plus its denied sibling
- Author: Astra; reviewer: a different Astra
- AdaBasic / Karda / CardaLog designs wait until that design commit exists
  and this protocol was followed. They do not start in parallel from the old
  launch order.
