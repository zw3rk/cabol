# WO GEN-6 CardaLog

ACL: `src/cardalog` `test/cardalog` `examples/cardalog`

## Do now

`try_fc06_claim_exact` requires fact names `buyer`/`hashlock` and head
`fc06_claim`. Add a **generic** sha256+signer port with user names
(same slot graph). Named FC06 remains a fallback.

Example (adjust predicates to the real sha256/redeemer slots if
`sha256_eq` is not the public spelling — prefer the enrolled
`tx_redeemer` + digest fact graph already used by the FC06 port):

User names `payee` / `lock` / `go` instead of `buyer` / `hashlock` /
`fc06_claim`. Digest is 64 hex. Eval: matching preimage accepts; digest
as preimage rejects (W10-D004).

1. Generic port must not steal extra paid/validity legs.
2. GEN-5 helper DAG and mint-only `go :- mints_exactly_one` still compile.
3. Extra ghost still fail-closes.

## Tests

- − user-named sha256+signer compiles; eval preimage vs wrong bytes.
- + named `fc06_claim`/`buyer`/`hashlock` still compiles (inline or skip
  if it needs family files — prefer inline).
- + GEN-5 mint-only still compiles.
- − extra ghost / malformed digest fail-close.

Focused dune tests + commit.
