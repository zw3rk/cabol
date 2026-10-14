(** Gap-closure 2026-10-03 lane V-A: residual lowering for the typed
    multi-asset value predicates (WO-VA).

    This module owns the checked-Core shapes of the four lane-V-A predicate
    builtins and lowers a SPENDING validator whose body decodes its datum
    once (WITH DATUM AS <record>) and states only lane-V-A REQUIRE legs
    before ACCEPT:

    - OUTPUTS_PAY_ASSET_AT_LEAST(beneficiary, policy, name, bound)
    - INPUTS_PAY_ASSET_AT_LEAST(policy, name, bound)
    - MINTS_ASSET_AT_LEAST(policy, name, bound)
   - MINTS_ASSET_EXACTLY(policy, name, quantity)   (R4MV: the exact-
     quantity spending-side mint read; a negative quantity is a burn)
    - OUTPUT_PAID_ANY_ASSET(beneficiary, policy, name)

    It does not inspect source paths, source bytes, contract names, or
    validator names. Bodies this module does not own return [Not_applicable]
    and fall through to the CONTEXT residual / structural routes, which
    reject mixed or unsupported bodies with their own located diagnostics.

    Semantics (per the shared ledger Data layout, fail-closed):

    - TxOut = Constr 0 [Address, Value, OutputDatum, Maybe Script]; a wrong
      tag or a non-Map Value fails closed (error/reject). Address = Constr 0
      [Credential, Maybe Staking]: a Credential tag outside 0/1 errors; the
      Script credential (tag 1) cannot match a pubkey beneficiary and skips
      that output; the PubKey credential (tag 0) compares its hash bytes.
    - A Value is Map CurrencySymbol (Map TokenName Integer): the walk finds
      the (policy, name) entry; an absent asset contributes quantity 0, so a
      [>= bound] predicate honestly fails against a positive bound and
      honestly succeeds only for bound 0.
    - Bounds read from datum fields carry the enrolled paid leg's runtime
      non-negative guard (a negative bound is trivially true and rejected);
      literal bounds are already rejected at check (ABAS-E2261).
    - List walks are bounded by the approved enrolled profile (8 outputs,
      64 inputs) and the mint policy walk by 64 policies; exceeding a bound
      errors (reject) rather than truncating. Inner token-name maps are
      walked unbounded, mirroring the enrolled Value walk. Unlike the
      enrolled lovelace leg's Set-semantics dedup, these walks sum every
      listed element: two distinct-but-identical change outputs are two
      payments, and collapsing them would undercount a real transaction.
    - The running script's own outputs are not addressable: an own-script
      credential would need ScriptInfo reference resolution (lane I-*
      substrate), so only the pubkey variants ship (WO-VA constraint 2).

    Gap-closure 2026-10-03 lane I-A extends this route with the own-script
    identity + credential equality legs (WO-I-A):

    - OWN_SCRIPT_CREDENTIAL_EQ(credential) — the datum-declared Credential
      equals the running script's own script credential. Equality is
      bytewise on the credential payload (WO-I-A constraint 3); both
      well-formed credential shapes (PubKey tag 0, Script tag 1) are
      decoded, a wrong tag or field shape fails closed.
    - OUTPUTS_PAY_ASSET_AT_LEAST_TO_OWN_SCRIPT(policy, name, bound) and
      OUTPUT_PAID_ANY_ASSET_TO_OWN_SCRIPT(policy, name) — the party-keyed
      forms of the two beneficiary-carrying lane V-A probes, with the
      beneficiary fixed to the running script's own script credential: an
      output counts only when its address carries a Script credential (tag
      1) whose payload equals the own payload (PubKey-credential outputs
      skip).

    Own identity is read from the transaction context only: ScriptInfo's
    Spending TxOutRef is resolved against TxInfo.inputs (a candidate input
    matches only when BOTH of its TxOutRef components hold — the bytewise
    transaction id AND the integer output index; input ordering is chosen
    by the transaction author, so a same-index/different-txid candidate
    must be skipped — walk bounded by the enrolled input profile), and
    the matched input's address must carry a Script credential whose payload
    becomes the own script hash. A pubkey-credential own input, a missing
    own input, or any malformed shape on the path fails closed (error /
    reject); the compiler never hashes a label to invent an identity
    (FAM-2). Each identity leg is a self-contained subtree: it resolves its
    own credential through one [own_credential_parts] walk (a small
    continuation body — the shape the backend codegen is known to preserve;
    the identity legs of one body each walk the inputs independently, which
    is bounded by the enrolled input profile) and hands the payload to the
    leg term, exactly like the lane V-A legs' independence. Credential-typed
    datum fields are planned only for bodies stating at least one identity
    leg, so every lane-V-A-only program keeps its exact previous route and
    diagnostics. *)

module Core = Basic_core
module Builder = Cabol_backend.Cps_builder
module Input = Cabol_backend.Backend_input
module Config = Cabol_backend.Backend_config
module Artifacts = Cabol_backend.Backend_artifacts
module Compile = Cabol_backend.Compile
module Runtime = Basic_signer_runtime
module Gate = Cabol_backend.Purpose_gate
module C = Cabol_cps.Cps_ast
module Layout = Cabol_kernel.Script_context.Layout

type attempt =
  | Not_applicable
  | Compiled of Compile.compile_outcome
  | Lowering_error of Syntax.error

let malformed_core = "ABAS-VA-CORE"

let mk_error span code message = { Syntax.code = code; span; message }

let error_at span code message = Error (mk_error span code message)

let ( let* ) = Result.bind

(* Enrolled profile limits for the walked collections. *)
let max_outputs = 8
let max_inputs = 64
let max_policies = 64

let outputs_overflow = "AdaBasic value predicate output overflow"
let inputs_overflow = "AdaBasic value predicate input overflow"
let mint_overflow = "AdaBasic value predicate mint policy overflow"

type supply = {
  mutable next : int;
  mutable locations : (string * Cabol_common.Ast.loc) list;
}

let fresh supply label span =
  let name = Printf.sprintf "adabasic_value_%s_%d" label supply.next in
  supply.next <- supply.next + 1;
  supply.locations <- (name, Runtime.backend_loc span) :: supply.locations;
  name

let sp_of (span : Syntax.span) = Runtime.builder_span span

let v sp name = Builder.var sp name
let i sp n = Builder.int sp n

let lambda parameter body =
  C.TApp (C.TValue (C.VBuiltin "lambda"), [ C.TVar parameter; body ])

let fix body = C.TApp (C.TValue (C.VBuiltin "fix"), [ body ])

(* ------------------------------------------------------------------ *)
(* CPS shape helpers                                                   *)

(* List projection: exactly [index] tails then a head, binding [field_var].
   A shorter list fails the list builtins (fail closed). *)
let list_field supply span ~label ~from_var ~index ~field_var body =
  let sp = sp_of span in
  let rec tails remaining current =
    if remaining = 0 then
      let head_k = fresh supply (label ^ "_head_k") span in
      Builder.letcont sp head_k [ field_var ] body
        (Builder.prim sp C.PHeadList [ v sp current ] head_k)
    else
      let tail_k = fresh supply (label ^ "_tail_k") span in
      let tail = fresh supply (label ^ "_tail") span in
      Builder.letcont sp tail_k [ tail ] (tails (remaining - 1) tail)
        (Builder.prim sp C.PTailList [ v sp current ] tail_k)
  in
  tails index from_var

(* Exact-arity list shape: [expected] elements then nil; a longer list is a
   shape mismatch and errors (fail closed), mirroring the shared decoders. *)
let exact_list supply span ~label ~from_var ~expected body =
  let sp = sp_of span in
  let rec tails index current =
    if index = expected then
      let null_k = fresh supply (label ^ "_shape_null_k") span in
      let is_null = fresh supply (label ^ "_shape_is_null") span in
      Builder.letcont sp null_k [ is_null ]
        (Builder.if_ sp (v sp is_null) body
           (Builder.error sp (label ^ " has the wrong field count")))
        (Builder.prim sp C.PNullList [ v sp current ] null_k)
    else
      let tail_k = fresh supply (label ^ "_shape_tail_k") span in
      let tail = fresh supply (label ^ "_shape_tail") span in
      Builder.letcont sp tail_k [ tail ] (tails (index + 1) tail)
        (Builder.prim sp C.PTailList [ v sp current ] tail_k)
  in
  tails 0 from_var

(* Constr decode: unwrap, check the tag, deliver the field list. A wrong tag
   errors [reject_message] (fail closed). *)
let constr_tagged supply span ~label ~from_data ~tag ~reject_message
    ~fields_var body =
  let sp = sp_of span in
  let pair_k = fresh supply (label ^ "_pair_k") span in
  let pair = fresh supply (label ^ "_pair") span in
  let tag_k = fresh supply (label ^ "_tag_k") span in
  let tag_var = fresh supply (label ^ "_tag") span in
  let tag_ok_k = fresh supply (label ^ "_tag_ok_k") span in
  let tag_ok = fresh supply (label ^ "_tag_ok") span in
  let fields_k = fresh supply (label ^ "_fields_k") span in
  Builder.letcont sp pair_k [ pair ]
    (Builder.letcont sp tag_k [ tag_var ]
       (Builder.letcont sp tag_ok_k [ tag_ok ]
          (Builder.if_ sp (v sp tag_ok)
             (Builder.letcont sp fields_k [ fields_var ] body
                (Builder.prim sp C.PSndPair [ v sp pair ] fields_k))
             (Builder.error sp reject_message))
          (Builder.prim sp C.PEq [ v sp tag_var; i sp tag ] tag_ok_k))
       (Builder.prim sp C.PFstPair [ v sp pair ] tag_k))
    (Builder.prim sp C.PUnConstrData [ v sp from_data ] pair_k)

(* ScriptContext → TxInfo data and ScriptInfo. Mirrors the shared decoder:
   ScriptContext = Constr 0 [TxInfo; Redeemer; ScriptInfo]. *)
let decode_script_context supply span ~context_var ~txinfo_var
    ~script_info_var body =
  let sp = sp_of span in
  let sc_pair_k = fresh supply "context_pair_k" span in
  let sc_pair = fresh supply "context_pair" span in
  let sc_tag_k = fresh supply "context_tag_k" span in
  let sc_tag = fresh supply "context_tag" span in
  let sc_equal_k = fresh supply "context_tag_equal_k" span in
  let sc_equal = fresh supply "context_tag_equal" span in
  let sc_fields_k = fresh supply "context_fields_k" span in
  let sc_fields = fresh supply "context_fields" span in
  Builder.letcont sp sc_pair_k [ sc_pair ]
    (Builder.letcont sp sc_tag_k [ sc_tag ]
       (Builder.letcont sp sc_equal_k [ sc_equal ]
          (Builder.if_ sp (v sp sc_equal)
             (Builder.letcont sp sc_fields_k [ sc_fields ]
                (exact_list supply span ~label:"ScriptContext"
                   ~from_var:sc_fields
                   ~expected:(Layout.ScriptContext.script_info_idx + 1)
                   (list_field supply span ~label:"txinfo" ~from_var:sc_fields
                      ~index:Layout.ScriptContext.txinfo_idx
                      ~field_var:txinfo_var
                      (list_field supply span ~label:"script-info"
                         ~from_var:sc_fields
                         ~index:Layout.ScriptContext.script_info_idx
                         ~field_var:script_info_var body)))
                (Builder.prim sp C.PSndPair [ v sp sc_pair ] sc_fields_k))
             (Builder.error sp "ScriptContext constructor tag mismatch"))
          (Builder.prim sp C.PEq
             [ v sp sc_tag; i sp Layout.ScriptContext.constr_tag ]
             sc_equal_k))
       (Builder.prim sp C.PFstPair [ v sp sc_pair ] sc_tag_k))
    (Builder.prim sp C.PUnConstrData [ v sp context_var ] sc_pair_k)

(* TxInfo → its field list, checking the Conway constructor tag. *)
let decode_txinfo supply span ~txinfo_var ~txinfo_fields_var body =
  constr_tagged supply span ~label:"TxInfo" ~from_data:txinfo_var
    ~tag:Layout.TxInfo.constr_tag
    ~reject_message:"TxInfo constructor tag mismatch"
    ~fields_var:txinfo_fields_var body

(* [lhs_term <= rhs_var] succeeds, else error [reject]. *)
let threshold supply span ~lhs_term ~rhs_var ~reject ~success =
  let sp = sp_of span in
  let ok_k = fresh supply "threshold_ok_k" span in
  let ok = fresh supply "threshold_ok" span in
  Builder.letcont sp ok_k [ ok ]
    (Builder.if_ sp (v sp ok) success (Builder.error sp reject))
    (Builder.prim sp C.PLte [ lhs_term; v sp rhs_var ] ok_k)

(* Runtime non-negative guard for a bound read from a datum field: a
   negative bound makes [>=] trivially true, so it rejects (the enrolled
   paid leg's guard). *)
let nonnegative_guard supply span ~var ~reject body =
  let sp = sp_of span in
  let ok_k = fresh supply "bound_nonnegative_k" span in
  let ok = fresh supply "bound_nonnegative" span in
  Builder.letcont sp ok_k [ ok ]
    (Builder.if_ sp (v sp ok) body (Builder.error sp reject))
    (Builder.prim sp C.PLte [ i sp 0; v sp var ] ok_k)

(* Quantity of (policy_term, name_term) inside one Value Data, delivered to
   [found qty_var]; an absent asset delivers 0. A non-Map Value fails the
   PUnMapData builtin (fail closed). The outer policy walk is bounded
   (exceeding the budget errors), the inner token-name walk is unbounded,
   mirroring the enrolled Value walk. *)
let value_lookup supply span ~policy_term ~name_term ~value_data ~bound
    ~reject ~found =
  let sp = sp_of span in
  let qty_k = fresh supply "value_qty_k" span in
  let q = fresh supply "value_qty" span in
  let q_k = fresh supply "value_qty_q_k" span in
  let outer_k = fresh supply "value_outer_k" span in
  let outer_map = fresh supply "value_outer_map" span in
  let sym_loop = fresh supply "value_sym_loop" span in
  let sym_self = fresh supply "value_sym_self" span in
  let sym_xs = fresh supply "value_sym_xs" span in
  let sym_acc = fresh supply "value_sym_acc" span in
  let sym_remaining = fresh supply "value_sym_remaining" span in
  let sym_null_k = fresh supply "value_sym_null_k" span in
  let sym_nil = fresh supply "value_sym_nil" span in
  let sym_overflow_k = fresh supply "value_sym_overflow_k" span in
  let sym_exhausted = fresh supply "value_sym_exhausted" span in
  let sym_head_k = fresh supply "value_sym_head_k" span in
  let sym_head = fresh supply "value_sym_head" span in
  let outer_tail_k = fresh supply "value_outer_tail_k" span in
  let outer_tail = fresh supply "value_outer_tail" span in
  let decrement_k = fresh supply "value_sym_decrement_k" span in
  let next_remaining = fresh supply "value_sym_next" span in
  let sym_data_k = fresh supply "value_sym_data_k" span in
  let sym_data = fresh supply "value_sym_data" span in
  let inner_data_k = fresh supply "value_inner_data_k" span in
  let inner_data = fresh supply "value_inner_data" span in
  let inner_map_k = fresh supply "value_inner_map_k" span in
  let inner_map = fresh supply "value_inner_map" span in
  let sym_k = fresh supply "value_sym_k" span in
  let sym = fresh supply "value_sym" span in
  let sym_ok_k = fresh supply "value_sym_ok_k" span in
  let sym_ok = fresh supply "value_sym_ok" span in
  let tn_loop = fresh supply "value_tn_loop" span in
  let tn_self = fresh supply "value_tn_self" span in
  let tn_xs = fresh supply "value_tn_xs" span in
  let tn_acc = fresh supply "value_tn_acc" span in
  let tn_null_k = fresh supply "value_tn_null_k" span in
  let tnil = fresh supply "value_tn_nil" span in
  let tn_head_k = fresh supply "value_tn_head_k" span in
  let tn_head = fresh supply "value_tn_head" span in
  let inner_tail_k = fresh supply "value_inner_tail_k" span in
  let inner_tail = fresh supply "value_inner_tail" span in
  let tn_data_k = fresh supply "value_tn_data_k" span in
  let tn_data = fresh supply "value_tn_data" span in
  let qty_data_k = fresh supply "value_qty_data_k" span in
  let qty_data = fresh supply "value_qty_data" span in
  let tn_k = fresh supply "value_tn_k" span in
  let tn = fresh supply "value_tn" span in
  let tn_ok_k = fresh supply "value_tn_ok_k" span in
  let tn_ok = fresh supply "value_tn_ok" span in
  (* Inner walk over TokenName → Integer under one policy: on a key match
     deliver the entry quantity to [qty_k]; an exhausted inner map delivers
     the carried accumulator (0 — a map never repeats a key). *)
  let tn_walk_body =
    Builder.letcont sp tn_null_k [ tnil ]
      (Builder.if_ sp (v sp tnil)
         (Builder.cont_app sp qty_k [ v sp tn_acc ])
         (Builder.letcont sp tn_head_k [ tn_head ]
            (Builder.letcont sp inner_tail_k [ inner_tail ]
               (Builder.letcont sp tn_data_k [ tn_data ]
                  (Builder.letcont sp tn_k [ tn ]
                     (Builder.letcont sp tn_ok_k [ tn_ok ]
                        (Builder.if_ sp (v sp tn_ok)
                           (Builder.letcont sp qty_data_k [ qty_data ]
                              (Builder.letcont sp q_k [ q ]
                                 (Builder.cont_app sp qty_k [ v sp q ])
                                 (Builder.prim sp C.PUnIData
                                    [ v sp qty_data ] q_k))
                              (Builder.prim sp C.PSndPair
                                 [ v sp tn_head ] qty_data_k))
                           (Builder.app sp (C.TVar tn_self)
                              [ v sp inner_tail; v sp tn_acc ]))
                        (Builder.prim sp C.PEqualsByteString
                           [ name_term; v sp tn ] tn_ok_k))
                     (Builder.prim sp C.PUnBData [ v sp tn_data ] tn_k))
                  (Builder.prim sp C.PFstPair [ v sp tn_head ] tn_data_k))
               (Builder.prim sp C.PTailList [ v sp tn_xs ] inner_tail_k))
            (Builder.prim sp C.PHeadList [ v sp tn_xs ] tn_head_k)))
      (Builder.prim sp C.PNullList [ v sp tn_xs ] tn_null_k)
  in
  let tn_walk =
    fix (lambda tn_self (lambda tn_xs (lambda tn_acc tn_walk_body)))
  in
  (* Outer walk over CurrencySymbol → (Map TokenName Integer): a policy
     match hands the inner map to the token walk; otherwise recurse on the
     tail with the budget decremented. *)
  let sym_walk_body =
    Builder.letcont sp sym_null_k [ sym_nil ]
      (Builder.if_ sp (v sp sym_nil)
         (Builder.cont_app sp qty_k [ v sp sym_acc ])
         (Builder.letcont sp sym_overflow_k [ sym_exhausted ]
            (Builder.if_ sp (v sp sym_exhausted)
               (Builder.error sp reject)
               (Builder.letcont sp sym_head_k [ sym_head ]
                  (Builder.letcont sp outer_tail_k [ outer_tail ]
                     (Builder.letcont sp decrement_k [ next_remaining ]
                        (Builder.letcont sp sym_data_k [ sym_data ]
                           (Builder.letcont sp sym_k [ sym ]
                              (Builder.letcont sp sym_ok_k [ sym_ok ]
                                 (Builder.if_ sp (v sp sym_ok)
                                    (* The entry's token map arrives as raw
                                       Data (PSndPair) and is unwrapped by
                                       PUnMapData into [inner_map]; a CPS
                                       continuation's parameters scope over
                                       its body only, so the producer is a
                                       separate continuation. *)
                                    (Builder.letcont sp inner_data_k
                                       [ inner_data ]
                                       (Builder.letcont sp inner_map_k
                                          [ inner_map ]
                                          (Builder.let_ sp tn_loop tn_walk
                                             (Builder.app sp (C.TVar tn_loop)
                                                [ v sp inner_map;
                                                  v sp sym_acc ]))
                                          (Builder.prim sp C.PUnMapData
                                             [ v sp inner_data ]
                                             inner_map_k))
                                       (Builder.prim sp C.PSndPair
                                          [ v sp sym_head ] inner_data_k))
                                    (Builder.app sp (C.TVar sym_self)
                                       [ v sp outer_tail; v sp sym_acc;
                                         v sp next_remaining ]))
                                 (Builder.prim sp C.PEqualsByteString
                                    [ policy_term; v sp sym ] sym_ok_k))
                              (Builder.prim sp C.PUnBData
                                 [ v sp sym_data ] sym_k))
                           (Builder.prim sp C.PFstPair
                              [ v sp sym_head ] sym_data_k))
                        (Builder.prim sp C.PSub
                           [ v sp sym_remaining; i sp 1 ] decrement_k))
                     (Builder.prim sp C.PTailList
                        [ v sp sym_xs ] outer_tail_k))
                  (Builder.prim sp C.PHeadList
                     [ v sp sym_xs ] sym_head_k)))
            (Builder.prim sp C.PLte
               [ v sp sym_remaining; i sp 0 ] sym_overflow_k)))
      (Builder.prim sp C.PNullList [ v sp sym_xs ] sym_null_k)
  in
  let sym_walk =
    fix
      (lambda sym_self
         (lambda sym_xs
            (lambda sym_acc (lambda sym_remaining sym_walk_body))))
  in
  Builder.letcont sp qty_k [ q ] (found q)
    (Builder.letcont sp outer_k [ outer_map ]
       (Builder.let_ sp sym_loop sym_walk
          (Builder.app sp (C.TVar sym_loop)
             [ v sp outer_map; i sp 0; i sp bound ]))
       (Builder.prim sp C.PUnMapData [ v sp value_data ] outer_k))

(* Bounded fold over a Data list, as a fix-self loop (the shared-decoder
   pattern): a continuation's body is generated before the continuation
   itself is bound, so per-element recursion goes through the loop's own fix
   binder, never back into a continuation being defined.
   loop(self, xs, acc, remaining):
     nil → on_nil acc
     remaining <= 0 → error overflow_message
     head → per_element head tail acc advance
       where advance acc' recurses on the tail with the budget decremented. *)
let bounded_fold supply span ~label ~list_data ~bound ~overflow_message
    ~(on_nil : string -> C.term)
    ~(per_element :
       head:string -> tail:string -> acc:string ->
       advance:(string -> C.term) -> C.term) =
  let sp = sp_of span in
  let list_k = fresh supply (label ^ "_list_k") span in
  let list_var = fresh supply (label ^ "_list") span in
  let loop = fresh supply (label ^ "_loop") span in
  let self = fresh supply (label ^ "_self") span in
  let xs = fresh supply (label ^ "_xs") span in
  let acc = fresh supply (label ^ "_acc") span in
  let remaining = fresh supply (label ^ "_remaining") span in
  let null_k = fresh supply (label ^ "_null_k") span in
  let is_nil = fresh supply (label ^ "_is_null") span in
  let overflow_k = fresh supply (label ^ "_overflow_k") span in
  let exhausted = fresh supply (label ^ "_exhausted") span in
  let head_k = fresh supply (label ^ "_head_k") span in
  let head = fresh supply (label ^ "_head") span in
  let tail_k = fresh supply (label ^ "_tail_k") span in
  let tail = fresh supply (label ^ "_tail") span in
  let dec_k = fresh supply (label ^ "_dec_k") span in
  let decremented = fresh supply (label ^ "_decremented") span in
  let advance acc_next =
    Builder.letcont sp dec_k [ decremented ]
      (Builder.app sp (C.TVar self)
         [ v sp tail; v sp acc_next; v sp decremented ])
      (Builder.prim sp C.PSub [ v sp remaining; i sp 1 ] dec_k)
  in
  let walk_body =
    Builder.letcont sp null_k [ is_nil ]
      (Builder.if_ sp (v sp is_nil)
         (on_nil acc)
         (Builder.letcont sp overflow_k [ exhausted ]
            (Builder.if_ sp (v sp exhausted)
               (Builder.error sp overflow_message)
               (Builder.letcont sp head_k [ head ]
                  (Builder.letcont sp tail_k [ tail ]
                     (per_element ~head ~tail ~acc ~advance)
                     (Builder.prim sp C.PTailList [ v sp xs ] tail_k))
                  (Builder.prim sp C.PHeadList [ v sp xs ] head_k)))
            (Builder.prim sp C.PLte [ v sp remaining; i sp 0 ] overflow_k)))
      (Builder.prim sp C.PNullList [ v sp xs ] null_k)
  in
  Builder.letcont sp list_k [ list_var ]
    (Builder.let_ sp loop
       (fix
          (lambda self
             (lambda xs (lambda acc (lambda remaining walk_body)))))
       (Builder.app sp (C.TVar loop) [ v sp list_var; i sp 0; i sp bound ]))
    (Builder.prim sp C.PUnListData [ v sp list_data ] list_k)

(* TxOut decode: Constr 0 [Address, Value, OutputDatum, Maybe Script]; a
   wrong tag errors [reject]. Delivers address and value data to [body]. *)
let txout_parts supply span ~label ~txout_data ~reject_message ~body =
  let fields_var = fresh supply (label ^ "_fields") span in
  let addr_data = fresh supply (label ^ "_addr_data") span in
  let value_data = fresh supply (label ^ "_value_data") span in
  constr_tagged supply span ~label ~from_data:txout_data ~tag:0
    ~reject_message ~fields_var
    (exact_list supply span ~label ~from_var:fields_var ~expected:4
       (list_field supply span ~label ~from_var:fields_var
          ~index:Layout.TxOut.address ~field_var:addr_data
          (list_field supply span ~label ~from_var:fields_var
             ~index:Layout.TxOut.value ~field_var:value_data
             (body ~addr_data ~value_data))))

(* Address decode: Address = Constr 0 [Credential, Maybe Staking]. The
   PubKey credential (tag 0) hands its hash bytes to [on_pubkey]; the Script
   credential (tag 1) cannot match a pubkey beneficiary and calls [on_skip];
   any other tag errors [reject] (fail closed), as does a wrong-tag
   Address. *)
let address_parts supply span ~label ~addr_data ~reject_message ~on_pubkey
    ~on_skip =
  let sp = sp_of span in
  let addr_fields = fresh supply (label ^ "_addr_fields") span in
  let cred_data = fresh supply (label ^ "_cred_data") span in
  let cred_pair_k = fresh supply (label ^ "_cred_pair_k") span in
  let cred_pair = fresh supply (label ^ "_cred_pair") span in
  let cred_tag_k = fresh supply (label ^ "_cred_tag_k") span in
  let cred_tag = fresh supply (label ^ "_cred_tag") span in
  let is_pub_k = fresh supply (label ^ "_cred_is_pub_k") span in
  let is_pub = fresh supply (label ^ "_cred_is_pub") span in
  let is_script_k = fresh supply (label ^ "_cred_is_script_k") span in
  let is_script = fresh supply (label ^ "_cred_is_script") span in
  let cred_fields_k = fresh supply (label ^ "_cred_fields_k") span in
  let cred_fields = fresh supply (label ^ "_cred_fields") span in
  let pkh_data_k = fresh supply (label ^ "_pkh_data_k") span in
  let pkh_data = fresh supply (label ^ "_pkh_data") span in
  let pkh_k = fresh supply (label ^ "_pkh_k") span in
  let pkh = fresh supply (label ^ "_pkh") span in
  constr_tagged supply span ~label:(label ^ "-address") ~from_data:addr_data
    ~tag:0 ~reject_message ~fields_var:addr_fields
    (list_field supply span ~label:(label ^ "-cred") ~from_var:addr_fields
       ~index:0 ~field_var:cred_data
       (Builder.letcont sp cred_pair_k [ cred_pair ]
          (Builder.letcont sp cred_tag_k [ cred_tag ]
             (Builder.letcont sp is_pub_k [ is_pub ]
                (Builder.if_ sp (v sp is_pub)
                   (Builder.letcont sp cred_fields_k [ cred_fields ]
                      (Builder.letcont sp pkh_data_k [ pkh_data ]
                         (Builder.letcont sp pkh_k [ pkh ]
                            (on_pubkey pkh)
                            (Builder.prim sp C.PUnBData
                               [ v sp pkh_data ] pkh_k))
                         (Builder.prim sp C.PHeadList
                            [ v sp cred_fields ] pkh_data_k))
                      (Builder.prim sp C.PSndPair
                         [ v sp cred_pair ] cred_fields_k))
                   (Builder.letcont sp is_script_k [ is_script ]
                      (Builder.if_ sp (v sp is_script)
                         (on_skip ())
                         (Builder.error sp reject_message))
                      (Builder.prim sp C.PEq
                         [ v sp cred_tag; i sp 1 ] is_script_k)))
              (Builder.prim sp C.PEq [ v sp cred_tag; i sp 0 ] is_pub_k))
             (Builder.prim sp C.PFstPair [ v sp cred_pair ] cred_tag_k))
          (Builder.prim sp C.PUnConstrData
             [ v sp cred_data ] cred_pair_k)))

(* Lane I-A: Address decode with credential-kind dispatch. Address = Constr 0
   [Credential, Maybe Staking]; the Credential is Constr 0 [PubKey hash] or
   Constr 1 [Script hash]. A well-formed PubKey credential hands its hash
   bytes to [on_pubkey]; a well-formed Script credential hands its payload to
   [on_script]; a wrong Address/Credential tag or arity errors [reject]
   (fail closed). *)
let address_credential supply span ~label ~addr_data ~reject_message
    ~on_pubkey ~on_script =
  let sp = sp_of span in
  let addr_fields = fresh supply (label ^ "_addr_fields") span in
  let cred_data = fresh supply (label ^ "_cred_data") span in
  let cred_pair_k = fresh supply (label ^ "_cred_pair_k") span in
  let cred_pair = fresh supply (label ^ "_cred_pair") span in
  let cred_tag_k = fresh supply (label ^ "_cred_tag_k") span in
  let cred_tag = fresh supply (label ^ "_cred_tag") span in
  let is_pub_k = fresh supply (label ^ "_cred_is_pub_k") span in
  let is_pub = fresh supply (label ^ "_cred_is_pub") span in
  let is_script_k = fresh supply (label ^ "_cred_is_script_k") span in
  let is_script = fresh supply (label ^ "_cred_is_script") span in
  let cred_fields_k = fresh supply (label ^ "_cred_fields_k") span in
  let cred_fields = fresh supply (label ^ "_cred_fields") span in
  let payload_data_k = fresh supply (label ^ "_payload_data_k") span in
  let payload_data = fresh supply (label ^ "_payload_data") span in
  let payload_k = fresh supply (label ^ "_payload_k") span in
  let payload = fresh supply (label ^ "_payload") span in
  let pk_fields_k = fresh supply (label ^ "_pk_fields_k") span in
  let pk_fields = fresh supply (label ^ "_pk_fields") span in
  let pk_data_k = fresh supply (label ^ "_pk_data_k") span in
  let pk_data = fresh supply (label ^ "_pk_data") span in
  let pk_k = fresh supply (label ^ "_pk_k") span in
  let pkh = fresh supply (label ^ "_pkh") span in
  let credential_fields () =
    Builder.letcont sp cred_fields_k [ cred_fields ]
      (Builder.letcont sp payload_data_k [ payload_data ]
         (Builder.letcont sp payload_k [ payload ]
            (on_script payload)
            (Builder.prim sp C.PUnBData [ v sp payload_data ] payload_k))
         (Builder.prim sp C.PHeadList [ v sp cred_fields ] payload_data_k))
      (Builder.prim sp C.PSndPair [ v sp cred_pair ] cred_fields_k)
  in
  constr_tagged supply span ~label:(label ^ "-address") ~from_data:addr_data
    ~tag:0 ~reject_message ~fields_var:addr_fields
    (list_field supply span ~label:(label ^ "-cred") ~from_var:addr_fields
       ~index:0 ~field_var:cred_data
       (Builder.letcont sp cred_pair_k [ cred_pair ]
          (Builder.letcont sp cred_tag_k [ cred_tag ]
             (Builder.letcont sp is_pub_k [ is_pub ]
                (Builder.if_ sp (v sp is_pub)
                   (Builder.letcont sp pk_fields_k [ pk_fields ]
                      (Builder.letcont sp pk_data_k [ pk_data ]
                         (Builder.letcont sp pk_k [ pkh ]
                            (on_pubkey pkh)
                            (Builder.prim sp C.PUnBData
                               [ v sp pk_data ] pk_k))
                         (Builder.prim sp C.PHeadList
                            [ v sp pk_fields ] pk_data_k))
                      (Builder.prim sp C.PSndPair
                         [ v sp cred_pair ] pk_fields_k))
                   (Builder.letcont sp is_script_k [ is_script ]
                      (Builder.if_ sp (v sp is_script)
                         (credential_fields ())
                         (Builder.error sp reject_message))
                      (Builder.prim sp C.PEq
                         [ v sp cred_tag; i sp 1 ] is_script_k)))
                (Builder.prim sp C.PEq [ v sp cred_tag; i sp 0 ] is_pub_k))
             (Builder.prim sp C.PFstPair [ v sp cred_pair ] cred_tag_k))
          (Builder.prim sp C.PUnConstrData
             [ v sp cred_data ] cred_pair_k)))

(* Lane I-A: resolve the running script's own script credential payload and
   deliver it to [own_var] inside [body]. The path is context-only (FAM-2):
   ScriptInfo.Spending.TxOutRef (bytes id + integer index) is matched against
   TxInfo.inputs; the matched input's address must carry a Script credential
   (tag 1) whose payload becomes the own script hash. A missing own input, a
   pubkey-credential own input, or any malformed shape on the path fails
   closed. The inputs walk is bounded by the enrolled input profile. *)
let own_credential_parts supply span ~txinfo_fields_var ~script_info_var
    ~own_var ~body =
  let sp = sp_of span in
  let own_k = fresh supply "own_credential_k" span in
  let si_fields = fresh supply "own_script_info_fields" span in
  let ref_data = fresh supply "own_ref_data" span in
  let ref_fields = fresh supply "own_ref_fields" span in
  let ref_id_data = fresh supply "own_ref_id_data" span in
  let ref_idx_data = fresh supply "own_ref_idx_data" span in
  let own_id_k = fresh supply "own_id_k" span in
  let own_id = fresh supply "own_id" span in
  let own_idx_k = fresh supply "own_idx_k" span in
  let own_idx = fresh supply "own_idx" span in
  let inputs_data = fresh supply "own_inputs_data" span in
  let reject = "AdaBasic own-script identity failed" in
  let match_arm ~in_out_data =
    (* The ref matched: the own input's address must be script-locked, and
       its Script credential payload is the running script's own hash. *)
    txout_parts supply span ~label:"own-txout" ~txout_data:in_out_data
      ~reject_message:reject
      ~body:(fun ~addr_data ~value_data ->
         ignore value_data;
         address_credential supply span ~label:"own-cred" ~addr_data
           ~reject_message:
             "AdaBasic own script input is not script-locked"
           ~on_pubkey:(fun _payload ->
              Builder.error sp "AdaBasic own script input is not script-locked")
           ~on_script:(fun payload ->
              Builder.cont_app sp own_k [ v sp payload ]))
  in
  let walk_body ~head ~acc ~advance =
    (* TxInInfo = Constr 0 [TxOutRef, TxOut]; compare both reference
       components against ScriptInfo's. *)
    let txin_fields = fresh supply "own_txin_fields" span in
    let in_ref_data = fresh supply "own_in_ref_data" span in
    let in_out_data = fresh supply "own_in_out_data" span in
    let in_ref_fields = fresh supply "own_in_ref_fields" span in
    let in_id_data = fresh supply "own_in_id_data" span in
    let in_idx_data = fresh supply "own_in_idx_data" span in
    let in_id_k = fresh supply "own_in_id_k" span in
    let in_id = fresh supply "own_in_id" span in
    let in_idx_k = fresh supply "own_in_idx_k" span in
    let in_idx = fresh supply "own_in_idx" span in
    let id_eq_k = fresh supply "own_id_eq_k" span in
    let id_eq = fresh supply "own_id_eq" span in
    let idx_eq_k = fresh supply "own_idx_eq_k" span in
    let idx_eq = fresh supply "own_idx_eq" span in
    (* Named decode levels, innermost body last: TxInInfo → TxOutRef →
       (id, index) → id equality → index equality → match / advance. A
       candidate input matches only when BOTH TxOutRef components hold —
       bytewise txid AND integer index. A partial match (same index under
       a different txid: input ordering is attacker-chosen) advances past
       the candidate. Each letcont pairs its body with the producer that
       computes its boolean. *)
    let ref_comparisons () =
      Builder.letcont sp in_id_k [ in_id ]
        (Builder.letcont sp in_idx_k [ in_idx ]
           (Builder.letcont sp id_eq_k [ id_eq ]
              (Builder.if_ sp (v sp id_eq)
                 (Builder.letcont sp idx_eq_k [ idx_eq ]
                    (Builder.if_ sp (v sp idx_eq)
                       (match_arm ~in_out_data)
                       (advance acc))
                    (Builder.prim sp C.PEq
                       [ v sp in_idx; v sp own_idx ] idx_eq_k))
                 (advance acc))
              (Builder.prim sp C.PEqualsByteString
                 [ v sp in_id; v sp own_id ] id_eq_k))
           (Builder.prim sp C.PUnIData [ v sp in_idx_data ] in_idx_k))
        (Builder.prim sp C.PUnBData [ v sp in_id_data ] in_id_k)
    in
    let decode_ref_int () =
      list_field supply span ~label:"own-in-idx" ~from_var:in_ref_fields
        ~index:1 ~field_var:in_idx_data (ref_comparisons ())
    in
    let decode_ref_id () =
      list_field supply span ~label:"own-in-id" ~from_var:in_ref_fields
        ~index:0 ~field_var:in_id_data (decode_ref_int ())
    in
    let decode_own_ref () =
      constr_tagged supply span ~label:"own-in-ref" ~from_data:in_ref_data
        ~tag:0 ~reject_message:reject ~fields_var:in_ref_fields
        (exact_list supply span ~label:"own-in-TxOutRef"
           ~from_var:in_ref_fields ~expected:2 (decode_ref_id ()))
    in
    let decode_txin_ref () =
      list_field supply span ~label:"own-txin-out" ~from_var:txin_fields
        ~index:1 ~field_var:in_out_data (decode_own_ref ())
    in
    constr_tagged supply span ~label:"own-txin" ~from_data:head ~tag:0
      ~reject_message:reject ~fields_var:txin_fields
      (exact_list supply span ~label:"own-TxInInfo" ~from_var:txin_fields
         ~expected:2
         (list_field supply span ~label:"own-txin-ref"
            ~from_var:txin_fields ~index:0 ~field_var:in_ref_data
            (decode_txin_ref ())))
  in
  (* Named decode levels (innermost body last): ScriptInfo → Spending →
     TxOutRef → (id, index) → bounded inputs walk, delivering the matched
     credential payload to continuation [own_k]. *)
  let decode_ref_index body =
    Builder.letcont sp own_id_k [ own_id ]
      (Builder.letcont sp own_idx_k [ own_idx ] body
         (Builder.prim sp C.PUnIData [ v sp ref_idx_data ] own_idx_k))
      (Builder.prim sp C.PUnBData [ v sp ref_id_data ] own_id_k)
  in
  let decode_own_ref body =
    constr_tagged supply span ~label:"own-ref" ~from_data:ref_data ~tag:0
      ~reject_message:reject ~fields_var:ref_fields
      (exact_list supply span ~label:"own-TxOutRef" ~from_var:ref_fields
         ~expected:2
         (list_field supply span ~label:"own-ref-id" ~from_var:ref_fields
            ~index:0 ~field_var:ref_id_data
            (list_field supply span ~label:"own-ref-idx"
               ~from_var:ref_fields ~index:1 ~field_var:ref_idx_data
               (decode_ref_index body))))
  in
  let inputs_walk =
    list_field supply span ~label:"own-inputs" ~from_var:txinfo_fields_var
      ~index:Layout.TxInfo.inputs ~field_var:inputs_data
      (bounded_fold supply span ~label:"own-input" ~list_data:inputs_data
         ~bound:max_inputs
         ~overflow_message:"AdaBasic own-script identity input overflow"
         ~on_nil:(fun _ ->
            Builder.error sp "AdaBasic own-script identity input not found")
         ~per_element:(fun ~head ~tail ~acc ~advance ->
            ignore tail;
            walk_body ~head ~acc ~advance))
  in
  let decode_script_info body =
    constr_tagged supply span ~label:"own-script-info"
      ~from_data:script_info_var ~tag:Layout.ScriptInfo.spending_tag
      ~reject_message:
        "AdaBasic own-script identity requires a SPENDING script purpose"
      ~fields_var:si_fields
      (exact_list supply span ~label:"own-ScriptInfo" ~from_var:si_fields
         ~expected:2
         (list_field supply span ~label:"own-ScriptInfo"
            ~from_var:si_fields
            ~index:Layout.ScriptInfo.Spending.tx_out_ref_idx
            ~field_var:ref_data
            (decode_own_ref body)))
  in
  Builder.letcont sp own_k [ own_var ] body (decode_script_info inputs_walk)

(* ------------------------------------------------------------------ *)
(* Leg construction                                                    *)

(* Total quantity of (policy, name) across transaction outputs paid to the
   beneficiary pubkey >= bound. Script-credential outputs are skipped (they
   cannot match a pubkey beneficiary); every listed output is summed. *)
let outputs_leg supply span ~txinfo_fields_var ~beneficiary_term ~policy_term
    ~name_term ~bound_term ~reject ~success =
  let sp = sp_of span in
  let outputs_data = fresh supply "outputs_data" span in
  list_field supply span ~label:"outputs" ~from_var:txinfo_fields_var
    ~index:Layout.TxInfo.outputs ~field_var:outputs_data
    (bounded_fold supply span ~label:"outputs" ~list_data:outputs_data
       ~bound:max_outputs ~overflow_message:outputs_overflow
       ~on_nil:(fun acc ->
          threshold supply span ~lhs_term:bound_term ~rhs_var:acc ~reject
            ~success)
       ~per_element:(fun ~head ~tail ~acc ~advance ->
          ignore tail;
          txout_parts supply span ~label:"outputs-txout" ~txout_data:head
            ~reject_message:reject
            ~body:(fun ~addr_data ~value_data ->
               address_parts supply span ~label:"outputs" ~addr_data ~reject_message:reject
                 ~on_pubkey:(fun pkh ->
                    let matches = fresh supply "outputs_matches" span in
                    let matches_k = fresh supply "outputs_matches_k" span in
                    Builder.letcont sp matches_k [ matches ]
                       (Builder.if_ sp (v sp matches)
                          (value_lookup supply span ~policy_term ~name_term
                             ~value_data ~bound:max_policies ~reject
                             ~found:(fun q ->
                               let acc2 = fresh supply "outputs_acc2" span in
                               let add_k = fresh supply "outputs_add_k" span in
                               Builder.letcont sp add_k [ acc2 ]
                                 (advance acc2)
                                 (Builder.prim sp C.PAdd
                                    [ v sp acc; v sp q ] add_k)))
                          (advance acc))
                       (Builder.prim sp C.PEqualsByteString
                          [ beneficiary_term; v sp pkh ] matches_k))
                 ~on_skip:(fun () -> advance acc))))

(* Total quantity of (policy, name) across transaction inputs >= bound.
   Every resolved input TxOut counts, whatever its credential. *)
let inputs_leg supply span ~txinfo_fields_var ~policy_term ~name_term
    ~bound_term ~reject ~success =
  let sp = sp_of span in
  let inputs_data = fresh supply "inputs_data" span in
  list_field supply span ~label:"inputs" ~from_var:txinfo_fields_var
    ~index:Layout.TxInfo.inputs ~field_var:inputs_data
    (bounded_fold supply span ~label:"inputs" ~list_data:inputs_data
       ~bound:max_inputs ~overflow_message:inputs_overflow
       ~on_nil:(fun acc ->
          threshold supply span ~lhs_term:bound_term ~rhs_var:acc ~reject
            ~success)
       ~per_element:(fun ~head ~tail ~acc ~advance ->
          ignore tail;
          (* TxInInfo = Constr 0 [TxOutRef, TxOut]. *)
          let txin_fields = fresh supply "txin_fields" span in
          let txout_data = fresh supply "txin_txout_data" span in
          constr_tagged supply span ~label:"txin" ~from_data:head ~tag:0
            ~reject_message:reject ~fields_var:txin_fields
            (exact_list supply span ~label:"TxInInfo" ~from_var:txin_fields
               ~expected:2
               (list_field supply span ~label:"TxInInfo"
                  ~from_var:txin_fields
                  ~index:1 (* TxInInfo field 1 is the resolved TxOut *)
                  ~field_var:txout_data
                  (txout_parts supply span ~label:"inputs-txout"
                     ~txout_data ~reject_message:reject
                     ~body:(fun ~addr_data ~value_data ->
                        ignore addr_data;
                        value_lookup supply span ~policy_term ~name_term
                          ~value_data ~bound:max_policies ~reject
                          ~found:(fun q ->
                            let acc2 = fresh supply "inputs_acc2" span in
                            let add_k = fresh supply "inputs_add_k" span in
                            Builder.letcont sp add_k [ acc2 ]
                              (advance acc2)
                              (Builder.prim sp C.PAdd
                                 [ v sp acc; v sp q ] add_k))))))))

(* Quantity of (policy, name) in the transaction mint (spending-context
   view reads TxInfo.mint directly) >= bound. *)
let mint_leg supply span ~txinfo_fields_var ~policy_term ~name_term
    ~bound_term ~reject ~success =
  let mint_data = fresh supply "mint_data" span in
  list_field supply span ~label:"mint" ~from_var:txinfo_fields_var
    ~index:Layout.TxInfo.mint ~field_var:mint_data
    (value_lookup supply span ~policy_term ~name_term ~value_data:mint_data
       ~bound:max_policies ~reject:mint_overflow
       ~found:(fun q ->
          threshold supply span ~lhs_term:bound_term ~rhs_var:q ~reject
            ~success))

(* Quantity of (policy, name) in the transaction mint == quantity (any
   sign; a negative quantity is a burn).  R4MV: the exact-quantity
   spending-side mint read — the equality twin of the at-least leg. *)
let mint_exact_leg supply span ~txinfo_fields_var ~policy_term ~name_term
    ~quantity_term ~reject ~success =
  let sp = sp_of span in
  let mint_data = fresh supply "mint_data" span in
  list_field supply span ~label:"mint" ~from_var:txinfo_fields_var
    ~index:Layout.TxInfo.mint ~field_var:mint_data
    (value_lookup supply span ~policy_term ~name_term ~value_data:mint_data
       ~bound:max_policies ~reject:mint_overflow
       ~found:(fun q ->
          let eq_k = fresh supply "mint_exact_k" span in
          let eq = fresh supply "mint_exact" span in
          Builder.letcont sp eq_k [ eq ]
            (Builder.if_ sp (v sp eq) success (Builder.error sp reject))
            (Builder.prim sp C.PEq [ quantity_term; v sp q ] eq_k)))

(* Presence: at least one output to the beneficiary pubkey carrying any
   nonzero quantity of (policy, name). *)
let presence_leg supply span ~txinfo_fields_var ~beneficiary_term
    ~policy_term ~name_term ~reject ~success =
  let sp = sp_of span in
  let outputs_data = fresh supply "presence_outputs_data" span in
  list_field supply span ~label:"presence-outputs"
    ~from_var:txinfo_fields_var ~index:Layout.TxInfo.outputs
    ~field_var:outputs_data
    (bounded_fold supply span ~label:"presence-outputs"
       ~list_data:outputs_data ~bound:max_outputs
       ~overflow_message:outputs_overflow
       ~on_nil:(fun _acc -> Builder.error sp reject)
       ~per_element:(fun ~head ~tail ~acc ~advance ->
          ignore tail;
          txout_parts supply span ~label:"presence-txout" ~txout_data:head
            ~reject_message:reject
            ~body:(fun ~addr_data ~value_data ->
               address_parts supply span ~label:"presence" ~addr_data ~reject_message:reject
                 ~on_pubkey:(fun pkh ->
                    let matches = fresh supply "presence_matches" span in
                    let matches_k = fresh supply "presence_matches_k" span in
                    Builder.letcont sp matches_k [ matches ]
                      (Builder.if_ sp (v sp matches)
                         (value_lookup supply span ~policy_term ~name_term
                            ~value_data ~bound:max_policies ~reject
                            ~found:(fun q ->
                              let any_k = fresh supply "presence_any_k" span in
                              let any = fresh supply "presence_any" span in
                              Builder.letcont sp any_k [ any ]
                                (Builder.if_ sp (v sp any) success
                                   (advance acc))
                                (Builder.prim sp C.PLte
                                   [ i sp 1; v sp q ] any_k)))
                         (advance acc))
                      (Builder.prim sp C.PEqualsByteString
                         [ beneficiary_term; v sp pkh ] matches_k))
                 ~on_skip:(fun () -> advance acc))))

(* ------------------------------------------------------------------ *)
(* Lane I-A identity leg construction                                  *)

(* OWN_SCRIPT_CREDENTIAL_EQ: the datum-declared Credential equals the own
   script credential. Both well-formed shapes decode the same way — the
   payload hash is field 0 — so a PubKey-tag operand with an equal payload
   compares equal bytewise (WO-I-A constraint 3); any other tag fails
   closed. *)
let own_credential_eq_leg supply span ~own_var ~cred_data ~reject ~success =
  let sp = sp_of span in
  let pair_k = fresh supply "credeq_pair_k" span in
  let pair = fresh supply "credeq_pair" span in
  let tag_k = fresh supply "credeq_tag_k" span in
  let tag = fresh supply "credeq_tag" span in
  let is_pub_k = fresh supply "credeq_is_pub_k" span in
  let is_pub = fresh supply "credeq_is_pub" span in
  let is_script_k = fresh supply "credeq_is_script_k" span in
  let is_script = fresh supply "credeq_is_script" span in
  let payload_path () =
    let fields_k = fresh supply "credeq_fields_k" span in
    let fields = fresh supply "credeq_fields" span in
    let payload_data_k = fresh supply "credeq_payload_data_k" span in
    let payload_data = fresh supply "credeq_payload_data" span in
    let payload_k = fresh supply "credeq_payload_k" span in
    let payload = fresh supply "credeq_payload" span in
    let eq_k = fresh supply "credeq_eq_k" span in
    let eq = fresh supply "credeq_eq" span in
    Builder.letcont sp fields_k [ fields ]
      (Builder.letcont sp payload_data_k [ payload_data ]
         (Builder.letcont sp payload_k [ payload ]
            (Builder.letcont sp eq_k [ eq ]
               (Builder.if_ sp (v sp eq) success (Builder.error sp reject))
               (Builder.prim sp C.PEqualsByteString
                  [ v sp payload; v sp own_var ] eq_k))
            (Builder.prim sp C.PUnBData [ v sp payload_data ] payload_k))
         (Builder.prim sp C.PHeadList [ v sp fields ] payload_data_k))
      (Builder.prim sp C.PSndPair [ v sp pair ] fields_k)
  in
  Builder.letcont sp pair_k [ pair ]
    (Builder.letcont sp tag_k [ tag ]
       (Builder.letcont sp is_pub_k [ is_pub ]
          (Builder.if_ sp (v sp is_pub)
             (payload_path ())
             (Builder.letcont sp is_script_k [ is_script ]
                (Builder.if_ sp (v sp is_script)
                   (payload_path ())
                   (Builder.error sp reject))
                (Builder.prim sp C.PEq [ v sp tag; i sp 1 ] is_script_k)))
       (Builder.prim sp C.PEq [ v sp tag; i sp 0 ] is_pub_k))
    (Builder.prim sp C.PFstPair [ v sp pair ] tag_k))
    (Builder.prim sp C.PUnConstrData [ v sp cred_data ] pair_k)

(* Total quantity of (policy, name) across outputs paid to the running
   script's own script credential >= bound: an output counts only when its
   address carries a Script credential (tag 1) whose payload equals the own
   payload; PubKey-credential outputs skip. *)
let outputs_own_leg supply span ~txinfo_fields_var ~own_var ~policy_term
    ~name_term ~bound_term ~reject ~success =
  let sp = sp_of span in
  let outputs_data = fresh supply "own_outputs_data" span in
  list_field supply span ~label:"own-outputs" ~from_var:txinfo_fields_var
    ~index:Layout.TxInfo.outputs ~field_var:outputs_data
    (bounded_fold supply span ~label:"own-outputs"
       ~list_data:outputs_data ~bound:max_outputs
       ~overflow_message:outputs_overflow
       ~on_nil:(fun acc ->
          threshold supply span ~lhs_term:bound_term ~rhs_var:acc ~reject
            ~success)
       ~per_element:(fun ~head ~tail ~acc ~advance ->
          ignore tail;
          txout_parts supply span ~label:"own-outputs-txout"
            ~txout_data:head ~reject_message:reject
            ~body:(fun ~addr_data ~value_data ->
               address_credential supply span ~label:"own-outputs"
                 ~addr_data ~reject_message:reject
                 ~on_pubkey:(fun _pkh -> advance acc)
                 ~on_script:(fun payload ->
                    let matches = fresh supply "own_outputs_matches" span in
                    let matches_k =
                      fresh supply "own_outputs_matches_k" span
                    in
                    Builder.letcont sp matches_k [ matches ]
                       (Builder.if_ sp (v sp matches)
                          (value_lookup supply span ~policy_term ~name_term
                             ~value_data ~bound:max_policies ~reject
                             ~found:(fun q ->
                               let acc2 =
                                 fresh supply "own_outputs_acc2" span
                               in
                               let add_k =
                                 fresh supply "own_outputs_add_k" span
                               in
                               Builder.letcont sp add_k [ acc2 ]
                                 (advance acc2)
                                 (Builder.prim sp C.PAdd
                                    [ v sp acc; v sp q ] add_k)))
                          (advance acc))
                       (Builder.prim sp C.PEqualsByteString
                          [ v sp payload; v sp own_var ] matches_k)))))

(* Presence: at least one output paid to the running script's own script
   credential carrying any nonzero quantity of (policy, name). *)
let presence_own_leg supply span ~txinfo_fields_var ~own_var ~policy_term
    ~name_term ~reject ~success =
  let sp = sp_of span in
  let outputs_data = fresh supply "own_presence_outputs_data" span in
  list_field supply span ~label:"own-presence-outputs"
    ~from_var:txinfo_fields_var ~index:Layout.TxInfo.outputs
    ~field_var:outputs_data
    (bounded_fold supply span ~label:"own-presence-outputs"
       ~list_data:outputs_data ~bound:max_outputs
       ~overflow_message:outputs_overflow
       ~on_nil:(fun _acc -> Builder.error sp reject)
       ~per_element:(fun ~head ~tail ~acc ~advance ->
          ignore tail;
          txout_parts supply span ~label:"own-presence-txout"
            ~txout_data:head ~reject_message:reject
            ~body:(fun ~addr_data ~value_data ->
               address_credential supply span ~label:"own-presence"
                 ~addr_data ~reject_message:reject
                 ~on_pubkey:(fun _pkh -> advance acc)
                 ~on_script:(fun payload ->
                    let matches =
                      fresh supply "own_presence_matches" span
                    in
                    let matches_k =
                      fresh supply "own_presence_matches_k" span
                    in
                    Builder.letcont sp matches_k [ matches ]
                      (Builder.if_ sp (v sp matches)
                         (value_lookup supply span ~policy_term ~name_term
                            ~value_data ~bound:max_policies ~reject
                            ~found:(fun q ->
                              let any_k =
                                fresh supply "own_presence_any_k" span
                              in
                              let any = fresh supply "own_presence_any" span in
                              Builder.letcont sp any_k [ any ]
                                (Builder.if_ sp (v sp any) success
                                   (advance acc))
                                (Builder.prim sp C.PLte
                                   [ i sp 1; v sp q ] any_k)))
                         (advance acc))
                      (Builder.prim sp C.PEqualsByteString
                         [ v sp payload; v sp own_var ] matches_k)))))

(* ------------------------------------------------------------------ *)
(* Operand resolution against the live datum field bindings            *)

let rec strip (expression : Core.expr) =
  match expression.Core.node with
  | Core.Parenthesized inner -> strip inner
  | _ -> expression

let same_binding left right =
  left.Core.kind = right.Core.kind && left.Core.typ = right.Core.typ
  && String.equal left.Core.declared_name right.Core.declared_name
  && left.Core.span = right.Core.span

let find_binder binders binding =
  List.find_map
    (fun (candidate, var) ->
      if same_binding candidate binding then Some var else None)
    binders

type byte_operand = Bytes_const of bytes | Bytes_var of string
type int_operand = Int_const of int | Int_var of string
(* Lane I-A: a Credential operand resolves to the raw-Data variable of a live
   datum field binding; its Constr shape is decoded by the equality leg. *)
type cred_operand = Cred_var of string

(* A leg whose operands are resolved to terms/var names. *)
type resolved_leg =
  | ROutputs of byte_operand * byte_operand * byte_operand * int_operand
  | RInputs of byte_operand * byte_operand * int_operand
  | RMints of byte_operand * byte_operand * int_operand
  | RMints_exact of byte_operand * byte_operand * int_operand
  | RPresence of byte_operand * byte_operand * byte_operand
  | ROwn_credential_eq of cred_operand
  | ROutputs_own of byte_operand * byte_operand * int_operand
  | RPresence_own of byte_operand * byte_operand

let resolve_beneficiary ~what ~binders (source : Core.expr) =
  let source = strip source in
  match source.Core.node with
  | Core.Keyhash bytes -> Ok (Bytes_const (Bytes.copy bytes))
  | Core.Name binding -> (
      match find_binder binders binding with
      | Some var when binding.Core.typ = Core.PaymentKeyHash ->
          Ok (Bytes_var var)
      | Some _ ->
          error_at source.Core.span malformed_core
            (Printf.sprintf
               "%s beneficiary must name a PaymentKeyHash datum field" what)
      | None ->
          error_at source.Core.span malformed_core
            (Printf.sprintf
               "%s beneficiary does not name an exact live datum field \
                binding" what))
  | _ ->
      error_at source.Core.span malformed_core
        (Printf.sprintf
           "%s beneficiary must be a datum field read or a 56-hex keyhash \
            literal" what)

let resolve_bytestring ~what ~role ~binders (source : Core.expr) =
  let source = strip source in
  match source.Core.node with
  | Core.Name binding -> (
      match find_binder binders binding with
      | Some var when binding.Core.typ = Core.ByteString ->
          Ok (Bytes_var var)
      | Some _ ->
          error_at source.Core.span malformed_core
            (Printf.sprintf "%s %s must name a ByteString datum field" what
               role)
      | None ->
          error_at source.Core.span malformed_core
            (Printf.sprintf
               "%s %s does not name an exact live datum field binding" what
               role))
  | _ ->
      error_at source.Core.span malformed_core
        (Printf.sprintf
           "%s %s must be a ByteString datum field read (policy and token \
            names carry no literal spelling on this surface)"
           what role)

(* Lane I-A: a Credential operand must name an exact live Credential datum
   field binding (no literal spelling exists — FAM-2/ABA-16: identity comes
   from the transaction context only). *)
let resolve_credential ~what ~binders (source : Core.expr) =
  let source = strip source in
  match source.Core.node with
  | Core.Name binding -> (
      match find_binder binders binding with
      | Some var when binding.Core.typ = Core.Credential ->
          Ok (Cred_var var)
      | Some _ ->
          error_at source.Core.span malformed_core
            (Printf.sprintf "%s operand must name a Credential datum field"
               what)
      | None ->
          error_at source.Core.span malformed_core
            (Printf.sprintf
               "%s operand does not name an exact live datum field binding"
               what))
  | _ ->
      error_at source.Core.span malformed_core
        (Printf.sprintf
           "%s operand must be a Credential datum field read (credentials \
            carry no literal spelling on this surface; identity comes from \
            the transaction context only)"
           what)

let resolve_bound ~what ~binders (source : Core.expr) =
  let source = strip source in
  match source.Core.node with
  | Core.Int value when Z.fits_int value && Z.sign value >= 0 ->
      Ok (Int_const (Z.to_int value))
  | Core.Name binding -> (
      match find_binder binders binding with
      | Some var when binding.Core.typ = Core.Integer -> Ok (Int_var var)
      | Some _ ->
          error_at source.Core.span malformed_core
            (Printf.sprintf "%s bound must name an Integer datum field" what)
      | None ->
          error_at source.Core.span malformed_core
            (Printf.sprintf
               "%s bound does not name an exact live datum field binding"
               what))
  | _ ->
      error_at source.Core.span malformed_core
        (Printf.sprintf
           "%s bound must be a non-negative integer literal or an Integer \
            datum field read" what)

(* The exact-quantity operand (R4MV): like a bound, but ANY sign — an
   exact -1 is the burn census; only the at-least `>=` makes a negative
   literal trivially true. *)
let resolve_quantity ~what ~binders (source : Core.expr) =
  let source = strip source in
  match source.Core.node with
  | Core.Int value when Z.fits_int value ->
      Ok (Int_const (Z.to_int value))
  | Core.Name binding -> (
      match find_binder binders binding with
      | Some var when binding.Core.typ = Core.Integer ->
          Ok (Int_var var)
      | Some _ ->
          error_at source.Core.span malformed_core
            (Printf.sprintf "%s quantity must name an Integer datum field" what)
      | None ->
          error_at source.Core.span malformed_core
            (Printf.sprintf
               "%s quantity does not name an exact live datum field binding"
               what))
  | _ ->
      error_at source.Core.span malformed_core
        (Printf.sprintf
           "%s quantity must be an integer literal (any sign) or an             Integer datum field read" what)

let byte_term sp = function
  | Bytes_const bytes -> Builder.value sp (C.VByteString bytes)
  | Bytes_var name -> v sp name

let int_term sp = function Int_const n -> i sp n | Int_var name -> v sp name

(* ------------------------------------------------------------------ *)
(* Datum decode and leg chaining                                       *)

type datum_element = Elem_bytes | Elem_int | Elem_data

let datum_element (typ : Core.typ) =
  match typ with
  | Core.PaymentKeyHash | Core.TxId | Core.ByteString -> Some Elem_bytes
  | Core.PosixTime | Core.Lovelace | Core.Integer -> Some Elem_int
  (* Lane I-A: a Credential datum field is bound as raw Data (its Constr tag
     and payload are decoded by the equality leg itself). *)
  | Core.Credential -> Some Elem_data
  | _ -> None

(* Plan the datum bindings up front: every declared field gets its CPS
   variable name before any term is built, and an unsupported field type is
   a located refusal here — no partly planned body can exist. [allow_credential]
   opens the Credential field type for lane I-A bodies only: a lane-V-A-only
   body keeps its exact previous refusal (additive-only law). *)
let plan_datum_binders supply ~allow_credential
    (fields : Core.record_field list) =
  List.fold_left
    (fun acc (field : Core.record_field) ->
      let* binders = acc in
      let unsupported () =
        error_at field.Core.span malformed_core
          (Printf.sprintf
             "unsupported datum field type for %S under the lane V-A value \
              predicates (expected byte-typed or integer-typed fields)"
             field.Core.field_name)
      in
      match datum_element field.Core.typ with
      | None -> unsupported ()
      | Some Elem_data when not allow_credential -> unsupported ()
      | Some _ ->
          let binding =
            { Core.declared_name = field.Core.field_name;
              typ = field.Core.typ;
              kind = Core.Parameter;
              span = field.Core.span }
          in
          let var =
            fresh supply ("datum_" ^ field.Core.field_name) field.Core.span
          in
          Ok (binders @ [ (binding, var) ]))
    (Ok []) fields

(* Decode every declared datum field once, in declaration order, binding
   each to its planned variable (no partly decoded datum reaches the legs).
   Mirrors the CONTEXT residual's per-field decoding. *)
let rec bind_datum_fields supply ~datum_fields_var ~index ~binders fields
    (body : C.term) =
  match fields with
  | [] -> body
  | (field : Core.record_field) :: rest -> (
      let sp = sp_of field.Core.span in
      let fdata =
        fresh supply ("datum_" ^ field.Core.field_name ^ "_data")
          field.Core.span
      in
      let decode_k =
        fresh supply ("datum_" ^ field.Core.field_name ^ "_decode_k")
          field.Core.span
      in
      let producer =
        match datum_element field.Core.typ with
        | Some Elem_bytes ->
            Builder.prim sp C.PUnBData [ v sp fdata ] decode_k
        | Some Elem_int | None ->
            Builder.prim sp C.PUnIData [ v sp fdata ] decode_k
        (* A Credential field (Elem_data) is delivered raw — no primitive
           unwrap; its Constr shape is decoded by the lane I-A equality leg —
           but the decode continuation must still be JUMPED, or everything
           after the field is dead code. *)
        | Some Elem_data -> Builder.cont_app sp decode_k [ v sp fdata ]
      in
      match List.nth_opt binders index with
      | None -> invalid_arg "lane V-A datum binder plan lost a field"
      | Some (_binding, var) ->
          let inner =
            bind_datum_fields supply ~datum_fields_var ~index:(index + 1)
              ~binders rest body
          in
          list_field supply field.Core.span
            ~label:("datum-" ^ field.Core.field_name)
            ~from_var:datum_fields_var ~index ~field_var:fdata
            (Builder.letcont sp decode_k [ var ] inner producer))

(* Resolve one lane-V-A REQUIRE leg's operands against the planned datum
   bindings before any term is built: an operand that is not an exact live
   datum field binding (or, for the beneficiary, a decoded 56-hex keyhash
   literal; or, for a bound, a non-negative integer literal) is a located
   refusal at the operand. *)
let resolve_leg _supply _span ~binders (expression : Core.expr) =
  let what =
    match (strip expression).Core.node with
    | Core.Outputs_pay_asset_at_least _ -> "OUTPUTS_PAY_ASSET_AT_LEAST"
    | Core.Inputs_pay_asset_at_least _ -> "INPUTS_PAY_ASSET_AT_LEAST"
    | Core.Mints_asset_at_least _ -> "MINTS_ASSET_AT_LEAST"
    | Core.Mints_asset_exactly _ -> "MINTS_ASSET_EXACTLY"
    | Core.Output_paid_any_asset _ -> "OUTPUT_PAID_ANY_ASSET"
    | Core.Own_script_credential_eq _ -> "OWN_SCRIPT_CREDENTIAL_EQ"
    | Core.Outputs_pay_asset_at_least_own_script _ ->
        "OUTPUTS_PAY_ASSET_AT_LEAST_TO_OWN_SCRIPT"
    | Core.Output_paid_any_asset_own_script _ ->
        "OUTPUT_PAID_ANY_ASSET_TO_OWN_SCRIPT"
    | _ -> "value predicate"
  in
  match (strip expression).Core.node with
  | Core.Outputs_pay_asset_at_least { beneficiary; policy; name; bound } -> (
      let* beneficiary = resolve_beneficiary ~what ~binders beneficiary in
      let* policy = resolve_bytestring ~what ~role:"policy" ~binders policy in
      let* name = resolve_bytestring ~what ~role:"name" ~binders name in
      let* bound = resolve_bound ~what ~binders bound in
      Ok (ROutputs (beneficiary, policy, name, bound)))
  | Core.Inputs_pay_asset_at_least { policy; name; bound } -> (
      let* policy = resolve_bytestring ~what ~role:"policy" ~binders policy in
      let* name = resolve_bytestring ~what ~role:"name" ~binders name in
      let* bound = resolve_bound ~what ~binders bound in
      Ok (RInputs (policy, name, bound)))
  | Core.Mints_asset_at_least { policy; name; bound } -> (
      let* policy = resolve_bytestring ~what ~role:"policy" ~binders policy in
      let* name = resolve_bytestring ~what ~role:"name" ~binders name in
      let* bound = resolve_bound ~what ~binders bound in
      Ok (RMints (policy, name, bound)))
  | Core.Mints_asset_exactly { policy; name; quantity } -> (
      let* policy = resolve_bytestring ~what ~role:"policy" ~binders policy in
      let* name = resolve_bytestring ~what ~role:"name" ~binders name in
      let* quantity = resolve_quantity ~what ~binders quantity in
      Ok (RMints_exact (policy, name, quantity)))
  | Core.Output_paid_any_asset { beneficiary; policy; name } -> (
      let* beneficiary = resolve_beneficiary ~what ~binders beneficiary in
      let* policy = resolve_bytestring ~what ~role:"policy" ~binders policy in
      let* name = resolve_bytestring ~what ~role:"name" ~binders name in
      Ok (RPresence (beneficiary, policy, name)))
  | Core.Own_script_credential_eq { credential } -> (
      let* credential = resolve_credential ~what ~binders credential in
      Ok (ROwn_credential_eq credential))
  | Core.Outputs_pay_asset_at_least_own_script { policy; name; bound } -> (
      let* policy = resolve_bytestring ~what ~role:"policy" ~binders policy in
      let* name = resolve_bytestring ~what ~role:"name" ~binders name in
      let* bound = resolve_bound ~what ~binders bound in
      Ok (ROutputs_own (policy, name, bound)))
  | Core.Output_paid_any_asset_own_script { policy; name } -> (
      let* policy = resolve_bytestring ~what ~role:"policy" ~binders policy in
      let* name = resolve_bytestring ~what ~role:"name" ~binders name in
      Ok (RPresence_own (policy, name)))
  | _ ->
      error_at expression.Core.span malformed_core
        "not a lane V-A value predicate"

(* Build one resolved leg wrapping [success]. A datum-field bound
   additionally carries the runtime non-negative guard. Lane I-A identity
   legs are self-contained subtrees: each resolves the running script's own
   credential through its own [own_credential_parts] walk (a small
   continuation body — the shape the backend codegen is known to preserve)
   and hands the payload to the leg's term. *)
let build_leg supply span ~txinfo_fields_var ~script_info_var
    (leg : resolved_leg) ~success =
  let reject = "AdaBasic value REQUIRE failed" in
  let sp = sp_of span in
  let guard bound body =
    match bound with
    | Int_var name -> nonnegative_guard supply span ~var:name ~reject body
    | Int_const _ -> body
  in
  let with_own_credential mk_body =
    let own_var = fresh supply "own_credential" span in
    own_credential_parts supply span ~txinfo_fields_var ~script_info_var
      ~own_var ~body:(mk_body own_var)
  in
  match leg with
  | ROutputs (beneficiary, policy, name, bound) ->
      guard bound
        (outputs_leg supply span ~txinfo_fields_var
           ~beneficiary_term:(byte_term sp beneficiary)
           ~policy_term:(byte_term sp policy)
           ~name_term:(byte_term sp name)
           ~bound_term:(int_term sp bound) ~reject ~success)
  | RInputs (policy, name, bound) ->
      guard bound
        (inputs_leg supply span ~txinfo_fields_var
           ~policy_term:(byte_term sp policy)
           ~name_term:(byte_term sp name)
           ~bound_term:(int_term sp bound) ~reject ~success)
  | RMints (policy, name, bound) ->
      guard bound
        (mint_leg supply span ~txinfo_fields_var
           ~policy_term:(byte_term sp policy)
           ~name_term:(byte_term sp name)
           ~bound_term:(int_term sp bound) ~reject ~success)
  | RMints_exact (policy, name, quantity) ->
      (* No non-negative guard: an exact quantity of -1 is the burn
         census the at-least family cannot state (R4MV). *)
      mint_exact_leg supply span ~txinfo_fields_var
        ~policy_term:(byte_term sp policy)
        ~name_term:(byte_term sp name)
        ~quantity_term:(int_term sp quantity) ~reject ~success
  | RPresence (beneficiary, policy, name) ->
      presence_leg supply span ~txinfo_fields_var
        ~beneficiary_term:(byte_term sp beneficiary)
        ~policy_term:(byte_term sp policy)
        ~name_term:(byte_term sp name) ~reject ~success
  | ROwn_credential_eq (Cred_var cred_var) ->
      with_own_credential (fun own_var ->
          own_credential_eq_leg supply span ~own_var ~cred_data:cred_var
            ~reject ~success)
  | ROutputs_own (policy, name, bound) ->
      guard bound
        (with_own_credential (fun own_var ->
             outputs_own_leg supply span ~txinfo_fields_var ~own_var
               ~policy_term:(byte_term sp policy)
               ~name_term:(byte_term sp name)
               ~bound_term:(int_term sp bound) ~reject ~success))
  | RPresence_own (policy, name) ->
      with_own_credential (fun own_var ->
          presence_own_leg supply span ~txinfo_fields_var ~own_var
            ~policy_term:(byte_term sp policy)
            ~name_term:(byte_term sp name) ~reject ~success)

(* ScriptInfo (purpose-gated Spending) → Just datum → Constr 0 fields, then
   the resolved legs. The gate already dominates the body; these decodes
   re-check the shapes they unwrap so a malformed context fails closed with
   a named message. *)
let datum_and_legs supply span ~script_info_var ~datum_fields_var
    ~field_count ~(fields : Core.record_field list)
    ~(binders : (Core.binding * string) list) ~txinfo_fields_var
    ~(resolved : resolved_leg list) ~accept =
  let si_fields = fresh supply "script_info_fields" span in
  let md_data = fresh supply "maybe_datum" span in
  let md_fields = fresh supply "maybe_datum_fields" span in
  let datum_data = fresh supply "datum" span in
  constr_tagged supply span ~label:"script-info" ~from_data:script_info_var
    ~tag:Layout.ScriptInfo.spending_tag
    ~reject_message:
      "AdaBasic value predicate validator requires a SPENDING script purpose"
    ~fields_var:si_fields
    (exact_list supply span ~label:"ScriptInfo" ~from_var:si_fields
       ~expected:2
       (list_field supply span ~label:"ScriptInfo" ~from_var:si_fields
          ~index:Layout.ScriptInfo.Spending.maybe_datum_idx ~field_var:md_data
          (constr_tagged supply span ~label:"maybe-datum" ~from_data:md_data
             ~tag:Layout.Maybe.just_tag
             ~reject_message:"AdaBasic value predicate datum is missing"
             ~fields_var:md_fields
             (exact_list supply span ~label:"MaybeDatum" ~from_var:md_fields
                ~expected:1
                (list_field supply span ~label:"MaybeDatum"
                   ~from_var:md_fields ~index:Layout.Maybe.just_value_idx
                   ~field_var:datum_data
                   (constr_tagged supply span ~label:"datum"
                      ~from_data:datum_data ~tag:0
                      ~reject_message:
                        "AdaBasic value predicate datum constructor shape \
                         mismatch"
                      ~fields_var:datum_fields_var
                      (exact_list supply span ~label:"Datum"
                         ~from_var:datum_fields_var ~expected:field_count
                         (bind_datum_fields supply ~datum_fields_var ~index:0
                            ~binders fields
                            (List.fold_right
                               (fun leg success ->
                                 build_leg supply span ~txinfo_fields_var
                                   ~script_info_var leg ~success)
                               resolved accept)))))))))

let is_identity_expression (expression : Core.expr) =
  match (strip expression).Core.node with
  | Core.Own_script_credential_eq _
  | Core.Outputs_pay_asset_at_least_own_script _
  | Core.Output_paid_any_asset_own_script _ -> true
  | _ -> false

let backend_config () =
  let config = Config.default () in
  { config with
    language_id = "adabasic";
    language_version = "checked-core-value";
    compiler_version = "adabasic-checked-core-value";
    deterministic_seed = "adabasic-checked-core-value";
    emit_source_map = true;
    residual_mode = Some Artifacts.Residual }

let lower_with ?requested_optimization ~output_file ~filename ~source (contract : Core.contract)
    (validator : Core.validator) (record : Core.record_declaration) legs
    accept_span =
  let span = validator.Core.span in
  let sp = sp_of span in
  let supply = { next = 0; locations = [] } in
  let context_var = "ctx" in
  let txinfo_var = fresh supply "txinfo" span in
  let txinfo_fields_var = fresh supply "txinfo_fields" span in
  let script_info_var = fresh supply "script_info" span in
  let datum_fields_var = fresh supply "datum_fields" span in
  let accept =
    Builder.halt (sp_of accept_span) (Builder.unit (sp_of accept_span))
  in
  (* Lane I-A: the own-credential block and Credential datum fields exist
     only for bodies stating at least one identity leg; lane-V-A-only bodies
     keep their exact previous route and diagnostics. *)
  let has_identity = List.exists is_identity_expression legs in
  let* binders =
    plan_datum_binders supply ~allow_credential:has_identity
      record.Core.fields
  in
  let rec resolve_all acc = function
    | [] -> Ok (List.rev acc)
    | expression :: rest -> (
        match resolve_leg supply span ~binders expression with
        | Error error -> Error error
        | Ok leg -> resolve_all (leg :: acc) rest)
  in
  let* resolved = resolve_all [] legs in
  let body =
    datum_and_legs supply span ~script_info_var ~datum_fields_var
      ~field_count:(List.length record.Core.fields)
      ~fields:record.Core.fields ~binders ~txinfo_fields_var ~resolved
      ~accept
  in
  let body =
    Gate.gate_term ~sp ~context_var
      ~reject:"AdaBasic validator purpose mismatch" ~purpose:Gate.Spending
      ~body:
        (* Spending boundary: inside the purpose gate, the spent output
           reference is checked explicitly (Basic_spent_ref). *)
        (Basic_spent_ref.guard ~gated:true ~context_var
           (decode_script_context supply span ~context_var ~txinfo_var
              ~script_info_var
              (decode_txinfo supply span ~txinfo_var ~txinfo_fields_var body)))
  in
  let program =
    Builder.program ~name:contract.Core.name ~params:[ context_var ] ~body ()
  in
  let locations = List.rev supply.locations in
  let explicit =
    { Input.loc_map = locations;
      use_locs = locations;
      use_site_names = List.map fst locations;
      output_file }
  in
  let program, locs =
    Runtime.Cps_spans.attach_program
      ~program_loc:(Runtime.Cps_spans.loc_of_span span) ~explicit ~filename
      ~source program
  in
  let input =
    { Input.program;
      source_files = [ { path = filename; content = Some source } ];
      field_strategy = Input.No_fields;
      language_id = "adabasic";
      language_version = "checked-core-value";
      purpose = Some Cabol_kernel.Script_context.Spending;
      source_map_locs = Some locs }
  in
  Ok (Compile.compile_from_cps ?requested_optimization (backend_config ()) input)

(* ------------------------------------------------------------------ *)
(* Recognition                                                         *)

let lower ~output_file ~filename ~source __p1 __p2 __p3 __p4 __p5 =
  lower_with ~output_file ~filename ~source __p1 __p2 __p3 __p4 __p5

let is_value_expression (expression : Core.expr) =
  match (strip expression).Core.node with
  | Core.Outputs_pay_asset_at_least _ | Core.Inputs_pay_asset_at_least _
  | Core.Mints_asset_at_least _ | Core.Mints_asset_exactly _
  | Core.Output_paid_any_asset _ -> true
  | _ -> is_identity_expression expression

(* [Require leg]* then ACCEPT; anything else in the body declines. *)
let rec value_legs acc statements =
  match statements with
  | [] -> None
  | [ { Core.node = Core.Accept; span; _ } ] -> Some (List.rev acc, span)
  | { Core.node = Core.Require expression; _ } :: rest
    when is_value_expression expression ->
      value_legs (expression :: acc) rest
  | _ -> None

(* The datum body: WITH DATUM AS <record>, optionally nested under a
   WITH … SCRIPT AS <purpose> narrow. *)
let datum_narrow_body (validator : Core.validator) =
  let unwrap inner =
    match inner with
    | [ { Core.node = Core.With_as (_, Core.Record reference, body); _ } ] ->
        Some (reference, body)
    | _ -> None
  in
  match validator.Core.body with
  | [ { Core.node = Core.With_as (_, Core.Enum _, inner); _ } ] ->
      unwrap inner
  | [ { Core.node = Core.With_as (_, Core.Record reference, body); _ } ] ->
      Some (reference, body)
  | _ -> None

let find_record (contract : Core.contract) (reference : Core.type_ref) =
  List.find_map
    (function
      | Core.Record_declaration record
        when String.equal
               (String.lowercase_ascii record.Core.record_name)
               (String.lowercase_ascii reference.Core.name) ->
          Some record
      | _ -> None)
    contract.type_declarations

let try_compile_with ?requested_optimization ~output_file ~filename ~source (contract : Core.contract)
    (validator : Core.validator) =
  if validator.Core.purpose <> Some Core.Spending then Not_applicable
  else
    (* FUNCTION-mediated operands resolve after the shared unfold. *)
    let validator = Basic_core_residual.inline_validator contract.functions validator in
    match datum_narrow_body validator with
    | None -> Not_applicable
    | Some (reference, inner) -> (
        match value_legs [] inner with
        | Some (legs, accept_span) when legs <> [] -> (
            match find_record contract reference with
            | Some record -> (
                match
                  lower_with ?requested_optimization ~output_file ~filename ~source contract validator
                    record legs accept_span
                with
                | Ok outcome -> Compiled outcome
                | Error error -> Lowering_error error)
            | None ->
                Lowering_error
                  (mk_error reference.span malformed_core
                     (Printf.sprintf "unknown datum record %S"
                        reference.Core.name)))
        | _ -> Not_applicable)
let try_compile ~output_file ~filename ~source __p1 __p2 =
  try_compile_with ~output_file ~filename ~source __p1 __p2

