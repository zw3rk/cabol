# Hermetic Blaster product fixtures

## `product_gated/`

Structural characterization tree used by
`scripts/test_blaster_product_optimize.sh` when a live
`.blaster-lake-cache` package is absent or as the seed for
stale/third-mode upgrade unit tests.

### Provenance (upstream revs)

Pinned from the CABOL lake-manifest dependency set used by generated
Blaster projects (see also `.blaster-lake-cache/lake-manifest.json`):

| Package | Upstream | Rev (inputRev) |
|---------|----------|----------------|
| Blaster | https://github.com/input-output-hk/Lean-blaster | `402f6d22c1fc42e6e26255faac77e15b2450e4ab` |
| CardanoLedgerApi | https://github.com/input-output-hk/CardanoLedgerApiBlaster | `577e3eb03b5be09354cfdb1c0d0c12e9e16541a0` |
| PlutusCore | https://github.com/input-output-hk/PlutusCoreBlaster | `0cc9b4604afc33eb3df9c1d44faeeadf63044869` |

Fixture content is a **product-gated slice** of Blaster Command/Optimize
modules (not a full package clone). It ships the product root-cache gate,
budget instrumentation, and soft `isGenericParam` bvar branch expected after
`scripts/patch_blaster_optimize_product.py`.

Tree content hash (SHA-256 of sorted `shasum -a 256` over all files under
`product_gated/`, then outer SHA-256), measured 2026-07-30:

```text
43189dc4fcdc8a98808924858e82e4f57f11a53d665b18edb660c97bf8dfa6bb
```

Recompute:

```bash
find test/blaster_product_fixtures/product_gated -type f | sort \
  | xargs shasum -a 256 | shasum -a 256
```

### Pristine full-apply path (unpatched → product_complete)

Optional characterization (also covered by
`make test-blaster-product-optimize`):

1. Copy `product_gated` to a scratch dir.
2. Strip `useRootRewriteCache` / replace classifier with third-mode or
   unconditional-root form (test script does this).
3. Run `python3 scripts/patch_blaster_optimize_product.py <scratch>`.
4. Assert `product_complete` and fall-through gated classifier.

Live lake path: apply the same productize script to
`.blaster-lake-cache/.lake/packages/Blaster` or a generated project's
`.lake/packages/Blaster`.
