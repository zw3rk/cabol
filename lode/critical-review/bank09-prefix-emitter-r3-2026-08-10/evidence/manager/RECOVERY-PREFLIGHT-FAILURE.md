# B-T0-R3 recovery preflight result

Date: 2026-08-10

Classification: **DEFERRED-MEASUREMENT before Luna attempt 2**.

The exact Sol-approved command was run once:

```text
/etc/profiles/per-user/angerman/bin/timeout 120 /usr/bin/python3 /Users/angerman/Projects/zw3rk/cabol-bank09-prefix-trace-r3/.glm-wo/bank09-t0-r3/RECOVERY-PREFLIGHT.py
```

Top-level exit: `2`.

The inner `nix develop --command` invocation exited `0` and selected every
frozen path correctly:

```text
elan=/nix/store/csjjw37irpwbs3am2nz75kxbz3kdjd28-elan-4.1.1/bin/elan
lake-proxy=/nix/store/csjjw37irpwbs3am2nz75kxbz3kdjd28-elan-4.1.1/bin/lake
lean-proxy=/nix/store/csjjw37irpwbs3am2nz75kxbz3kdjd28-elan-4.1.1/bin/lean
lake-selected=/Users/angerman/.elan/toolchains/leanprover--lean4---v4.24.0/bin/lake
lean-selected=/Users/angerman/.elan/toolchains/leanprover--lean4---v4.24.0/bin/lean
```

The exact frozen oracle nevertheless failed because `nix develop` also emitted
the repository shell hook banner on stdout and the expected dirty-tree warning
on stderr. The approved preflight required stdout to contain only the five path
lines and stderr to be empty. Receipt field `oracleMatch` is therefore `false`.

Durable receipt:

- path: `.glm-wo/bank09-t0-r3/RECOVERY-PREFLIGHT-RECEIPT.json`
- SHA-256:
  `506672a748e1bc667a441d9969f93fdaad34554878794e384f20719347d00726`
- bytes: `2,527`
- inner exit: `0`
- `invokedLean`: `false`
- `oracleMatch`: `false`

This is an approved-oracle/environment-output mismatch, not evidence against
the Lean design. The receipt is exclusive and must not be deleted, replaced,
or rewritten to retry. Per the accepted recovery work order, a failed or
pre-existing receipt stops recovery before dispatch.

No Luna attempt 2, Lean, Lake, preparation, overlay generation, product replay,
S1 charge, commit, push, or deployment occurred. The canonical ledger still
contains exactly the immutable `s1-green` and `s1-repair` rows with their
original hashes; `s1-red` and `s1-matrix` remain absent. Claim boundary is
unchanged.
