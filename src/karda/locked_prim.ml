(* Karda locked surface: the primitive table (EP-KARDA M4).

   The ONLY Karda-side OCaml module that knows Plutus V3 shapes. Every
   other locked module reads Plutus V3 facts through this table
   ([Schema]) or through the Karda library's own declarations
   (src/karda/lib/PlutusV3.karda): tags, arities and field indices live
   here or there, nowhere else. The values below alias the pinned shared
   substrate (src/common/plutus_v3.ml, whose bytes a test pins); the
   table is the single Karda-side holder, so `grep Cabol_common.Plutus_v3`
   over src/karda/locked_*.ml hits only this file.

   Expression primitives live here too: [cast], [constrTag],
   [constrFields], [count] and [first] are calls the library and policy
   bodies spell as ordinary applications; [require] stays a statement
   form. The view-primitive registry (TxInfo.signatories and friends,
   lowered through this table under library-declared names) joins in
   M4-step3. *)

module P = Cabol_common.Plutus_v3

(** The locked pipeline's Plutus V3 schema access (see above). *)
module Schema = P

(** The context-shape counts the ScriptContext decode checks (M4: the
    prim-table copies of the ScriptContext/TxInfo declaration shapes —
    Plutus V3 schema facts live here or in the Karda library, nowhere
    else). *)
let script_context_field_count = 3
let txinfo_field_count = 16

(** Data-encoding tags the views compare (V3 Data Bools are Constr 0/1;
    the payment credential is Constr 0 for a pubkey hash, Constr 1 for a
    script hash). *)
let data_true_tag = 1
let credential_script_tag = 1

(** Declared [PlutusV3.PubKeyHash]: a payment key hash is 28 bytes.
    PasCard's [expect_bytes28] is the same width. It is not a check of
    every byte string (a transaction id and a [TxOutRef] id are any
    length). *)
let pub_key_hash_bytes = 28

(** View prims: TxInfo views lower through these, keyed by the
    library-declared dotted name (the view declaration's [vprim], after
    alias resolution). The checker reaches a view's lowering only through
    this registry — never source text. *)
type view_prim =
  | V_signatories
  | V_validity_from
  | V_validity_to
  | V_mint_asset
  (* Residual-closure 2026-10-05 stage R4 lane R4MV: the mint census
     views (the per-policy distinct-name census and the whole-mint
     census) — TxInfo.mint reads like V_mint_asset. *)
  | V_mint_count_at
  | V_mint_count
  (* Extension A (r2 lane 90): the outputs paid-to view — TxInfo.outputs
     reads like V_signatories (a list), lowered by the S1 Set-parity
     distinct-outputs fold. *)
  | V_paid_to
  (* Extension F (r2 lane 90): the per-row inputs/mint views — TxInfo
     lists walked element-wise, lowered by materializing folds. *)
  | V_inputs_txid
  | V_inputs_index
  | V_mint_policy
  | V_mint_quantity

let view_prim_of_name = function
  | "TxInfo.signatories" -> Some V_signatories
  | "TxInfo.validity.from" -> Some V_validity_from
  | "TxInfo.validity.to" -> Some V_validity_to
  | "TxInfo.mint.asset" -> Some V_mint_asset
  | "TxInfo.mint.count_at" -> Some V_mint_count_at
  | "TxInfo.mint.count" -> Some V_mint_count
  | "TxInfo.outputs.paid_to" -> Some V_paid_to
  | "TxInfo.inputs.txid" -> Some V_inputs_txid
  | "TxInfo.inputs.index" -> Some V_inputs_index
  | "TxInfo.mint.policy" -> Some V_mint_policy
  | "TxInfo.mint.quantity" -> Some V_mint_quantity
  | _ -> None

(** Calls the checker resolves through the primitive table when no
    lambda or projection of that name is in scope. *)
let expression_prims =
  [ "cast"; "constrTag"; "constrFields"; "count"; "first"; "field"; "sha256"; "sha3_256"; "int" ]

(** Names no library lambda, type, view or combinator may reuse
    (the expression prims plus the [require] statement form). *)
let reserved = "require" :: expression_prims

let is_expression_prim (name : string) : bool =
  List.mem name expression_prims

let is_reserved (name : string) : bool = List.mem name reserved
