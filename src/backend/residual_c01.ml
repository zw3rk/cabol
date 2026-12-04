(** Product CABOL residual C01 — Tier-12 X1 (S-T1-CABOL).

    Field-dependent residual on shared [Sc_fixture] ScriptContext Data:
    redeemer axis + lovelace (fee teaching) axis under BE-009 CEK.
    Stamped [language_id = "cabol"] so family agreement names a CABOL residual
    path distinct from host-IF teaching bodies and FE-package residuals. *)

open Cabol_cps

let language_id = "cabol"
let language_version = "0.0.0"
let residual_name = "CABOL-residual-c01"

let default_reject = "CABOL-RESIDUAL-C01: redeemer or lovelace axis failed"

(** S-02: the one purpose this residual is compiled for. It gates the CPS
    (via [Purpose_gate]) AND is declared in [Backend_input.purpose], so the
    declaration and the gate cannot drift apart: a ScriptContext whose
    ScriptInfo is not Spending is rejected before any axis runs. *)
let declared_purpose : Cabol_kernel.Script_context.purpose =
  Cabol_kernel.Script_context.Spending

let span_for () : Cps_builder.span =
  Cps_builder.synthetic_span ~filename:residual_name ()

(** Redeemer + lovelace residual CPS (AdaBasic C01 residual shape, CABOL stamp).

    Walk:
    - SC → UnConstr → Snd → fields
    - purpose gate: ScriptInfo (field 2) must be the declared purpose's
      constructor shape (S-02) — runs before any business logic
    - redeemer = Head(Tail fields) → UnI → Eq redeemer_need
    - on ok: TxInfo = Head fields → UnConstr → Snd → skip inputs/ref/outputs
      → fee Head → UnI → need ≤ have → halt unit / error *)
let residual_cps ?(redeemer_need = 0) ~(need : int)
    ?(reject_message = default_reject)
    ?(purpose = declared_purpose) () : Cps_ast.program =
  let sp = span_for () in
  let lovelace_axis (sc_fields_var : string) : Cps_ast.term =
    Cps_builder.letcont sp "k_c01_txinfo" [ "txinfo" ]
      (Cps_builder.letcont sp "k_c01_ti_uc" [ "ti_pair" ]
         (Cps_builder.letcont sp "k_c01_ti_snd" [ "ti_fields" ]
            (Cps_builder.letcont sp "k_c01_skip_in" [ "after_inputs" ]
               (Cps_builder.letcont sp "k_c01_skip_ref" [ "after_refins" ]
                  (Cps_builder.letcont sp "k_c01_skip_out" [ "after_outputs" ]
                     (Cps_builder.letcont sp "k_c01_fee_data" [ "fee_data" ]
                        (Cps_builder.letcont sp "k_c01_fee_int" [ "have" ]
                           (Cps_builder.letcont sp "k_c01_le" [ "ok_lov" ]
                              (Cps_builder.if_ sp
                                 (Cps_builder.var sp "ok_lov")
                                 (Cps_builder.halt sp (Cps_builder.unit sp))
                                 (Cps_builder.error sp reject_message))
                              (Cps_builder.prim sp Cps_ast.PLte
                                 [
                                   Cps_builder.int sp need;
                                   Cps_builder.var sp "have";
                                 ]
                                 "k_c01_le"))
                           (Cps_builder.prim sp Cps_ast.PUnIData
                              [ Cps_builder.var sp "fee_data" ]
                              "k_c01_fee_int"))
                        (Cps_builder.prim sp Cps_ast.PHeadList
                           [ Cps_builder.var sp "after_outputs" ]
                           "k_c01_fee_data"))
                     (Cps_builder.prim sp Cps_ast.PTailList
                        [ Cps_builder.var sp "after_refins" ] "k_c01_skip_out"))
                  (Cps_builder.prim sp Cps_ast.PTailList
                     [ Cps_builder.var sp "after_inputs" ] "k_c01_skip_ref"))
               (Cps_builder.prim sp Cps_ast.PTailList
                  [ Cps_builder.var sp "ti_fields" ] "k_c01_skip_in"))
            (Cps_builder.prim sp Cps_ast.PSndPair
               [ Cps_builder.var sp "ti_pair" ] "k_c01_ti_snd"))
         (Cps_builder.prim sp Cps_ast.PUnConstrData
            [ Cps_builder.var sp "txinfo" ] "k_c01_ti_uc"))
      (Cps_builder.prim sp Cps_ast.PHeadList
         [ Cps_builder.var sp sc_fields_var ] "k_c01_txinfo")
  in
  let body =
    Cps_builder.letcont sp "k_sc_uc" [ "sc_pair" ]
      (Cps_builder.letcont sp "k_sc_snd" [ "sc_fields" ]
         (Cps_builder.letcont sp "k_red_tail" [ "after_txinfo" ]
            (Cps_builder.letcont sp "k_red_head" [ "redeemer_data" ]
               (Cps_builder.letcont sp "k_red_int" [ "redeemer_int" ]
                  (Cps_builder.letcont sp "k_red_eq" [ "ok_red" ]
                     (Cps_builder.if_ sp (Cps_builder.var sp "ok_red")
                        (lovelace_axis "sc_fields")
                        (Cps_builder.error sp reject_message))
                     (Cps_builder.prim sp Cps_ast.PEq
                        [
                          Cps_builder.int sp redeemer_need;
                          Cps_builder.var sp "redeemer_int";
                        ]
                        "k_red_eq"))
                  (Cps_builder.prim sp Cps_ast.PUnIData
                     [ Cps_builder.var sp "redeemer_data" ] "k_red_int"))
               (Cps_builder.prim sp Cps_ast.PHeadList
                  [ Cps_builder.var sp "after_txinfo" ] "k_red_head"))
            (Cps_builder.prim sp Cps_ast.PTailList
               [ Cps_builder.var sp "sc_fields" ] "k_red_tail"))
         (Cps_builder.prim sp Cps_ast.PSndPair
            [ Cps_builder.var sp "sc_pair" ] "k_sc_snd"))
      (Cps_builder.prim sp Cps_ast.PUnConstrData
         [ Cps_builder.var sp "ctx" ] "k_sc_uc")
  in
  Cps_builder.program ~name:residual_name ~params:[ "ctx" ] ~body ()
  |> Purpose_gate.gate_program ~reject:reject_message
       ~purpose:(Purpose_gate.of_kernel_purpose purpose)

let config () : Backend_config.t =
  let c = Backend_config.default () in
  {
    c with
    language_id;
    language_version;
    pretty = true;
    (* DEF-012: no empty source-map skeleton — locs are None for hand residual. *)
    emit_source_map = false;
    (* W5-014: product residual path label. *)
    residual_mode = Some Backend_artifacts.Residual;
  }

let input_of ?(purpose = declared_purpose) (program : Cps_ast.program) :
    Backend_input.t =
  {
    program;
    source_files = [];
    field_strategy = No_fields;
    language_id;
    language_version;
    purpose = Some purpose;
    source_map_locs = None;
  }

let compile_c01_with ?requested_optimization ?optimization
    ?(redeemer_need = 0) ?(need = 5) ?(purpose = declared_purpose) () :
    Compile.compile_outcome =
  let program = residual_cps ~redeemer_need ~need ~purpose () in
  let config =
    match optimization with
    | None -> config ()
    | Some level -> { (config ()) with optimization = level }
  in
  Compile.compile_from_cps ?requested_optimization config
    (input_of ~purpose program)

let compile_c01 ?redeemer_need ?need ?purpose __p1 =
  compile_c01_with ?redeemer_need ?need ?purpose __p1

let eval_c01 ?(redeemer_need = 0) ?(need = 5)
    (fx : Cabol_kernel.Sc_fixture.t) :
    Compile.compile_outcome * Eval_reference.t =
  let out = compile_c01 ~redeemer_need ~need () in
  let ev =
    match out.artifacts with
    | None -> Eval_reference.Failure "CABOL residual C01 compile failed"
    | Some arts ->
        let ctx = Cabol_kernel.Sc_fixture.to_script_context_data fx in
        Eval_reference.evaluate_validator_with_data arts ctx
  in
  (out, ev)
