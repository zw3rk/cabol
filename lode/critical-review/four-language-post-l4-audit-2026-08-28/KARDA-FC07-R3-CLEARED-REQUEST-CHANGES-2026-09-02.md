# REQUEST CHANGES

Approval is withheld for exact head `01546d509477c1ebf9dd161f4dca48361fd36fe6`.

Base: `42a9951d2a28552aa3f29c59f1a879bb3532c06b`  
Head: `01546d509477c1ebf9dd161f4dca48361fd36fe6`

## Finding

- **High — injected rename behavior can still make publication non-transactional and destroy an existing destination.** At [public_compile_publish.ml](/Users/angerman/Projects/zw3rk/cabol-karda-fc07-public-route-r1/src/karda/public_publish/public_compile_publish.ml:130), `backup_taken` and `published` are set only after the injected `rename` returns.

  If the operation performs `Unix.rename` and then raises:

  - Publication failures at stages 2–5 return `Error` but leave the just-published new destination because `published` remains false.
  - A backup rename can move an existing destination and then raise before `backup_taken` is set. Cleanup then deletes the backup containing the original.
  - Backup restoration at line 74 uses the same injected rename without exception containment. A restore exception escapes from line 141 and skips cleanup.

  Independent exact-head probes reproduced all paths:

  - Post-effect failures at publication stages 2–5 left `artifact-2`, `artifact-3`, `artifact-4`, and `artifact-5`, respectively.
  - A post-effect first-backup exception removed existing `artifact-1`.
  - A restore exception escaped as `Sys_error("restore rename")`, left all five original destination names absent, and left nine `.karda-public-*` files.

This violates the required byte-for-byte restoration, new-output removal, and residue-free rollback contract.

## Identity, history, and ACL

- Expected short head `01546d509` resolved to the exact full head above.
- Base is an ancestor of head.
- Exactly four commits follow base:

  1. `02656d6037347454169d5869e1cdfedf9d8b9971` — `test(karda): RED enrolled FC07 installed public compile`
  2. `74baa33e7184b6a453cf11086e258a7d15ab5492` — `fix(karda): emit real source maps on public narrowing compile`
  3. `e1c32e1d6ff0d8e2a6fb50709bbdb22b3d4ee9d0` — `test(karda): RED cover absent publish rollback`
  4. `01546d509477c1ebf9dd161f4dca48361fd36fe6` — `fix(karda): roll back newly published outputs`

- Base-to-head diff: six files, 378 insertions, 24 deletions.
- All changed files are under `src/karda/**` or `test/karda/**`; ACL outside count is zero.
- No registry, family driver, enrolled source, frozen data, golden, controller, or `lode/` file changed.
- No Karda `.mli` changed.
- No attribution or analogous trailer was found.

## RED and repair differential

- Original FC07 RED at `02656d603`, after local `@install`: expected failure reproduced with `karda: public compile produced no source map`.
- Rejected publisher plus repair RED tests at `e1c32e1d6`: exit `1`; 10 cases ran and exactly eight new all-absent/mixed stage-2-through-5 cases failed.
- Exact-head publisher suite: exit `0`, `10/10`.
- Independent ordinary pre-effect probes passed stages 2–5 for all-absent and mixed layouts. Existing binary sentinels were exact, new outputs were absent, and no residue remained.
- The high finding is at a different exception boundary that the retained tests do not cover.

## Prior-approved behavior

- Exact installed argv remains correct.
- The production authority contains **10** Karda route rows, not 11: FC00; FC01 claim, port, refund; FC02; FC03; FC04; FC05; FC06; FC07. The work order also enumerates 10.
- Full public profile passed `26/26` with no skips.
- Focused FC07 and invalid cases passed `5/5`.
- Exact invalid results remain:

  - `KARD-E2615`, `8:1-8:1`
  - `KARD-E2001`, `17:1-17:1`
  - `KARD-E2304`, `1:5-1:23`
  - `KARD-E2216`, `1:1-1:25`

- Invalid routes remain exit `2`, empty stdout, one LF-terminated structured JSON diagnostic, and artifact-free.
- Code inspection confirms the typed parser/checker/owned-lowerer route and no diagnostic message parsing.
- FC07 retains one-field `GiftDatum`, exact tag/arity checking, Spending purpose, and complete-list `MAX8`.
- Source-map locations are generated from fragment sites before backend compilation.
- Exact API artifacts back pretty, compact, map, and fingerprint. Blueprint identity tests pass.

## Gates

- `dune build @install` — exit `0`; no global installation.
- Public profile — exit `0`, `26/26`, no skips.
- FC07 datum arity — exit `0`, `1/1`.
- `make test-karda` — exit `0`, `817/817`.
- `make examples-karda` — exit `0`, five examples.
- Installed clients — exit `0`, `8/8` and `2/2`.
- Four-language installed profile — exit `0`.
- Portfolio — exit `0`, `30/30`.
- Clean head archive — `@install` passed; publisher `10/10`; public profile `26/26`, no skips.

## Public API and CMI comparison

- Base and clean-head archive each expose 34 public Karda CMIs and 29 public `.mli` files.
- CMI manifests are byte-identical.
- Both CMI manifest hashes are `e10d41a30e680b973a82e6e289eabe363d7b01b12d36b5dedd20175994907181`.
- Installed public `.mli` manifests are identical.
- `Narrowing_impl` remains under `.private` and has no public CMI.

## D123 comparison

- Head selector `live-d123-composition:12` — exit `1`, 718.38 seconds.
- Exact-base selector — exit `1`, 650.33 seconds.
- Both report the same FC00 R5 artifact-facts mismatch for job pairs `1/8`, `1/1`, and `8/8`.
- Normalized diagnostic bodies are byte-identical with SHA-256 `e568ef298fbac92417a8b654cc6e94ca5f8cbb64d984df87fae7842227f0167a`.
- This D123 failure is inherited from the exact base.

## Hygiene and blockers

- Range and worktree `git diff --check` passed.
- Final worktree is clean at the exact head.
- No repository edit, commit, global install, push, or history rewrite was made.

Remaining blockers:

1. Repair the post-effect and rollback-restore rename paths and retain adversarial tests.
2. The separate inherited D123 FC00 mismatch remains unresolved.
3. Request another cleared-context review of the repaired exact head.

Full packet: [cabol-karda-fc07-r3-review-final.txt](/var/tmp/cabol-karda-fc07-r3-review-final.txt)

This verdict applies only to `01546d509477c1ebf9dd161f4dca48361fd36fe6`.
