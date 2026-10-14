(** Wave-6 residual SC predicates — observational BE-009 (W6-001…004).

    S1 ABI migration: these walks decode the REAL Plutus V3 ledger shapes
    (Interval with closure booleans, Constr-wrapped Address credentials,
    Map-shaped Value), matching [Sc_fixture] / the shared
    [Residual_sc_fragment] walks. Stamped [residual_mode = Residual]. *)

open Cabol_cps

module P = Cabol_common.Plutus_v3
module Fragment = Residual_sc_fragment

let language_id = "cabol"
let language_version = "0.0.0"

let span_for name : Cps_builder.span =
  Cps_builder.synthetic_span ~filename:name ()

let config ?(residual_mode = Backend_artifacts.Residual) () : Backend_config.t =
  let c = Backend_config.default () in
  {
    c with
    language_id;
    language_version;
    pretty = true;
    emit_source_map = false;
    residual_mode = Some residual_mode;
    optimization = Cabol_common.Optimization_level.O3;
  }

let input_of (program : Cps_ast.program) : Backend_input.t =
  {
    program;
    source_files = [];
    field_strategy = No_fields;
    language_id;
    language_version;
    purpose = Some Cabol_kernel.Script_context.Spending;
    source_map_locs = None;
  }

(** S-02: every residual built here is a Spending validator, so it is gated on
    the ScriptInfo purpose before its body runs.

    This is the single choke point for the hand-built residuals in this module.
    An independent review on 2026-08-17 found that 28 of 44 shipped family
    sources accepted a Rewarding ScriptContext precisely because these builders
    assemble CPS directly and never passed through the gate that
    [Residual_sc_fragment] applied to its own routes. *)
let compile_program_with ?requested_optimization ?(residual_mode = Backend_artifacts.Residual)
    ?(consumes_script_context = true) (program : Cps_ast.program) :
    Compile.compile_outcome =
  let gated =
    if not consumes_script_context then program
    else
      Purpose_gate.gate_program ~purpose:Purpose_gate.Spending
        ~reject:"S-02: script purpose is not Spending" program
  in
  Compile.compile_from_cps ?requested_optimization (config ~residual_mode ()) (input_of gated)

let compile_program ?residual_mode ?consumes_script_context __p1 =
  compile_program_with ?residual_mode ?consumes_script_context __p1

let eval_with_sc (out : Compile.compile_outcome) (sc : Cabol_uplc.Uplc_ast.data)
    : Eval_reference.t =
  match out.artifacts with
  | None -> Eval_reference.Failure "residual_sc_pred: compile failed"
  | Some arts -> Eval_reference.evaluate_validator_with_data arts sc

(** Apply [PTailList] [n] times then continue with [k] on the result var. *)
let tails_n sp ~(from_var : string) ~(n : int) ~(k : string) : Cps_ast.term =
  let rec go n v =
    if n = 0 then Cps_builder.cont_app sp k [ Cps_builder.var sp v ]
    else
      let nk = Printf.sprintf "%s_t%d" k n in
      Cps_builder.letcont sp nk [ "xs" ] (go (n - 1) "xs")
        (Cps_builder.prim sp Cps_ast.PTailList [ Cps_builder.var sp v ] nk)
  in
  go n from_var

(** Walk [ti_fields] down to the canonical Plutus V3 signatories field.

    The index comes from [Plutus_v3.TxInfo.signatories] — the single source
    of truth for the Conway TxInfo layout — instead of a hard-coded 8. If
    the canonical layout ever changes, this walk moves with it; a divergent
    literal here would silently read the wrong field, which is exactly the
    class of bug the named constant exists to prevent. *)
let signatories_tail sp ~(ti_fields : string) ~(k : string) : Cps_ast.term =
  tails_n sp ~from_var:ti_fields ~n:P.TxInfo.signatories ~k

(** TxInfo fields list from SC [ctx]. [body] runs with [ti_fields] bound. *)
let with_ti_fields sp (body : Cps_ast.term) : Cps_ast.term =
  Cps_builder.letcont sp "k_sc_uc" [ "sc_pair" ]
    (Cps_builder.letcont sp "k_sc_snd" [ "sc_fields" ]
       (Cps_builder.letcont sp "k_txinfo" [ "txinfo" ]
          (Cps_builder.letcont sp "k_ti_uc" [ "ti_pair" ]
             (Cps_builder.letcont sp "k_ti_fields" [ "ti_fields" ] body
                (Cps_builder.prim sp Cps_ast.PSndPair
                   [ Cps_builder.var sp "ti_pair" ] "k_ti_fields"))
             (Cps_builder.prim sp Cps_ast.PUnConstrData
                [ Cps_builder.var sp "txinfo" ] "k_ti_uc"))
          (Cps_builder.prim sp Cps_ast.PHeadList
             [ Cps_builder.var sp "sc_fields" ] "k_txinfo"))
       (Cps_builder.prim sp Cps_ast.PSndPair
          [ Cps_builder.var sp "sc_pair" ] "k_sc_snd"))
    (Cps_builder.prim sp Cps_ast.PUnConstrData
       [ Cps_builder.var sp "ctx" ] "k_sc_uc")

(** Success continuation: default halt-unit; [Some t] for residual sequencing. *)
let success_term sp (on_success : Cps_ast.term option) : Cps_ast.term =
  match on_success with
  | None -> Cps_builder.halt sp (Cps_builder.unit sp)
  | Some t -> t

(** W6-002: accept iff the validity interval's effective lower bound is at
    least [deadline].  S1: decodes the REAL Plutus V3 Interval —

      Interval = Constr 0 [LowerBound, UpperBound]
      Bound    = Constr 0 [Extended, Closure]
      Extended = Finite (Constr 1 [POSIXTime]) | NegInf | PosInf
      Closure  = False (Constr 0 []) | True (Constr 1 [])

    Closure is honored with the kernel interval.ml effective-endpoint
    semantics: an open (strict) lower bound t starts at t+1, so the
    comparison uses t+1; a closed bound uses t.  A closure is that Bool
    and nothing else: constructor kind, zero fields, tag 0 or tag 1.
    Anything else is the explicit reject.  On a CBOR-decoded ledger
    context the tag is non-negative, so [tag < 2] is exactly those two.
    Non-finite bounds and any unexpected tag/arity reject (fail closed).
    [on_success] replaces halt (W9 residual claim sequencing). *)
let validity_lower_core sp ~(ti_fields : string) ~(deadline : int)
    ~(reject : string) ?(on_success : Cps_ast.term option = None)
    ~(continuation_prefix : string) () : Cps_ast.term =
  let continuation suffix =
    if continuation_prefix = "" then "k_" ^ suffix
    else "k_" ^ continuation_prefix ^ "_" ^ suffix
  in
  let k_at7 = continuation "at7" in
  let k_vr = continuation "vr" in
  let k_vr_uc = continuation "vr_uc" in
  let k_vr_snd = continuation "vr_snd" in
  let k_tail1 = continuation "tail1" in
  let k_tail2 = continuation "tail2" in
  let k_null = continuation "null" in
  let k_head = continuation "lower_d" in
  let k_lb_uc = continuation "lb_uc" in
  let k_lb_tag = continuation "lb_tag" in
  let k_lb_tag_eq = continuation "lb_tag_eq" in
  let k_lb_snd = continuation "lb_snd" in
  let k_ext_d = continuation "ext_d" in
  let k_ext_uc = continuation "ext_uc" in
  let k_ext_tag = continuation "ext_tag" in
  let k_ext_fin = continuation "ext_fin" in
  let k_ext_snd = continuation "ext_snd" in
  let k_fin_val = continuation "fin_val" in
  let k_lower = continuation "lower" in
  let k_cl_tail = continuation "cl_tail" in
  let k_cl_d = continuation "cl_d" in
  let k_cl_uc = continuation "cl_uc" in
  let k_cl_tag = continuation "cl_tag" in
  let k_cl_kind = continuation "cl_kind" in
  let k_cl_is_constr = continuation "cl_is_constr" in
  let k_cl_fields = continuation "cl_fields" in
  let k_cl_empty = continuation "cl_empty" in
  let k_cl_range = continuation "cl_range" in
  let k_closed = continuation "closed" in
  let k_eff = continuation "eff" in
  let k_open_add = continuation "open_add" in
  let k_ok = continuation "ok" in
  let done_term =
    Cps_builder.if_ sp (Cps_builder.var sp "ok")
      (success_term sp on_success) (Cps_builder.error sp reject)
  in
  (* accept iff deadline <= eff *)
  let compare_body =
    Cps_builder.letcont sp k_ok [ "ok" ] done_term
      (Cps_builder.prim sp Cps_ast.PLte
         [ Cps_builder.int sp deadline; Cps_builder.var sp "eff" ] k_ok)
  in
  (* eff = closed ? t : t+1 (kernel interval.ml strict-lower +1). *)
  let eff_body =
    Cps_builder.letcont sp k_eff [ "eff" ] compare_body
      (Cps_builder.if_ sp (Cps_builder.var sp "closed")
         (Cps_builder.cont_app sp k_eff [ Cps_builder.var sp "lower" ])
         (Cps_builder.letcont sp k_open_add [ "open_lower" ]
            (Cps_builder.cont_app sp k_eff
               [ Cps_builder.var sp "open_lower" ])
            (Cps_builder.prim sp Cps_ast.PAdd
               [ Cps_builder.var sp "lower"; Cps_builder.int sp 1 ]
               k_open_add)))
  in
  let closed_body =
    (* Plutus Bool encoding: False = Constr 0, True = Constr 1 — tag 1 is
       the CLOSED bound. The range check has already admitted only tag 0
       or 1, so the false branch is open (effective [t + 1]). *)
    Cps_builder.letcont sp k_closed [ "closed" ] eff_body
      (Cps_builder.prim sp Cps_ast.PEq
         [ Cps_builder.var sp "cl_tag"; Cps_builder.int sp 1 ] k_closed)
  in
  let ranged_body =
    Cps_builder.letcont sp k_cl_range [ "cl_in_range" ]
      (Cps_builder.if_ sp (Cps_builder.var sp "cl_in_range") closed_body
         (Cps_builder.error sp reject))
      (Cps_builder.prim sp Cps_ast.PLt
         [ Cps_builder.var sp "cl_tag"; Cps_builder.int sp 2 ]
         k_cl_range)
  in
  (* fst and snd of the single unConstrData pair, then zero fields. *)
  let closure_decode =
    Cps_builder.letcont sp k_cl_uc [ "cl_pair" ]
      (Cps_builder.letcont sp k_cl_fields [ "cl_fields" ]
         (Cps_builder.letcont sp k_cl_empty [ "cl_empty" ]
            (Cps_builder.if_ sp (Cps_builder.var sp "cl_empty")
               (Cps_builder.letcont sp k_cl_tag [ "cl_tag" ] ranged_body
                  (Cps_builder.prim sp Cps_ast.PFstPair
                     [ Cps_builder.var sp "cl_pair" ] k_cl_tag))
               (Cps_builder.error sp reject))
            (Cps_builder.prim sp Cps_ast.PNullList
               [ Cps_builder.var sp "cl_fields" ] k_cl_empty))
         (Cps_builder.prim sp Cps_ast.PSndPair
            [ Cps_builder.var sp "cl_pair" ] k_cl_fields))
      (Cps_builder.prim sp Cps_ast.PUnConstrData
         [ Cps_builder.var sp "cl_d" ] k_cl_uc)
  in
  (* Constructor kind before unConstrData. *)
  let closure_kind_check =
    Cps_builder.letcont sp k_cl_kind [ "cl_kind" ]
      (Cps_builder.letcont sp k_cl_is_constr [ "cl_is_constr" ]
         (Cps_builder.if_ sp (Cps_builder.var sp "cl_is_constr")
            closure_decode (Cps_builder.error sp reject))
         (Cps_builder.prim sp Cps_ast.PEq
            [ Cps_builder.var sp "cl_kind"; Cps_builder.int sp 0 ]
            k_cl_is_constr))
      (Cps_builder.prim sp Cps_ast.PChooseData
         [ Cps_builder.var sp "cl_d";
           Cps_builder.int sp 0; Cps_builder.int sp 1;
           Cps_builder.int sp 2; Cps_builder.int sp 3;
           Cps_builder.int sp 4; Cps_builder.int sp 5 ]
         k_cl_kind)
  in
  let nested items leaf =
    List.fold_right
      (fun (k, xs, producer) body ->
        Cps_builder.letcont sp k xs body producer)
      items leaf
  in
  (* Extended = Finite [t] and the Bound's closure flag. *)
  let finite_body =
    nested
      [ ( k_ext_snd,
          [ "ext_fields" ],
          Cps_builder.prim sp Cps_ast.PSndPair
            [ Cps_builder.var sp "ext_pair" ] k_ext_snd );
        ( k_fin_val,
          [ "fin_val" ],
          Cps_builder.prim sp Cps_ast.PHeadList
            [ Cps_builder.var sp "ext_fields" ] k_fin_val );
        ( k_lower,
          [ "lower" ],
          Cps_builder.prim sp Cps_ast.PUnIData
            [ Cps_builder.var sp "fin_val" ] k_lower );
        ( k_cl_tail,
          [ "cl_tail" ],
          Cps_builder.prim sp Cps_ast.PTailList
            [ Cps_builder.var sp "lb_fields" ] k_cl_tail );
        ( k_cl_d,
          [ "cl_d" ],
          Cps_builder.prim sp Cps_ast.PHeadList
            [ Cps_builder.var sp "cl_tail" ] k_cl_d ) ]
      closure_kind_check
  in
  let ext_check =
    Cps_builder.letcont sp k_ext_fin [ "ext_fin" ]
      (Cps_builder.if_ sp (Cps_builder.var sp "ext_fin") finite_body
         (Cps_builder.error sp reject))
      (Cps_builder.prim sp Cps_ast.PEq
         [ Cps_builder.var sp "ext_tag";
           Cps_builder.int sp P.Interval.Extended.finite_tag ]
         k_ext_fin)
  in
  let bound_check =
    Cps_builder.letcont sp k_lb_tag_eq [ "lb_tag_eq" ]
      (Cps_builder.if_ sp (Cps_builder.var sp "lb_tag_eq")
         (nested
            [ ( k_lb_snd,
                [ "lb_fields" ],
                Cps_builder.prim sp Cps_ast.PSndPair
                  [ Cps_builder.var sp "lb_pair" ] k_lb_snd );
              ( k_ext_d,
                [ "ext_d" ],
                Cps_builder.prim sp Cps_ast.PHeadList
                  [ Cps_builder.var sp "lb_fields" ] k_ext_d );
              ( k_ext_uc,
                [ "ext_pair" ],
                Cps_builder.prim sp Cps_ast.PUnConstrData
                  [ Cps_builder.var sp "ext_d" ] k_ext_uc );
              ( k_ext_tag,
                [ "ext_tag" ],
                Cps_builder.prim sp Cps_ast.PFstPair
                  [ Cps_builder.var sp "ext_pair" ] k_ext_tag ) ]
            ext_check)
         (Cps_builder.error sp reject))
      (Cps_builder.prim sp Cps_ast.PEq
         [ Cps_builder.var sp "lb_tag";
           Cps_builder.int sp P.Interval.Bound.constr_tag ]
         k_lb_tag_eq)
  in
  let fields_body =
    Cps_builder.letcont sp k_vr_snd [ "vr_fields" ]
      (nested
         [ ( k_head,
             [ "lb_d" ],
             Cps_builder.prim sp Cps_ast.PHeadList
               [ Cps_builder.var sp "vr_fields" ] k_head );
           ( k_tail1,
             [ "after_lower" ],
             Cps_builder.prim sp Cps_ast.PTailList
               [ Cps_builder.var sp "vr_fields" ] k_tail1 );
           ( k_tail2,
             [ "after_upper" ],
             Cps_builder.prim sp Cps_ast.PTailList
               [ Cps_builder.var sp "after_lower" ] k_tail2 );
           ( k_null,
             [ "is_exact_two" ],
             Cps_builder.prim sp Cps_ast.PNullList
               [ Cps_builder.var sp "after_upper" ] k_null ) ]
         (Cps_builder.if_ sp (Cps_builder.var sp "is_exact_two")
            (nested
               [ ( k_lb_uc,
                   [ "lb_pair" ],
                   Cps_builder.prim sp Cps_ast.PUnConstrData
                     [ Cps_builder.var sp "lb_d" ] k_lb_uc );
                 ( k_lb_tag,
                   [ "lb_tag" ],
                   Cps_builder.prim sp Cps_ast.PFstPair
                     [ Cps_builder.var sp "lb_pair" ] k_lb_tag ) ]
               bound_check)
            (Cps_builder.error sp reject)))
      (Cps_builder.prim sp Cps_ast.PSndPair
         [ Cps_builder.var sp "vr_pair" ] k_vr_snd)
  in
  let tag_body =
    Cps_builder.letcont sp (continuation "vr_tag_eq") [ "vr_tag_eq" ]
      (Cps_builder.if_ sp (Cps_builder.var sp "vr_tag_eq") fields_body
         (Cps_builder.error sp reject))
      (Cps_builder.prim sp Cps_ast.PEq
         [ Cps_builder.var sp "vr_tag";
           Cps_builder.int sp P.Interval.constr_tag ]
         (continuation "vr_tag_eq"))
  in
  Cps_builder.letcont sp k_at7 [ "at7" ]
    (Cps_builder.letcont sp k_vr [ "vr_data" ]
       (Cps_builder.letcont sp k_vr_uc [ "vr_pair" ]
          (Cps_builder.letcont sp (continuation "vr_tag") [ "vr_tag" ]
             tag_body
             (Cps_builder.prim sp Cps_ast.PFstPair
                [ Cps_builder.var sp "vr_pair" ] (continuation "vr_tag")))
          (Cps_builder.prim sp Cps_ast.PUnConstrData
             [ Cps_builder.var sp "vr_data" ] k_vr_uc))
       (Cps_builder.prim sp Cps_ast.PHeadList
          [ Cps_builder.var sp "at7" ] k_vr))
    (tails_n sp ~from_var:ti_fields ~n:P.TxInfo.valid_range ~k:k_at7)

let residual_validity_lower_ok ~(deadline : int)
    ?(reject = "W6-002: validity lower before deadline")
    ?(on_success : Cps_ast.term option = None) () : Cps_ast.program =
  let name = "CABOL-residual-w6-valid-lower" in
  let sp = span_for name in
  let body =
    with_ti_fields sp
      (validity_lower_core sp ~ti_fields:"ti_fields" ~deadline ~reject
         ~on_success ~continuation_prefix:"" ())
  in
  Cps_builder.program ~name ~params:[ "ctx" ] ~body ()

let eval_validity_lower_ok ~(deadline : int) (sc : Cabol_uplc.Uplc_ast.data) :
    Compile.compile_outcome * Eval_reference.t =
  let out = compile_program (residual_validity_lower_ok ~deadline ()) in
  (out, eval_with_sc out sc)

(** W6-004: accept iff vault datum deadline field equals [deadline]. *)
let residual_vault_deadline_eq ~(deadline : int)
    ?(reject = "W6-004: vault deadline mismatch") () : Cps_ast.program =
  let name = "CABOL-residual-w6-vault-dl" in
  let sp = span_for name in
  let body =
    Cps_builder.letcont sp "k_uc" [ "pair" ]
      (Cps_builder.letcont sp "k_snd" [ "fields" ]
         (Cps_builder.letcont sp "k_skip_ben" [ "after_ben" ]
            (Cps_builder.letcont sp "k_skip_cust" [ "after_cust" ]
               (Cps_builder.letcont sp "k_dl_d" [ "dl_d" ]
                  (Cps_builder.letcont sp "k_dl" [ "dl" ]
                     (Cps_builder.letcont sp "k_ok" [ "ok" ]
                        (Cps_builder.if_ sp (Cps_builder.var sp "ok")
                           (Cps_builder.halt sp (Cps_builder.unit sp))
                           (Cps_builder.error sp reject))
                        (Cps_builder.prim sp Cps_ast.PEq
                           [
                             Cps_builder.int sp deadline;
                             Cps_builder.var sp "dl";
                           ]
                           "k_ok"))
                     (Cps_builder.prim sp Cps_ast.PUnIData
                        [ Cps_builder.var sp "dl_d" ] "k_dl"))
                  (Cps_builder.prim sp Cps_ast.PHeadList
                     [ Cps_builder.var sp "after_cust" ] "k_dl_d"))
               (Cps_builder.prim sp Cps_ast.PTailList
                  [ Cps_builder.var sp "after_ben" ] "k_skip_cust"))
            (Cps_builder.prim sp Cps_ast.PTailList
               [ Cps_builder.var sp "fields" ] "k_skip_ben"))
         (Cps_builder.prim sp Cps_ast.PSndPair
            [ Cps_builder.var sp "pair" ] "k_snd"))
      (Cps_builder.prim sp Cps_ast.PUnConstrData
         [ Cps_builder.var sp "ctx" ] "k_uc")
  in
  Cps_builder.program ~name ~params:[ "ctx" ] ~body ()

let eval_vault_deadline_eq ~(deadline : int) (datum : Cabol_uplc.Uplc_ast.data)
    : Compile.compile_outcome * Eval_reference.t =
  (* W6-004 applies a bare vault datum, not a ScriptContext, so there is no
     ScriptInfo to gate on. *)
  let out =
    compile_program ~consumes_script_context:false
      (residual_vault_deadline_eq ~deadline ())
  in
  (out, eval_with_sc out datum)

(** W6-001 residual: accept iff [pkh] is a member of TxInfo.signatories.

    Z-combinator walk over the signatories list (not head-only):
    [null → reject; head equals pkh → accept; else self (tail)].
    [on_success] replaces halt (W9 residual claim sequencing). *)
let signer_member_core sp ~(pkh : string) ~(reject : string)
    ?(on_success : Cps_ast.term option = None) () : Cps_ast.term =
  let pkh_bs = Bytes.of_string pkh in
  let walk_body : Cps_ast.term =
    Cps_builder.letcont sp "k_null" [ "is_nil" ]
      (Cps_builder.if_ sp (Cps_builder.var sp "is_nil")
         (Cps_builder.error sp reject)
         (Cps_builder.letcont sp "k_hd" [ "hd" ]
            (Cps_builder.letcont sp "k_bs" [ "bs" ]
               (Cps_builder.letcont sp "k_eq" [ "ok" ]
                  (Cps_builder.if_ sp (Cps_builder.var sp "ok")
                     (success_term sp on_success)
                     (Cps_builder.letcont sp "k_tl" [ "tl" ]
                        (Cps_ast.TApp
                           (Cps_ast.TVar "self", [ Cps_builder.var sp "tl" ]))
                        (Cps_builder.prim sp Cps_ast.PTailList
                           [ Cps_builder.var sp "xs" ] "k_tl")))
                  (Cps_builder.prim sp Cps_ast.PEqualsByteString
                     [
                       Cps_builder.value sp (Cps_ast.VByteString pkh_bs);
                       Cps_builder.var sp "bs";
                     ]
                     "k_eq"))
               (Cps_builder.prim sp Cps_ast.PUnBData
                  [ Cps_builder.var sp "hd" ] "k_bs"))
            (Cps_builder.prim sp Cps_ast.PHeadList
               [ Cps_builder.var sp "xs" ] "k_hd")))
      (Cps_builder.prim sp Cps_ast.PNullList
         [ Cps_builder.var sp "xs" ] "k_null")
  in
  let fix_term : Cps_ast.term =
    Cps_ast.TApp
      ( Cps_ast.TValue (Cps_ast.VBuiltin "fix"),
        [
          Cps_ast.TApp
            ( Cps_ast.TValue (Cps_ast.VBuiltin "lambda"),
              [
                Cps_ast.TVar "self";
                Cps_ast.TApp
                  ( Cps_ast.TValue (Cps_ast.VBuiltin "lambda"),
                    [ Cps_ast.TVar "xs"; walk_body ] );
              ] );
        ] )
  in
  let body =
    Cps_builder.letcont sp "k_at8" [ "at8" ]
      (Cps_builder.letcont sp "k_sig_d" [ "sig_data" ]
         (Cps_builder.letcont sp "k_sig_l" [ "sig_list" ]
            (Cps_ast.TLet
               ( "loop",
                 fix_term,
                 Cps_ast.TApp
                   ( Cps_ast.TVar "loop",
                     [ Cps_builder.var sp "sig_list" ] ) ))
            (Cps_builder.prim sp Cps_ast.PUnListData
               [ Cps_builder.var sp "sig_data" ] "k_sig_l"))
         (Cps_builder.prim sp Cps_ast.PHeadList
            [ Cps_builder.var sp "at8" ] "k_sig_d"))
      (signatories_tail sp ~ti_fields:"ti_fields" ~k:"k_at8")
  in
  body

let residual_signer_member ~(pkh : string)
    ?(reject = "W6-001: pkh not in signatories")
    ?(on_success : Cps_ast.term option = None) () : Cps_ast.program =
  let name = "CABOL-residual-w6-signer-member" in
  let sp = span_for name in
  let body = with_ti_fields sp (signer_member_core sp ~pkh ~reject ~on_success ()) in
  Cps_builder.program ~name ~params:[ "ctx" ] ~body ()

let eval_signer_member ~(pkh : string) (sc : Cabol_uplc.Uplc_ast.data) :
    Compile.compile_outcome * Eval_reference.t =
  let out = compile_program (residual_signer_member ~pkh ()) in
  (out, eval_with_sc out sc)

(** Alias: full membership (not head-only). *)
let eval_signer_head_eq = eval_signer_member

(** Validate the compile-time N-of-M signer policy before generating code. *)
let validate_signer_count_args ~(authorized : string list) ~(threshold : int) :
    unit =
  if threshold <= 0 then
    invalid_arg
      (Printf.sprintf
         "signer count threshold must be greater than 0 (got %d)" threshold);
  if authorized = [] then
    invalid_arg "authorized signer list must not be empty";
  List.iteri
    (fun index signer ->
      if String.trim signer = "" then
        invalid_arg
          (Printf.sprintf
             "authorized signer at index %d must not be empty or whitespace-only"
             index))
    authorized;
  let rec check_duplicates seen index = function
    | [] -> ()
    | signer :: rest ->
        if List.mem signer seen then
          invalid_arg
            (Printf.sprintf
               "authorized signer at index %d duplicates an earlier signer: %S"
               index signer)
        else check_duplicates (signer :: seen) (index + 1) rest
  in
  check_duplicates [] 0 authorized;
  let m = List.length authorized in
  if threshold > m then
    invalid_arg
      (Printf.sprintf
         "signer count threshold %d exceeds number of authorized signers M=%d"
         threshold m)

(** W11-B: N-of-M — count how many of [authorized] appear in signatories;
    accept iff count ≥ [threshold]. Authorized is compile-time fixed (teaching
    constants, like CABOL OCCURS). Residual Z-walk over signatories; for each
    head, unrolled equality against authorized list increments acc. *)
let residual_signer_count_ge ~(authorized : string list) ~(threshold : int)
    ?(reject = "W11: signer count below threshold")
    ?(on_success : Cps_ast.term option = None) () : Cps_ast.program =
  let name = "CABOL-residual-w11-signer-count" in
  let sp = span_for name in
  let auth = List.filter (fun s -> String.length s > 0) authorized in
  let auth =
    match auth with
    | [] -> [ "" ] (* degenerate: never matches; count stays 0 *)
    | xs -> xs
  in
  (* is_auth bs → continue with ok bool via k_done *)
  let is_auth_term ~(bs_var : string) ~(k_done : string) : Cps_ast.term =
    (* if eq a_i then true else try rest; default false *)
    let rec build (i : int) = function
      | [] ->
          Cps_builder.cont_app sp k_done [ Cps_builder.bool sp false ]
      | pkh :: rest ->
          let k_eq = Printf.sprintf "k_auth_eq_%d" i in
          Cps_builder.letcont sp k_eq [ "ok" ]
            (Cps_builder.if_ sp (Cps_builder.var sp "ok")
               (Cps_builder.cont_app sp k_done [ Cps_builder.bool sp true ])
               (build (i + 1) rest))
            (Cps_builder.prim sp Cps_ast.PEqualsByteString
               [
                 Cps_builder.value sp
                   (Cps_ast.VByteString (Bytes.of_string pkh));
                 Cps_builder.var sp bs_var;
               ]
               k_eq)
    in
    build 0 auth
  in
  let walk_body : Cps_ast.term =
    Cps_builder.letcont sp "k_null" [ "is_nil" ]
      (Cps_builder.if_ sp (Cps_builder.var sp "is_nil")
         (Cps_builder.letcont sp "k_ge" [ "ok" ]
            (Cps_builder.if_ sp (Cps_builder.var sp "ok")
               (success_term sp on_success)
               (Cps_builder.error sp reject))
            (Cps_builder.prim sp Cps_ast.PLte
               [ Cps_builder.int sp threshold; Cps_builder.var sp "acc" ]
               "k_ge"))
         (Cps_builder.letcont sp "k_hd" [ "hd" ]
            (Cps_builder.letcont sp "k_bs" [ "bs" ]
               (Cps_builder.letcont sp "k_in" [ "is_auth" ]
                  (Cps_builder.letcont sp "k_tl" [ "tl" ]
                     (Cps_builder.if_ sp (Cps_builder.var sp "is_auth")
                        (Cps_builder.letcont sp "k_add" [ "acc2" ]
                           (Cps_ast.TApp
                              ( Cps_ast.TVar "self",
                                [
                                  Cps_builder.var sp "tl";
                                  Cps_builder.var sp "acc2";
                                ] ))
                           (Cps_builder.prim sp Cps_ast.PAdd
                              [
                                Cps_builder.var sp "acc";
                                Cps_builder.int sp 1;
                              ]
                              "k_add"))
                        (Cps_ast.TApp
                           ( Cps_ast.TVar "self",
                             [
                               Cps_builder.var sp "tl";
                               Cps_builder.var sp "acc";
                             ] )))
                     (Cps_builder.prim sp Cps_ast.PTailList
                        [ Cps_builder.var sp "xs" ] "k_tl"))
                  (is_auth_term ~bs_var:"bs" ~k_done:"k_in"))
               (Cps_builder.prim sp Cps_ast.PUnBData
                  [ Cps_builder.var sp "hd" ] "k_bs"))
            (Cps_builder.prim sp Cps_ast.PHeadList
               [ Cps_builder.var sp "xs" ] "k_hd")))
      (Cps_builder.prim sp Cps_ast.PNullList
         [ Cps_builder.var sp "xs" ] "k_null")
  in
  let fix_term : Cps_ast.term =
    Cps_ast.TApp
      ( Cps_ast.TValue (Cps_ast.VBuiltin "fix"),
        [
          Cps_ast.TApp
            ( Cps_ast.TValue (Cps_ast.VBuiltin "lambda"),
              [
                Cps_ast.TVar "self";
                Cps_ast.TApp
                  ( Cps_ast.TValue (Cps_ast.VBuiltin "lambda"),
                    [
                      Cps_ast.TVar "xs";
                      Cps_ast.TApp
                        ( Cps_ast.TValue (Cps_ast.VBuiltin "lambda"),
                          [ Cps_ast.TVar "acc"; walk_body ] );
                    ] );
              ] );
        ] )
  in
  let body =
    with_ti_fields sp
      (Cps_builder.letcont sp "k_at8" [ "at8" ]
         (Cps_builder.letcont sp "k_sig_d" [ "sig_data" ]
            (Cps_builder.letcont sp "k_sig_l" [ "sig_list" ]
               (Cps_ast.TLet
                  ( "loop",
                    fix_term,
                    Cps_ast.TApp
                      ( Cps_ast.TVar "loop",
                        [
                          Cps_builder.var sp "sig_list";
                          Cps_builder.int sp 0;
                        ] ) ))
               (Cps_builder.prim sp Cps_ast.PUnListData
                  [ Cps_builder.var sp "sig_data" ] "k_sig_l"))
            (Cps_builder.prim sp Cps_ast.PHeadList
               [ Cps_builder.var sp "at8" ] "k_sig_d"))
         (signatories_tail sp ~ti_fields:"ti_fields" ~k:"k_at8"))
  in
  Cps_builder.program ~name ~params:[ "ctx" ] ~body ()

let compile_signer_count_ge_unchecked
    ?requested_optimization ?(residual_mode = Backend_artifacts.Residual)
    ~(authorized : string list) ~(threshold : int) () :
    Compile.compile_outcome =
  compile_program_with ~residual_mode ?requested_optimization
    (residual_signer_count_ge ~authorized ~threshold ())

let compile_signer_count_ge_with ?requested_optimization ?(residual_mode = Backend_artifacts.Residual)
    ~(authorized : string list) ~(threshold : int) () :
    Compile.compile_outcome =
  validate_signer_count_args ~authorized ~threshold;
  compile_signer_count_ge_unchecked ~residual_mode ?requested_optimization ~authorized ~threshold ()

let compile_signer_count_ge ?residual_mode ~authorized ~threshold __p1 =
  compile_signer_count_ge_with ?residual_mode ~authorized ~threshold __p1

let eval_signer_count_ge ~(authorized : string list) ~(threshold : int)
    (sc : Cabol_uplc.Uplc_ast.data) :
    Compile.compile_outcome * Eval_reference.t =
  validate_signer_count_args ~authorized ~threshold;
  let out = compile_signer_count_ge_unchecked ~authorized ~threshold () in
  (out, eval_with_sc out sc)

(** W11-B multipath vesting:
    - Claim: beneficiary signed ∧ validity ≥ deadline (redeemer tag ignored
      in residual SC demo; tag dispatch is FE multipath when available)
    - Refund/cancel: custodian signed only
    Product ports may ship claim+cancel as two residual programs or FE case. *)
let residual_vesting_claim ~(beneficiary : string) ~(deadline : int)
    ?(on_success : Cps_ast.term option = None) () : Cps_ast.program =
  let name = "CABOL-residual-w6-signer-member" in
  let sp = span_for name in
  let validity =
    validity_lower_core (span_for "CABOL-residual-w6-valid-lower")
      ~ti_fields:"ti_fields" ~deadline
      ~reject:"W11-vesting: validity before deadline" ~on_success
      ~continuation_prefix:"validity" ()
  in
  let body =
    with_ti_fields sp
      (signer_member_core sp ~pkh:beneficiary
         ~reject:"W11-vesting: beneficiary not signed"
         ~on_success:(Some validity) ())
  in
  Cps_builder.program ~name ~params:[ "ctx" ] ~body ()

let compile_vesting_claim_with ?requested_optimization ?(residual_mode = Backend_artifacts.Residual)
    ~(beneficiary : string) ~(deadline : int) () : Compile.compile_outcome =
  compile_program_with ~residual_mode ?requested_optimization
    (residual_vesting_claim ~beneficiary ~deadline ())

let compile_vesting_claim ?residual_mode ~beneficiary ~deadline __p1 =
  compile_vesting_claim_with ?residual_mode ~beneficiary ~deadline __p1

let compile_vesting_refund_with ?requested_optimization ?(residual_mode = Backend_artifacts.Residual)
    ~(custodian : string) () : Compile.compile_outcome =
  compile_program_with ~residual_mode ?requested_optimization (residual_signer_member ~pkh:custodian ())

let compile_vesting_refund ?residual_mode ~custodian __p1 =
  compile_vesting_refund_with ?residual_mode ~custodian __p1

let eval_vesting_claim ~(beneficiary : string) ~(deadline : int)
    (sc : Cabol_uplc.Uplc_ast.data) :
    Compile.compile_outcome * Eval_reference.t =
  let out = compile_vesting_claim ~beneficiary ~deadline () in
  (out, eval_with_sc out sc)

let eval_vesting_refund ~(custodian : string)
    (sc : Cabol_uplc.Uplc_ast.data) :
    Compile.compile_outcome * Eval_reference.t =
  let out = compile_vesting_refund ~custodian () in
  (out, eval_with_sc out sc)

(** Project a REAL Plutus V3 TxOut into (pkh, ada) and continue with
    [k_done addr_b lov].

    S1 shapes: TxOut = Constr 0 [Address, Value, ...]; Address = Constr 0
    [Credential, Maybe Staking]; Credential = Constr 0 [PubKeyHash] (only a
    PubKey credential yields a comparable hash — a script credential
    delivers empty bytes, which cannot bytewise-match a real beneficiary
    hash); Value = Map CurrencySymbol (Map TokenName Integer) — the walk
    sums the lovelace entry (empty symbol, empty name) and skips native
    assets.  Fail-closed parity with the fragment walk: a non-Constr
    shape fails the builtin, and a WRONG TAG — TxOut or Address not
    Constr 0, a Credential tag outside 0/1 — errors [reject], so the
    validator fails closed rather than skipping the output. *)
let with_txout_addr_lov sp ~(out_var : string) ~(reject : string)
    ~(k_done : string) :
    Cps_ast.term =
  let nested items leaf =
    List.fold_right
      (fun (k, xs, producer) body ->
        Cps_builder.letcont sp k xs body producer)
      items leaf
  in
  let fix3 self xs acc body =
    Cps_ast.TApp
      ( Cps_ast.TValue (Cps_ast.VBuiltin "fix"),
        [ Cps_ast.TApp
            ( Cps_ast.TValue (Cps_ast.VBuiltin "lambda"),
              [ Cps_ast.TVar self;
                Cps_ast.TApp
                  ( Cps_ast.TValue (Cps_ast.VBuiltin "lambda"),
                    [ Cps_ast.TVar xs;
                      Cps_ast.TApp
                        ( Cps_ast.TValue (Cps_ast.VBuiltin "lambda"),
                          [ Cps_ast.TVar acc; body ] ) ]) ]) ])
  in
  let ada = Cps_builder.value sp (Cps_ast.VByteString (Bytes.of_string "")) in
  (* token walk: sums entries named "" under the Ada symbol, resumes the
     symbol walk with the token total (k_w6v_resume is bound inside the
     symbol walk body below, so [w6v_sym_tail] is the current tail). *)
  let tn_walk_body =
    Cps_builder.letcont sp "k_w6v_tn_null" [ "tn_nil" ]
      (Cps_builder.if_ sp (Cps_builder.var sp "tn_nil")
         (Cps_builder.cont_app sp "k_w6v_resume" [ Cps_builder.var sp "w6v_tn_acc" ])
         (nested
            [ ( "k_w6v_tn_hd", [ "tn_h" ],
                Cps_builder.prim sp Cps_ast.PHeadList
                  [ Cps_builder.var sp "w6v_tn_xs" ] "k_w6v_tn_hd" );
              ( "k_w6v_tn_tl", [ "w6v_tn_tail" ],
                Cps_builder.prim sp Cps_ast.PTailList
                  [ Cps_builder.var sp "w6v_tn_xs" ] "k_w6v_tn_tl" );
              ( "k_w6v_tn_fd", [ "tn_d" ],
                Cps_builder.prim sp Cps_ast.PFstPair
                  [ Cps_builder.var sp "tn_h" ] "k_w6v_tn_fd" );
              ( "k_w6v_tn_unb", [ "tn" ],
                Cps_builder.prim sp Cps_ast.PUnBData
                  [ Cps_builder.var sp "tn_d" ] "k_w6v_tn_unb" );
              ( "k_w6v_tn_ok", [ "tn_ok" ],
                Cps_builder.prim sp Cps_ast.PEqualsByteString
                  [ ada; Cps_builder.var sp "tn" ] "k_w6v_tn_ok" ) ]
            (Cps_builder.if_ sp (Cps_builder.var sp "tn_ok")
               (nested
                  [ ( "k_w6v_q_d", [ "q_d" ],
                      Cps_builder.prim sp Cps_ast.PSndPair
                        [ Cps_builder.var sp "tn_h" ] "k_w6v_q_d" );
                    ( "k_w6v_q", [ "q" ],
                      Cps_builder.prim sp Cps_ast.PUnIData
                        [ Cps_builder.var sp "q_d" ] "k_w6v_q" );
                    ( "k_w6v_add", [ "tn_acc2" ],
                      Cps_builder.prim sp Cps_ast.PAdd
                        [ Cps_builder.var sp "w6v_tn_acc";
                          Cps_builder.var sp "q" ] "k_w6v_add" ) ]
                  (Cps_ast.TApp
                     ( Cps_ast.TVar "w6v_tn_self",
                       [ Cps_builder.var sp "w6v_tn_tail";
                         Cps_builder.var sp "tn_acc2" ] )))
               (Cps_ast.TApp
                  ( Cps_ast.TVar "w6v_tn_self",
                    [ Cps_builder.var sp "w6v_tn_tail";
                      Cps_builder.var sp "w6v_tn_acc" ] )))))
      (Cps_builder.prim sp Cps_ast.PNullList
         [ Cps_builder.var sp "w6v_tn_xs" ] "k_w6v_tn_null")
  in
  let tn_walk = fix3 "w6v_tn_self" "w6v_tn_xs" "w6v_tn_acc" tn_walk_body in
  (* symbol walk: skips non-Ada symbols; on the Ada symbol, runs the token
     walk and resumes with the token total added. *)
  let sym_walk_body =
    nested
      [ ( "k_w6v_sym_hd", [ "sym_h" ],
          Cps_builder.prim sp Cps_ast.PHeadList
            [ Cps_builder.var sp "w6v_sym_xs" ] "k_w6v_sym_hd" );
        ( "k_w6v_sym_tl", [ "w6v_sym_tail" ],
          Cps_builder.prim sp Cps_ast.PTailList
            [ Cps_builder.var sp "w6v_sym_xs" ] "k_w6v_sym_tl" );
        ( "k_w6v_sym_fd", [ "sym_d" ],
          Cps_builder.prim sp Cps_ast.PFstPair
            [ Cps_builder.var sp "sym_h" ] "k_w6v_sym_fd" );
        ( "k_w6v_sym_unb", [ "sym" ],
          Cps_builder.prim sp Cps_ast.PUnBData
            [ Cps_builder.var sp "sym_d" ] "k_w6v_sym_unb" );
        ( "k_w6v_sym_ok", [ "sym_ok" ],
          Cps_builder.prim sp Cps_ast.PEqualsByteString
            [ ada; Cps_builder.var sp "sym" ] "k_w6v_sym_ok" ) ]
      (Cps_builder.if_ sp (Cps_builder.var sp "sym_ok")
         (Cps_builder.letcont sp "k_w6v_resume" [ "w6v_inner_total" ]
            (nested
               [ ( "k_w6v_sym_add", [ "sym_acc2" ],
                   Cps_builder.prim sp Cps_ast.PAdd
                     [ Cps_builder.var sp "w6v_sym_acc";
                       Cps_builder.var sp "w6v_inner_total" ] "k_w6v_sym_add" ) ]
               (Cps_ast.TApp
                  ( Cps_ast.TVar "w6v_sym_self",
                    [ Cps_builder.var sp "w6v_sym_tail";
                      Cps_builder.var sp "sym_acc2" ] )))
            (nested
               [ ( "k_w6v_inner_d", [ "inner_d" ],
                   Cps_builder.prim sp Cps_ast.PSndPair
                     [ Cps_builder.var sp "sym_h" ] "k_w6v_inner_d" );
                 ( "k_w6v_inner_um", [ "w6v_tn_xs" ],
                   Cps_builder.prim sp Cps_ast.PUnMapData
                     [ Cps_builder.var sp "inner_d" ] "k_w6v_inner_um" ) ]
               (Cps_ast.TLet
                  ( "w6v_tn_loop", tn_walk,
                    Cps_ast.TApp
                      ( Cps_ast.TVar "w6v_tn_loop",
                        [ Cps_builder.var sp "w6v_tn_xs";
                          Cps_builder.int sp 0 ] ) ))))
         (Cps_ast.TApp
            ( Cps_ast.TVar "w6v_sym_self",
              [ Cps_builder.var sp "w6v_sym_tail";
                Cps_builder.var sp "w6v_sym_acc" ] )))
  in
  let sym_walk_body =
    Cps_builder.letcont sp "k_w6v_sym_null" [ "sym_nil" ]
      (Cps_builder.if_ sp (Cps_builder.var sp "sym_nil")
         (Cps_builder.letcont sp "k_w6v_total" [ "w6v_total" ]
            (Cps_builder.cont_app sp k_done
               [ Cps_builder.var sp "addr_b";
                 Cps_builder.var sp "w6v_total" ])
            (Cps_builder.cont_app sp "k_w6v_total"
               [ Cps_builder.var sp "w6v_sym_acc" ]))
         sym_walk_body)
      (Cps_builder.prim sp Cps_ast.PNullList
         [ Cps_builder.var sp "w6v_sym_xs" ] "k_w6v_sym_null")
  in
  let sym_walk = fix3 "w6v_sym_self" "w6v_sym_xs" "w6v_sym_acc" sym_walk_body in
  (* TxOut projection: unwrap Address (PubKey credential only) then Value. *)
  let value_chain =
    nested
      [ ( "k_cfs", [ "cred_fields" ],
          Cps_builder.prim sp Cps_ast.PSndPair
            [ Cps_builder.var sp "cred_pair" ] "k_cfs" );
        ( "k_pd", [ "pkh_d" ],
          Cps_builder.prim sp Cps_ast.PHeadList
            [ Cps_builder.var sp "cred_fields" ] "k_pd" );
        ( "k_ab", [ "addr_b" ],
          Cps_builder.prim sp Cps_ast.PUnBData
            [ Cps_builder.var sp "pkh_d" ] "k_ab" );
        ( "k_r0", [ "rest0" ],
          Cps_builder.prim sp Cps_ast.PTailList
            [ Cps_builder.var sp "of" ] "k_r0" );
        ( "k_vd", [ "val_d" ],
          Cps_builder.prim sp Cps_ast.PHeadList
            [ Cps_builder.var sp "rest0" ] "k_vd" );
        ( "k_um", [ "w6v_sym_xs" ],
          Cps_builder.prim sp Cps_ast.PUnMapData
            [ Cps_builder.var sp "val_d" ] "k_um" ) ]
      (Cps_ast.TLet
         ( "w6v_sym_loop", sym_walk,
           Cps_ast.TApp
             ( Cps_ast.TVar "w6v_sym_loop",
               [ Cps_builder.var sp "w6v_sym_xs"; Cps_builder.int sp 0 ] ) ))
  in
  (* Fail-closed tag checks, matching the fragment walk's header claim:
     TxOut must be Constr 0, Address must be Constr 0, and a Credential
     tag must be 0 (PubKey) or 1 (Script). A script credential delivers
     empty bytes + zero lovelace (the caller's bytewise filter skips it);
     any other tag errors [reject]. *)
  let tag_check =
    Cps_builder.letcont sp "k_ctok" [ "tag_ok" ]
      (Cps_builder.if_ sp (Cps_builder.var sp "tag_ok") value_chain
         (Cps_builder.letcont sp "k_cs" [ "cred_script" ]
            (Cps_builder.if_ sp (Cps_builder.var sp "cred_script")
               (* script credential: no comparable hash *)
               (Cps_builder.cont_app sp k_done
                  [
                    Cps_builder.value sp
                      (Cps_ast.VByteString (Bytes.of_string ""));
                    Cps_builder.int sp 0;
                  ])
               (Cps_builder.error sp reject))
            (Cps_builder.prim sp Cps_ast.PEq
               [ Cps_builder.var sp "cred_tag"; Cps_builder.int sp 1 ]
               "k_cs")))
      (Cps_builder.prim sp Cps_ast.PEq
         [ Cps_builder.var sp "cred_tag"; Cps_builder.int sp 0 ] "k_ctok")
  in
  (* Address = Constr 0 [Credential, Maybe Staking]. *)
  let addr_check =
    Cps_builder.letcont sp "k_at" [ "addr_tag" ]
      (Cps_builder.letcont sp "k_atok" [ "addr_ok" ]
         (Cps_builder.if_ sp (Cps_builder.var sp "addr_ok")
            (nested
               [ ( "k_afs", [ "addr_fields" ],
                   Cps_builder.prim sp Cps_ast.PSndPair
                     [ Cps_builder.var sp "addr_pair" ] "k_afs" );
                 ( "k_cd", [ "cred_d" ],
                   Cps_builder.prim sp Cps_ast.PHeadList
                     [ Cps_builder.var sp "addr_fields" ] "k_cd" );
                 ( "k_cuc", [ "cred_pair" ],
                   Cps_builder.prim sp Cps_ast.PUnConstrData
                     [ Cps_builder.var sp "cred_d" ] "k_cuc" );
                 ( "k_ct", [ "cred_tag" ],
                   Cps_builder.prim sp Cps_ast.PFstPair
                     [ Cps_builder.var sp "cred_pair" ] "k_ct" ) ]
               tag_check)
            (Cps_builder.error sp reject))
         (Cps_builder.prim sp Cps_ast.PEq
            [ Cps_builder.var sp "addr_tag"; Cps_builder.int sp 0 ] "k_atok"))
      (Cps_builder.prim sp Cps_ast.PFstPair
         [ Cps_builder.var sp "addr_pair" ] "k_at")
  in
  (* TxOut = Constr 0 [Address, Value, ...]. *)
  Cps_builder.letcont sp "k_ouc" [ "op" ]
    (Cps_builder.letcont sp "k_ott" [ "txout_tag" ]
       (Cps_builder.letcont sp "k_otok" [ "txout_ok" ]
          (Cps_builder.if_ sp (Cps_builder.var sp "txout_ok")
             (nested
                [ ( "k_of", [ "of" ],
                    Cps_builder.prim sp Cps_ast.PSndPair
                      [ Cps_builder.var sp "op" ] "k_of" );
                  ( "k_ad", [ "addr_d" ],
                    Cps_builder.prim sp Cps_ast.PHeadList
                      [ Cps_builder.var sp "of" ] "k_ad" );
                  ( "k_auc", [ "addr_pair" ],
                    Cps_builder.prim sp Cps_ast.PUnConstrData
                      [ Cps_builder.var sp "addr_d" ] "k_auc" ) ]
                addr_check)
             (Cps_builder.error sp reject))
          (Cps_builder.prim sp Cps_ast.PEq
             [ Cps_builder.var sp "txout_tag";
               Cps_builder.int sp P.TxOut.constr_tag ]
             "k_otok"))
       (Cps_builder.prim sp Cps_ast.PFstPair
          [ Cps_builder.var sp "op" ] "k_ott"))
    (Cps_builder.prim sp Cps_ast.PUnConstrData
       [ Cps_builder.var sp out_var ] "k_ouc")

(** W6-003 residual: sum lovelace of all DISTINCT outputs whose address
    equals [addr]; accept iff sum ≥ [need]. Z-combinator list fold (not
    first-out only).

    S1 Set-parity: the sum is over DISTINCT outputs — byte-identical
    TxOut Data counts once (Set semantics), matching
    [Residual_sc_fragment.bounded_value_paid_to_at_least]'s seen-list
    dedup, the kernel [Sc_predicates.value_paid_to] reference model, and
    the CardaLog tx_output Set multiplicity. Dedup is a [PEqualsData]
    scan over a seen-list threaded through the fold as a fourth
    accumulator; a duplicate advances the fold with acc/seen unchanged.
    [on_success] replaces halt (W9 residual claim sequencing). *)
let residual_value_paid_to_ge ~(addr : string) ~(need : int)
    ?(reject = "W6-003: valuePaidTo below need")
    ?(on_success : Cps_ast.term option = None) () : Cps_ast.program =
  let name = "CABOL-residual-w6-value-paid-to" in
  let sp = span_for name in
  let addr_bs = Bytes.of_string addr in
  (* walk_body: self xs acc seen →
     if null then (need <= acc ? success : err)
     else if hd ∈ seen then self tl acc seen            (Set dedup)
     else project hd; self tl (acc+lov if match) (hd :: seen) *)
  (* The distinct branch: project the head, filter by addr, extend the
     seen-list, recurse. Shared by the value walk below. *)
  let distinct_branch : Cps_ast.term =
    Cps_builder.letcont sp "k_proj" [ "addr_b"; "lov" ]
      (Cps_builder.letcont sp "k_eq" [ "ok_addr" ]
         (Cps_builder.if_ sp (Cps_builder.var sp "ok_addr")
            (Cps_builder.letcont sp "k_add" [ "acc2" ]
               (Cps_builder.letcont sp "k_cons" [ "seen2" ]
                  (Cps_ast.TApp
                     ( Cps_ast.TVar "self",
                       [
                         Cps_builder.var sp "tl";
                         Cps_builder.var sp "acc2";
                         Cps_builder.var sp "seen2";
                       ] ))
                  (Cps_builder.prim sp Cps_ast.PMkCons
                     [
                       Cps_builder.var sp "hd";
                       Cps_builder.var sp "seen";
                     ]
                     "k_cons"))
               (Cps_builder.prim sp Cps_ast.PAdd
                  [
                    Cps_builder.var sp "acc";
                    Cps_builder.var sp "lov";
                  ]
                  "k_add"))
            (Cps_builder.letcont sp "k_skip_cons" [ "seen2" ]
               (Cps_ast.TApp
                  ( Cps_ast.TVar "self",
                    [
                      Cps_builder.var sp "tl";
                      Cps_builder.var sp "acc";
                      Cps_builder.var sp "seen2";
                    ] ))
               (Cps_builder.prim sp Cps_ast.PMkCons
                  [
                    Cps_builder.var sp "hd";
                    Cps_builder.var sp "seen";
                  ]
                  "k_skip_cons")))
         (Cps_builder.prim sp Cps_ast.PEqualsByteString
            [
              Cps_builder.value sp (Cps_ast.VByteString addr_bs);
              Cps_builder.var sp "addr_b";
            ]
            "k_eq"))
      (with_txout_addr_lov sp ~out_var:"hd" ~reject ~k_done:"k_proj")
  in
  (* Dup scan: a self-contained fix over the seen-list; a [PEqualsData]
     hit advances the outer fold with acc/seen unchanged. *)
  let dup_walk_body : Cps_ast.term =
    Cps_builder.letcont sp "k_dup_null" [ "dup_nil" ]
      (Cps_builder.if_ sp (Cps_builder.var sp "dup_nil")
         distinct_branch
         (Cps_builder.letcont sp "k_dup_hd" [ "dup_hd" ]
            (Cps_builder.letcont sp "k_dup_eq" [ "dup_eq" ]
               (Cps_builder.if_ sp (Cps_builder.var sp "dup_eq")
                  (* byte-identical duplicate: counts once, state unchanged *)
                  (Cps_ast.TApp
                     ( Cps_ast.TVar "self",
                       [
                         Cps_builder.var sp "tl";
                         Cps_builder.var sp "acc";
                         Cps_builder.var sp "seen";
                       ] ))
                  (Cps_builder.letcont sp "k_dup_tl" [ "dup_tl" ]
                     (Cps_ast.TApp
                        ( Cps_ast.TVar "dup_self",
                          [ Cps_builder.var sp "dup_tl" ] ))
                     (Cps_builder.prim sp Cps_ast.PTailList
                        [ Cps_builder.var sp "dup_xs" ] "k_dup_tl")))
               (Cps_builder.prim sp Cps_ast.PEqualsData
                  [
                    Cps_builder.var sp "hd";
                    Cps_builder.var sp "dup_hd";
                  ]
                  "k_dup_eq"))
            (Cps_builder.prim sp Cps_ast.PHeadList
               [ Cps_builder.var sp "dup_xs" ] "k_dup_hd")))
      (Cps_builder.prim sp Cps_ast.PNullList
         [ Cps_builder.var sp "dup_xs" ] "k_dup_null")
  in
  let dup_walk : Cps_ast.term =
    Cps_ast.TLet
      ( "dup_scan",
        Cps_ast.TApp
          ( Cps_ast.TValue (Cps_ast.VBuiltin "fix"),
            [
              Cps_ast.TApp
                ( Cps_ast.TValue (Cps_ast.VBuiltin "lambda"),
                  [
                    Cps_ast.TVar "dup_self";
                    Cps_ast.TApp
                      ( Cps_ast.TValue (Cps_ast.VBuiltin "lambda"),
                        [ Cps_ast.TVar "dup_xs"; dup_walk_body ] );
                  ] );
            ] ),
        Cps_ast.TApp (Cps_ast.TVar "dup_scan", [ Cps_builder.var sp "seen" ]) )
  in
  let walk_body : Cps_ast.term =
    Cps_builder.letcont sp "k_null" [ "is_nil" ]
      (Cps_builder.if_ sp (Cps_builder.var sp "is_nil")
         (Cps_builder.letcont sp "k_ge" [ "ok" ]
            (Cps_builder.if_ sp (Cps_builder.var sp "ok")
               (success_term sp on_success)
               (Cps_builder.error sp reject))
            (Cps_builder.prim sp Cps_ast.PLte
               [ Cps_builder.int sp need; Cps_builder.var sp "acc" ]
               "k_ge"))
         (Cps_builder.letcont sp "k_hd" [ "hd" ]
            (Cps_builder.letcont sp "k_tl" [ "tl" ]
               dup_walk
               (Cps_builder.prim sp Cps_ast.PTailList
                  [ Cps_builder.var sp "xs" ] "k_tl"))
            (Cps_builder.prim sp Cps_ast.PHeadList
               [ Cps_builder.var sp "xs" ] "k_hd")))
      (Cps_builder.prim sp Cps_ast.PNullList
         [ Cps_builder.var sp "xs" ] "k_null")
  in
  let fix_term : Cps_ast.term =
    Cps_ast.TApp
      ( Cps_ast.TValue (Cps_ast.VBuiltin "fix"),
        [
          Cps_ast.TApp
            ( Cps_ast.TValue (Cps_ast.VBuiltin "lambda"),
              [
                Cps_ast.TVar "self";
                Cps_ast.TApp
                  ( Cps_ast.TValue (Cps_ast.VBuiltin "lambda"),
                    [
                      Cps_ast.TVar "xs";
                      Cps_ast.TApp
                        ( Cps_ast.TValue (Cps_ast.VBuiltin "lambda"),
                          [
                            Cps_ast.TVar "acc";
                            Cps_ast.TApp
                              ( Cps_ast.TValue (Cps_ast.VBuiltin "lambda"),
                                [ Cps_ast.TVar "seen"; walk_body ] );
                          ] );
                    ] );
              ] );
        ] )
  in
  let body =
    with_ti_fields sp
      (Cps_builder.letcont sp "k_at2" [ "at2" ]
         (Cps_builder.letcont sp "k_outs_d" [ "outs_d" ]
            (Cps_builder.letcont sp "k_outs" [ "outs" ]
               (Cps_builder.letcont sp "k_seen0" [ "seen0" ]
                  (Cps_ast.TLet
                     ( "loop",
                       fix_term,
                       Cps_ast.TApp
                         ( Cps_ast.TVar "loop",
                           [
                             Cps_builder.var sp "outs";
                             Cps_builder.int sp 0;
                             Cps_builder.var sp "seen0";
                           ] ) ))
                  (Cps_builder.prim sp Cps_ast.PMkNilData
                     [ Cps_builder.unit sp ] "k_seen0"))
               (Cps_builder.prim sp Cps_ast.PUnListData
                  [ Cps_builder.var sp "outs_d" ] "k_outs"))
            (Cps_builder.prim sp Cps_ast.PHeadList
               [ Cps_builder.var sp "at2" ] "k_outs_d"))
         (* tails count is P.TxInfo.outputs (the single source of truth for
            the Conway TxInfo layout), not a raw 2. *)
         (tails_n sp ~from_var:"ti_fields" ~n:P.TxInfo.outputs ~k:"k_at2"))
  in
  Cps_builder.program ~name ~params:[ "ctx" ] ~body ()

let eval_value_paid_to_ge ~(addr : string) ~(need : int)
    (sc : Cabol_uplc.Uplc_ast.data) :
    Compile.compile_outcome * Eval_reference.t =
  let out = compile_program (residual_value_paid_to_ge ~addr ~need ()) in
  (out, eval_with_sc out sc)

(** Alias for address-filtered sum residual. *)
let eval_first_out_paid_ge = eval_value_paid_to_ge

(** The empty business conjunction still consumes a complete V3 Spending
    ScriptContext.  Reuse the shared decoder so FC00 has the same exact outer
    ScriptContext and TxInfo shape boundary as every composed fragment route.
    The callback adds no business condition; it succeeds only after decoding
    and the Spending purpose gate have both succeeded. *)
let residual_accept_all () : Cps_ast.program =
  let loc line : Cabol_common.Ast.loc =
    { filename = "CABOL-residual-accept-all";
      line_start = line;
      line_end = line;
      col_start = 0;
      col_end = 0 }
  in
  let decoder_site : Fragment.site =
    { stable_name = "fc00-context-decode"; loc = loc 1 }
  in
  let accept_site : Fragment.site =
    { stable_name = "fc00-accept"; loc = loc 2 }
  in
  let unwrap = function
    | Ok value -> value
    | Error e ->
        invalid_arg
          (Printf.sprintf "%s: %s" (Fragment.error_code e)
             (Fragment.error_message e))
  in
  let scope = unwrap (Fragment.make_scope "fc00-accept-all") in
  let success = unwrap (Fragment.unit_success ~scope ~site:accept_site) in
  let decoded =
    unwrap
      (Fragment.with_decoded_context ~purpose:Fragment.Guard_spending ~scope
         ~context_var:"ctx" ~decoder_use_site:decoder_site
         ~stable_projection_site:None
         ~reject:"FC00: malformed Spending ScriptContext"
         ~body:(fun _context -> Ok success))
  in
  Cps_builder.program ~name:"CABOL-residual-accept-all" ~params:[ "ctx" ]
    ~body:(Fragment.term decoded)
    ()

let compile_accept_all_with ?requested_optimization ?(residual_mode = Backend_artifacts.Residual) () :
    Compile.compile_outcome =
  (* [Fragment.term] has already discharged the decoder's mandatory Spending
     gate.  Suppress the older compile_program wrapper here so the shared gate
     is emitted exactly once. *)
  compile_program_with ~residual_mode ?requested_optimization ~consumes_script_context:false
    (residual_accept_all ())

(** Compile-only residual SC programs (no eval). W8 FE surface routing. *)
let compile_accept_all ?residual_mode __p1 =
  compile_accept_all_with ?residual_mode __p1

let compile_signer_member_with ?requested_optimization ?(residual_mode = Backend_artifacts.Residual)
    ~(pkh : string) () : Compile.compile_outcome =
  compile_program_with ~residual_mode ?requested_optimization (residual_signer_member ~pkh ())

let compile_signer_member ?residual_mode ~pkh __p1 =
  compile_signer_member_with ?residual_mode ~pkh __p1

let compile_validity_lower_ok_with ?requested_optimization ?(residual_mode = Backend_artifacts.Residual)
    ~(deadline : int) () : Compile.compile_outcome =
  compile_program_with ~residual_mode ?requested_optimization (residual_validity_lower_ok ~deadline ())

let compile_validity_lower_ok ?residual_mode ~deadline __p1 =
  compile_validity_lower_ok_with ?residual_mode ~deadline __p1

let compile_value_paid_to_ge_with ?requested_optimization ?(residual_mode = Backend_artifacts.Residual)
    ~(addr : string) ~(need : int) () : Compile.compile_outcome =
  compile_program_with ~residual_mode ?requested_optimization (residual_value_paid_to_ge ~addr ~need ())

(** W8 vault S3 claim: multi-blob observational compose (three residual CEK
    programs; host ∧). Prefer [compile_vault_s3_claim] / [eval_vault_s3_claim_composite]
    for single residual UPLC product (W9-001). *)
let compile_value_paid_to_ge ?residual_mode ~addr ~need __p1 =
  compile_value_paid_to_ge_with ?residual_mode ~addr ~need __p1

type vault_s3_claim_legs = {
  signer : Compile.compile_outcome * Eval_reference.t;
  validity : Compile.compile_outcome * Eval_reference.t;
  paid : Compile.compile_outcome * Eval_reference.t;
}

let eval_vault_s3_claim ~(beneficiary : string) ~(deadline : int)
    ~(min_payout : int) ?(addr : string option) (sc : Cabol_uplc.Uplc_ast.data)
    : vault_s3_claim_legs =
  let addr = Option.value addr ~default:beneficiary in
  {
    signer = eval_signer_member ~pkh:beneficiary sc;
    validity = eval_validity_lower_ok ~deadline sc;
    paid = eval_value_paid_to_ge ~addr ~need:min_payout sc;
  }

let vault_s3_claim_ok (legs : vault_s3_claim_legs) : bool =
  let ok (_, ev) = Eval_reference.is_unit_success ev in
  ok legs.signer && ok legs.validity && ok legs.paid

(** W9-001: single residual UPLC — signer ∧ validity ∧ valuePaidTo.

    Sequential residual CPS: success of each leg continues into the next
    leg's residual walk (not host-fold of three bools). Each leg re-projects
    SC Data (honest size trade-off vs shared ti_fields). *)
let residual_vault_s3_claim ~(beneficiary : string) ~(deadline : int)
    ~(min_payout : int) ?(addr : string option) () : Cps_ast.program =
  let addr = Option.value addr ~default:beneficiary in
  let paid =
    residual_value_paid_to_ge ~addr ~need:min_payout
      ~reject:"W9-claim: valuePaidTo below min" ()
  in
  let valid =
    residual_validity_lower_ok ~deadline
      ~reject:"W9-claim: validity lower before deadline"
      ~on_success:(Some paid.body) ()
  in
  let claim =
    residual_signer_member ~pkh:beneficiary
      ~reject:"W9-claim: beneficiary not in signatories"
      ~on_success:(Some valid.body) ()
  in
  {
    claim with
    name = "CABOL-residual-w9-vault-s3-claim";
  }

let compile_vault_s3_claim_with ?requested_optimization ?(residual_mode = Backend_artifacts.Residual)
    ~(beneficiary : string) ~(deadline : int) ~(min_payout : int)
    ?(addr : string option) () : Compile.compile_outcome =
  compile_program_with ~residual_mode ?requested_optimization
    (residual_vault_s3_claim ~beneficiary ~deadline ~min_payout ?addr ())

let compile_vault_s3_claim ?residual_mode ~beneficiary ~deadline ~min_payout ?addr __p1 =
  compile_vault_s3_claim_with ?residual_mode ~beneficiary ~deadline ~min_payout ?addr __p1

let eval_vault_s3_claim_composite ~(beneficiary : string) ~(deadline : int)
    ~(min_payout : int) ?(addr : string option) (sc : Cabol_uplc.Uplc_ast.data)
    : Compile.compile_outcome * Eval_reference.t =
  let out =
    compile_vault_s3_claim ~beneficiary ~deadline ~min_payout ?addr ()
  in
  (out, eval_with_sc out sc)

(** Chain signers left-to-right as residual membership ∧ (W11-D011).
    [pkhs] empty → [base] unchanged; otherwise each pkh must appear. *)
let residual_signers_and ~(pkhs : string list) (base : Cps_ast.program) :
    Cps_ast.program =
  (* fold_right: first pkh is outermost (checked first). *)
  List.fold_right
    (fun pkh (acc : Cps_ast.program) ->
      residual_signer_member ~pkh ~on_success:(Some acc.body) ())
    pkhs base

(** Minting legs: one-shot mint (FC04) -- exactly one token under the policy,
    optionally conjoined with an authority input that must be spent.

    Sibling of {!compile_redeemer_legs} and here for the same reason: the
    minting legs existed only as Fragment builders reachable from a frontend's
    line scanner, so no language's grammar could state the policy (L2-D001).

    This one is a MINTING validator, so its input declares
    [Script_context.Minting] and the S-02 guard the fragments record is the
    Minting shape, not Spending. Compiling it through {!compile_program} would
    be wrong twice over: a second gate, and a Spending one. *)
let compile_minting_legs_with ?requested_optimization ?(residual_mode = Backend_artifacts.Residual)
    ?(scope_name = "residual-minting") ?(accept_site = "minting-accept")
    ?(mint_site = "minting-one") ?(authority_site = "minting-authority")
    ?max_policies ?(mint_one = false)
    ?(authority : (string * int) option) () : Compile.compile_outcome =
  let module Fragment = Residual_sc_fragment in
  let fail msg =
    {
      Compile.artifacts = None;
      diagnostics =
        [
          Diagnostic.error ~code:"BE-MINTING-LEGS" ~message:msg ~language_id
            ~origin:Diagnostic.Backend ();
        ];
    }
  in
  let loc line : Cabol_common.Ast.loc =
    { filename = "residual-minting"; line_start = line; line_end = line;
      col_start = 0; col_end = 0 }
  in
  let site name line : Fragment.site =
    { Fragment.stable_name = name; loc = loc line }
  in
  if (not mint_one) && authority = None then
    fail "residual minting legs: need mint-one or an authority reference"
  else
    let ( let* ) = Result.bind in
    let built =
      let* scope = Fragment.scope scope_name in
      let* success = Fragment.unit_success ~scope ~site:(site accept_site 1) in
      let* with_mint =
        if not mint_one then Ok success
        else
          Fragment.minting_exactly_one_token ~scope ~context_var:"ctx"
            ?max_policies ~site:(site mint_site 2)
            ~reject:"residual minting legs: policy must mint exactly one token"
            ~success
      in
      match authority with
      | None -> Ok with_mint
      | Some (tx_id, index) ->
          Fragment.minting_authority_input_spent ~scope ~context_var:"ctx"
            ~tx_id:(Bytes.of_string tx_id) ~index ?max_inputs:max_policies
            ~site:(site authority_site 3)
            ~reject:
              "residual minting legs: authority reference must be spent \
               exactly once"
            ~success:with_mint
    in
    match built with
    | Error e -> fail (Fragment.error_message e)
    | Ok fragment ->
        let program =
          Cps_builder.program ~name:scope_name ~params:[ "ctx" ]
            ~body:(Fragment.term fragment) ()
        in
        let input =
          { (input_of program) with
            purpose = Some Cabol_kernel.Script_context.Minting }
        in
        Compile.compile_from_cps ?requested_optimization (config ~residual_mode ()) input

(** Redeemer legs: message equality (FC02) or sha256 preimage (FC06),
    optionally conjoined with signer membership.

    These live here so the structured frontend routes can reach them. Until
    now the only way to compile a redeemer policy was through a frontend's
    residual LINE SCANNER, which builds the fragment inline -- so a language's
    real grammar had no path to the policy at all, and every redeemer cell was
    stuck below L2 (L2-D001). Built on the Fragment API rather than hand CPS
    because those builders are already proven by the shipped FC02/FC06 ports.

    Not routed through {!compile_program}: [redeemer_message_is] and
    [redeemer_hash_is] record their own S-02 spending guard, which
    {!Residual_sc_fragment.term} discharges once. Adding the program-level gate
    on top would emit it twice. *)
let compile_minting_legs ?residual_mode ?scope_name ?accept_site ?mint_site ?authority_site ?max_policies ?mint_one ?authority __p1 =
  compile_minting_legs_with ?residual_mode ?scope_name ?accept_site ?mint_site ?authority_site ?max_policies ?mint_one ?authority __p1

let compile_redeemer_legs_with ?requested_optimization ?(residual_mode = Backend_artifacts.Residual)
    ?(scope_name = "residual-redeemer") ?(accept_site = "redeemer-accept")
    ?(signer_site = "redeemer-signer") ?(message_site = "redeemer-message")
    ?(digest_site = "redeemer-sha256") ?(message : string option)
    ?(digest : bytes option) ?(signers : string list = []) () :
    Compile.compile_outcome =
  let module Fragment = Residual_sc_fragment in
  let fail msg =
    {
      Compile.artifacts = None;
      diagnostics =
        [
          Diagnostic.error ~code:"BE-REDEEMER-LEGS" ~message:msg ~language_id
            ~origin:Diagnostic.Backend ();
        ];
    }
  in
  let loc line : Cabol_common.Ast.loc =
    { filename = "residual-redeemer"; line_start = line; line_end = line;
      col_start = 0; col_end = 0 }
  in
  let site name line : Fragment.site =
    { Fragment.stable_name = name; loc = loc line }
  in
  match (message, digest) with
  | Some _, Some _ ->
      fail "residual redeemer legs: message and sha256 cannot be combined"
  | None, None -> fail "residual redeemer legs: need a message or a digest"
  | _ -> (
      let ( let* ) = Result.bind in
      let built =
        let* scope = Fragment.scope scope_name in
        let* success =
          Fragment.unit_success ~scope ~site:(site accept_site 1)
        in
        (* Signers wrap the redeemer leg, so the redeemer check dominates and
           the whole conjunction must hold. *)
        let* inner =
          (* Index is the signer's POSITION, counted from 0. It was
             [List.length signers] -- a constant -- which produced
             "<site>-1" for a single signer where every other route produces
             "<site>-0", and that one character made an otherwise identical
             artifact differ. Caught by the cross-language artifact test. *)
          fst
            (List.fold_left
               (fun (acc, index) pkh ->
                 ( (let* base = acc in
                    Fragment.signer_present ~scope ~context_var:"ctx"
                      ~pkh:(Bytes.of_string pkh)
                      ~site:(site (Printf.sprintf "%s-%d" signer_site index) 2)
                      ~reject:"residual redeemer legs: required signer is absent"
                      ~success:base),
                   index + 1 ))
               (Ok success, 0) signers)
        in
        match (message, digest) with
        | Some m, None ->
            Fragment.redeemer_message_is ~scope ~context_var:"ctx"
              ~message:(Bytes.of_string m) ~site:(site message_site 3)
              ~reject:"residual redeemer legs: redeemer message does not match"
              ~success:inner
        | None, Some d ->
            Fragment.redeemer_hash_is ~scope ~context_var:"ctx" ~digest:d
              ~site:(site digest_site 3)
              ~reject:"residual redeemer legs: preimage does not open the hashlock"
              ~success:inner
        (* M59: every caller refuses combined or absent locks before
           reaching this route (exactly-one-of contract); report a
           structured fragment error (rendered as a BE-REDEEMER-LEGS
           diagnostic by [fail] below) instead of [assert false]. *)
        | Some _, Some _ ->
            Error
              { Fragment.code = "BE-REDEEMER-LEGS";
                Fragment.message =
                  "internal: compile_redeemer_legs received both a redeemer \
                   message and a sha256 digest; this is a compiler bug" }
        | None, None ->
            Error
              { Fragment.code = "BE-REDEEMER-LEGS";
                Fragment.message =
                  "internal: compile_redeemer_legs received neither a \
                   redeemer message nor a sha256 digest; this is a compiler \
                   bug" }
      in
      match built with
      | Error e -> fail (Fragment.error_message e)
      | Ok fragment ->
          let sp = span_for "residual-redeemer" in
          ignore sp;
          let program =
            Cps_builder.program ~name:scope_name ~params:[ "ctx" ]
              ~body:(Fragment.term fragment) ()
          in
          Compile.compile_from_cps ?requested_optimization (config ~residual_mode ()) (input_of program))

(** FE multi-leg router: signers list ∧ optional validity ∧ optional paid →
    one residual UPLC (W9 + W11 multi-signer And).
    [?signer] is legacy single-signer sugar for [?signers]. *)
let compile_redeemer_legs ?residual_mode ?scope_name ?accept_site ?signer_site ?message_site ?digest_site ?message ?digest ?signers __p1 =
  compile_redeemer_legs_with ?residual_mode ?scope_name ?accept_site ?signer_site ?message_site ?digest_site ?message ?digest ?signers __p1

let compile_residual_sc_legs_with ?requested_optimization ?(residual_mode = Backend_artifacts.Residual)
    ?(signer : string option) ?(signers : string list = [])
    ?(deadline : int option) ?(paid : (string * int) option) () :
    Compile.compile_outcome =
  let signers =
    match (signers, signer) with
    | [], Some s -> [ s ]
    | ss, Some s -> if List.mem s ss then ss else s :: ss
    | ss, None -> ss
  in
  let empty_err () =
    {
      Compile.artifacts = None;
      diagnostics =
        [
          Diagnostic.error ~code:"BE-W9-LEGS"
            ~message:
              "residual SC legs: empty (need signer(s)|validity|paid)"
            ~language_id ~origin:Diagnostic.Backend ();
        ];
    }
  in
  if signers = [] && deadline = None && paid = None then empty_err ()
  else
    (* Innermost success = halt unit; build paid → validity → signers. *)
    let unit_halt : Cps_ast.program =
      let sp = span_for "CABOL-residual-w11-unit" in
      Cps_builder.program ~name:"CABOL-residual-w11-unit" ~params:[ "ctx" ]
        ~body:(Cps_builder.halt sp (Cps_builder.unit sp))
        ()
    in
    let with_paid (base : Cps_ast.program) : Cps_ast.program =
      match paid with
      | None -> base
      | Some (addr, need) ->
          residual_value_paid_to_ge ~addr ~need
            ~on_success:(Some base.body) ()
    in
    let with_valid (base : Cps_ast.program) : Cps_ast.program =
      match deadline with
      | None -> base
      | Some d ->
          residual_validity_lower_ok ~deadline:d
            ~on_success:(Some base.body) ()
    in
    (* Special case: single signer + valid + paid → named vault claim. *)
    match (signers, deadline, paid) with
    | [ pkh ], Some d, Some (addr, need) ->
        compile_vault_s3_claim_with ~residual_mode ?requested_optimization ~beneficiary:pkh ~deadline:d
          ~min_payout:need ~addr ()
    | _ ->
        let core = unit_halt |> with_paid |> with_valid in
        let prog =
          match signers with
          | [] -> core
          | _ -> residual_signers_and ~pkhs:signers core
        in
        compile_program_with ~residual_mode ?requested_optimization
          { prog with name = "CABOL-residual-w11-sc-legs" }

(** W8/W9 vault S3 cancel: residual custodian signature only. *)
let compile_residual_sc_legs ?residual_mode ?signer ?signers ?deadline ?paid __p1 =
  compile_residual_sc_legs_with ?residual_mode ?signer ?signers ?deadline ?paid __p1

let compile_vault_s3_cancel_with ?requested_optimization ?(residual_mode = Backend_artifacts.Residual)
    ~(custodian : string) () : Compile.compile_outcome =
  compile_signer_member_with ~residual_mode ?requested_optimization ~pkh:custodian ()

let compile_vault_s3_cancel ?residual_mode ~custodian __p1 =
  compile_vault_s3_cancel_with ?residual_mode ~custodian __p1

let eval_vault_s3_cancel ~(custodian : string) (sc : Cabol_uplc.Uplc_ast.data)
    : Compile.compile_outcome * Eval_reference.t =
  let out = compile_vault_s3_cancel ~custodian () in
  (out, eval_with_sc out sc)

(** Residual_mode stamp on a successful residual SC compile (W8-004). *)
let residual_sc_stamp (out : Compile.compile_outcome) : string =
  match out.artifacts with
  | None -> "[HOST-FOLD]"
  | Some arts -> Backend_artifacts.cli_stamp_of_option arts.residual_mode
