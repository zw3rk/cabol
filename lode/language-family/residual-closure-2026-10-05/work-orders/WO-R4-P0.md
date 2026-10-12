# WORK ORDER — Lane R4-P0: parameterization substrate core (controller-substrate lane)

Stage R4 wave 0 of RESIDUAL-CLOSURE-2026-10-05 (goal §0.4 + §5: the
parameterization class is design-first — the substrate design review at
`lode/language-family/residual-closure-2026-10-05/R4-parameterization-design/DESIGN-REVIEW.md`
is BINDING for this lane; read it first). Worktree
`/Users/angerman/Projects/zw3rk/cabol-r4p0-res01`, branch
`family/r4p0-res01`; branched from the controller HEAD at dispatch.
Common laws: `work-orders/COMMON-LAWS.md` (binding).

## Mission

Implement the design review's option (i-a) recommendation — **compile-time
parameter application from a deployment sidecar** — as pure substrate
(NO frontend surface in this lane; the five language spellings land in
R4-P1):

1. **The apply seam**: `generate_validator_program`
   (src/uplc/codegen_textual.ml:509) already emits one lambda per param —
   build the application path: a sidecar file (raw Data values, one per
   leading binder, order-preserving) whose values substitute the leading
   binders PRE-OPTIMIZE; the APPLIED instance is the only deployable
   artifact.
2. **Hash semantics**: hash-after-apply (the deployment hash is the
   applied instance's hash — NEVER the unapplied form's); params digest
   recorded in the output envelope; byte-reproducible applied instances
   (determinism goldens: same program + same sidecar = byte-identical
   output across runs).
3. **FAM-2 wall**: the parameter channel carries VALUES only — the
   register law (drafted centrally in R4-P1) will pin sidecar-only
   values, context-only identity; the substrate itself must not invent
   any identity derivation from parameters.
4. **The seam, not a standalone verb**: thread the sidecar through the
   substrate compile path per design §3(i-a)/§4 items 1-2 (Backend_input
   param fields, the leading-binder substitution pass, the envelope
   params digest; malformed-sidecar and arity-mismatch refusals located).
   The CLI flag exposure lands WITH the FE spellings in R4-P1 (no P0
   producer of declared parameters exists to exercise end-to-end); the
   standalone apply-over-saved-.uplc verb is a RECORDED NON-GOAL per
   design §4 item 5 (no textual-UPLC parser in-tree).

## Method constraints

Substrate lane (the gap-closure S-C precedent): value-level tests through
the real pipeline (multi-param programs, arity mismatches, determinism
goldens, envelope contents); located diagnostics; additive-only (all
existing routes byte-stable — the 683-file compile matrix class of proof
where feasible); failure-set gate (--force, 17 base signatures, 0 NEW);
sweep unaffected (substrate only) but run one language's sweep as a
control; fixture pins + five route exits unchanged; serialized builds.

## ACL (write only)

`src/uplc/`, `src/kernel/`, `src/backend/`, `src/cps/` (only where the
seam demands), substrate CLI entry files, substrate tests, your report
`lode/language-family/residual-closure-2026-10-05/lanes/R4P0-REPORT.md`.
NO frontend packages (src/{cabol,pascard,adabasic,karda,cardalog}/), no
register files, no corpus.

## Definition of done

Per COMMON-LAWS plus: the design review's §4 P0 checklist satisfied item
by item (cite the dossier in the report); determinism goldens committed;
REGISTER PROPOSAL = the substrate-side law only (the five surface
spellings are R4-P1's, centrally drafted next); dispositions N/A.
