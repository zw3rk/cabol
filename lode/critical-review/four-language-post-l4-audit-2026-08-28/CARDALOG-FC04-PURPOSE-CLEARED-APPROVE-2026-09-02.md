# APPROVE

Base: `42a9951d2a28552aa3f29c59f1a879bb3532c06b`  
Head: `25ec652e7089abdeddf81286fca5a71dae1a8436`

No blocking findings.

## Blocker closure

- Fake `% :- purpose(minting).` comments cannot bypass STATUS. The real FC04 source plus that comment and `/dev/null` STATUS produced 6/7: only the purpose-honesty assertion failed.
- STATUS contains the exact case-sensitive sentence with `+`:
  `purpose implied by residual mint legs + backend Minting gate.`
- [`authority_spent` and `mints_exactly_one`](/Users/angerman/Projects/zw3rk/cabol-postl4-d123-r2/examples/family/contracts/FC04-nft-mint-one-shot/cardalog/port.clog:3) select `compile_minting_legs`.
- The backend records `Script_context.Minting`; the focused runtime accepts Minting and rejects Spending.
- The CardaLog lane commits change only `test/cardalog/**`. Controller GREEN owns the shared STATUS and manual-hash update.
- The rejected alternate document commit `65f41abbb` is not an ancestor of the approved head.
- The generated C32 block is unchanged: 519 bytes, SHA-256 `97c2012bf662671b8acf2af7163f641a964355ebcba66cf6de1c18af38e4e215`.
- The refreshed manual hash is correct: `5c10756d60456a10200b7decf9ed5aa863f146e3773f17a8998234ed13a72bca`.

## Verification

Commands ran through `nix develop`:

- Focused FC03/FC04: head 7/7; exact base 5/5.
- RED-equivalent state using the exact base STATUS: 6/7, exactly one honesty failure.
- `timeout 2400 nix develop -c make test-cardalog`: passed 701 reported cases; all five CardaLog examples compiled.
- `dune build @install`: passed.
- Installed CardaLog public profile: 10/10.
- Atomic publication: 15/15.
- Installed clients: 2/2 and 3/3.
- `scripts/test/family/test_l4_public_compile_profiles.sh`: all four profiles passed.
- `make test-family-portfolio`: 30/30.
- `make test-family-native-identity`: 5/5.
- `make check-family-contract-coverage-generated`: passed at base and head.
- `git diff --check 42a9951d2..25ec652e7`: passed.
- Prohibited attribution scan: zero.
- Base and head worktrees: clean.

One unrelated C7 cost-reporting probe printed “unavailable”; its suite and the full target still passed.

## Base/head identity

The unchanged source blob is `65808b696745b9318feff066f75141ddbe483324`. Base and head executables compiled it using identical source and output paths:

| Output | Bytes | SHA-256 | Comparison |
|---|---:|---|---|
| Pretty UPLC | 41,330 | `aedee4ac06c637d23ba329d2babee669660c8c201a9a5aecc493e57be5323504` | identical |
| Compact UPLC | 28,716 | `c986a3368667e5f7ef8a749906553d34f0c2933c1e123a8aa34d00fb6cdb91fd` | identical |
| Source map | 16,125 | `218f50526019c0bf03b7fd402077534afc5178f466aacaeb48450fb413a95891` | identical |
| Fingerprint | 32 | `3898e4fb7162f877cd9f918e63599a8286a34f595b4e402fe317242ef3322232` | identical |
| Blueprint | 1,516 | `caf41757facd7acef0da25df179972fcc57cfbb8e47dae53ecf3ed93c44f2b8e` | identical |

No compiler or public-API path changed. Installed comparison found 43 CardaLog CMIs and 26 MLIs with identical inventories and bytes.

## D123 handoff

Accept exact head `25ec652e7`. CardaLog’s FL-W1-04 half is closed. D123 may proceed to FL-W1-05 using FC04’s corrected Minting identity. This approval does not cover AdaBasic or the later L4 rebuild.

The `plannotator-review` UI returned no annotations and remained idle, so I closed it and completed the independent command-level review. No source edit, commit, global installation, or push was made.
