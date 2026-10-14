(* Gap-closure 2026-10-03 lane T-A: residual lowering for the
    validity-interval UPPER bound (WO-T-A).

    This module owns the checked-Core shapes of the Ctx.ValidityEnd
    projection's REQUIRE fences and lowers a SPENDING validator whose body
    decodes its datum once (WITH DATUM AS <record>) and states lane-T-A
    REQUIRE legs — at least one FENCE leg, with signer legs riding along —
    before ACCEPT:

    - REQUIRE Ctx.ValidityEnd < bound      (strict; Validity_ends_before)
    - REQUIRE Ctx.ValidityEnd <= bound     (valid through;
      Validity_ends_at_or_before)
    - REQUIRE TRANSACTION_SIGNED_BY(signer) (so a signer+fence vesting
      policy compiles as one artifact — the campaign's FC01 shape)

    Additive-only law (COMMON-LAWS): a body without at least one fence leg
    uses no new form, so the lane never intercepts it — signer-only bodies
    (either datum shape) keep their owning routes' routes and artifacts.

    It does not inspect source paths, source bytes, contract names, or
    validator names. Bodies this module does not own return [Not_applicable]
    and fall through to the value-predicate / CONTEXT residual / structural
    routes, which reject mixed or unsupported bodies with their own located
    diagnostics.

    Semantics (per WO-T-A, mirroring the shared validity_starts decode of
    the Plutus V3 interval, fail closed):

    - Interval = Constr 0 [LowerBound, UpperBound];
      Bound = Constr 0 [Extended, Closure];
      Extended = NegInf (Constr 0 []) | Finite (Constr 1 [POSIXTime])
        | PosInf (Constr 2 []);
      Closure = False (Constr 0 []) | True (Constr 1 []).
    - The fence reads the EFFECTIVE upper bound: a finite closed bound t
      means "valid through t" (last valid millisecond t); a finite open
      bound reads t - 1. This is the mirror image of the lower-bound views
      (closed t -> t, open t -> t + 1; kernel interval.ml semantics).
    - Strict fence: eff < bound. Non-strict fence: eff <= bound.
    - INFINITE UPPER BOUND: any fence demanding a finite upper bound is
      FALSE — the REQUIRE fails and the validator rejects. Fail closed,
      never wall-clock, never a sentinel (WO-T-A constraint 2). A malformed
      interval shape (wrong tags) likewise rejects: no defaults.
    - The closure of a finite upper bound is a Bool: Constr 0 [] is open
      (eff = t - 1) and Constr 1 [] is closed (eff = t). Another tag, a
      constructor with fields, or a value that is not a constructor is the
      script error. It is never read as open and never left to a builtin
      fault.
    - Bounds read from datum fields are decoded integers; literal bounds
      must fit the CPS integer (an out-of-range posix-ms literal is a
      located refusal at the literal, the ABAS-E2403 law).
    - Signer legs mirror the enrolled signer semantics: the complete
      signatory list is validated (bounded MAX 8, counting every element)
      before first-match byte membership runs; a later matching signer is a
      member; malformed elements after a match are not decoded. *)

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

let malformed_core = "ABAS-VE-CORE"

let mk_error span code message = { Syntax.code = code; span; message }

let error_at span code message = Error (mk_error span code message)

let ( let* ) = Result.bind

(* Enrolled profile limit mirrored from the shared signer walks. *)
let max_signatories = 8

let signer_overflow = "AdaBasic signatory list exceeds approved MAX 8"
let validity_reject = "AdaBasic validity-end REQUIRE failed"
let signer_reject = "AdaBasic signer REQUIRE failed"

type supply = {
  mutable next : int;
  mutable locations : (string * Cabol_common.Ast.loc) list;
}

let fresh supply label span =
  let name = Printf.sprintf "adabasic_ve_%s_%d" label supply.next in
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

(* TxInfo → its field list, checking the Conway constructor tag AND the
   exact Conway field count (treasury_donation + 1 = 16): a surplus field
   is malformed Data exactly like a missing one, mirroring the shared
   decoder's exact-list law (validate_exact_list_with_field). *)
let decode_txinfo supply span ~txinfo_var ~txinfo_fields_var body =
  constr_tagged supply span ~label:"TxInfo" ~from_data:txinfo_var
    ~tag:Layout.TxInfo.constr_tag
    ~reject_message:"TxInfo constructor tag mismatch"
    ~fields_var:txinfo_fields_var
    (exact_list supply span ~label:"TxInfo" ~from_var:txinfo_fields_var
       ~expected:(Layout.TxInfo.treasury_donation + 1) body)

(* ------------------------------------------------------------------ *)
(* The validity-interval UPPER bound decode                            *)

(* Decode the effective upper bound of TxInfo.valid_range and compare it
   against [bound_term]:

     strict = true  -> eff < bound   (Validity_ends_before)
     strict = false -> eff <= bound  (Validity_ends_at_or_before)

   The walk mirrors the shared validity_starts_core field-for-field on the
   upper side. Only a Finite upper bound is decidable: NegInf and PosInf are
   the infinite-upper corner — the fence demands a finite upper bound, so
   the fence is FALSE and the validator rejects (fail closed; no
   wall-clock, no sentinel). The closure boolean honours the kernel
   interval.ml effective-endpoint semantics: closed t -> eff = t ("valid
   through t"), open t -> eff = t - 1. The closure must be Constr 0 [] or
   Constr 1 []. Another tag, a field, or a non-constructor is the script
   error (no defaults, no silent tick shift, no builtin fault). *)
let validity_end_leg supply span ~txinfo_fields_var ~bound_term ~strict
    ~reject ~success =
  let sp = sp_of span in
  let range_data = fresh supply "valid_range_data" span in
  let interval_fields = fresh supply "interval_fields" span in
  let ub_data = fresh supply "upper_bound_data" span in
  let ub_fields = fresh supply "upper_bound_fields" span in
  let ext_data = fresh supply "upper_extended_data" span in
  let closure_data = fresh supply "upper_closure_data" span in
  (* Finite upper bound decode. *)
  let ext_pair_k = fresh supply "upper_ext_pair_k" span in
  let ext_pair = fresh supply "upper_ext_pair" span in
  let ext_tag_k = fresh supply "upper_ext_tag_k" span in
  let ext_tag = fresh supply "upper_ext_tag" span in
  let ext_finite_k = fresh supply "upper_ext_finite_k" span in
  let ext_finite = fresh supply "upper_ext_finite" span in
  let ext_fields_k = fresh supply "upper_ext_fields_k" span in
  let ext_fields = fresh supply "upper_ext_fields" span in
  let finite_head_k = fresh supply "upper_finite_head_k" span in
  let finite_head = fresh supply "upper_finite_head" span in
  let t_k = fresh supply "validity_upper_k" span in
  let t = fresh supply "validity_upper" span in
  (* Closure decode. *)
  let closure_pair_k = fresh supply "upper_closure_pair_k" span in
  let closure_pair = fresh supply "upper_closure_pair" span in
  let closure_tag_k = fresh supply "upper_closure_tag_k" span in
  let closure_tag = fresh supply "upper_closure_tag" span in
  let is_closed_k = fresh supply "validity_is_closed_k" span in
  let is_closed = fresh supply "validity_is_closed" span in
  let is_open_k = fresh supply "validity_is_open_k" span in
  let is_open = fresh supply "validity_is_open" span in
  let closure_fields_k = fresh supply "upper_closure_fields_k" span in
  let closure_fields = fresh supply "upper_closure_fields" span in
  let closure_empty_k = fresh supply "upper_closure_empty_k" span in
  let closure_empty = fresh supply "upper_closure_empty" span in
  let closure_kind_k = fresh supply "upper_closure_kind_k" span in
  let closure_kind = fresh supply "upper_closure_kind" span in
  let closure_kind_eq_k = fresh supply "upper_closure_kind_eq_k" span in
  let closure_kind_eq = fresh supply "upper_closure_kind_eq" span in
  (* Effective-endpoint join and comparison. *)
  let eff_k = fresh supply "validity_eff_k" span in
  let eff = fresh supply "validity_eff" span in
  let open_sub_k = fresh supply "validity_open_k" span in
  let open_eff = fresh supply "validity_open_eff" span in
  let compare_k = fresh supply "validity_compare_k" span in
  let ok = fresh supply "validity_ok" span in
  (* [eff < bound] (strict) / [eff <= bound] holds -> success, else the
     fence is false -> reject. *)
  let compare_body =
    Builder.letcont sp compare_k [ ok ]
      (Builder.if_ sp (v sp ok) success (Builder.error sp reject))
      (Builder.prim sp (if strict then C.PLt else C.PLte)
         [ v sp eff; bound_term ] compare_k)
  in
  (* Closure of a finite upper bound. Constr 1 [] is closed (eff = t);
     Constr 0 [] is open (eff = t - 1). The kind is tested before
     unConstrData, and the field list must be empty. Another tag, a field,
     or a non-constructor is [reject]. The join continuation sits inside
     the closure test, where [t] and the closure verdicts are in scope. *)
  let closure_tag_body =
    Builder.letcont sp closure_tag_k [ closure_tag ]
      (Builder.letcont sp is_closed_k [ is_closed ]
         (Builder.letcont sp eff_k [ eff ] compare_body
            (Builder.if_ sp (v sp is_closed)
               (Builder.cont_app sp eff_k [ v sp t ])
               (Builder.letcont sp is_open_k [ is_open ]
                  (Builder.if_ sp (v sp is_open)
                     (Builder.letcont sp open_sub_k [ open_eff ]
                        (Builder.cont_app sp eff_k [ v sp open_eff ])
                        (Builder.prim sp C.PSub [ v sp t; i sp 1 ] open_sub_k))
                     (Builder.error sp reject))
                  (Builder.prim sp C.PEq [ v sp closure_tag; i sp 0 ]
                     is_open_k))))
         (Builder.prim sp C.PEq [ v sp closure_tag; i sp 1 ] is_closed_k))
      (Builder.prim sp C.PFstPair [ v sp closure_pair ] closure_tag_k)
  in
  let closure_decode =
    Builder.letcont sp closure_pair_k [ closure_pair ]
      (Builder.letcont sp closure_fields_k [ closure_fields ]
         (Builder.letcont sp closure_empty_k [ closure_empty ]
            (Builder.if_ sp (v sp closure_empty) closure_tag_body
               (Builder.error sp reject))
            (Builder.prim sp C.PNullList [ v sp closure_fields ]
               closure_empty_k))
         (Builder.prim sp C.PSndPair [ v sp closure_pair ] closure_fields_k))
      (Builder.prim sp C.PUnConstrData [ v sp closure_data ] closure_pair_k)
  in
  let closure_body =
    Builder.letcont sp closure_kind_k [ closure_kind ]
      (Builder.letcont sp closure_kind_eq_k [ closure_kind_eq ]
         (Builder.if_ sp (v sp closure_kind_eq) closure_decode
            (Builder.error sp reject))
         (Builder.prim sp C.PEq [ v sp closure_kind; i sp 0 ]
            closure_kind_eq_k))
      (Builder.prim sp C.PChooseData
         [ v sp closure_data;
           i sp 0; i sp 1; i sp 2; i sp 3; i sp 4; i sp 5 ]
         closure_kind_k)
  in
  (* Only a Finite upper bound is decidable: infinite (either direction) or
     malformed makes the fence FALSE — error [reject], fail closed. *)
  let extended_body =
    Builder.letcont sp ext_pair_k [ ext_pair ]
      (Builder.letcont sp ext_tag_k [ ext_tag ]
         (Builder.letcont sp ext_finite_k [ ext_finite ]
            (Builder.if_ sp (v sp ext_finite)
               (Builder.letcont sp ext_fields_k [ ext_fields ]
                  (Builder.letcont sp finite_head_k [ finite_head ]
                     (Builder.letcont sp t_k [ t ] closure_body
                        (Builder.prim sp C.PUnIData [ v sp finite_head ]
                           t_k))
                     (Builder.prim sp C.PHeadList [ v sp ext_fields ]
                        finite_head_k))
                  (Builder.prim sp C.PSndPair [ v sp ext_pair ] ext_fields_k))
               (Builder.error sp reject))
            (Builder.prim sp C.PEq [ v sp ext_tag; i sp Layout.Interval.Extended.finite_tag ]
               ext_finite_k))
         (Builder.prim sp C.PFstPair [ v sp ext_pair ] ext_tag_k))
      (Builder.prim sp C.PUnConstrData [ v sp ext_data ] ext_pair_k)
  in
  list_field supply span ~label:"valid-range" ~from_var:txinfo_fields_var
    ~index:Layout.TxInfo.valid_range ~field_var:range_data
    (constr_tagged supply span ~label:"Interval" ~from_data:range_data
       ~tag:Layout.Interval.constr_tag
       ~reject_message:"validity range is not a Plutus Interval"
       ~fields_var:interval_fields
       (exact_list supply span ~label:"Interval" ~from_var:interval_fields
          ~expected:2
          (list_field supply span ~label:"Interval-upper"
             ~from_var:interval_fields
             ~index:Layout.Interval.upper_bound_idx ~field_var:ub_data
             (constr_tagged supply span ~label:"UpperBound"
                ~from_data:ub_data ~tag:Layout.Interval.Bound.constr_tag
                ~reject_message:"validity upper bound is not a Plutus Bound"
                ~fields_var:ub_fields
                (exact_list supply span ~label:"UpperBound"
                   ~from_var:ub_fields
                   ~expected:(Layout.Interval.Bound.closure_idx + 1)
                   (list_field supply span ~label:"UpperBound-extended"
                      ~from_var:ub_fields
                      ~index:Layout.Interval.Bound.extended_idx
                      ~field_var:ext_data
                      (list_field supply span ~label:"UpperBound-closure"
                         ~from_var:ub_fields
                         ~index:Layout.Interval.Bound.closure_idx
                         ~field_var:closure_data
                         extended_body)))))))

(* ------------------------------------------------------------------ *)
(* The signer leg                                                      *)

(* First-match byte membership over the (already bounded) signatory list:
   unBData each head, compare bytes; a match succeeds, a malformed element
   fails the builtin (fail closed), nil rejects. A later matching signer is
   a member. *)
let signer_membership supply span ~sigs_var ~signer_term ~reject ~success =
  let sp = sp_of span in
  let loop = fresh supply "signer_member_loop" span in
  let self = fresh supply "signer_member_self" span in
  let xs = fresh supply "signer_member_xs" span in
  let null_k = fresh supply "signer_member_null_k" span in
  let is_nil = fresh supply "signer_member_is_nil" span in
  let head_k = fresh supply "signer_member_head_k" span in
  let head = fresh supply "signer_member_head" span in
  let bytes_k = fresh supply "signer_member_bytes_k" span in
  let head_bytes = fresh supply "signer_member_bytes" span in
  let equal_k = fresh supply "signer_member_equal_k" span in
  let equal = fresh supply "signer_member_equal" span in
  let tail_k = fresh supply "signer_member_tail_k" span in
  let tail = fresh supply "signer_member_tail" span in
  let walk_body =
    Builder.letcont sp null_k [ is_nil ]
      (Builder.if_ sp (v sp is_nil)
         (Builder.error sp reject)
         (Builder.letcont sp head_k [ head ]
            (Builder.letcont sp bytes_k [ head_bytes ]
               (Builder.letcont sp equal_k [ equal ]
                  (Builder.if_ sp (v sp equal) success
                     (Builder.letcont sp tail_k [ tail ]
                        (Builder.app sp (C.TVar self)
                           [ v sp tail ])
                        (Builder.prim sp C.PTailList [ v sp xs ] tail_k)))
                  (Builder.prim sp C.PEqualsByteString
                     [ signer_term; v sp head_bytes ] equal_k))
               (Builder.prim sp C.PUnBData [ v sp head ] bytes_k))
            (Builder.prim sp C.PHeadList [ v sp xs ] head_k)))
      (Builder.prim sp C.PNullList [ v sp xs ] null_k)
  in
  Builder.let_ sp loop
    (fix (lambda self (lambda xs walk_body)))
    (Builder.app sp (C.TVar loop) [ v sp sigs_var ])

let signer_leg supply span ~txinfo_fields_var ~signer_term ~reject ~success =
  let sp = sp_of span in
  let sigs_data = fresh supply "signatories_data" span in
  let sigs = fresh supply "signatories" span in
  let bound_loop = fresh supply "signatories_bound_loop" span in
  let bound_self = fresh supply "signatories_bound_self" span in
  let bound_xs = fresh supply "signatories_bound_xs" span in
  let remaining = fresh supply "signatories_bound_remaining" span in
  let null_k = fresh supply "signatories_bound_null_k" span in
  let is_nil = fresh supply "signatories_bound_is_null" span in
  let overflow_k = fresh supply "signatories_bound_overflow_k" span in
  let exhausted = fresh supply "signatories_bound_exhausted" span in
  let head_k = fresh supply "signatories_bound_head_k" span in
  let head = fresh supply "signatories_bound_head" span in
  let tail_k = fresh supply "signatories_bound_tail_k" span in
  let tail = fresh supply "signatories_bound_tail" span in
  let dec_k = fresh supply "signatories_bound_dec_k" span in
  let decremented = fresh supply "signatories_bound_decremented" span in
  let decoded_k = fresh supply "signatories_decoded_k" span in
  let bound_walk_body =
    Builder.letcont sp null_k [ is_nil ]
      (Builder.if_ sp (v sp is_nil)
         (signer_membership supply span ~sigs_var:sigs ~signer_term
            ~reject ~success)
         (Builder.letcont sp overflow_k [ exhausted ]
            (Builder.if_ sp (v sp exhausted)
               (Builder.error sp signer_overflow)
               (Builder.letcont sp head_k [ head ]
                  (Builder.letcont sp tail_k [ tail ]
                     (Builder.letcont sp dec_k [ decremented ]
                        (Builder.app sp (C.TVar bound_self)
                           [ v sp tail; v sp decremented ])
                        (Builder.prim sp C.PSub
                           [ v sp remaining; i sp 1 ] dec_k))
                     (Builder.prim sp C.PTailList [ v sp bound_xs ] tail_k))
                  (Builder.prim sp C.PHeadList [ v sp bound_xs ] head_k)))
            (Builder.prim sp C.PLte [ v sp remaining; i sp 0 ] overflow_k)))
      (Builder.prim sp C.PNullList [ v sp bound_xs ] null_k)
  in
  let bound_loop_term =
    fix (lambda bound_self (lambda bound_xs (lambda remaining bound_walk_body)))
  in
  list_field supply span ~label:"signatories" ~from_var:txinfo_fields_var
    ~index:Layout.TxInfo.signatories ~field_var:sigs_data
    (Builder.letcont sp decoded_k [ sigs ]
       (Builder.let_ sp bound_loop bound_loop_term
          (Builder.app sp (C.TVar bound_loop)
             [ v sp sigs; i sp max_signatories ]))
       (Builder.prim sp C.PUnListData [ v sp sigs_data ] decoded_k))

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

(* A leg whose operands are resolved to terms/var names. *)
type resolved_leg =
  | REnds_before of int_operand
  | REnds_at_or_before of int_operand
  | RSigner of byte_operand

(* The fence bound: a PosixTime datum field read or a posix-ms integer
   literal (the VALIDITY deadline precedent). A literal that does not fit
   the CPS integer is a located refusal at the literal (the ABAS-E2403
   law: Z.fits_int before the sole Z.to_int). *)
let resolve_bound ~what ~binders (source : Core.expr) =
  let source = strip source in
  match source.Core.node with
  | Core.Time value ->
      if Z.fits_int value then Ok (Int_const (Z.to_int value))
      else
        error_at source.Core.span malformed_core
          (Printf.sprintf
             "%s posix-ms bound literal %s is out of range for the residual \
              integer" what (Z.to_string value))
  | Core.Name binding -> (
      match find_binder binders binding with
      | Some var when binding.Core.typ = Core.PosixTime -> Ok (Int_var var)
      | Some _ ->
          error_at source.Core.span malformed_core
            (Printf.sprintf "%s bound must name a PosixTime datum field" what)
      | None ->
          error_at source.Core.span malformed_core
            (Printf.sprintf
               "%s bound does not name an exact live datum field binding"
               what))
  | _ ->
      error_at source.Core.span malformed_core
        (Printf.sprintf
           "%s bound must be a PosixTime datum field read or a posix-ms \
            integer literal" what)

(* The signer operand: a decoded 56-hex keyhash literal or a PaymentKeyHash
   datum field read (the SIGNER_PRESENT precedent). *)
let resolve_signer ~what ~binders (source : Core.expr) =
  let source = strip source in
  match source.Core.node with
  | Core.Keyhash bytes -> Ok (Bytes_const (Bytes.copy bytes))
  | Core.Name binding -> (
      match find_binder binders binding with
      | Some var when binding.Core.typ = Core.PaymentKeyHash ->
          Ok (Bytes_var var)
      | Some _ ->
          error_at source.Core.span malformed_core
            (Printf.sprintf "%s signer must name a PaymentKeyHash datum field" what)
      | None ->
          error_at source.Core.span malformed_core
            (Printf.sprintf
               "%s signer does not name an exact live datum field binding"
               what))
  | _ ->
      error_at source.Core.span malformed_core
        (Printf.sprintf
           "%s signer must be a datum field read or a 56-hex keyhash literal"
           what)

let byte_term sp = function
  | Bytes_const bytes -> Builder.value sp (C.VByteString bytes)
  | Bytes_var name -> v sp name

let int_term sp = function Int_const n -> i sp n | Int_var name -> v sp name

(* ------------------------------------------------------------------ *)
(* Datum decode and leg chaining                                       *)

type datum_element = Elem_bytes | Elem_int

let datum_element (typ : Core.typ) =
  match typ with
  | Core.PaymentKeyHash | Core.TxId | Core.ByteString -> Some Elem_bytes
  | Core.PosixTime | Core.Lovelace | Core.Integer -> Some Elem_int
  | _ -> None

(* Plan the datum bindings up front: every declared field gets its CPS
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
               "unsupported datum field type for %S under the validity-end \
                fences (expected byte-typed or integer-typed fields)"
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

(* Decode every declared datum field once, in declaration order, binding
   each to its planned variable (no partly decoded datum reaches the legs).
   Mirrors the value-predicate route's per-field decoding. *)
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
      | None -> invalid_arg "validity-end datum binder plan lost a field"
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

(* Resolve one lane-T-A REQUIRE leg's operands against the planned datum
   bindings before any term is built. *)
let resolve_leg ~binders (expression : Core.expr) =
  let what =
    match (strip expression).Core.node with
    | Core.Validity_ends_before _ -> "VALIDITY_ENDS_BEFORE"
    | Core.Validity_ends_at_or_before _ -> "VALIDITY_ENDS_AT_OR_BEFORE"
    | Core.Transaction_signed_by _ -> "TRANSACTION_SIGNED_BY"
    | _ -> "validity-end leg"
  in
  match (strip expression).Core.node with
  | Core.Validity_ends_before { bound } ->
      let* bound = resolve_bound ~what ~binders bound in
      Ok (REnds_before bound)
  | Core.Validity_ends_at_or_before { bound } ->
      let* bound = resolve_bound ~what ~binders bound in
      Ok (REnds_at_or_before bound)
  | Core.Transaction_signed_by { signer } ->
      let* signer = resolve_signer ~what ~binders signer in
      Ok (RSigner signer)
  | _ ->
      error_at expression.Core.span malformed_core "not a validity-end leg"

(* Build one resolved leg wrapping [success]. *)
let build_leg supply span ~txinfo_fields_var (leg : resolved_leg) ~success =
  let sp = sp_of span in
  match leg with
  | REnds_before bound ->
      validity_end_leg supply span ~txinfo_fields_var
        ~bound_term:(int_term sp bound) ~strict:true ~reject:validity_reject
        ~success
  | REnds_at_or_before bound ->
      validity_end_leg supply span ~txinfo_fields_var
        ~bound_term:(int_term sp bound) ~strict:false ~reject:validity_reject
        ~success
  | RSigner signer ->
      signer_leg supply span ~txinfo_fields_var
        ~signer_term:(byte_term sp signer) ~reject:signer_reject ~success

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
      "AdaBasic validity-end validator requires a SPENDING script purpose"
    ~fields_var:si_fields
    (exact_list supply span ~label:"ScriptInfo" ~from_var:si_fields
       ~expected:2
       (list_field supply span ~label:"ScriptInfo" ~from_var:si_fields
          ~index:Layout.ScriptInfo.Spending.maybe_datum_idx ~field_var:md_data
          (constr_tagged supply span ~label:"maybe-datum" ~from_data:md_data
             ~tag:Layout.Maybe.just_tag
             ~reject_message:"AdaBasic validity-end datum is missing"
             ~fields_var:md_fields
             (exact_list supply span ~label:"MaybeDatum" ~from_var:md_fields
                ~expected:1
                (list_field supply span ~label:"MaybeDatum"
                   ~from_var:md_fields ~index:Layout.Maybe.just_value_idx
                   ~field_var:datum_data
                   (constr_tagged supply span ~label:"datum"
                      ~from_data:datum_data ~tag:0
                      ~reject_message:
                        "AdaBasic validity-end datum constructor shape \
                         mismatch"
                      ~fields_var:datum_fields_var
                      (exact_list supply span ~label:"Datum"
                         ~from_var:datum_fields_var ~expected:field_count
                         (bind_datum_fields supply ~datum_fields_var ~index:0
                            ~binders fields
                            (List.fold_right
                               (fun leg success ->
                                 build_leg supply span ~txinfo_fields_var leg
                                   ~success)
                               resolved accept)))))))))

let backend_config () =
  let config = Config.default () in
  { config with
    language_id = "adabasic";
    language_version = "checked-core-validity-end";
    compiler_version = "adabasic-checked-core-validity-end";
    deterministic_seed = "adabasic-checked-core-validity-end";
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
        match resolve_leg ~binders expression with
        | Error error -> Error error
        | Ok leg -> resolve_all (leg :: acc) rest)
  in
  let* resolved = resolve_all [] legs in
  let body =
    datum_and_legs supply span ~script_info_var ~datum_fields_var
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
      language_version = "checked-core-validity-end";
      purpose = Some Cabol_kernel.Script_context.Spending;
      source_map_locs = Some locs }
  in
  Ok (Compile.compile_from_cps ?requested_optimization (backend_config ()) input)

(* ------------------------------------------------------------------ *)
(* Recognition                                                         *)

let lower ~output_file ~filename ~source __p1 __p2 __p3 __p4 __p5 =
  lower_with ~output_file ~filename ~source __p1 __p2 __p3 __p4 __p5

let is_leg_expression (expression : Core.expr) =
  match (strip expression).Core.node with
  | Core.Validity_ends_at_or_before _ | Core.Validity_ends_before _
  | Core.Transaction_signed_by _ -> true
  | _ -> false

(* Additive-only guard (COMMON-LAWS): the lane route exists for the FENCE
   forms, so a recognized body must carry at least one fence leg. A
   signer-only body uses no new form and must keep its owning route (route
   and artifact), whatever datum shape wraps it. *)
let is_fence_expression (expression : Core.expr) =
  match (strip expression).Core.node with
  | Core.Validity_ends_at_or_before _ | Core.Validity_ends_before _ -> true
  | _ -> false

(* [Require leg]* then ACCEPT; anything else in the body declines. *)
let rec validity_legs acc statements =
  match statements with
  | [] -> None
  | [ { Core.node = Core.Accept; span; _ } ] -> Some (List.rev acc, span)
  | { Core.node = Core.Require expression; _ } :: rest
    when is_leg_expression expression ->
      validity_legs (expression :: acc) rest
  | _ -> None

(* The datum body: WITH DATUM AS <record>, optionally nested under a
   WITH … SCRIPT AS <purpose> narrow. Both shapes are recognized here, but
   [try_compile] additionally requires a fence leg, so a signer-only body
   (either shape) stays with its owning route. *)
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
        match validity_legs [] inner with
        | Some (legs, accept_span)
          when legs <> [] && List.exists is_fence_expression legs -> (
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

