# REQUEST CHANGES

Base: `42a9951d2a28552aa3f29c59f1a879bb3532c06b`  
Head: `74baa33e7184b6a453cf11086e258a7d15ab5492`

## Finding

- **High — publication is not transactional when destinations did not already exist.** Rollback only removes a destination when `backup_taken` is true. New destinations never take a backup. If publication rename 2–5 fails, earlier newly published files remain. See `src/karda/public_publish/public_compile_publish.ml:68` and `src/karda/public_publish/public_compile_publish.ml:121`.

  Production-module reproduction with five absent destinations and an injected stage-2 rename failure:

  ```text
  result=error:karda compile: injected stage 2 failure
  artifact-1=true
  artifact-2=false
  artifact-3=false
  artifact-4=false
  artifact-5=false
  ```

  The retained test only exercises five pre-existing sentinel files, so every destination has a backup and the defect is hidden. This code and test were already present at the base, but the behavior violates an explicit acceptance condition of this work order.

## Semantic review

The candidate's FC07 implementation itself is sound:

- RED `02656d6037347454169d5869e1cdfedf9d8b9971` changed tests only. The focused installed FC07 test failed as intended: exit `2`, `karda: public compile produced no source map`.
- GREEN `74baa33e7184b6a453cf11086e258a7d15ab5492` passed the same test.
- The installed route calls the owned `split_structured -> Syntax.parse -> check_body -> recognise_legs -> residual fragment` path.
- Declared records use constructor tag `0` and exact declared arity. FC07 therefore enforces one-field `GiftDatum`.
- The generated fragment has the Spending purpose guard.
- The signer limit is `MAX8`; complete list validation rejects nine signers even when the beneficiary is first or last.
- Fragment sites are derived from parsed source spans and paths. `to_source_map_locs` runs before `Compile.compile_from_cps`; the map is not synthesized after backend generation.
- Exact API artifact bytes back PRETTY, COMPACT, MAP, and FINGERPRINT. The blueprint contains the matching real compiled code.
- Filename, comment, output-path, and unused-binding invariance passed.
- No route registry, family driver, enrolled sources, goldens, or unenrolled-route authority changed.

Focused invalid mutants passed with structured, silent, artifact-free results:

- Arity: `KARD-E2615`, span `8:1-8:1`
- Syntax: `KARD-E2001`, span `17:1-17:1`
- Checker: `KARD-E2304`, span `1:5-1:23`
- Lowerer: `KARD-E2216`, span `1:1-1:25`

## Commands and outcomes

- `dune build @install` — exit `0`; no system installation performed.
- Focused RED FC07 at `02656d603` — exit `1`, expected failure reproduced.
- Focused GREEN FC07 and invalid cases 2-6 — all passed.
- `test_fc07_datum_arity.exe` — `1/1` passed.
- `make test-karda` — exit `0`; all Karda stanzas passed.
- `make examples-karda` — exit `0`; five examples compiled.
- Installed client suites — `8/8` and `2/2` passed.
- Full `test_l4_public_compile.exe` — `26/26` passed, no skips.
- `make test-family-l4-public-compile` — exit `0`; all four installed profiles passed.
- `make test-family-portfolio` — exit `0`, `30/30`.
- Clean `git archive` after `dune build @install` — public compile `26/26`, no skips.
- Bounded D123 case 12 matched the base failure: the same inherited FC00 R5 artifact-facts mismatch for job pairs `1/8`, `1/1`, and `8/8`.

## API, ACL, and repository state

- Four changed files, all under permitted `src/karda/**` or `test/karda/**`.
- Public `.mli` files are unchanged.
- All 34 installed public Karda CMI hashes are identical between base and head.
- `Narrowing_impl` remains private.
- `git diff --check` passed.
- Base is an ancestor of head; exactly two commits are present.
- No attribution trailers.
- Worktree is clean at head.
- The reviewer made no repository edits, commits, installs, or pushes.

## Integration handoff

Do not integrate yet. Track whether each staged file was published. On rollback, remove every newly published destination and restore every backed-up original. Add forced stage-2-through-5 tests for:

- all destinations initially absent;
- mixed existing and absent destinations;
- no new outputs or temporary residue after each failure.

Then rerun the public profile from a clean archive and request another independent review. The FC00 D123 R5 mismatch remains a separate controller-baseline issue.
