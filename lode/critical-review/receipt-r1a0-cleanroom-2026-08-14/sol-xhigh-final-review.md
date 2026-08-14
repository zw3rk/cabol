FAIL — do not integrate `76cb5eeb907b7c6e6af92ea843f44f6bfe17e99a`.

Findings:

1. High — installed-boundary checks can report false PASS.

   - [test_receipt_r1_api_boundary.sh:45](/Users/angerman/Projects/zw3rk/cabol-receipt-r1a0-cleanroom-20260814/scripts/test/family/test_receipt_r1_api_boundary.sh:45) through line 50 grep the whole shared `cabol/META`, not the `family_evidence` stanza. Another stanza already has `requires = "cabol.common yojson"`, so a wrong extra dependency in `family_evidence` can pass.
   - Lines 121–128 insert a fake earlier CABOL package and assert that it wins lookup. They never apply the prefix-boundary rejection to that poisoned lookup. Removing the real path check at lines 39–40 would not make this mutation fail.
   - Fix: extract and validate only the complete `family_evidence` stanza. Factor the prefix check into one function and prove the poisoned lookup makes that function fail.

2. High — compile-negative and equality controls are not mutation-sound.

   - [test_receipt_r1_api_boundary.sh:100](/Users/angerman/Projects/zw3rk/cabol-receipt-r1a0-cleanroom-20260814/scripts/test/family/test_receipt_r1_api_boundary.sh:100) through line 119 accepts any compiler failure without checking the expected inaccessible symbol or abstraction diagnostic.
   - The nominal-representation probe at line 109 checks only `Language_id`. Any one of the other seven types could become a string alias while all 28 pair checks still fail.
   - The guessed `.create` probes would not detect exposed record representations for `Identity.t`, `Route_authority.t`, `Parsed.t`, or `Accepted.t`.
   - [test_receipt_r1.ml:166](/Users/angerman/Projects/zw3rk/cabol-receipt-r1a0-cleanroom-20260814/test/family/test_receipt_r1.ml:166) through line 186 has eight negative equality mutations but no equal positive control; an `Identity.equal` that always returns false passes.
   - Fix: require exact diagnostics, probe all eight representations, add record-projection/construction negatives for opaque types, and add reflexive/equivalent-identity equality controls.

3. Medium — the 16 KiB cap is not an allocation bound.

   - [cabol_family_evidence.ml:741](/Users/angerman/Projects/zw3rk/cabol-receipt-r1a0-cleanroom-20260814/src/family_evidence/cabol_family_evidence.ml:741) copies the complete caller buffer before checking its length at line 744. An oversized input can force an unbounded second allocation before returning `Input_too_large`.
   - Fix: check `Bytes.length` first, then copy inputs of at most 16,384 bytes.

4. Medium — unknown-field locations are not safe JSON paths.

   - [cabol_family_evidence.ml:503](/Users/angerman/Projects/zw3rk/cabol-receipt-r1a0-cleanroom-20260814/src/family_evidence/cabol_family_evidence.ml:503) concatenates a decoded, caller-controlled key directly after `$.`; lines 608–611 use it for unknown fields. Escaped newlines, dots, and brackets can produce invalid or log-injecting locations.
   - Fix: use escaped bracket notation such as `$["..."]`, or report `$` plus a separately escaped field name.

Verified positives:

- One standard wrapped root package and root CMI.
- Eight currently abstract, pairwise nominal types.
- Opaque `Identity`, `Route_authority`, `Parsed`, and `Accepted`.
- Exactly one literal empty authority registry.
- No synthetic profile, D1 model, process/filesystem code, or authority-bearing subordinate module.
- Fixed-order authorization comparison.
- Exact 355-byte golden and required raw/identity digests.
- Exact seven-file ACL; only manager-owned `.luna-wo/` remains untracked.
- Parity authority blobs remain exactly `1e8e55d5…`, `c77c9313…`, `678b89cd…`, and `155a6b0a…`.

Disposable verification passed: build/install, 20/20 focused tests, installed byte/native consumers, reported 28+8 nominal checks, 3/3 SHA tests, `bash -n`, and `git diff --check`. Those green results do not overcome the false-positive mandatory controls.

Scoped claim: the commit contains a promising strict identity parser and a genuinely empty sealed authority. It does not yet establish an acceptable R1-A0 receipt-authority boundary, does not close S-03, and authorizes no route, receipt, or parity cell.
