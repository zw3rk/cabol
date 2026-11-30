(* Residual-closure 2026-10-05 stage R3 lane MA: residual lowering for the
   minting boundary (WO-R3-MA).

   This module owns the checked-Core shapes of MINTING CONTEXT validators
   whose bodies decode the purpose payload once — [WITH PAYLOAD AS <record>]
   — and state only the mint-view REQUIRE legs before ACCEPT:

   - MINTS_OWN_ASSET_AT_LEAST(name, bound) — the minted quantity of (own
     policy, TokenName) is >= the bound. The mint view is TxInfo.mint
     (field 4, a Value map); an absent asset counts as quantity 0 (the lane
     V-A value predicates' law) and the lookup reuses
     [Basic_value_residual.value_lookup] verbatim — one source of truth for
     the mint-view walk (outer policy walk bounded at 64, inner token walk
     mirroring the enrolled Value walk).
   - MINTS_OWN_ASSET_PRESENT(name) — the mint view carries a strictly
     positive quantity of (own policy, TokenName): the presence probe. A
     zero entry and a negative (burn) entry are well-formed "no"s — the leg
     fails and the validator rejects; a malformed mint-value shape fails
     closed.
   - MINTS_OWN_ASSETS_EXACTLY(count) — the number of distinct token names
     minted under the own policy with a nonzero quantity equals the count
     exactly (count 1 is the FC04 one-shot law). The outer walk is bounded
     like the value lookups; the inner count walk mirrors the enrolled
     Value walk's unbounded inner leg; a second entry for the own policy is
     a malformed Value and rejects (the GEN-5 precedent).

   Identity (FAM-2): the running policy's own id is ScriptInfo's Minting
   payload — Constr 0 [CurrencySymbol] — read from the transaction context
   only. The legs therefore carry NO policy operand: a policy literal has no
   sanctioned spelling (ABA-16/FAM-2), and the S-02 purpose gate proves the
   ScriptInfo tag and exact arity before any business leg runs, so a
   wrong-purpose or malformed ScriptInfo rejects with a named message —
   fail closed, never a fabricated identity.

   The purpose payload rides the position every V3 purpose shares: the
   redeemer (a minting ScriptInfo carries no datum). [WITH PAYLOAD AS
   <record>] decodes ScriptContext field 1 (the redeemer) as Constr 0 with
   exactly the declared field count, binding each declared field once, in
   declaration order, typed as declared — the lane X-R payload law verbatim.
   A missing or malformed payload fails closed before any leg runs.

   It does not inspect source paths, source bytes, contract names, or
   validator names. Claiming is deliberately narrower than the rewarding
   boundary's: only the sanctioned WITH-PAYLOAD body shape is claimed —
   every other minting shape (GEN-5 structural mint-only, GEN-10 CONTEXT
   minting over the enrolled legs, empty ACCEPT — the ABAS-E2402 law) keeps
   its exact previous route (additive-only; the pre-lock
   VALIDATOR … MINTING + CONTEXT prefix programs predate this lane). A
   WITH-PAYLOAD minting body that does not state mint legs is refused with
   a located diagnostic naming the sanctioned shape — never a silent
   accept. *)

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
module P = Cabol_common.Plutus_v3

type attempt =
  | Not_applicable
  | Compiled of Compile.compile_outcome
  | Lowering_error of Syntax.error

let malformed_core = "ABAS-MA-CORE"

let mk_error span code message = { Syntax.code = code; span; message }

let error_at span code message = Error (mk_error span code message)

let ( let* ) = Result.bind

(* The named runtime rejects (all fail closed). *)
let purpose_reject = "AdaBasic minting validator requires a MINTING script purpose"
let payload_reject = "AdaBasic minting payload is missing or malformed"
let at_least_reject = "AdaBasic minting quantity REQUIRE failed"
let present_reject = "AdaBasic minting presence REQUIRE failed"
let count_reject = "AdaBasic minting count REQUIRE failed"

(* The supply is the lane V-A record type (nominal, so shared verbatim):
   the mint-view legs call [Basic_value_residual.value_lookup], which
   accumulates locations through the same record — one source of truth for
   the mint-value walk and one location stream. *)
type supply = Basic_value_residual.supply = {
  mutable next : int;
  mutable locations : (string * Cabol_common.Ast.loc) list;
}

let fresh supply label span =
  let name = Printf.sprintf "adabasic_minting_%s_%d" label supply.next in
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
(* CPS shape helpers (the shared-decoder shapes, as in the sibling      *)
(* residual routes)                                                     *)

(** Lane 48r2 S4: total shape helpers. Every projection is null-proven
    and every unwrap kind-tested, so a malformed list ends in the script
    error term instead of an evaluator fault. The minting route refuses
    [--unchecked] outright, so these run under default checks alone. *)

(* Data constructor discriminator (ChooseData, branch order constr, map,
   list, integer, bytes): true only for the wanted kind. *)
let when_data_kind supply span ~label ~cell ~want ~reject body =
  let sp = sp_of span in
  let kind_k = fresh supply (label ^ "_kind_k") span in
  let kind_ok = fresh supply (label ^ "_kind_ok") span in
  let branch i = Builder.bool sp (i = want) in
  Builder.letcont sp kind_k [ kind_ok ]
    (Builder.if_ sp (v sp kind_ok) body (Builder.error sp reject))
    (Builder.prim sp C.PChooseData
       [ v sp cell; branch 0; branch 1; branch 2; branch 3; branch 4; branch 5 ]
       kind_k)

let when_not_null supply span ~label ~xs ~reject body =
  let sp = sp_of span in
  let null_k = fresh supply (label ^ "_null_k") span in
  let is_null = fresh supply (label ^ "_is_null") span in
  Builder.letcont sp null_k [ is_null ]
    (Builder.if_ sp (v sp is_null) (Builder.error sp reject) body)
    (Builder.prim sp C.PNullList [ v sp xs ] null_k)

(* List projection: exactly [index] tails then a head, binding [field_var].
   A shorter list errors (fail closed, error term). *)
let list_field supply span ~label ~from_var ~index ~field_var body =
  let sp = sp_of span in
  let reject = label ^ " is malformed" in
  let rec tails remaining current =
    if remaining = 0 then
      when_not_null supply span ~label ~xs:current ~reject
        (let head_k = fresh supply (label ^ "_head_k") span in
         Builder.letcont sp head_k [ field_var ] body
           (Builder.prim sp C.PHeadList [ v sp current ] head_k))
    else
      when_not_null supply span ~label ~xs:current ~reject
        (let tail_k = fresh supply (label ^ "_tail_k") span in
         let tail = fresh supply (label ^ "_tail") span in
         Builder.letcont sp tail_k [ tail ] (tails (remaining - 1) tail)
           (Builder.prim sp C.PTailList [ v sp current ] tail_k))
  in
  tails index from_var

(* Exact-arity list shape: [expected] elements then nil; a longer list is a
   shape mismatch and errors (fail closed). *)
let exact_list supply span ~label ~from_var ~expected body =
  let sp = sp_of span in
  let reject = label ^ " is malformed" in
  let rec tails index current =
    if index = expected then
      let null_k = fresh supply (label ^ "_shape_null_k") span in
      let is_null = fresh supply (label ^ "_shape_is_null") span in
      Builder.letcont sp null_k [ is_null ]
        (Builder.if_ sp (v sp is_null) body
           (Builder.error sp (label ^ " has the wrong field count")))
        (Builder.prim sp C.PNullList [ v sp current ] null_k)
    else
      when_not_null supply span ~label ~xs:current ~reject
        (let tail_k = fresh supply (label ^ "_shape_tail_k") span in
         let tail = fresh supply (label ^ "_shape_tail") span in
         Builder.letcont sp tail_k [ tail ] (tails (index + 1) tail)
           (Builder.prim sp C.PTailList [ v sp current ] tail_k))
  in
  tails 0 from_var

(* Constr decode: kind-test, unwrap, check the tag, deliver the field list.
   A non-constructor or wrong tag errors [reject_message] (fail closed). *)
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
  when_data_kind supply span ~label ~cell:from_data ~want:0
    ~reject:reject_message
    (Builder.letcont sp pair_k [ pair ]
       (Builder.letcont sp tag_k [ tag_var ]
          (Builder.letcont sp tag_ok_k [ tag_ok ]
             (Builder.if_ sp (v sp tag_ok)
                (Builder.letcont sp fields_k [ fields_var ] body
                   (Builder.prim sp C.PSndPair [ v sp pair ] fields_k))
                (Builder.error sp reject_message))
             (Builder.prim sp C.PEq [ v sp tag_var; i sp tag ] tag_ok_k))
          (Builder.prim sp C.PFstPair [ v sp pair ] tag_k))
       (Builder.prim sp C.PUnConstrData [ v sp from_data ] pair_k))

(* ScriptContext → TxInfo data and ScriptInfo. ScriptContext = Constr 0
   [TxInfo; Redeemer; ScriptInfo]. Also delivers the raw redeemer data (the
   minting payload position). *)
let decode_script_context supply span ~context_var ~txinfo_var ~redeemer_var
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
                      (list_field supply span ~label:"redeemer"
                         ~from_var:sc_fields
                         ~index:Layout.ScriptContext.redeemer_idx
                         ~field_var:redeemer_var
                         (list_field supply span ~label:"script-info"
                            ~from_var:sc_fields
                            ~index:Layout.ScriptContext.script_info_idx
                            ~field_var:script_info_var body))))
                (Builder.prim sp C.PSndPair [ v sp sc_pair ] sc_fields_k))
             (Builder.error sp "ScriptContext constructor tag mismatch"))
          (Builder.prim sp C.PEq
             [ v sp sc_tag; i sp Layout.ScriptContext.constr_tag ]
             sc_equal_k))
       (Builder.prim sp C.PFstPair [ v sp sc_pair ] sc_tag_k))
    (Builder.prim sp C.PUnConstrData [ v sp context_var ] sc_pair_k)

(* TxInfo → its field list, checking the Conway constructor tag. *)
(* Lane 48r3 B2: the TxInfo envelope is tag 0 with exactly 16 Conway
   fields (the readers' business stays the fields themselves). *)
let decode_txinfo supply span ~txinfo_var ~txinfo_fields_var body =
  constr_tagged supply span ~label:"TxInfo" ~from_data:txinfo_var
    ~tag:Layout.TxInfo.constr_tag
    ~reject_message:"TxInfo constructor tag mismatch"
    ~fields_var:txinfo_fields_var
    (exact_list supply span ~label:"TxInfo" ~from_var:txinfo_fields_var
       ~expected:(Layout.TxInfo.treasury_donation + 1) body)

(* [lhs_term <= rhs_var] succeeds, else error [reject]. *)
let threshold supply span ~lhs_term ~rhs_var ~reject ~success =
  let sp = sp_of span in
  let ok_k = fresh supply "threshold_ok_k" span in
  let ok = fresh supply "threshold_ok" span in
  Builder.letcont sp ok_k [ ok ]
    (Builder.if_ sp (v sp ok) success (Builder.error sp reject))
    (Builder.prim sp C.PLte [ lhs_term; v sp rhs_var ] ok_k)

(* ------------------------------------------------------------------ *)
(* The own policy id (ScriptInfo's Minting payload)                     *)

(* ScriptInfo (purpose-gated Minting) → Constr 0 [CurrencySymbol] → the
   policy id bytes. The gate already dominates the body; this decode
   re-checks the shapes it unwraps so a malformed context fails closed with
   a named message. A non-bytestring CurrencySymbol errors (fail closed,
   error term — lane 48r2 S4). *)
let decode_own_policy supply span ~script_info_var ~policy_bytes_var body =
  let sp = sp_of span in
  let si_fields = fresh supply "script_info_fields" span in
  let policy_data = fresh supply "policy_data" span in
  constr_tagged supply span ~label:"script-info" ~from_data:script_info_var
    ~tag:Layout.ScriptInfo.minting_tag ~reject_message:purpose_reject
    ~fields_var:si_fields
    (exact_list supply span ~label:"MintingScript" ~from_var:si_fields
       ~expected:1
       (list_field supply span ~label:"MintingScript" ~from_var:si_fields
          ~index:P.ScriptInfo.Minting.currency_symbol_idx
          ~field_var:policy_data
          (when_data_kind supply span ~label:"MintingScript" ~cell:policy_data
             ~want:4 ~reject:payload_reject
             (let policy_k = fresh supply "policy_bytes_k" span in
              Builder.letcont sp policy_k [ policy_bytes_var ] body
                (Builder.prim sp C.PUnBData [ v sp policy_data ] policy_k)))))

(* ------------------------------------------------------------------ *)
(* The mint-view legs                                                   *)

(* MINTS_OWN_ASSET_AT_LEAST: quantity of (own policy, name) in the mint
   view >= bound — the lane V-A mint lookup verbatim (absent asset counts
   as 0). *)
let mint_at_least_leg supply span ~txinfo_fields_var ~policy_bytes_var
    ~name_term ~bound_term ~reject ~success =
  let mint_data = fresh supply "mint_data" span in
  list_field supply span ~label:"mint" ~from_var:txinfo_fields_var
    ~index:Layout.TxInfo.mint ~field_var:mint_data
    (Basic_value_residual.value_lookup supply span ~policy_term:(v (sp_of span) policy_bytes_var)
       ~name_term ~value_data:mint_data
       ~found:(fun q ->
          threshold supply span ~lhs_term:bound_term ~rhs_var:q ~reject
            ~success))

(* MINTS_OWN_ASSET_PRESENT: the mint view carries a strictly positive
   quantity of (own policy, name). A zero entry (and a negative burn entry)
   is a well-formed "no" — the leg fails; an absent asset delivers 0 and
   fails the same way. *)
let mint_present_leg supply span ~txinfo_fields_var ~policy_bytes_var
    ~name_term ~reject ~success =
  let sp = sp_of span in
  let mint_data = fresh supply "mint_data" span in
  let positive_k = fresh supply "mint_present_positive_k" span in
  let positive = fresh supply "mint_present_positive" span in
  list_field supply span ~label:"mint" ~from_var:txinfo_fields_var
    ~index:Layout.TxInfo.mint ~field_var:mint_data
    (Basic_value_residual.value_lookup supply span ~policy_term:(v sp policy_bytes_var)
       ~name_term ~value_data:mint_data
       ~found:(fun q ->
          Builder.letcont sp positive_k [ positive ]
            (Builder.if_ sp (v sp positive) success (Builder.error sp reject))
            (Builder.prim sp C.PLt [ i sp 0; v sp q ] positive_k)))

(* MINTS_OWN_ASSETS_EXACTLY: count the distinct token names minted under
   the own policy with a nonzero quantity, then compare the total with the
   target exactly.

   Two self-contained passes, every continuation bound lexically before
   either walk runs (the CPS convention: continuations are never passed as
   function arguments — the value_lookup shape):

   Pass A (the policy-entry scan): walk the whole mint policy map
   carrying (matched, seen):
     nil → seen → jump found_k[matched] (the own policy's entry was seen;
           its token map rides in matched) | jump not_found_k[]
     head pair → key = UnBData (fst):
       key = own policy → seen → error count_reject (a second entry for
             one policy is a malformed Value — the GEN-5 precedent) |
             advance (matched = snd, seen = true)
       key ≠ own policy → advance matched seen

   Pass B (the token count, unbounded — the enrolled Value walk's inner
   leg): count the found entry's token entries with a nonzero quantity,
   then jump total_k[acc] (a non-integer quantity faults the machine —
   fail closed).

   total_k pins the equality: total == target → success, else error. *)
let mint_count_leg supply span ~txinfo_fields_var ~policy_bytes_var
    ~target_term ~reject ~success =
  let sp = sp_of span in
  let mint_data = fresh supply "mint_count_data" span in
  let list_k = fresh supply "mint_count_list_k" span in
  let entries = fresh supply "mint_count_entries" span in
  let loop = fresh supply "mint_count_loop" span in
  let self = fresh supply "mint_count_self" span in
  let xs = fresh supply "mint_count_xs" span in
  let matched = fresh supply "mint_count_matched" span in
  let seen = fresh supply "mint_count_seen" span in
  let null_k = fresh supply "mint_count_null_k" span in
  let is_nil = fresh supply "mint_count_is_null" span in
  let head_k = fresh supply "mint_count_head_k" span in
  let head = fresh supply "mint_count_head" span in
  let tail_k = fresh supply "mint_count_tail_k" span in
  let tail = fresh supply "mint_count_tail" span in
  let key_data_k = fresh supply "mint_count_key_data_k" span in
  let key_data = fresh supply "mint_count_key_data" span in
  let key_k = fresh supply "mint_count_key_k" span in
  let key = fresh supply "mint_count_key" span in
  let matches_k = fresh supply "mint_count_matches_k" span in
  let matches = fresh supply "mint_count_matches" span in
  let found_k = fresh supply "mint_count_found_k" span in
  let found_map = fresh supply "mint_count_found_map" span in
  let not_found_k = fresh supply "mint_count_not_found_k" span in
  let seen_true = fresh supply "mint_count_seen_true" span in
  let total_k = fresh supply "mint_count_total_k" span in
  let total = fresh supply "mint_count_total" span in
  let equal_k = fresh supply "mint_count_equal_k" span in
  let equal = fresh supply "mint_count_equal" span in
  let count_loop = fresh supply "mint_count_count_loop" span in
  let count_self = fresh supply "mint_count_count_self" span in
  let count_xs = fresh supply "mint_count_count_xs" span in
  let count_acc = fresh supply "mint_count_count_acc" span in
  let count_null_k = fresh supply "mint_count_count_null_k" span in
  let count_is_nil = fresh supply "mint_count_count_is_null" span in
  let count_head_k = fresh supply "mint_count_count_head_k" span in
  let count_head = fresh supply "mint_count_count_head" span in
  let count_tail_k = fresh supply "mint_count_count_tail_k" span in
  let count_tail = fresh supply "mint_count_count_tail" span in
  let qty_data_k = fresh supply "mint_count_qty_data_k" span in
  let qty_data = fresh supply "mint_count_qty_data" span in
  let qty_k = fresh supply "mint_count_qty_k" span in
  let qty = fresh supply "mint_count_qty" span in
  let positive_k = fresh supply "mint_count_positive_k" span in
  let positive = fresh supply "mint_count_positive" span in
  let acc2 = fresh supply "mint_count_acc2" span in
  let count_add_k = fresh supply "mint_count_count_add_k" span in
  let map_k = fresh supply "mint_count_map_k" span in
  let count_entries = fresh supply "mint_count_count_entries" span in
  (* One fresh step continuation per call site. *)
  let advance matched_next seen_next =
    Builder.app sp (C.TVar self)
      [ v sp tail; v sp matched_next; v sp seen_next ]
  in
  (* Pass B: count the nonzero token quantities of one policy's token
     map. The fix term references only its own parameters and the
     lexically-bound [total_k]. *)
  let count_body =
    Builder.letcont sp count_null_k [ count_is_nil ]
      (Builder.if_ sp (v sp count_is_nil)
         (Builder.cont_app sp total_k [ v sp count_acc ])
         (Builder.letcont sp count_head_k [ count_head ]
            (Builder.letcont sp count_tail_k [ count_tail ]
               (Builder.letcont sp qty_data_k [ qty_data ]
                  (Builder.letcont sp qty_k [ qty ]
                     (Builder.letcont sp positive_k [ positive ]
                        (Builder.if_ sp (v sp positive)
                           (Builder.letcont sp count_add_k [ acc2 ]
                              (Builder.app sp (C.TVar count_self)
                                 [ v sp count_tail; v sp acc2 ])
                              (Builder.prim sp C.PAdd
                                 [ v sp count_acc; i sp 1 ] count_add_k))
                           (Builder.app sp (C.TVar count_self)
                              [ v sp count_tail; v sp count_acc ]))
                        (Builder.prim sp C.PLt [ i sp 0; v sp qty ]
                           positive_k))
                     (Builder.prim sp C.PUnIData [ v sp qty_data ] qty_k))
                  (Builder.prim sp C.PSndPair [ v sp count_head ]
                     qty_data_k))
               (Builder.prim sp C.PTailList [ v sp count_xs ]
                  count_tail_k))
            (Builder.prim sp C.PHeadList [ v sp count_xs ] count_head_k)))
      (Builder.prim sp C.PNullList [ v sp count_xs ] count_null_k)
  in
  let count_walk =
    fix
      (lambda count_self
         (lambda count_xs (lambda count_acc count_body)))
  in
  let entry_map_data_k = fresh supply "mint_count_entry_map_data_k" span in
  let entry_map_data = fresh supply "mint_count_entry_map_data" span in
  (* Pass A: the policy-entry scan reads the whole map. *)
  let walk_body =
    Builder.letcont sp null_k [ is_nil ]
      (Builder.if_ sp (v sp is_nil)
         (Builder.if_ sp (v sp seen)
            (Builder.cont_app sp found_k [ v sp matched ])
            (Builder.cont_app sp not_found_k []))
         (Builder.letcont sp head_k [ head ]
            (Builder.letcont sp tail_k [ tail ]
               (Builder.letcont sp key_data_k [ key_data ]
                  (Builder.letcont sp key_k [ key ]
                     (Builder.letcont sp matches_k [ matches ]
                        (Builder.if_ sp (v sp matches)
                           (Builder.if_ sp (v sp seen)
                              (Builder.error sp reject)
                              (Builder.letcont sp entry_map_data_k
                                 [ entry_map_data ]
                                 (Builder.let_ sp seen_true
                                    (Builder.bool sp true)
                                    (advance entry_map_data
                                       seen_true))
                                 (Builder.prim sp C.PSndPair
                                    [ v sp head ]
                                    entry_map_data_k)))
                           (advance matched seen))
                        (Builder.prim sp C.PEqualsByteString
                           [ v sp policy_bytes_var; v sp key ]
                           matches_k))
                     (Builder.prim sp C.PUnBData
                        [ v sp key_data ] key_k))
                  (Builder.prim sp C.PFstPair [ v sp head ]
                     key_data_k))
               (Builder.prim sp C.PTailList [ v sp xs ] tail_k))
            (Builder.prim sp C.PHeadList [ v sp xs ] head_k)))
      (Builder.prim sp C.PNullList [ v sp xs ] null_k)
  in
  let unmap_walk =
    Builder.letcont sp list_k [ entries ]
      (Builder.let_ sp loop
         (fix
            (lambda self
               (lambda xs
                  (lambda matched (lambda seen walk_body)))))
         (Builder.app sp (C.TVar loop)
            [ v sp entries; i sp 0; Builder.bool sp false ]))
      (Builder.prim sp C.PUnMapData [ v sp mint_data ] list_k)
  in
  let wiring =
    Builder.letcont sp total_k [ total ]
      (Builder.letcont sp equal_k [ equal ]
         (Builder.if_ sp (v sp equal) success (Builder.error sp reject))
         (Builder.prim sp C.PEq [ target_term; v sp total ] equal_k))
      (Builder.letcont sp not_found_k []
         (Builder.cont_app sp total_k [ i sp 0 ])
         (Builder.letcont sp found_k [ found_map ]
            (Builder.letcont sp map_k [ count_entries ]
               (Builder.let_ sp count_loop count_walk
                  (Builder.app sp (C.TVar count_loop)
                     [ v sp count_entries; i sp 0 ]))
               (Builder.prim sp C.PUnMapData [ v sp found_map ] map_k))
            unmap_walk))
  in
  list_field supply span ~label:"mint-count" ~from_var:txinfo_fields_var
    ~index:Layout.TxInfo.mint ~field_var:mint_data wiring

(* ------------------------------------------------------------------ *)
(* Payload decode and leg chaining (the lane X-R payload law verbatim)  *)

type payload_element = Elem_bytes | Elem_int | Elem_data

let payload_element (typ : Core.typ) =
  match typ with
  | Core.PaymentKeyHash | Core.TxId | Core.ByteString -> Some Elem_bytes
  | Core.PosixTime | Core.Lovelace | Core.Integer -> Some Elem_int
  (* A Credential payload field is bound as raw Data — the same sanctioned
     shape set as the rewarding boundary (byte-typed, integer-typed, and
     Credential-typed fields). *)
  | Core.Credential -> Some Elem_data
  | _ -> None

(* Plan the payload bindings up front: every declared field gets its CPS
   variable name before any term is built; an unsupported field type is a
   located refusal here — no partly planned body can exist. *)
let plan_payload_binders supply (fields : Core.record_field list) =
  List.fold_left
    (fun acc (field : Core.record_field) ->
      let* binders = acc in
      match payload_element field.Core.typ with
      | None ->
          error_at field.Core.span malformed_core
            (Printf.sprintf
               "unsupported payload field type for %S under the minting \
                boundary (expected byte-typed, integer-typed, or \
                Credential-typed fields)"
               field.Core.field_name)
      | Some _ ->
          let binding =
            { Core.declared_name = field.Core.field_name;
              typ = field.Core.typ;
              kind = Core.Parameter;
              span = field.Core.span;
              origin = Core.Origin_dynamic }
          in
          let var =
            fresh supply ("payload_" ^ field.Core.field_name) field.Core.span
          in
          Ok (binders @ [ (binding, var) ]))
    (Ok []) fields

(* Decode every declared payload field once, in declaration order, binding
   each to its planned variable (no partly decoded payload reaches the
   legs). The payload record's constructor is pinned tag 0 with exactly the
   declared field count — the same law as the datum decode. *)
let rec bind_payload_fields supply ~payload_fields_var ~index ~binders fields
    (body : C.term) =
  match fields with
  | [] -> body
  | (field : Core.record_field) :: rest -> (
      let sp = sp_of field.Core.span in
      let fdata =
        fresh supply ("payload_" ^ field.Core.field_name ^ "_data")
          field.Core.span
      in
      let decode_k =
        fresh supply ("payload_" ^ field.Core.field_name ^ "_decode_k")
          field.Core.span
      in
      let producer =
        match payload_element field.Core.typ with
        | Some Elem_bytes ->
            Builder.prim sp C.PUnBData [ v sp fdata ] decode_k
        | Some Elem_int | None ->
            Builder.prim sp C.PUnIData [ v sp fdata ] decode_k
        (* A Credential field (Elem_data) is delivered raw — no primitive
           unwrap — but the decode continuation must still be JUMPED, or
           everything after the field is dead code. *)
        | Some Elem_data -> Builder.cont_app sp decode_k [ v sp fdata ]
      in
      match List.nth_opt binders index with
      | None -> invalid_arg "lane MA payload binder plan lost a field"
      | Some (_binding, var) ->
          let inner =
            bind_payload_fields supply ~payload_fields_var ~index:(index + 1)
              ~binders rest body
          in
          list_field supply field.Core.span
            ~label:("payload-" ^ field.Core.field_name)
            ~from_var:payload_fields_var ~index ~field_var:fdata
            (Builder.letcont sp decode_k [ var ] inner producer))

(* ------------------------------------------------------------------ *)
(* Operand resolution against the live payload field bindings           *)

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

type byte_operand = Bytes_var of string
type int_operand = Int_const of int | Int_var of string

(* A leg whose operands are resolved to terms/var names. *)
type resolved_leg =
  | MAsset_at_least of byte_operand * int_operand
  | MAsset_present of byte_operand
  | MAssets_exactly of int_operand

(* The token-name operand: a ByteString payload field read. Token names
   carry no literal spelling on this surface (the lane V-A name law), so a
   string literal is refused located. *)
let resolve_name ~what ~binders (source : Core.expr) =
  let source = strip source in
  match source.Core.node with
  | Core.Name binding -> (
      match find_binder binders binding with
      | Some var when binding.Core.typ = Core.ByteString ->
          Ok (Bytes_var var)
      | Some _ ->
          error_at source.Core.span malformed_core
            (Printf.sprintf "%s name must name a ByteString payload field"
               what)
      | None ->
          error_at source.Core.span malformed_core
            (Printf.sprintf
               "%s name does not name an exact live payload field binding"
               what))
  | _ ->
      error_at source.Core.span malformed_core
        (Printf.sprintf
           "%s name must be a ByteString payload field read (token names \
            carry no literal spelling on this surface)"
           what)

let resolve_bound ~what ~binders (source : Core.expr) =
  let source = strip source in
  match source.Core.node with
  | Core.Int value when Z.fits_int value && Z.sign value >= 0 ->
      Ok (Int_const (Z.to_int value))
  | Core.Int value when Z.sign value >= 0 ->
      (* A non-negative literal beyond the host-int range IS a bound
         literal — name the actual condition (the lane X-R wording). *)
      error_at source.Core.span malformed_core
        (Printf.sprintf
           "%s bound literal %s is beyond the host integer range; use an \
            Integer payload field read as the bound" what
           (Z.to_string value))
  | Core.Name binding -> (
      match find_binder binders binding with
      | Some var when binding.Core.typ = Core.Integer ->
          Ok (Int_var var)
      | Some _ ->
          error_at source.Core.span malformed_core
            (Printf.sprintf "%s bound must name an Integer payload field" what)
      | None ->
          error_at source.Core.span malformed_core
            (Printf.sprintf
               "%s bound does not name an exact live payload field binding"
               what))
  | _ ->
      error_at source.Core.span malformed_core
        (Printf.sprintf
           "%s bound must be a non-negative integer literal or an Integer \
            payload field read" what)

let resolve_leg _supply _span ~binders (expression : Core.expr) =
  let what =
    match (strip expression).Core.node with
    | Core.Mints_own_asset_at_least _ -> "MINTS_OWN_ASSET_AT_LEAST"
    | Core.Mints_own_asset_present _ -> "MINTS_OWN_ASSET_PRESENT"
    | Core.Mints_own_assets_exactly _ -> "MINTS_OWN_ASSETS_EXACTLY"
    | _ -> "minting predicate"
  in
  match (strip expression).Core.node with
  | Core.Mints_own_asset_at_least { name; bound } ->
      let* name = resolve_name ~what ~binders name in
      let* bound = resolve_bound ~what ~binders bound in
      Ok (MAsset_at_least (name, bound))
  | Core.Mints_own_asset_present { name } ->
      let* name = resolve_name ~what ~binders name in
      Ok (MAsset_present name)
  | Core.Mints_own_assets_exactly { count } ->
      let* count = resolve_bound ~what ~binders count in
      Ok (MAssets_exactly count)
  | _ -> error_at expression.Core.span malformed_core "not a minting predicate"

let byte_term sp = function Bytes_var name -> v sp name

let int_term sp = function Int_const n -> i sp n | Int_var name -> v sp name

(* Build one resolved leg wrapping [success]. A payload-field bound carries
   the runtime non-negative guard (a negative bound makes >= trivially
   true); the equality target of the count probe needs no guard — a
   negative target is trivially false and fails closed by itself. *)
let build_leg supply span ~txinfo_fields_var ~policy_bytes_var
    (leg : resolved_leg) ~success =
  let sp = sp_of span in
  let guard bound body =
    match bound with
    | Int_var name ->
        let ok_k = fresh supply "bound_nonnegative_k" span in
        let ok = fresh supply "bound_nonnegative" span in
        Builder.letcont sp ok_k [ ok ]
          (Builder.if_ sp (v sp ok) body (Builder.error sp at_least_reject))
          (Builder.prim sp C.PLte [ i sp 0; v sp name ] ok_k)
    | Int_const _ -> body
  in
  match leg with
  | MAsset_at_least (name, bound) ->
      guard bound
        (mint_at_least_leg supply span ~txinfo_fields_var ~policy_bytes_var
           ~name_term:(byte_term sp name) ~bound_term:(int_term sp bound)
           ~reject:at_least_reject ~success)
  | MAsset_present name ->
      mint_present_leg supply span ~txinfo_fields_var ~policy_bytes_var
        ~name_term:(byte_term sp name) ~reject:present_reject ~success
  | MAssets_exactly count ->
      mint_count_leg supply span ~txinfo_fields_var ~policy_bytes_var
        ~target_term:(int_term sp count) ~reject:count_reject ~success

(* ScriptInfo (purpose-gated Minting) → the own policy bytes; the redeemer →
   Constr 0 payload fields; then the resolved legs. The gate already
   dominates the body; these decodes re-check the shapes they unwrap so a
   malformed context fails closed with a named message. *)
let payload_and_legs supply span ~script_info_var ~redeemer_var
    ~payload_fields_var ~field_count ~(fields : Core.record_field list)
    ~(binders : (Core.binding * string) list) ~txinfo_fields_var
    ~(resolved : resolved_leg list) ~accept =
  let policy_bytes = fresh supply "own_policy_bytes" span in
  let legs =
    List.fold_right
      (fun leg success ->
        build_leg supply span ~txinfo_fields_var ~policy_bytes_var:policy_bytes
          leg ~success)
      resolved accept
  in
  decode_own_policy supply span ~script_info_var ~policy_bytes_var:policy_bytes
    (constr_tagged supply span ~label:"payload" ~from_data:redeemer_var ~tag:0
       ~reject_message:payload_reject ~fields_var:payload_fields_var
       (exact_list supply span ~label:"payload" ~from_var:payload_fields_var
          ~expected:field_count
          (bind_payload_fields supply ~payload_fields_var ~index:0 ~binders
             fields legs)))

let backend_config () =
  let config = Config.default () in
  { config with
    language_id = "adabasic";
    language_version = "checked-core-minting";
    compiler_version = "adabasic-checked-core-minting";
    deterministic_seed = "adabasic-checked-core-minting";
    emit_source_map = true;
    residual_mode = Some Artifacts.Residual }

let lower_with ?requested_optimization ~output_file ~filename ~source (contract : Core.contract)
    (validator : Core.validator) (record : Core.record_declaration) legs
    accept_span =
  let span = validator.Core.span in
  let sp = sp_of span in
  let supply = { Basic_value_residual.next = 0; locations = [] } in
  let context_var = "ctx" in
  let txinfo_var = fresh supply "txinfo" span in
  let txinfo_fields_var = fresh supply "txinfo_fields" span in
  let redeemer_var = fresh supply "redeemer" span in
  let script_info_var = fresh supply "script_info" span in
  let payload_fields_var = fresh supply "payload_fields" span in
  let accept =
    Builder.halt (sp_of accept_span) (Builder.unit (sp_of accept_span))
  in
  let* binders = plan_payload_binders supply record.Core.fields in
  let rec resolve_all acc = function
    | [] -> Ok (List.rev acc)
    | expression :: rest -> (
        match resolve_leg supply span ~binders expression with
        | Error error -> Error error
        | Ok leg -> resolve_all (leg :: acc) rest)
  in
  let* resolved = resolve_all [] legs in
  let body =
    payload_and_legs supply span ~script_info_var ~redeemer_var
      ~payload_fields_var ~field_count:(List.length record.Core.fields)
      ~fields:record.Core.fields ~binders ~txinfo_fields_var ~resolved
      ~accept
  in
  let body =
    Gate.gate_term ~sp ~context_var ~reject:purpose_reject
      ~purpose:Gate.Minting ~body:
        (decode_script_context supply span ~context_var ~txinfo_var
           ~redeemer_var ~script_info_var
           (decode_txinfo supply span ~txinfo_var ~txinfo_fields_var body))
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
      language_version = "checked-core-minting";
      purpose = Some Cabol_kernel.Script_context.Minting;
      source_map_locs = Some locs }
  in
  Ok (Compile.compile_from_cps ?requested_optimization (backend_config ()) input)

(* ------------------------------------------------------------------ *)
(* Recognition                                                          *)

let lower ~output_file ~filename ~source __p1 __p2 __p3 __p4 __p5 =
  lower_with ~output_file ~filename ~source __p1 __p2 __p3 __p4 __p5

let is_mint_expression (expression : Core.expr) =
  match (strip expression).Core.node with
  | Core.Mints_own_asset_at_least _ | Core.Mints_own_asset_present _
  | Core.Mints_own_assets_exactly _ ->
      true
  | _ -> false

(* [Require leg]* then ACCEPT; anything else in the body declines. *)
let rec mint_legs acc statements =
  match statements with
  | [] -> None
  | [ { Core.node = Core.Accept; span; _ } ] -> Some (List.rev acc, span)
  | { Core.node = Core.Require expression; _ } :: rest
    when is_mint_expression expression ->
      mint_legs (expression :: acc) rest
  | _ -> None

(* The payload body: exactly [WITH PAYLOAD AS <record>] (the checked path
   binds the name PAYLOAD), optionally carrying legs before ACCEPT. *)
let payload_body (validator : Core.validator) =
  match validator.Core.body with
  | [ { Core.node = Core.With_as (path, Core.Record reference, body); _ } ]
    -> (
      match path.Core.node with
      | Core.Name { declared_name = "PAYLOAD"; _ } -> Some (reference, body)
      | _ -> None)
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

(* Claiming is deliberately narrower than the rewarding boundary's: a
   MINTING CONTEXT validator is claimed only when its body is exactly the
   sanctioned shape — [WITH PAYLOAD AS <record>] over MINTS_OWN_* REQUIRE
   legs then ACCEPT. Every other minting shape keeps its exact pre-lane
   route: GEN-5 structural mint-only, GEN-10 CONTEXT minting over the
   enrolled legs, and the empty-ACCEPT ABAS-E2402 law (the pre-lock
   VALIDATOR … MINTING + CONTEXT prefix programs predate this lane;
   additive-only). A WITH-PAYLOAD minting body that does not state mint
   legs is refused located — never a silent accept. *)
(** Lane 99 r2 item 3 (q2 b5-1): the boundary admission for
    check==compile. [Ok ()] when this route would lower the validator;
    [Error error] with the exact refusal triple otherwise — but only for
    validators this route would see (MINTING CONTEXT with a WITH PAYLOAD
    body, no parameters); anything else is [Ok ()] (not ours to judge:
    payload-free shapes keep their pre-lane routes, later lowering
    failures keep today's check behavior). *)
let admission_for_check (contract : Core.contract)
    (validator : Core.validator) : (unit, Syntax.error) result =
  if
    validator.Core.purpose <> Some Core.Minting
    || validator.Core.context = None || validator.Core.parameters <> []
  then Ok ()
  else
    (* FUNCTION-mediated operands resolve after the shared unfold, exactly
       as [try_compile_with] sees them. *)
    let validator =
      Basic_core_residual.inline_validator contract.functions validator
    in
    match payload_body validator with
    | None -> Ok ()
    | Some (_, inner) -> (
        match mint_legs [] inner with
        | None | Some ([], _) ->
            Error
              (mk_error validator.Core.span malformed_core
                 "a MINTING CONTEXT payload body states only MINTS_OWN_* \
                  REQUIRE legs before ACCEPT")
        | Some _ -> Ok ())

let try_compile_with ?requested_optimization ~output_file ~filename ~source (contract : Core.contract)
    (validator : Core.validator) =
  if validator.Core.purpose <> Some Core.Minting || validator.Core.context = None
  then Not_applicable
  else
    (* FUNCTION-mediated operands resolve after the shared unfold. *)
    let validator = Basic_core_residual.inline_validator contract.functions validator in
    let refuse message =
      Lowering_error (mk_error validator.Core.span malformed_core message)
    in
    match payload_body validator with
    | None -> Not_applicable
    | Some (reference, inner) -> (
        match mint_legs [] inner with
        | None ->
            refuse
              "a MINTING CONTEXT payload body states only MINTS_OWN_* REQUIRE \
               legs before ACCEPT"
        | Some ([], _accept_span) ->
            (* A payload decode with no legs would accept on a proven shape
               with no stated policy — never a silent accept. *)
            refuse
              "a MINTING CONTEXT payload body states only MINTS_OWN_* REQUIRE \
               legs before ACCEPT"
        | Some (legs, accept_span) -> (
            match find_record contract reference with
            | Some record -> (
                match
                  lower_with ?requested_optimization ~output_file ~filename ~source contract validator
                    record legs accept_span
                with
                | Ok outcome -> Compiled outcome
                | Error error -> Lowering_error error)
            | None ->
                refuse
                  (Printf.sprintf "unknown payload record %S"
                     reference.Core.name)))
let try_compile ~output_file ~filename ~source __p1 __p2 =
  try_compile_with ~output_file ~filename ~source __p1 __p2

