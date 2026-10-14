(** Gap-closure 2026-10-03 lane D-A: residual lowering for the output-datum /
    continuation reads (WO-D-A).

    This module owns the checked-Core shapes of the two lane-D-A predicate
    builtins and lowers a SPENDING validator whose body decodes its own datum
    once (WITH DATUM AS <record>) and states only lane-D-A REQUIRE legs
    before ACCEPT:

    - CONTINUATION_DATUM_INT_AT_LEAST(party, tag, arity, field, bound)
    - CONTINUATION_DATUM_BYTES_EQUAL(party, tag, arity, field, expected)

    Semantics (per the shared ledger Data layout, fail-closed):

    - The leg scans TxInfo.outputs (field 2) under the approved enrolled
      profile bound (8 outputs; exceeding it errors rather than truncating)
      for a continuation output: one paid to [party]'s pubkey credential.
      Own-script outputs are not addressable on this surface — matching the
      own credential needs ScriptInfo reference resolution (lane I-*
      substrate, not landed at dispatch), so the scan keys on the datum's
      party, the language's sanctioned convention (ABA-15/16: parties are
      read from the decoded datum, never invented).
    - A script-credential output cannot match a pubkey party and is skipped.
      A malformed Address (wrong tag) errors (fail closed).
    - On a matching output the datum read is mandatory: an OutputDatum that
      is NoDatum (Constr 0) or a DatumHash (Constr 1 — not resolvable
      on-chain) is a policy failure at the read and errors (reject); it is
      never a silent default (WO-D-A constraint 3).
    - The inline datum must be exactly [Constr tag] with exactly [arity]
      fields (wrong tag/arity errors, fail closed) and field [field] (0-based)
      must decode at the builtin's declared type (Integer for the
      int-at-least variant; bytes for the bytes-equal variant). A
      well-shaped datum whose field does not satisfy the comparison
      continues the scan (an any-output existential: a later matching output
      may satisfy); exhausting the outputs fails the leg (reject).
    - Bounds read from own-datum fields carry the enrolled runtime
      non-negative guard (a negative bound would be trivially true);
      literal bounds are already rejected at check (ABAS-E2269).
    - The expected operand of the bytes-equal variant must be a byte-typed
      live own-datum field read: byte literals carry no spelling on this
      surface (ABA-16 / FAM-2).

    It does not inspect source paths, source bytes, contract names, or
    validator names. Bodies this module does not own return [Not_applicable]
    and fall through to the CONTEXT residual / structural routes, which
    reject mixed or unsupported bodies with their own located diagnostics. *)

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

let malformed_core = "ABAS-DA-CORE"

let mk_error span code message = { Syntax.code = code; span; message }

let error_at span code message = Error (mk_error span code message)

let ( let* ) = Result.bind

(* Enrolled profile limit for the walked output collection. *)
let max_outputs = 8

let outputs_overflow = "AdaBasic continuation-datum output overflow"

type supply = {
  mutable next : int;
  mutable locations : (string * Cabol_common.Ast.loc) list;
}

let fresh supply label span =
  let name = Printf.sprintf "adabasic_datum_%s_%d" label supply.next in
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
(* CPS shape helpers (mirroring basic_value_residual.ml's walkers)      *)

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

(* Runtime non-negative guard for a bound read from an own-datum field: a
   negative bound makes [>=] trivially true, so it rejects (the enrolled
   paid leg's guard). *)
let nonnegative_guard supply span ~var ~reject body =
  let sp = sp_of span in
  let ok_k = fresh supply "bound_nonnegative_k" span in
  let ok = fresh supply "bound_nonnegative" span in
  Builder.letcont sp ok_k [ ok ]
    (Builder.if_ sp (v sp ok) body
       (Builder.error sp reject))
    (Builder.prim sp C.PLte [ i sp 0; v sp var ] ok_k)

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
   wrong tag errors [reject]. Delivers the address and the OutputDatum data
   (field 2) to [body] — lane D-A reads the output's datum, not its value. *)
let txout_datum_parts supply span ~label ~txout_data ~reject_message ~body =
  let fields_var = fresh supply (label ^ "_fields") span in
  let addr_data = fresh supply (label ^ "_addr_data") span in
  let datum_outer_data = fresh supply (label ^ "_datum_outer_data") span in
  constr_tagged supply span ~label ~from_data:txout_data ~tag:0
    ~reject_message ~fields_var
    (exact_list supply span ~label ~from_var:fields_var ~expected:4
       (list_field supply span ~label ~from_var:fields_var
          ~index:Layout.TxOut.address ~field_var:addr_data
          (list_field supply span ~label ~from_var:fields_var
             ~index:Layout.TxOut.datum ~field_var:datum_outer_data
             (body ~addr_data ~datum_outer_data))))

(* Address decode: Address = Constr 0 [Credential, Maybe Staking]. The
   PubKey credential (tag 0) hands its hash bytes to [on_pubkey]; the Script
   credential (tag 1) cannot match a pubkey party and calls [on_skip];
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

(* ------------------------------------------------------------------ *)
(* Operand resolution against the live own-datum field bindings         *)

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

(* One resolved lane-D-A leg. *)
type resolved_leg =
  | RInt_at_least of byte_operand * Z.t * int * int * int_operand
  | RBytes_equal of byte_operand * Z.t * int * int * byte_operand

let leg_name = function
  | RInt_at_least _ -> "CONTINUATION_DATUM_INT_AT_LEAST"
  | RBytes_equal _ -> "CONTINUATION_DATUM_BYTES_EQUAL"

let resolve_party ~what ~binders (source : Core.expr) =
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
               "%s party must name a PaymentKeyHash datum field" what)
      | None ->
          error_at source.Core.span malformed_core
            (Printf.sprintf
               "%s party does not name an exact live datum field binding" what))
  | _ ->
      error_at source.Core.span malformed_core
        (Printf.sprintf
           "%s party must be a datum field read or a 56-hex keyhash literal"
           what)

let resolve_bound ~what ~binders (source : Core.expr) =
  let source = strip source in
  match source.Core.node with
  | Core.Int value when Z.fits_int value && Z.sign value >= 0 ->
      Ok (Int_const (Z.to_int value))
  | Core.Int _ ->
      error_at source.Core.span malformed_core
        (Printf.sprintf "%s bound is outside the supported integer range" what)
  | Core.Time value when Z.fits_int value && Z.sign value >= 0 ->
      Ok (Int_const (Z.to_int value))
  | Core.Time _ ->
      error_at source.Core.span malformed_core
        (Printf.sprintf "%s bound is outside the supported integer range" what)
  | Core.Name binding -> (
      match find_binder binders binding with
      | Some var
        when binding.Core.typ = Core.Integer
             || binding.Core.typ = Core.PosixTime -> Ok (Int_var var)
      | Some _ ->
          error_at source.Core.span malformed_core
            (Printf.sprintf
               "%s bound must name an Integer or PosixTime datum field" what)
      | None ->
          error_at source.Core.span malformed_core
            (Printf.sprintf
               "%s bound does not name an exact live datum field binding" what))
  | _ ->
      error_at source.Core.span malformed_core
        (Printf.sprintf
           "%s bound must be a non-negative integer literal or an
            Integer/PosixTime datum field read" what)

let resolve_own_bytes ~what ~binders (source : Core.expr) =
  let source = strip source in
  match source.Core.node with
  | Core.Name binding -> (
      match find_binder binders binding with
      | Some var
        when binding.Core.typ = Core.PaymentKeyHash
             || binding.Core.typ = Core.TxId
             || binding.Core.typ = Core.ByteString -> Ok (Bytes_var var)
      | Some _ ->
          error_at source.Core.span malformed_core
            (Printf.sprintf
               "%s expected operand must name a byte-typed (PaymentKeyHash, \
                TxId, or ByteString) datum field" what)
      | None ->
          error_at source.Core.span malformed_core
            (Printf.sprintf
               "%s expected operand does not name an exact live datum field \
                binding" what))
  | _ ->
      error_at source.Core.span malformed_core
        (Printf.sprintf
           "%s expected operand must be a byte-typed datum field read (byte \
            literals carry no spelling on this surface)" what)

let byte_term sp = function
  | Bytes_const bytes -> Builder.value sp (C.VByteString bytes)
  | Bytes_var name -> v sp name

let int_term sp = function Int_const n -> i sp n | Int_var name -> v sp name

(* Resolve one lane-D-A REQUIRE leg's operands against the planned own-datum
   bindings before any term is built: an operand that is not an exact live
   datum field binding (or, for the party, a decoded 56-hex keyhash literal;
   or, for a bound, a non-negative integer literal) is a located refusal at
   the operand. *)
let resolve_leg _supply _span ~binders (expression : Core.expr) =
  let what =
    match (strip expression).Core.node with
    | Core.Continuation_datum_int_at_least _ ->
        "CONTINUATION_DATUM_INT_AT_LEAST"
    | Core.Continuation_datum_bytes_equal _ -> "CONTINUATION_DATUM_BYTES_EQUAL"
    | _ -> "continuation predicate"
  in
  match (strip expression).Core.node with
  | Core.Continuation_datum_int_at_least { party; tag; arity; field; bound }
    ->
        let* party = resolve_party ~what ~binders party in
        let* bound = resolve_bound ~what ~binders bound in
        Ok (RInt_at_least (party, tag, arity, field, bound))
  | Core.Continuation_datum_bytes_equal { party; tag; arity; field; own } ->
      let* party = resolve_party ~what ~binders party in
      let* own = resolve_own_bytes ~what ~binders own in
      Ok (RBytes_equal (party, tag, arity, field, own))
  | _ ->
      error_at expression.Core.span malformed_core
        "not a lane D-A continuation predicate"

(* ------------------------------------------------------------------ *)
(* Own-datum decode and leg chaining                                    *)

type datum_element = Elem_bytes | Elem_int

let datum_element (typ : Core.typ) =
  match typ with
  | Core.PaymentKeyHash | Core.TxId | Core.ByteString -> Some Elem_bytes
  | Core.PosixTime | Core.Lovelace | Core.Integer -> Some Elem_int
  | _ -> None

(* Plan the own-datum bindings up front: every declared field gets its CPS
   variable name before any term is built, and an unsupported field type is
   a located refusal here — no partly planned body can exist. *)
let plan_datum_binders supply (fields : Core.record_field list) =
  List.fold_left
    (fun acc (field : Core.record_field) ->
      let* binders = acc in
      match datum_element field.Core.typ with
      | None ->
          error_at field.Core.span malformed_core
            (Printf.sprintf
               "unsupported datum field type for %S under the lane D-A \
                continuation reads (expected byte-typed or integer-typed \
                fields)"
               field.Core.field_name)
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

(* Decode every declared own-datum field once, in declaration order, binding
   each to its planned variable (no partly decoded datum reaches the legs).
   Mirrors the lane V-A per-field decoding. *)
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
      let prim_op =
        match datum_element field.Core.typ with
        | Some Elem_bytes -> C.PUnBData
        | Some Elem_int | None -> C.PUnIData
      in
      match List.nth_opt binders index with
      | None -> invalid_arg "lane D-A datum binder plan lost a field"
      | Some (_binding, var) ->
          let inner =
            bind_datum_fields supply ~datum_fields_var ~index:(index + 1)
              ~binders rest body
          in
          list_field supply field.Core.span
            ~label:("datum-" ^ field.Core.field_name)
            ~from_var:datum_fields_var ~index ~field_var:fdata
            (Builder.letcont sp decode_k [ var ] inner
               (Builder.prim sp prim_op [ v sp fdata ] decode_k)))

(* ------------------------------------------------------------------ *)
(* Leg construction                                                     *)

(* The mandatory datum read on one matching-party output. The OutputDatum
   must be the inline variant (Constr 2); the inline datum must be exactly
   [Constr tag] with [arity] fields; field [field] must decode at the
   declared type. Fail-closed exits error (reject); a well-shaped but
   unsatisfied field continues the scan ([continue]); a satisfied field
   jumps to [success]. *)
let read_continuation_field supply span ~(leg : resolved_leg) ~reject
    ~(success : C.term) ~(continue_ : C.term) ~datum_outer_data =
  let sp = sp_of span in
  let fields_var = fresh supply "cont_output_datum_fields" span in
  let inner_data = fresh supply "cont_inner_datum_data" span in
  let inner_fields_var = fresh supply "cont_datum_fields" span in
  let field_data = fresh supply "cont_field_data" span in
  let field_term =
    match leg with
    | RInt_at_least (_, _, _, _, bound) ->
        let f_k = fresh supply "cont_field_k" span in
        let f = fresh supply "cont_field_int" span in
        let ok_k = fresh supply "cont_bound_ok_k" span in
        let ok = fresh supply "cont_bound_ok" span in
        Builder.letcont sp f_k [ f ]
          (Builder.letcont sp ok_k [ ok ]
             (Builder.if_ sp (v sp ok) success continue_)
             (Builder.prim sp C.PLte [ int_term sp bound; v sp f ] ok_k))
          (Builder.prim sp C.PUnIData [ v sp field_data ] f_k)
    | RBytes_equal (_, _, _, _, own) ->
        let f_k = fresh supply "cont_field_k" span in
        let f = fresh supply "cont_field_bytes" span in
        let eq_k = fresh supply "cont_field_eq_k" span in
        let eq = fresh supply "cont_field_eq" span in
        Builder.letcont sp f_k [ f ]
          (Builder.letcont sp eq_k [ eq ]
             (Builder.if_ sp (v sp eq) success continue_)
             (Builder.prim sp C.PEqualsByteString
                [ byte_term sp own; v sp f ] eq_k))
          (Builder.prim sp C.PUnBData [ v sp field_data ] f_k)
  in
  let tag, arity, field =
    match leg with
    | RInt_at_least (_, tag, arity, field, _)
    | RBytes_equal (_, tag, arity, field, _) -> (tag, arity, field)
  in
  constr_tagged supply span ~label:"cont-output-datum"
    ~from_data:datum_outer_data ~tag:Layout.OutputDatum.inline_datum_tag
    ~reject_message:(reject ^ ": continuation output carries no inline datum")
    ~fields_var
    (exact_list supply span ~label:"OutputDatum" ~from_var:fields_var
       ~expected:1
       (list_field supply span ~label:"OutputDatum" ~from_var:fields_var
          ~index:Layout.OutputDatum.datum_value_idx ~field_var:inner_data
          (constr_tagged supply span ~label:"cont-inner-datum"
             ~from_data:inner_data ~tag:(Z.to_int tag)
             ~reject_message:
               (Printf.sprintf
                  "%s: continuation datum constructor tag mismatch (declared \
                   %s, read on chain)" reject (Z.to_string tag))
             ~fields_var:inner_fields_var
             (exact_list supply span ~label:"continuation-datum"
                ~from_var:inner_fields_var ~expected:arity
                (list_field supply span ~label:"continuation-datum"
                   ~from_var:inner_fields_var ~index:field
                   ~field_var:field_data field_term)))))

(* The any-output continuation scan: fold TxInfo.outputs under the enrolled
   bound, matching outputs paid to [party]'s pubkey credential. On a match
   the datum read is mandatory (fail closed); a satisfied field ends the
   scan at [success]; an unsatisfied well-shaped field continues; exhausting
   the outputs fails the leg (reject). *)
let continuation_leg supply span ~txinfo_fields_var (leg : resolved_leg)
    ~reject ~success =
  let sp = sp_of span in
  (* The shape (tag/arity/field) and field typing are owned by
     [read_continuation_field]; the scan only keys on the party. *)
  let party =
    match leg with
    | RInt_at_least (party, _, _, _, _) -> party
    | RBytes_equal (party, _, _, _, _) -> party
  in
  let outputs_data = fresh supply "cont_outputs_data" span in
  list_field supply span ~label:"cont-outputs"
    ~from_var:txinfo_fields_var ~index:Layout.TxInfo.outputs
    ~field_var:outputs_data
    (bounded_fold supply span ~label:"cont-datum" ~list_data:outputs_data
       ~bound:max_outputs ~overflow_message:outputs_overflow
       ~on_nil:(fun _acc -> Builder.error sp reject)
       ~per_element:(fun ~head ~tail ~acc ~advance ->
          ignore tail;
          txout_datum_parts supply span ~label:"cont-txout" ~txout_data:head
            ~reject_message:reject
            ~body:(fun ~addr_data ~datum_outer_data ->
               address_parts supply span ~label:"cont" ~addr_data
                 ~reject_message:reject
                 ~on_pubkey:(fun pkh ->
                    let matches = fresh supply "cont_party_matches" span in
                    let matches_k =
                      fresh supply "cont_party_matches_k" span
                    in
                    Builder.letcont sp matches_k [ matches ]
                      (Builder.if_ sp (v sp matches)
                         (read_continuation_field supply span ~leg ~reject
                            ~success ~continue_:(advance acc)
                            ~datum_outer_data)
                         (advance acc))
                      (Builder.prim sp C.PEqualsByteString
                         [ byte_term sp party; v sp pkh ] matches_k))
                 ~on_skip:(fun () -> advance acc))))

(* ------------------------------------------------------------------ *)
(* Own-datum decode and leg chaining                                    *)

(* ScriptInfo (purpose-gated Spending) → Just own datum → Constr 0 fields,
   then the resolved legs. The purpose gate already dominates the body;
   these decodes re-check the shapes they unwrap so a malformed context
   fails closed with a named message. *)
let own_datum_and_legs supply span ~script_info_var ~datum_fields_var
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
      "AdaBasic continuation-read validator requires a SPENDING script purpose"
    ~fields_var:si_fields
    (exact_list supply span ~label:"ScriptInfo" ~from_var:si_fields
       ~expected:2
       (list_field supply span ~label:"ScriptInfo" ~from_var:si_fields
          ~index:Layout.ScriptInfo.Spending.maybe_datum_idx ~field_var:md_data
          (constr_tagged supply span ~label:"maybe-datum" ~from_data:md_data
             ~tag:Layout.Maybe.just_tag
             ~reject_message:"AdaBasic continuation-read datum is missing"
             ~fields_var:md_fields
             (exact_list supply span ~label:"MaybeDatum" ~from_var:md_fields
                ~expected:1
                (list_field supply span ~label:"MaybeDatum"
                   ~from_var:md_fields ~index:Layout.Maybe.just_value_idx
                   ~field_var:datum_data
                   (constr_tagged supply span ~label:"datum"
                      ~from_data:datum_data ~tag:0
                      ~reject_message:
                        "AdaBasic continuation-read datum constructor shape \
                         mismatch"
                      ~fields_var:datum_fields_var
                      (exact_list supply span ~label:"Datum"
                         ~from_var:datum_fields_var ~expected:field_count
                         (bind_datum_fields supply ~datum_fields_var ~index:0
                            ~binders fields
                            (List.fold_right
                               (fun (leg : resolved_leg) success ->
                                 let reject =
                                   Printf.sprintf
                                     "AdaBasic continuation REQUIRE failed \
                                      (%s)" (leg_name leg)
                                 in
                                 let wrap body =
                                   match leg with
                                   | RInt_at_least (_, _, _, _, Int_var name)
                                     ->
                                       nonnegative_guard supply span ~var:name
                                         ~reject body
                                   | _ -> body
                                 in
                                 wrap
                                    (continuation_leg supply span
                                       ~txinfo_fields_var leg ~reject
                                       ~success))
                                  resolved accept)))))))))

let backend_config () =
  let config = Config.default () in
  { config with
    language_id = "adabasic";
    language_version = "checked-core-datum";
    compiler_version = "adabasic-checked-core-datum";
    deterministic_seed = "adabasic-checked-core-datum";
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
  let* binders = plan_datum_binders supply record.Core.fields in
  let rec resolve_all acc = function
    | [] -> Ok (List.rev acc)
    | expression :: rest -> (
        match resolve_leg supply span ~binders expression with
        | Error error -> Error error
        | Ok leg -> resolve_all (leg :: acc) rest)
  in
  let* resolved = resolve_all [] legs in
  let body =
    own_datum_and_legs supply span ~script_info_var ~datum_fields_var
      ~field_count:(List.length record.Core.fields)
      ~fields:record.Core.fields ~binders ~txinfo_fields_var ~resolved ~accept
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
      language_version = "checked-core-datum";
      purpose = Some Cabol_kernel.Script_context.Spending;
      source_map_locs = Some locs }
  in
  Ok (Compile.compile_from_cps ?requested_optimization (backend_config ()) input)

(* ------------------------------------------------------------------ *)
(* Recognition                                                          *)

let lower ~output_file ~filename ~source __p1 __p2 __p3 __p4 __p5 =
  lower_with ~output_file ~filename ~source __p1 __p2 __p3 __p4 __p5

let is_datum_expression (expression : Core.expr) =
  match (strip expression).Core.node with
  | Core.Continuation_datum_int_at_least _
  | Core.Continuation_datum_bytes_equal _ -> true
  | _ -> false

(* [Require leg]* then ACCEPT; anything else in the body declines. *)
let rec datum_legs acc statements =
  match statements with
  | [] -> None
  | [ { Core.node = Core.Accept; span; _ } ] -> Some (List.rev acc, span)
  | { Core.node = Core.Require expression; _ } :: rest
    when is_datum_expression expression ->
      datum_legs (expression :: acc) rest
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
        match datum_legs [] inner with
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

