# Fable5 response: bank-09 T0 prefix-emitter architecture

**Date received:** 2026-08-10

**In response to:**
`lode/FABLE5-BANK09-T0-PREFIX-EMITTER-HELP-2026-08-10.md`

> **Editorial archive warning (not part of Fable's response):** This response
> is preserved for reference but is superseded by
> `lode/FABLE5-BANK09-T0-R3-VERIFICATION-2026-08-10.md` and
> `lode/GOAL-PROMPT-BANK09-T0-R3-B-PRIME-2026-08-10.md`. Section 12 is not
> compile-ready and must not be dispatched. In particular, a preserved digest
> is provenance evidence, not a kernel-grade identity; only a future checked
> equality such as the A-prime copy-then-`rfl` theorem is kernel-checked.

The response below is otherwise preserved for later reference as supplied by
the user.

---

Working from the brief plus my 2026-08-09 response — the repo still isn't
attached, so every point that depends on the exact pinned source (the helper
chain between `cabolRunCekStep` and the five nested call sites, the
`mkLambdaFVars` location, `mdata` presence in prepared bodies, available
`IO.FS.Mode` constructors in the pinned toolchain) is marked **[verify]**
rather than asserted. The response follows your §17 structure; §16's fifteen
questions are mapped in section 11.

## 1. Diagnosis

Both Luna candidates failed for the same root cause: **they treated observation
as a transformation to be applied mechanically to the evaluator, instead of
asking where each piece of information is born and choosing the cheapest sound
channel for it.** Attempt 1 built the consumer without a producer. Attempt 2
chose the highest-blast-radius channel for everything at once — pair-returning
every helper, global scope stacks, hand-rolled canonical JSON in Lean — and
then botched each mechanically. The correct observation is that the four kinds
of information have four different natural homes: **worklist events** are born
in the dispatcher loop, which already owns local mutable state (`let mut`) —
they never need to leave it until the run returns; **stop provenance** is born
at producer sites and is erased precisely because `cabolCekAction.done` has no
field for it — so put it *in the type*, where a missed site is a compile error
rather than a silent omission; **nested-run prefixes** are born at exactly five
known call sites — so pair-return at *that one boundary only* and hand the
result upward through a per-invocation `IO.Ref` that exists for nothing else;
and **canonical bytes** are a pure function of structure — so they belong to
the untrusted Python side entirely, with Lean emitting one dumb, unambiguous
raw payload. Once each channel is minimal, the overlay surface shrinks to: one
dispatcher rewrite, one added field on `.done`, one added parameter on the
step/helper chain, one serializer module, and one payload writer. Nothing
global, nothing parsed from logs, nothing pretty-printed.

## 2. Recommended architecture

**Primary: "B′" — a hybrid that is smaller than any of your four variants
alone.**

- Pair-returning (**Variant A**) *only* at the run boundary:
  `cabolRunCekObserved : Nat → Expr → ObsCtx → TermElabM (Expr × CabolPrefix)`,
  used at the root and at the five nested sites. Internal helpers keep their
  return types.
- Invocation-local mutability (**Variant B**) *only* for the two things that
  must cross the step boundary: a `childRuns : IO.Ref (Array CabolPrefix)`
  drained by the dispatcher after every `cabolRunCekStep` call, and a
  `failure : IO.Ref (Option CabolOpFailure)` written by the throwing
  unsupported-fallback site. Both live in an `ObsCtx` allocated fresh inside
  each `cabolRunCekObserved` invocation — no `initialize`, no process-global
  anything, correct under overlapping preparations by construction.
- Producer provenance as a **new field on `cabolCekAction.done`**, not as
  recorded events: `| done (result : Expr) (stop : CabolStopTag)`. Every
  existing `.done`-producing site must then declare its category or the patch
  does not compile. This eliminates the §6 information-erasure trap at the type
  level and means producers need no access to any collector.
- The main event stream and the expression interning table are **plain
  `let mut` locals of the observed dispatcher** — they never escape except in
  the returned `CabolPrefix`.

Ranked alternatives: **B′** > **B** (pure collector threading: works, but
done-provenance via `record` calls is silently omittable — the exact bug class
review keeps catching) > **D** (callback observer: same threading cost as B
with an extra indirection that hides ordering) > **A** (full pair-returning:
attempt 2 demonstrated the blast radius empirically) > **C** (custom monad
transformer over `TermElabM`: maximum diff, awkward with elaborator state,
nothing gained).

## 3. Compile-ready core types and signatures

Lean 4.24, one new module (overlay-inserted into the patch before the
dispatcher). Everything here compiles modulo the marked **[verify]** points.

```lean
namespace CabolPrefixObs
open Lean

abbrev ExprId := Nat

inductive PLevel where
  | zero | succ (l : PLevel) | max (a b : PLevel)
  | imax (a b : PLevel) | param (n : Name)
  deriving BEq, Hashable, Repr

/-- Structural node. Binder names erased (alpha invariance); binderInfo kept
    (it is part of Expr identity). -/
inductive PNode where
  | sort    (l : PLevel)
  | const   (n : Name) (ls : List PLevel)
  | app     (f a : ExprId)
  | lam     (ty body : ExprId) (bi : BinderInfo)
  | forallE (ty body : ExprId) (bi : BinderInfo)
  | letE    (ty val body : ExprId) (nondep : Bool)
  | bvar    (i : Nat)
  | fvarIdx (k : Nat)          -- index into the binder table, NOT an FVarId
  | litNat  (n : Nat)
  | litStr  (s : String)
  | proj    (structName : Name) (idx : Nat) (e : ExprId)
  | mdataNode (e : ExprId)     -- [verify] §5: keep-or-reject decision
  deriving BEq, Hashable, Repr
-- [verify] BinderInfo has BEq in core; if Hashable is missing, a 4-line
-- hand instance over its constructor index suffices.

/-- Producer-declared stop category. Living on `.done` makes omission a
    compile error at every producer site. -/
inductive CabolStopTag where
  | value
  | selectedError  (reason : String)
  | fuelExhausted  (requested : Nat)
  | semanticError  (site : Name)
  | residual (helper : Name) (remaining : Nat)
  deriving BEq, Repr

/-- Structural classification, computed independently of the tag;
    validator cross-checks tag vs shape and rejects mismatches. -/
inductive DoneShape where
  | haltShaped | errorShaped
  | residualApp (helper : Name)
  | other
  deriving BEq, Repr

inductive PEvent where
  | next   (remaining : Nat) (state : ExprId)
  | branch (condition : ExprId)
  | join   (condition onTrue onFalse joined : ExprId)
  | done   (result : ExprId) (tag : CabolStopTag) (shape : DoneShape)
  | nested (index : Nat)
  deriving Repr

structure BinderEntry where
  pos : Nat
  ty  : ExprId
  deriving Repr

structure CabolPrefix where
  requestedFuel : Nat
  binders  : Array BinderEntry
  nodes    : Array PNode
  events   : Array PEvent
  children : Array CabolPrefix
  deriving Repr

/-- Operational failure — never a worklist event, never an artifact. -/
structure CabolOpFailure where
  site    : Name
  message : String
  deriving Repr

/-- The only mutable state that crosses the step boundary. Allocated per
    observed invocation; reachable only through this parameter. -/
structure ObsCtx where
  childRuns : IO.Ref (Array CabolPrefix)
  failure   : IO.Ref (Option CabolOpFailure)

def ObsCtx.new : BaseIO ObsCtx :=
  return { childRuns := ← IO.mkRef #[], failure := ← IO.mkRef none }
```

Modified pinned types and the key signatures (the *only* signature changes in
the overlay):

```lean
inductive cabolCekAction where
  | done   (result : Expr) (stop : CabolPrefixObs.CabolStopTag)
  | next   (remaining : Nat) (state : Expr)
  | branch (condition : Expr) (onTrue onFalse : cabolCekAction)

def cabolSelectedError (tag : CabolStopTag) (_context : Expr) :
    TermElabM cabolCekAction :=
  return .done cabolMkStateError tag

partial def cabolRunCekStep (remaining : Nat) (state : Expr)
    (obs : ObsCtx) : TermElabM cabolCekAction
-- [verify] plus the same added `obs` parameter on each helper between
-- step and the five nested call sites — enumerate that chain in S0.

partial def cabolRunCekObserved (remaining : Nat) (state : Expr)
    (parent : ObsCtx) : TermElabM (Expr × CabolPrefix)

partial def cabolRunCek (remaining : Nat) (state : Expr)
    (obs : ObsCtx) : TermElabM Expr := do
  let (e, child) ← cabolRunCekObserved remaining state obs
  obs.childRuns.modify (·.push child)
  return e
```

Note what this buys: the five nested sites need *no destructuring* (bug 12.1
class impossible), producers need *no collector* (bug 12.3 class impossible),
and forgetting a tag anywhere is a type error (bug class of §6 impossible).

## 4. Worklist and nested-call threading

The observed dispatcher mirrors the pinned one line-for-line, with events and
interning as `let mut` locals:

```lean
partial def cabolRunCekObserved (remaining : Nat) (state : Expr)
    (_parent : ObsCtx) : TermElabM (Expr × CabolPrefix) := do
  let obs ← ObsCtx.new
  let mut ser : SerState := ← SerState.init
  let mut events : Array PEvent := #[]
  let mut children : Array CabolPrefix := #[]
  let mut work : List cabolCekWork := [.run (.next remaining state)]
  let mut results : List Expr := []
  while !work.isEmpty do
    match work with
    | [] => pure ()
    | item :: rest =>
      work := rest
      match item with
      | .run (.done result tag) =>
          let (rid, ser') ← ser.internExpr result
          ser := ser'
          events := events.push (.done rid tag (classifyDone result))
          results := result :: results
      | .run (.next n s) =>
          let (sid, ser') ← ser.internExpr s
          ser := ser'
          events := events.push (.next n sid)
          let action ← cabolRunCekStep n s obs
          let kids ← obs.childRuns.modifyGet (fun a => (a, #[]))
          for k in kids do
            events := events.push (.nested children.size)
            children := children.push k
          work := .run action :: work
      | .run (.branch c t f) =>
          let (cid, ser') ← ser.internExpr c
          ser := ser'
          events := events.push (.branch cid)
          work := .run t :: .run f :: .join c :: work
      | .join c =>
          match results with
          | onFalse :: onTrue :: rem =>
              let joined := cabolMkStateIte c onTrue onFalse
              let (cid, s1) ← ser.internExpr c; ser := s1
              let (tid, s2) ← ser.internExpr onTrue; ser := s2
              let (fid, s3) ← ser.internExpr onFalse; ser := s3
              let (jid, s4) ← ser.internExpr joined; ser := s4
              events := events.push (.join cid tid fid jid)
              results := joined :: rem
          | _ => throwError "specialized CEK worklist join missing results"
  match results with
  | [result] =>
      return (result, { requestedFuel := remaining,
        binders := ser.binderTable, nodes := ser.nodes,
        events, children })
  | _ => throwError "specialized CEK worklist finished with wrong result count"
```

Determinism of nested ordering: `TermElabM` is single-threaded; children are
pushed in execution order and drained after each step, so
`next s; nested c₀; …; nested cₖ` order is exact and replayable. The LIFO
discipline means the validator can replay the entire scheduler from the flat
stream (§11, Q3). The `results` values and `cabolMkStateIte` calls are
byte-for-byte the pinned computation — the product expression cannot change
because observation only *reads* it.

Unsupported fallback: keeps its `throwError`, but first writes
`obs.failure.set (some ⟨`cabolUnsupportedFallback, msg⟩)`. The top-level caller
in `preprocessImp` wraps the root observed call in `try … catch e => (read
failure slot; hand to the runner as a failure receipt; throw e)`. No `.done` is
fabricated; no artifact is written; the in-flight prefix is discarded.

## 5. Binder-safe expression representation

The decisive simplification: **serialize raw `Expr`s structurally, without ever
instantiating binders.** No telescope descent during serialization means the
fvar/bvar confusion that killed attempt 2 cannot arise: fvars can *only* come
from the outer live context (they go through the binder table), and bvars are
*only* internal de Bruijn indices (validated against the traversal depth).

Setup, once per observed invocation: **[verify]** the specializer runs under a
telescope that introduced the `ctx` fvar (and possibly others). At
`SerState.init`, take the exact telescope fvar `Expr`s / `FVarId`s — from the
actual fvar expressions, not from local-declaration types — in telescope
order; build `fvarMap : HashMap FVarId Nat`; serialize each binder's type from
its `LocalDecl` (types may reference earlier binders — table order guarantees
those are already mapped).

Traversal, purely structural with a depth counter:

```lean
partial def SerState.internExpr
    (s : SerState) (e : Expr) (depth : Nat := 0) :
    TermElabM (ExprId × SerState) := do
  match e with
  | .bvar i =>
      if i < depth then s.internNode (.bvar i)
      else throwError "loose bvar in observed expression"
  | .fvar id =>
      match s.fvarMap.get? id with
      | some k => s.internNode (.fvarIdx k)
      | none => throwError "fvar outside binder table"
  | .mvar _ => throwError "metavariable in observed expression"
  | .sort u => s.internNode (.sort (← serLevel u))
  | .const n us => s.internNode (.const n (← us.mapM serLevel))
  | .app f a => -- bottom-up: intern f, intern a, then intern `.app`
      ...
  | .lam _ t b bi => -- t at depth, b at depth+1
      ...
  | .forallE _ t b bi => ...
  | .letE _ t v b nd => -- t/v at depth, b at depth+1
      ...
  | .lit (.natVal n) => s.internNode (.litNat n)
  | .lit (.strVal v) => s.internNode (.litStr v)
  | .proj n i x => ...
  | .mdata _ x => ... -- [verify] keep-or-reject decision
```

`mdata`: stripping is forbidden (it changes identity relative to the installed
value); the two honest options are serializing it (`.mdataNode` plus a sorted
key/value encoding) or rejecting with an explicit unsupported-form failure.
S0 must check whether prepared bank-09 bodies contain `mdata` **[verify]**; if
none appears, ship the reject arm — it fails closed and can be upgraded later.

Types at cutpoints (Q7): call `Meta.inferType` **only for event roots** — the
state at `.next`/`.done`, conditions at `.branch`/`.join` — intern the type into
the same table, and record `rootType : ExprId` on the event's table entry. Type
entries get no `typeOf` of their own: depth-one, guaranteed terminating.

Interning (Q6): bottom-up, so every `PNode`'s children are already canonical
`ExprId`s; the intern map is `HashMap PNode ExprId` where `BEq PNode` is exact
structural equality over node content — the hash is a bucket, and a collision
resolves by full `BEq`, satisfying the collision rule by construction. IDs in
the *raw payload* are encounter-order (fine — the payload is private); Python
assigns content-stable canonical IDs for the published artifact. Optional,
sound, optimization if `.next`-state serialization dominates: a `ptrEq`-keyed
memo cache in front of interning — sound because pointer equality of live Lean
objects *implies* structural equality; it is used only as a cache hit and never
as identity, never in output bytes.

## 6. Declaration identity seam

**[verify]** the snippet implies
`cabolOptimizePrepWithSpecializedCek` returns the already-closed value
(`inferType e` yields the function type fed to `createDefinition`), meaning
`mkLambdaFVars` happens *inside* it. The correct pairing point is therefore
inside that function, at the wrapping site:

1. **Open boundary:** the observed root run returns `(bodyOpen, prefix)` where
   `bodyOpen` mentions the `ctx` fvar (binder index 0 in the table). The
   prefix's final classified `.done` id *is* the id of `bodyOpen` — this ties
   the trace to the returned value with no extra machinery.
2. **Closing:** immediately after
   `let eClosed ← mkLambdaFVars xs bodyOpen` **[verify exact site]**, serialize
   `eClosed` with an *empty* binder table (it must be closed; any fvar now
   rejects). Record the pair `(id(bodyOpen), id(eClosed))` and let the validator
   check the mechanical **abstraction relation**: `eClosed`'s graph equals
   `lam(ty₀, bodyOpen-graph with fvarIdx 0 ↦ bvar(depth))` — a pure structural
   rewrite Python can recheck independently.
3. **Triple comparison, all closed, all in one payload:** serialize
   (a) `eClosed` as returned; (b) `propDecl.definitionVal!.value` just before
   `addDecl`; (c) after `addDecl` succeeds,
   `((← getEnv).find? propName).get!.value!` **[verify accessor names]**.
   Compare pairwise by the serializer's own structural equality and record the
   three root ids plus boolean results. Because all three graphs ship in the
   payload, Python rechecks the comparisons without trusting Lean's comparator,
   and neither side trusts `reprStr`, hashes, or pointers.

The prefix data crosses `withoutModifyingEnv` as an ordinary return value
alongside the five declarations; emission happens only after `addDecl`
succeeds and the installed value is fetched. Additionally, the existing
repr-digest mechanism must be run against the installed body to recheck the
preserved `5b9034…` digest (instrumentation may change the new olean digest —
recorded as new provenance — but must not change this).

## 7. Producer/checker and publication boundary

Yes to your §15 split, with this exact contract:

**Lean emits one private raw payload; Python owns canonicalization and
publication.** Origin binding survives because every field of the payload is
written from *live* values — `propName` from the actual declaration being
installed, fuel from the actual arguments, graphs from the actual `Expr`s in
flight — and because Python is forbidden to add information: it may only
reject, reorder deterministically, and reformat. Any event Python cannot derive
from the payload does not exist.

Raw payload format: length-prefixed S-expressions (netstring atoms:
`N:bytes`, lists `(tag item*)`), written in array-index order — unambiguous
grammar, one-to-one with the `CabolPrefix`/identity/origin structures, no
escaping bugs possible, trivial to parse exactly. Lean writes it to a unique
file opened with `IO.FS.Mode.writeNew` **[verify constructor exists in the
pinned toolchain; if not, uniqueness moves to the runner via `mktemp` and Lean
writes to the provided path]**, then flushes. Lean core has no SHA-256, and it
doesn't need one: bytes are the binding; digests are computed downstream over
exactly those bytes.

Handshake binding raw payload → artifact → receipt:

```text
receipt = { rawPayloadSha256, rawPayloadBytes,
            artifactSha256, artifactBytes,
            installedBodyCanonicalDigest,
            preservedReprDigestRecheck: pass|fail,
            newInstrumentedOleanSha256,
            pins { PlutusCore, Blaster, CardanoLedgerApi, Lean } }
artifact = canonical JSON, embedding rawPayloadSha256 and the full origin block
```

Publication protocol (Python, all in the manager-supplied root, per Q10):
reject absolute/`..`/symlink/dir/pre-existing targets at path check; acquire
exclusivity with `os.open(final + ".lock", O_CREAT|O_EXCL)` after
`lstat`-confirming the final target is absent; write via `mkstemp` in the same
directory; `flush + fsync(file)`; `os.rename(tmp, final)`; `fsync(dir)`; then
the receipt by the same temp/rename protocol, binding the artifact digest.
Acceptance is defined as *receipt present and digest-matching* — so a crash
after artifact rename but before receipt leaves a visibly unaccepted artifact,
an injected post-open failure leaves only a temp file that the failure path
unlinks, and a failure receipt (distinct schema, carrying `CabolOpFailure` and
any partial-digest facts, never zero bytes) is written via the same protocol
without ever touching the final artifact name.

## 8. Minimal synthetic fixture

One overlay-added, test-only Lean fragment (ACL addition — see work order) that
exercises every event kind through the *real* observed dispatcher. To inject a
program without touching bank-09, parameterize the dispatcher over the step
function — a three-line refactor with the production instantiation
`cabolRunCekObserved := cabolRunCekObservedWith cabolRunCekStep`:

```lean
def fixtureStep (obs : ObsCtx) : Nat → Expr → TermElabM cabolCekAction
  | 0, s => cabolSelectedError (.fuelExhausted 6) s
  | n+1, s =>
    match programCounterOf s with
    | 0 => return .next n (mkS 1)
    | 1 => return .branch (mkCond x)
              (.next n (mkS 2)) (.done errS (.selectedError "sel"))
    | 2 => do
        let inner ← cabolRunCek n (mkS 10) obs
        return .next n (useInner inner)
    | 3 => return .done (mkResidualApp n)
              (.residual `fixtureResidual n)
    | _ => return .done haltS .value

run: Meta.withLocalDeclD `x (mkConst ``Nat) fun x => do
  let (e, pfx) ← cabolRunCekObservedWith (fixtureStep ·) fuel
    (mkS 0) ⟨…⟩
  emitRawPayload pfx e …
```

That single run produces: `.next`, one `.branch`/`.join`, one `.nested` child
run, `.selectedError`, `.fuelExhausted`, one `.residual` done, and an
open-binder fvar in the graphs — everything Q11 asked for. The Python validator
must accept its payload, and runtime mutation controls (tampered join order,
dropped child, tag/shape mismatch) must be produced by *fixture variants*, not
by string edits.

## 9. Bounded implementation plan

**S0 — repo verification (read-only, ≤ 0.5 d).** Enumerate: the helper chain
from `cabolRunCekStep` to the five nested sites; every
`.done cabolMkStateError` producer with its intended category; the
`mkLambdaFVars` site; `mdata` occurrence in the preserved body repr;
`BinderInfo` instances; `IO.FS.Mode.writeNew`. Output: a checklist that the
work order references by line. *Stop: if a `.done` producer's category is
genuinely undecidable from source, that's a design question back to you, not
something Luna may guess.*

**S1 — core module compiles (≤ 0.5 d).** Types + serializer + a closed-expr
serializer self-test (`#eval`-style on `id`, a nested lambda, a nat literal, a
proj). Gate: patched module elaborates under
`timeout 120 lake env lean …`. *Stop: derived instances or core APIs missing
with no ≤ 10-line hand replacement → toolchain-fit failure, report, don't
improvise.*

**S2 — observed dispatcher + action-tag change + threading (≤ 1 d).** Patch
applies cleanly; the prep module compiles; `test-blaster-prep-cek-patch`
updated for the new seams and passing; five-nested-call guard still counts
five. Gate: compile only — no bank-09 run. *Stop (architecture):
`cabolCekAction` is consumed outside the patch in files off-ACL → fall back to
collector-recorded producer tags (Variant B pure) and note the silent-omission
risk as accepted; or ACL is re-scoped by the manager.*

**S3 — fixture green + runtime negatives (≤ 1 d).** Fixture payload accepted
by validator; ≥ 4 mutation controls produced at runtime and rejected;
determinism check: two fixture runs byte-identical raw payloads. *Stop
(architecture): nested drain ordering provably nondeterministic in
`TermElabM` (it should not be) — halt and report.*

**S4 — publication protocol (≤ 0.5 d).** Exclusive-create race test, injected
post-open failure leaves no partial, receipt-failure leaves unaccepted artifact,
failure receipt path exercised.

**S5 — bank-09 replay (the capped two heavyweight commands, ≤ 300 s each).**
Instrumented preparation of bank-09 → payload → validate → artifact + receipt;
preserved body repr digest recheck passes; new olean digest recorded as new
provenance; artifact shows
`stopKind = residual-helper, helper = cabolRunDataListOpResidual,
remaining = 9776, op = 2, complete = false,
newValidOrFalsifiedClaim = false`, and the returned/checked/installed triple
identical. *Stop (measurement, not architecture): if serializing every `.next`
state blows the 300 s cap, do not shrink silently — record the timing receipt
and file the Q13 schema-v2 relaxation below as an explicit decision.*

Distinguishing failures (Q14): unknown-identifier errors naming
*overlay-introduced* symbols, duplicate declarations, unprojected pairs →
overlay-generation bugs, regenerate; universe/implicit-inference errors
localized to the serializer → ordinary elaboration, fix in place; the
italicized stops above → architecture, escalate. Budget: two Luna passes per
stage, then human review of the diff before a third.

## 10. Trust/claim analysis

An accepted T0 establishes exactly: a deterministic, origin-bound record of
the worklist prefix the real specializer executed for bank-09, with
producer-honest stop provenance, structurally exact expressions, and a
structurally verified returned = checked = installed declaration identity —
all as **untrusted evidence with a checked consumer**, not as proof. It changes
no counter in §3; `newValidOrFalsifiedClaim = false` is correct and permanent
for this artifact class. The only kernel-grade identities in the programme
remain the preserved anchor digest and — once A′ runs — the copy-then-`rfl`
root-exposure lemma, which is strictly stronger than any trace. T0's real value
is forensic (it makes “why did specialization stop *here*” a recorded fact
rather than an inference) and preparatory (its stop taxonomy is exactly the
`terminal | suspend` refinement Candidate B needs later).

## 11. Answers to the fifteen questions

**Q1.** The B′ hybrid of §2–§4: pair-return at the six run boundaries only;
`ObsCtx` (two `IO.Ref`s, allocated per invocation) threaded as an added
parameter through the step/helper chain; events and interning as
dispatcher-local `let mut`; provenance in the `.done` type. Total new API
surface: one module, one changed inductive, one added parameter, one boundary
wrapper.

**Q2.** Neither pure option: pair-returning at the run boundary, explicit
invocation-local context below it, type-carried provenance at producers.
Signatures in §3. The discriminating argument: a channel where omission is a
*compile error* (type field, added parameter) always beats a channel where
omission is silent (record call, callback), given that silent omission is the
failure mode both reviews actually caught.

**Q3.** Actions need no identities. Record only the condition at `.branch`;
the two children self-report when popped (every pop is an event), and the LIFO
discipline makes the flat stream uniquely replayable: the validator simulates
the scheduler — `.branch` pushes true, false, join; subtrees complete
depth-first; `.join` must then match its recorded `(onTrue, onFalse)` ids
against the simulated results stack and its `joined` id against the structural
`cabolMkStateIte` reconstruction. Any deviation rejects.

**Q4.** In §3: `CabolStopTag` on `.done` covers value /
selectedError(reason) / fuelExhausted(requested) / semanticError(site) /
residual(helper, remaining) — conflation is unrepresentable, and the validator
additionally cross-checks tag against the independent structural `DoneShape`.
Unsupported fallback: `failure` slot + rethrow, no event. Emission failures:
failure receipt only, distinct schema, never zero bytes, never touching final
artifact names.

**Q5.** §5: no binder instantiation at all. Fvar table built once from the
live telescope fvar `Expr`s/`FVarId`s in telescope order (with types serialized
in table order); traversal is raw-structural with a depth counter; `bvar i`
legal iff `i < depth`; `fvar` legal iff in the table; `mvar`, level mvars,
out-of-table fvars, loose bvars all reject. Binder names erased; `binderInfo`
kept.

**Q6.** Tree-walk with live bottom-up interning (children interned first, node
keyed by constructor + child ids + literals) — no separate second pass needed,
and collision safety is free because the intern map's `BEq` is exact node
equality; the hash is only a bucket. Raw-payload ids are encounter-order
(private); Python assigns content-stable ids in the canonical artifact.
Optional `ptrEq` memo as a sound cache only.

**Q7.** `inferType` at event roots only; types interned into the same table;
type entries carry no `typeOf` — depth-one by construction, hence terminating.
See Q13 for the further reduction.

**Q8.** At the `mkLambdaFVars` wrapping site inside
`cabolOptimizePrepWithSpecializedCek` **[verify location]**: pair
`(bodyOpen, prefix)` with `eClosed` via the abstraction-relation check; then
compare `eClosed`, `propDecl.definitionVal!.value`, and the post-`addDecl`
installed `DefinitionVal.value` — all closed, all serialized into one table,
root-id equality recorded, all three graphs shipped so Python rechecks
independently. The failed repair's mistake — comparing a pre-wrapper body to a
lambda — is structurally impossible here because the abstraction relation is
itself a checked artifact fact.

**Q9.** Yes. Minimum Lean payload: origin block (live-derived), pins,
requested/remaining fuel, binder table, node table, event stream, children,
stop summary, the three identity graphs + abstraction pair + comparison
booleans, end marker. Format: length-prefixed S-expressions (§7). Binding:
receipt carries rawPayloadSha256/bytes, artifactSha256/bytes,
Python-recomputed installed-body canonical digest, preserved-repr recheck
result, and the new olean digest as fresh provenance.

**Q10.** Lean writes only the unique private payload (`writeNew` **[verify]**,
else runner-supplied `mktemp` path) and flushes. Python owns all exclusivity and
atomicity: `O_CREAT|O_EXCL` lock + absent-target check, same-directory
`mkstemp`, fsync file, rename, fsync dir, receipt last by the same protocol;
acceptance ≡ digest-matching receipt present. Yes — this split is strictly
better than Lean-side publication.

**Q11.** §8's fixture: one run containing `.next`, one `.branch`/`.join`, one
`.nested` child run, `.selectedError`, `.fuelExhausted`, one `.residual` done,
and one open binder `x : Nat` appearing in state graphs — driven through the
real observed dispatcher via the step-function parameter, emitting a real
payload.

**Q12.** Must compile/run generated Lean: patched-module elaboration (S1/S2),
fixture execution producing an accepted payload (S3), runtime mutation
negatives (S3), and the two capped bank-09 replays (S5). May stay lightweight:
path safety, canonical-JSON determinism on Python's own output, schema negatives
on hand fixtures — but every green claim above S1 must cite a live-produced
payload digest, and no “mutation control” may be a substring or string-
replacement check. The ladder in §9 is ordered so that nothing later can be
reached with a disconnected fixture.

**Q13.** Two requirements are stronger than honest origin binding needs.
(1) *Exact inferred types at every cutpoint*: every `.next` state has the same
type — the pinned `State` — so per-event `inferType` is ceremony with real cost.
Replacement: infer and intern the type once per *distinct* root-type occurrence,
record a per-event reference, and have the validator check the expected
constant; classified `.done` roots and the identity triple keep full individual
typing. (2) *Canonical bytes produced in Lean*: already relaxed by your §15 —
confirm it; Lean exactness + Python canonicalization with add-nothing discipline
preserves origin binding fully. Conditionally, a third, decided only by S5
measurement, never silently: if full `.next`-state graphs break the replay cap,
schema v2 may require full structure at `.done`/`.branch`/`.join`/initial/nested
boundaries and structure-by-reference for interior `.next` states — with the
relaxation recorded in the artifact itself.

**Q14.** §9's stop conditions: architecture failures are the italicized ones
(action type consumed off-ACL; nested-order nondeterminism;
category-undecidable producer); overlay-generation bugs are recognized by
their error class (duplicate names, overlay-symbol unknown-identifiers,
unprojected pairs) and fixed by regeneration; ordinary elaboration errors are
localized to the new module and fixed in place. Two Luna passes per stage,
then human diff review.

**Q15.** Formally, T0 does not gate A′: the A′ chain's anti-theatre guarantee
is the L0 copy-then-`rfl` lemma against the untouched imported anchor plus the
preserved-digest recheck — kernel-checked origin binding that no meta-level
trace can strengthen or weaken, since no trace appears in the theorem chain's
trust base. T0's contribution is diagnostic. If you want the lanes decoupled,
the weaker accepted prerequisite that preserves every anti-theatre property is:
*L0 gate = root-exposure `rfl` against copied named defs + structural digest
recheck of the preserved body + the chain-integrity check* — machine-checkable,
unfakeable by comments, and strictly stronger evidence than any prefix
artifact. That said, the ordering is a governance choice, and keeping T0 first
is coherent if you value forensic completeness before touching the proof lane.

## 12. Paste-ready repair work order

```markdown
# WORK ORDER: B-T0-R3 bank09 worklist-prefix emitter (B-prime hybrid)
# Date: 2026-08-10   Base: 33c54e84b5a72a0fcd6998fb2d5d56b9fe227276
# Fresh isolated worktree. Rejected r2 worktree is forensic-only: DO NOT copy code.
# ACL (r2 seven paths + two additions, manager to confirm):
#   Makefile
#   scripts/run_blaster_manifest.sh
#   scripts/test_blaster_manifest_runner.sh
#   scripts/blaster_cek_prefix_overlay.py
#   scripts/validate_blaster_cek_prefix_trace.py
#   scripts/test_blaster_cek_prefix_trace.sh
#   scripts/run_blaster_bank09_prefix_trace.sh
#   + scripts/cabol_prefix_obs.lean.fragment
#   + scripts/cabol_prefix_selftest.lean.fragment
# Global: no process-global state; no reprStr/toString/pointer/hash identity;
#   no fabricated .done; no log parsing; product expression unchanged;
#   every command hard-timeout; bank-09 replay = exactly 2 cmds x 300s, only
#   after source acceptance; no push.

## S0 verification checklist (read-only)
- [ ] Enumerate helper chain cabolRunCekStep -> five nested cabolRunCek sites
      (patch lines ~554-1380); list every signature receiving `obs : ObsCtx`.
- [ ] Enumerate EVERY `.done cabolMkStateError` producer; assign each a
      CabolStopTag category; undecidable category => STOP, escalate.
- [ ] Locate mkLambdaFVars/closing site in cabolOptimizePrepWithSpecializedCek.
- [ ] grep preserved repr for `mdata`; decide serialize-vs-reject arm.
- [ ] Confirm BinderInfo BEq/Hashable; IO.FS.Mode.writeNew in pinned Lean.
Emit: s0-checklist.md with patch line numbers. Gate: complete before any code.

## S1 core module (fragment 1)
- Types exactly per approved design: PLevel, PNode, CabolStopTag, DoneShape,
  PEvent, BinderEntry, CabolPrefix, CabolOpFailure, ObsCtx (allocated per
  invocation ONLY; `initialize` is forbidden in this lane).
- Serializer: raw structural traversal, depth-checked bvar, table-checked fvar,
  reject mvar/level-mvar/out-of-table fvar/loose bvar; bottom-up interning,
  HashMap PNode ExprId (BEq exact; hash = bucket only).
- Raw payload writer: length-prefixed S-expressions, array order, end marker.
- Closed-expr serializer self-test.
GATE: timeout 120 lake env lean on patched module, exit 0.

## S2 dispatcher + provenance + threading
- cabolCekAction.done gains (stop : CabolStopTag); update every producer per
  S0 category table; cabolSelectedError takes the tag; zero-fuel site passes
  .fuelExhausted requested.
- cabolRunCekObservedWith (stepFn) per approved skeleton: let-mut events +
  interning; record next/branch/join/done; drain childRuns after each step;
  results/cabolMkStateIte path byte-identical to pinned code.
- cabolRunCek wrapper pushes child prefix to caller ObsCtx.
- Unsupported fallback: set failure slot, rethrow; NO event, NO receipt here.
- preprocessImp: thread ObsCtx; capture (bodyOpen,prefix) at closing site;
  serialize eClosed / propDecl value / installed value closed; record
  abstraction pair + triple comparison; return payload out of
  withoutModifyingEnv; write raw payload only after addDecl succeeds.
- Update test-blaster-prep-cek-patch seam expectations; nested-call count
  guard must still find exactly five.
GATE: full prep module elaborates; patch tests green. STOP (architecture) if
  cabolCekAction is consumed outside ACL-reachable code.

## S3 fixture + runtime negatives (fragment 2)
- Fixture per approved design: next/branch/join/nested/selectedError/
  fuelExhausted/residual + open binder x:Nat, via cabolRunCekObservedWith.
- Runner: fixture -> raw payload -> validator -> canonical artifact+receipt.
- Negatives, ALL runtime-produced (no string edits): tampered join order,
  dropped nested child, tag/shape mismatch, truncated payload, duplicate node.
- Determinism: two runs, byte-identical raw payloads.
GATE: accept + all negatives reject + determinism, each timeout 120.

## S4 publication (Python)
- Path safety per contract; O_CREAT|O_EXCL lock + absent-final check; mkstemp
  same dir; fsync file; rename; fsync dir; receipt last, binds artifact digest
  + length + rawPayloadSha256 + installed-body canonical digest + preserved
  repr recheck + new olean digest. Acceptance := digest-matching receipt.
- Tests: same-target race, injected post-open failure (no partial), receipt
  failure (artifact unaccepted), failure-receipt path (nonzero, distinct).

## S5 bank-09 replay (after source acceptance; the ONLY heavyweight cmds)
- timeout 300 <instrumented bank-09 preparation + payload emission>
- timeout 300 <validate + publish + integrity recheck>
Required artifact facts: complete=false; stopKind=residual-helper;
  helper=cabolRunDataListOpResidual; remaining=9776; op=structural literal 2;
  returned=checked=installed all true; newValidOrFalsifiedClaim=false;
  preserved body repr digest 5b9034... recheck PASS; new olean digest recorded
  as new provenance (NOT compared to 9385d3...).
STOP (measurement): serialization breaks 300s -> emit timing receipt, file
  schema-v2 next-state-by-reference relaxation as an explicit decision; do not
  shrink silently.

## Acceptance
Independent manager + Sol source review of the diff; dispatcher exit 0 is not
acceptance; lightweight green is not acceptance. Claim boundary unchanged:
B-T0 accepted => diagnostic prefix only; all Section-3 counters unchanged.
```

---

One candid closing note. The design above is deliberately boring: the
interesting decisions — provenance in the type, mutability confined to two
refs born per invocation, canonical bytes exiled to Python — all exist to make
the failure modes your reviews keep catching *unrepresentable* rather than
merely tested-against. If a Luna pass comes back with an `initialize`, a
`reprStr`, an unprojected pair, or a hand-authored fixture standing in for the
live producer, that is not a style issue to repair — it is the same
architecture escape twice rejected, and the pass should be discarded on
sight.
