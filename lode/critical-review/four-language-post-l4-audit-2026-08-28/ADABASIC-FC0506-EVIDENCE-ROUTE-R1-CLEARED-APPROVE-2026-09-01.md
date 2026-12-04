# AdaBasic FC05/FC06 evidence-route R1 cleared review — APPROVE — 2026-09-01

## Review identity

- Verdict: **APPROVE**
- Review mode: cleared, independent, read-only, GPT-5.6-sol xhigh
- Base: `f8a1efd81cdb8253f4ad99f7730a5c03d755aa13`
- RED: `6ae2f44e9fc8e29c3c0e13f9efd608937f0826c3`
- Approved head: `7f0707f3513f4cff78f38e6d2900e9bcfceaefbd`
- Approved tree: `d7371c1e51e7d4f88e052f7a7e314c585d58605d`
- Branch: `approval/adabasic-fc0506-evidence-r1`
- Worktree: clean

No critical, high, or medium finding remains. The review made no edits or
commits.

## Scope and selection boundary

- The diff changes `src/adabasic/adabasic_canonical_cli.ml` and three
  `test/adabasic/**` files only.
- No example, controller, harness, frozen-data, generated-evidence, or
  other-language file changes.
- No `.mli` changes; installed API digest tests pass.
- No attribution trailers.
- Production selects only checked-AST structure. It has no path, filename,
  contract or validator name, source-text, digest, fixture, or case-ID
  selector.
- `same_binding` compares kind, type, exact declared name, and declaration
  span. Checked name nodes resolve to their intended declaration.
- Contract, validator, and path renames preserve exact UPLC text.

## Runtime ABI

- Claim: `Beneficiary : ByteString`, `Deadline : Integer`,
  `MinimumPaid : Integer`, then `ctx : Data`.
- Cancel: `Custodian : ByteString`, then `ctx : Data`.
- Refund: `Seller : ByteString`, `Deadline : Integer`, then `ctx : Data`.

All parameters are live and applied in declaration order. Applied public
artifacts match the typed FC05/FC06 residual routes for accept and reject
cases. Spending purpose, signer, validity, payment, nonnegative minimum, and
output-bound checks remain runtime checks. Generic `eval` has no parameter
flags, invents no values, does not accept, and exits 3 on the residual
unapplied lambda. The reviewer accepted this because the tests apply every
parameter and prove the resulting behavior.

## Verification

- RED archive, after materializing its CLI dependency: four of five cases fail
  as expected, including the three precise `ABAS-E2401` support-source
  failures; the unchanged malformed-source case passes.
- Head A4n: 5/5.
- Clean `git archive` head A4n: 5/5.
- A4m: 7/7.
- Canonical fixture: 159,494 bytes; SHA-256
  `056952f39b7f264726504237a61ff1ac4e962aa0cc231420698ca98683c5d722`;
  semantic root
  `1afb71b30db7b7d7ec21019e5341c2d9abd1289b07f8cb6db91982a7aba94db6`.
- Pinned semantic matrix: 9/9, covering exact FC05 13+6 and FC06 17+6 cases.
- Three support-source CLI compiles pass through Dune and installed binaries.
- Family emitter exits 0 and writes 53 records. Exact base exits 1 with the
  three expected AdaBasic compile failures.
- `dune build @install`: pass.
- Installed source-truth client: 1/1.
- Installed API client: 4/4.
- `make test-adabasic`: pass, including examples, structured diagnostics, and
  atomic publication tests.
- Family portfolio: 27/27.
- Native identity: 4/4.
- L4 route runner: 12/12.
- `git diff --check`: pass.
- Five UPLC files and five maps are byte-identical across repeat builds at the
  same output paths.

## Artifact identities

| Source | UPLC text/file bytes | UPLC SHA-256 | Map bytes | Repeat-path map SHA-256 |
|---|---:|---|---:|---|
| FC05 claim | 233311/233312 | `bed1eea6a90c25d117d29540035620bd06c4125d5e53b7926a140efb5f38ade0` | 40021 | `e2a14e01c9b7420788d9c27d86390729015c31b334c233390cfeff9266fb4dc7` |
| FC05 cancel | 24513/24514 | `7faa632942e864631b796b8729e3fae4f40949714776a50e1ab2ccd056d9fa0b` | 10841 | `953cccf75a8e14465d1ff3c292db9cc84e7eef1a15d0fca8ff850ff9aaadba78` |
| FC05 port | 841482/841483 | `f271fde1c206d7d05cc195ddd5ba1d6d1a9a5ac377cc14bf7c353b5f590ec043` | 109703 | `5412f76a4de11b790147226a2bd0bc5c68985ff3bc8bba86b431b0819d6c4a6b` |
| FC06 refund | 47189/47190 | `307688263dec29ab8b0166eabbfbea8caac71de86be80186edbe7914ee80ff6a` | 14890 | `27c15e928ed86253682eb654f1c22d8b45e9c871966f8f72ae887bdc61fb20d8` |
| FC06 port | 433967/433968 | `59da6696006e83dc975735cb082c677a4aac5cba2602de69081528fad54a3a6c` | 78299 | `1502a06931f6804660839054393dd9927c9cfcbe30dc5e5525e7b81d03f56128` |

All five are residual artifacts. Both port-control hashes match the work-order
values exactly.

The candidate's aggregate installed public-compile gate stopped at the
unchanged external Karda `--source` baseline. That blocker was outside the
AdaBasic ACL and is closed independently by the reviewed Karda R4 integration.

## Decision

Approve `7f0707f3513f4cff78f38e6d2900e9bcfceaefbd` for controller integration.
