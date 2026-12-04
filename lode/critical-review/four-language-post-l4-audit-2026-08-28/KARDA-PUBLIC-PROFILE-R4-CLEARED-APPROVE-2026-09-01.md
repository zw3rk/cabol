# Karda public-profile R4 cleared review — APPROVE — 2026-09-01

## Review identity

- Verdict: **APPROVE**
- Review mode: cleared, independent, read-only, GPT-5.6-sol xhigh
- Candidate base: `8268df20fba5019b4320a767c29a20b5b010bea3`
- Prior R3: `24171b97c22cebeb4696a32b696e39d0c6585f3e`
- Approved head: `f461ebd8444dde7500f412a63fcd5d4971dccacd`
- Approved tree: `d94c078cb29f1e43e8c224daa9bb1034fe65c276`
- Worktree: clean

The review made no source, test, example, or build-system change.

## Findings

No blocking findings.

Independent pinned Aiken 1.1.21 validation passed for all ten
production-census routes. Every Blueprint had exact double-CBOR consumption,
exact Aiken encoding equality, successful Aiken decoding, and byte-identical
decode→encode:

| Route | Flat bytes | SHA-256 |
|---|---:|---|
| FC00/always-accept | 162 | `8571ffec027731a87cb6e4e54a9d1a3797c0ad6de18ea86a014e0cc85456c85e` |
| FC01/claim | 765 | `39f45ed200a4809132ec8a047357cb471328bbf17e25a848bb46988f7e512a6a` |
| FC01/port | 936 | `7f80d32983c50bf7dcc243c765b6815273ab57a1dc6c3ec314e87c7f4453877f` |
| FC01/refund | 642 | `45f2801ac9337bc71494c95ceccd074ad844a124716caeaf5d98152e902daf84` |
| FC02/hello-owner | 395 | `657f6da878874169755fdba7a6b64909fabebed89660ea3d5f4131b050e555d6` |
| FC03/multisig-threshold | 754 | `ab2c394730ab86eb09ff16d8dc2e026447abcedb32a66da821bf0e065f327d09` |
| FC04/nft-mint-one-shot | 546 | `b0debc13ce09c02cc8727935d9e77aa7cfde538f7131339cd4ebcae173358479` |
| FC05/vault-claim-cancel | 3415 | `6ff8dc6b65cc75cc80ba8569c1d2139dfbaa3ad82177d88a17767929b004e4d1` |
| FC06/htlc-hashlock | 2164 | `77ab778ab1c7f3aa793bd6121504126c705a0554605613b05e3f89607b9fa9bd` |
| FC07/gift-simple | 641 | `07c1a5c20ae23f5b839c4f024f8896a04bf20016e562a418208bd74ce10309e9` |

Appended Flat bytes were accepted by Aiken's decoder, which confirms why
parse-only is not a valid oracle. They failed exact published-pretty encoding
equality on all ten routes. Substituted bytes were rejected and also failed
equality. Strict wrapper consumption rejected appended `compiledCode`.

## R4 quality

- RED `bd609f9aa383fc0976f0df78eb285c1a54e94682` ran 24 cases with exactly
  one expected failure: `KARD-E2216` origin was `Typing`, expected `Lowering`.
- GREEN `f461ebd84` changes only `src/karda/surface.ml`: `refuse error`
  becomes `raise_typed ~origin:Diagnostic.Lowering error`.
- Tests assert exact origins: syntax `Parser`, checked error `Typing`, and
  owned refusal `Lowering`.
- FC00's retained size and hash match the independent Aiken result.

The retained R3 properties pass: exact
`Canonical_parse -> Check -> Lower_family` instrumentation, exact backend
bytes, all ten routes, alias/inode/path guards, rollback stages 2–5, sentinel
preservation, residue checks, contained `pluc`, mutation and invariance checks,
private publisher, no ambient publication injection seam, and the installed
API boundary.

## Boundary checks

- ACL: only `src/karda/**` and `test/karda/**`.
- Public API: only additive `Surface.compile_located_for_output`; all other
  baseline `.mli` digests are unchanged.
- Publisher is absent from installed packages.
- `git diff --check`: pass.
- Attribution trailers: absent.

## Verification

- `dune build @install`: exit 0.
- Focused and profile suites: 24/24 each.
- Named gate: 1/1.
- Publisher: 2/2.
- Installed client/API: 7/7.
- `make test-karda`: exit 0.
- Examples: 5/5.
- Family portfolio: 27/27.
- Native identity: 4/4, zero skips.
- L4 routes: 12/12.
- Clean archive: `@install`, 24/24, 24/24, 1/1, 2/2, and 7/7 all exit 0.
- Aggregate current and base both exit 2 only at the unchanged CardaLog
  `--source` blocker.

One profile invocation had a transient `posix_spawn(pluc): No such process`.
The pinned executable existed, and the isolated rerun plus all later worktree
and clean-archive runs passed. The reviewer did not classify this as a
reproducible candidate blocker.

## Decision

Approve `f461ebd8444dde7500f412a63fcd5d4971dccacd` for controller integration.
