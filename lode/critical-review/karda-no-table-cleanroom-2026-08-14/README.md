# Karda no-table clean-room rejection

Date: 2026-08-14

This dossier preserves the bounded clean-room attempt to remove Karda's
deprecated public TABLE dialect. The attempt stopped at the GLM/ZCode dispatch
boundary before any frontend test or implementation change.

## Repository and claim boundary

- Controller base used to create the lane:
  `fc27105c6a142557c0a1df69cfb6c391da856ca1`
- Controller branch: `audit/2026-06-17-findings`
- Controller HEAD when this dossier was preserved:
  `addb05a1f4601fbf90e4386a499aa6073e892a68`
- Clean-room worktree:
  `/Users/angerman/Projects/zw3rk/cabol-karda-no-table-20260814`
- Lane branch: `family/karda-no-table-20260814`
- Lane base and final tip:
  `fc27105c6a142557c0a1df69cfb6c391da856ca1`
- Tracked frontend diff: none
- Lane commits: none
- Push/deployment: none

The rejected dirty `/Users/angerman/Projects/zw3rk/cabol-karda` worktree was
not used, copied, cherry-picked, modified, reset, stashed, or cleaned.

## Authority boundary

Project law requires actual GLM through the Karda frontend-lane protocol for
changes under `src/karda/**`, `test/karda/**`, and `examples/karda/**`. The
middle-manager may inspect, write work orders, dispatch, review, and verify; it
may not replace GLM by implementing frontend code itself. Using Luna, Codex, or
the middle-manager as the Karda frontend implementer would require an explicit
user/controller override of that law. No such override was granted for this
lane, so the manager stopped after the authorized GLM attempts failed.

## Baseline verification

A fresh Git worktree did not contain the repository's intentionally ignored
local `dune-project` marker. The first test command therefore exited 2 before
reaching Karda. The exact marker was copied byte-for-byte from the controller
as ignored local environment setup. The diagnosed baseline then passed:

- `timeout 1200 nix develop -c make test-karda` — exit 0.
- `timeout 600 nix develop -c make examples-karda` — exit 0.

Thus the lane started from a clean, green tracked source baseline.

## Three launch facts

The repository `glm-lane` dispatcher invoked headless ZCode/GLM in yolo mode.
No concurrent implementer ran in the lane cwd.

1. The asynchronous adapter launch ended immediately. Its response log is
   empty, and it made no tracked edit or commit.
2. Actual synchronous attempt 1 used the complete clean-room work order. It
   ran for about seven minutes and exited 1 with:
   `Error: Turn execution failed (traceId: 676c1091-2a27-4980-b450-22e814678dd0)`.
   It returned no implementation response and made no tracked edit or commit.
3. Actual synchronous attempt 2 used a materially shorter work order and a
   concrete private-legacy/new-table-free-Surface design. It exited 1 with:
   `Error: Turn execution failed (traceId: f29d7280-6b64-4d0b-a5d3-438e53aa9db3)`.
   It returned no implementation response and made no tracked edit or commit.

Both permitted material GLM attempts failed before TDD began. This is a
dispatcher/service boundary, not a Karda semantic or architecture result. The
approved no-table change remains unimplemented.

No review dossier exists because there was no candidate diff or commit to
review. The exact manager decision, both work orders, and every small
dispatcher record are preserved here.

## Preserved files

All listed files are byte-identical copies of the lane originals.

| File | Bytes | SHA-256 |
|---|---:|---|
| `MANAGER-DECISION.md` | 3,439 | `8a5922662166ce07dbc340f625bb798052a8e961ce77164a77483a1b855c35f1` |
| `work-orders/WO-KARDA-NO-TABLE-CLEANROOM-2026-08-14.md` | 8,968 | `5d08d7607c6fe55a13c7b2bec6f61ce62e186eb8eda28e3593085bea0846cbfa` |
| `work-orders/WO-KARDA-NO-TABLE-ATTEMPT2-2026-08-14.md` | 4,515 | `ae06e6ad5f4fcab5f63fe26bffd378ac9d535d0e020ac5bcf4efe8c33e132d5b` |
| `dispatcher/karda-no-table-attempt1.log` | 0 | `e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855` |
| `dispatcher/karda-no-table-attempt1.pid` | 6 | `4c259396a89f99fc71071b06cdd288e39ca6fe05c37732939a641d9f41e671d8` |
| `dispatcher/karda-no-table-attempt1.meta.env` | 503 | `0c38af3718e14c32274cf55d749dc48c97f30f44f2865f5472de0aa67add9257` |
| `dispatcher/karda-no-table-attempt1-sync.log` | 77 | `480acad04943105230202a6a7b4b280d6f21be1215ccf8dc756713db5b2b2850` |
| `dispatcher/karda-no-table-attempt1-sync.meta.env` | 547 | `b8e53a8d0774f71cb923dbbe598fb8df3a8ec2820b55be9851f45afedbcd4793` |
| `dispatcher/karda-no-table-attempt2-sync.log` | 77 | `8a8c787bcfc555c654f842108bea65f85ff98be4a5c5495157799729a3683dfd` |
| `dispatcher/karda-no-table-attempt2-sync.meta.env` | 546 | `c3c5ae39f8d045a9a57e07e9128d2e662ac142901339de77b5d5f618df0bc27f` |

## Raw baseline logs retained in the lane

The command logs were not copied. Their exact current paths, sizes, and hashes
are recorded for provenance.

| Existing path | Bytes | SHA-256 |
|---|---:|---|
| `/Users/angerman/Projects/zw3rk/cabol-karda-no-table-20260814/.glm-logs/karda-no-table-baseline-20260814/test-karda.log` | 1,001 | `cb94181551dd2a648c6435f8a1b3957846e06162b824f4d6c1ba542e8e74698a` |
| `/Users/angerman/Projects/zw3rk/cabol-karda-no-table-20260814/.glm-logs/karda-no-table-baseline-20260814/test-karda.exit` | 7 | `5dd689a3eb3a56c97ce8bc45648b5805c1946fa684e1c6396bc7e9e1e790f5a3` |
| `/Users/angerman/Projects/zw3rk/cabol-karda-no-table-20260814/.glm-logs/karda-no-table-baseline-20260814/test-karda-r2.log` | 13,788 | `435aecfb20e7f21bd2a4b9064ad357a339701d9202c174b427f5e8b9debec4bb` |
| `/Users/angerman/Projects/zw3rk/cabol-karda-no-table-20260814/.glm-logs/karda-no-table-baseline-20260814/test-karda-r2.exit` | 7 | `418a5c17f33c70e99b0cc0a07fce69191489cfedc94164bfa903785777c5bd4b` |
| `/Users/angerman/Projects/zw3rk/cabol-karda-no-table-20260814/.glm-logs/karda-no-table-baseline-20260814/examples-karda.log` | 4,039 | `7d08cf1301d88d9a6994bc8b5880793d087debcf6f0ffc7924eb71bb52954915` |
| `/Users/angerman/Projects/zw3rk/cabol-karda-no-table-20260814/.glm-logs/karda-no-table-baseline-20260814/examples-karda.exit` | 7 | `418a5c17f33c70e99b0cc0a07fce69191489cfedc94164bfa903785777c5bd4b` |
