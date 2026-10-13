# Claim verification — upstream opcodes/VM/preimage + our-tree transcript-binding state

- Verifier: claim-verifier (fresh context, GLM-5.3), 2026-10-04
- Upstream tree (READ-ONLY): `implementer/midnight-r4/upstream/ledger/`
- Our tree (READ-ONLY): repo root `/Users/angerman/Projects/zw3rk/cabol`
- Method: direct reads at the cited locations plus targeted greps; no scripts
  re-executed, no files modified outside this report. Line numbers are as read
  this session.

## Verdict: VERIFIED — all six claims, no discrepancies

---

## Claim 1 — `onchain-vm/src/ops.rs`: Member variant + FieldRepr opcodes — VERIFIED

- **Member variant**: `ops.rs:160` — `Member,` (unit variant of the `Op`
  enum, between `Concat { cached, n }` at 152 and `Rem { cached }` at 161).
  "Near line 160" — exact at 160.
- The opcode encodings live in `impl<D: DB> FieldRepr for
  Op<ResultModeVerify, D>` / `fn field_repr` at `ops.rs:399-400`, so
  "FieldRepr opcodes" names the right impl:
  - **Popeq** `ops.rs:415-418`: `writer.write(&[(0x0c + *cached as u8).into()])`
    → 0x0c uncached / 0x0d cached, then `result.field_repr(writer)`. ✓
  - **Push** `ops.rs:427-430`: `0x10 + *storage as u8` → 0x10 / 0x11. ✓
  - **Member** `ops.rs:437`: `writer.write(&[0x18.into()])`. ✓
  - **Dup** `ops.rs:440`: `(0x30 | *n).into()`. ✓
  - **Idx** `ops.rs:442-458`: opcode =
    `match (*cached, *push_path) { (false,false)=>0x50, (true,false)=>0x60,
    (false,true)=>0x70, (true,true)=>0x80 } | (path.len() as u8 - 1)`
    (base OR len-1, lines 448-453; each path entry then gets
    `entry.field_repr(writer)` at 456). Matches "0x50-0x80|(len-1)". ✓
  - **Ins** `ops.rs:460-461`: `(0x90 | *n)` uncached / `(0xa0 | *n)` cached. ✓

Checked by: Read `ops.rs:120-260`, Read `ops.rs:405-470`, and
`grep -n "0x0c|…|Ins" ops.rs` (showed the match arms at 415-461);
impl header confirmed via `grep -n "impl.*FieldRepr|fn field_repr" ops.rs`.

## Claim 2 — `onchain-vm/src/vm.rs`: Idx absent map key → Null; Member exec — VERIFIED

- **Idx / absent map key** `vm.rs:203-212`: the `StateValue::Map(map)` arm of
  the read-eval (branch spans exactly lines 203-212):
  ```rust
  let res = map.get(key).map(|sp| (*sp).clone())
                 .unwrap_or(StateValue::Null);   // line 207
  ```
  → an absent map key yields `StateValue::Null` (only a cached cache-miss
  errors at 208-209). Contrast: out-of-bounds *array* indices error with
  `TypeError` at `vm.rs:188-193`; `BoundedMerkleTree` out-of-range errors with
  `MissingKey` at 216-217. Exactly as claimed for maps.
- **Member exec** `vm.rs:671-698`: arm `Member => {` opens at 671; pops the key
  (`stack.pop().unwrap().0.as_cell()?` line 672), pops the map
  (`stack.pop().unwrap().0.value` line 673), accounts gas via
  `member_constant` + key-size/container-log-size coefficients plus
  `read_map(map.log_size(), true)` (line 681), then pushes
  `StateValue::Map(map) => map.contains_key(&key)` as an `AlignedValue`
  (lines 682-697). Non-map containers raise
  `TypeError("attempted to check membership, only map is supported")`
  (lines 688-691). "Pops key+map, pushes contains_key" — exact.

Checked by: Read `vm.rs:185-230` and `vm.rs:655-720`.

## Claim 3 — `onchain-vm/src/result_mode.rs:47-59`: verify-mode ReadMismatch — VERIFIED

`impl ResultMode<D> for ResultModeVerify` (struct declared at line 42);
`fn process_read` spans **exactly** lines 47-59:

```rust
if expected != actual {                       // line 51
    Err(OnchainProgramError::ReadMismatch {   // line 52
        expected: expected.clone(),
        actual: actual.clone(),
    })                                         // line 55
} else { Ok(None) }
```

Checked by: Read `result_mode.rs:30-79`.

## Claim 4 — `ledger/src/construct.rs` + `ledger/src/verify.rs` — VERIFIED

- **`construct.rs:549-554`** — exactly lines 549-554:
  ```rust
  let mut public_transcript_outputs = Vec::new();
  for op in &public_transcript_ops {
      if let Op::Popeq { result, .. } = op {
          result.value_only_field_repr(&mut public_transcript_outputs);
      }
  }
  ```
  `public_transcript_outputs` = the value-only field reprs of every popeq
  `result` in the concatenated guaranteed+fallible public transcript ops
  (collected at lines 530-540). ✓ (Adjacent context: `public_transcript_inputs`
  is built at 542-547 from `op.field_repr` of *every* transcript op, and the
  resulting `ProofPreimage` is constructed from line 560 onward.)
- **`verify.rs` `public_inputs()`** — single occurrence, found by
  `grep -n "fn public_inputs" verify.rs` → **`verify.rs:1868`**:
  `pub fn public_inputs(&self, binding_com: Pedersen) -> Vec<Fr>` (lines
  1868-1882). It pushes `self.binding_input(binding_com)` and
  `self.communication_commitment`, then `op.field_repr(&mut res)` for **every**
  op of `guaranteed_transcript` (1871-1875) and every op of
  `fallible_transcript` (1876-1880). ✓

Checked by: Read `construct.rs:520-565`, Read `verify.rs:1855-1895`, grep.

## Claim 5 — `transient-crypto/src/proofs.rs:697-729`: ProofPreimage fields — VERIFIED

Derives at 697-712 (`#[tag = "proof-preimage"]` at 711), struct body
`pub struct ProofPreimage { … }` at **713-729**, closing brace at 729
(`tag_enforcement_test!` at 730). Fields, in declaration order, are **exactly
seven** and exactly the claimed list — nothing more:

| # | Field | Line |
|---|-------|------|
| 1 | `inputs: Vec<Fr>` | 715 |
| 2 | `private_transcript: Vec<Fr>` | 717 |
| 3 | `public_transcript_inputs: Vec<Fr>` | 719 |
| 4 | `public_transcript_outputs: Vec<Fr>` | 721 |
| 5 | `binding_input: Fr` | 723 |
| 6 | `communications_commitment: Option<(Fr, Fr)>` | 726 |
| 7 | `key_location: KeyLocation` | 728 |

**No membership/Merkle field**: `grep -n
"ProofPreimage|membership|Merkle|merkle" proofs.rs` returned only ProofPreimage
hits (170, 178, 684, 688, 713, 730, 732) — **zero** occurrences of
"membership", "Merkle", or "merkle" anywhere in `proofs.rs`. Additionally,
`grep -rn "struct ProofPreimage" ../src` shows the struct is declared only
here in `transient-crypto/src`. ✓

Checked by: Read `proofs.rs:680-754`, two greps.

## Claim 6 — our tree, four locations — VERIFIED

- **`src/midnight/direct_zkir_emit.ml:4135-4141`** — the `(* Lane S:
  transcript-binding model. When true, ledger reads bind via PublicInput ops,
  witness returns via PrivateInput ops, query programs are declared per
  transcript op, and num_inputs covers the input leg only (proof-server 8.0.3
  binding rules; see collect_transcript_queries below). False preserves the
  legacy static-snapshot behavior bit-identically for pure/exotic circuits. *)`
  comment occupies 4135-4140 and the flag
  `mutable transcript_binding_model : bool;` is at **4141** (field of
  `ir_source_emit_context`, declared at 4123). Exactly the claimed "flag +
  comment". ✓
- **`src/midnight_audit/proof_adapter/src/lib.rs:850-852`** — inside the
  `ProofPreimage { … }` literal starting at 848:
  - 850 `private_transcript: Vec::new(),` (empty)
  - 851 `public_transcript_inputs: vec![input_low, input_high],` — carries only
    the hash-input limbs (the same `input_low`/`input_high` fed to
    `transient_commit(&[input_low, input_high, output_low, output_high][..], …)`
    at 842-845)
  - 852 `public_transcript_outputs: Vec::new(),` (empty)
  ✓ Empty private/public transcript vectors, hash inputs excepted.
- **`src/midnight/failure_surface_inventory.ml:556-557`** — inside the
  `"emitter-map-blocked"` entry (`failure = "in-circuit map membership/binding
  (R4 blocked state)"`, line 551), the `codes` list carries exactly
  `"membershipProofBound=false"` (line **556**) and
  `"selectedValueMembershipBindingBound=false"` (line **557**), alongside the
  two unbound-constraint codes at 554-555. ✓ The hardcoded-false membership
  booleans are inventoried exactly there.
- **`test/golden/midnight/map_insert_abi/contract.midnight-exec.json.golden`** —
  the file has one `circuits` array (line 10) with a **single** element, so
  `circuits[0]` is that circuit: `"status": "unavailable"` at line **20**, with
  `unavailable.reason = "exec-ir-cells-unavailable"` (line 22) and
  `unavailable.detail = "unknown-compact-type: Map<Bytes<32>, Uint<64>>"`
  (line **23**; also echoed in top-level `notes[0]` at line 34). ✓
  (Note: the *top-level* `status` is `"partial"` at line 7 — a different field;
  the claim names `circuits[0]`, which is `"unavailable"`. No conflict.)

Checked by: Read `direct_zkir_emit.ml:4120-4154`, Read
`proof_adapter/src/lib.rs:835-869`, Read `failure_surface_inventory.ml:545-565`,
Read the whole golden file (36 lines / 1117 bytes) plus
`grep -o "unknown-compact-type|status" contract.midnight-exec.json.golden`.

---

## Not run / limitations

- No Rust builds, tests, or cargo invocations were performed (read-only
  verification of cited line ranges; the ask named no build/run checks).
- No state-changing, git, dune, docker, or network operations.
- Line numbers are pinned to the trees as read on 2026-10-04
  (`implementer/midnight-r4/upstream/ledger/` snapshot and repo working tree
  on branch `integration/corpus-idiomatic-translation-20260917`).
