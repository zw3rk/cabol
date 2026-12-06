# CardaLog examples

Authentic Edinburgh / ISO Prolog for Plutus V3 validators. Every file is a
real program compiled by `cardalog compile` (parse → check → `Cardano_ir` →
`Cardano_ir_lower.compile`); none is recognised by shape.

| File | What it shows |
|---|---|
| `english_auction_cu005.clog` | The CU-005 golden auction (OPEN-WORLD-GOLDEN-SPEC §2.3, byte-identical). User `:- data` functors, multi-clause Horn predicates, `count_all/3` + existential → one `EFindUnique`, `sum_all/3` folds, `=` as structural datum equality. |
| `spending_paid_to.clog` | Spending: `sum_all` over `tx_output/3`; two byte-identical outputs both count. |
| `minting_signed.clog` | Minting: the purpose payload (`Policy`) and a signer. |
| `rewarding_credential.clog` | Rewarding: `tx_withdrawal/4` + `count_all/3`. |
| `certifying_kind.clog`, `proposing_deposit.clog` | Certifying / Proposing: payload index `Index =:= 0`; the certificate / proposal body is not exposed (`_`). |
| `voting_role.clog` | Voting. |
| `family/fc00..fc07_*.clog` | The family contracts (always-accept, vesting, hello-owner, 2-of-3 multisig, one-shot NFT, vault, HTLC, gift). |
| `family/sub_param_*.clog` | SUB-PARAM-1: `:- param(Name, Type).` deployment values from a sidecar. |

## Language

```prolog
:- module(name, [entry/1]).            % exactly one entry predicate
:- use_module(cardano_plutus_v3).      % the ledger vocabulary
:- data bid/2 = [bid(pkh, integer) -> constr(0)].          % TRecord
:- data opt/0 = [some(bid) -> constr(0), none -> constr(1)]. % TVariant
:- param(owner, pkh).                  % SUB-PARAM-1 leading binder
:- mode(entry(in), semidet).           % optional; checked against inference
```

* Goals: calls, `=` (structural unification), `is`, `>= =< > < =:= =\=`,
  disjunction `;`, stratified negation `\+`, `sum_all/3`, `count_all/3`.
* The entry head is `entry(script_context(Tx, Redeemer, Info))` with `Info`
  one of `spending_script(Ref, just(Datum))`, `minting_script(Policy)`,
  `rewarding_script(Cred)`, `certifying_script(Index, _)`,
  `voting_script(Voter)`, `proposing_script(Index, _)`.
* Ledger relations: `tx_signed_by/2`, `validity_ends_before/2`,
  `validity_ends_at_or_before/2`, `validity_starts_at_or_after/2`,
  `validity_starts_after/2`, `out_lovelace/2`, `out_asset/4`, `out_pkh/2`,
  `out_script_hash/2`, `out_inline_datum/2`, `out_address/2`,
  `out_has_inline_datum/1`, `own_script_hash/3`, `decode_data/2`,
  `sha2_256/2`, and the generators `tx_output/3`, `tx_signer/3`,
  `tx_withdrawal/4`, `tx_input/4`, `tx_mint/5`.
* Byte constants are typed: `pkh('hex56')`, `policy_id/1`, `script_hash/1`,
  `asset_name/1` (≤ 32 bytes), `tx_id/1` (32 bytes), `bytes/1`, and `"text"`.

**UTXO multiplicity.** A generator carries its 0-based position
(`tx_output(Tx, Idx, Out)`), so identical outputs are separate elements.
`tx_output/2` (no index) is refused with `CLOG-E3122`.

**Committed vs boolean positions.** In the entry clause (and in a called
predicate whose clauses are exclusive by head pattern) each test is an
`ERequire`, so a reject names the goal that failed. Under `;`, `\+` and in
predicates with overlapping clauses a goal is a `TBool` test and the
predicate is a helper function that holds when any clause holds. A
predicate with one output argument is a det helper function.

## Refused with a located `CLOG-E*` diagnostic

`FACT` / `RULE` / `THRESHOLD` (E2820), cut `!` (E2811), `assert*` /
`retract*` (E2812), `call` / `findall` / … (E2813), `while` (E2821),
`->` (E2822), recursion (E2815), cyclic negation (E3201), unbound variables
in `\+` (E3110) and in arithmetic (E3101), nondeterministic modes (E3109).
`test/cardalog/test_clog_guardrails.ml` pins every row.

## Known gap

`tx_mint/5` (and so `family/fc04_nft_mint_one_shot.clog`) lowers correctly
but the Wave 1 backend rejects the result: its `TxMintFlattened` preamble
leaves `cir_inner_N` free (`BE-CPS-WF`). The fix belongs to
`src/backend/cardano_ir_lower.ml`, which this lane does not edit.
`test_clog_family.ml` skips the FC04 battery while the defect stands and
runs it unchanged once the backend compiles the program.
