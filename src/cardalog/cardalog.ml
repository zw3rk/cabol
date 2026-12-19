module D = Cabol_backend.Diagnostic
module IR = Cabol_backend.Cardano_ir

let language_id = "cardalog"
let language_version = "0.2.0"

let ir_of_source ?check_policy ~filename source =
  match Cardalog_parse.parse ~filename source with
  | Error d -> Error [ d ]
  | Ok program -> (
      match Cardalog_check.analyze program with
      | Error ds -> Error ds
      | Ok an -> (
          match Cardalog_lower.to_program ?check_policy an with
          | Error ds -> Error ds
          | Ok prog -> Ok (an, prog)))

let declared_params (an : Cardalog_check.analysis) =
  List.map fst an.Cardalog_check.script_params

(** Key the D2 bit off the effective level, as the CABOL route does:
    [merge] never sets it, the backend drops the D2-eligible kind
    probes only at O3. *)
let cabol_checks_for_level requested_optimization cabol_checks =
  Option.map
    (Cabol_common.Check_policy.with_d2_for_level
       (Option.value requested_optimization
          ~default:(Cabol_backend.Backend_config.default ()).optimization))
    cabol_checks

let compile_source ?requested_optimization ?params ?check_policy ?cabol_checks
    ?config ?debug_labels ~filename source =
  match ir_of_source ?check_policy ~filename source with
  | Error ds -> Error ds
  | Ok (_, prog) ->
      let cfg =
        { (Option.value config
             ~default:(Cabol_backend.Backend_config.default ())) with
          language_id;
          language_version }
      in
      let cabol_checks =
        cabol_checks_for_level requested_optimization cabol_checks
      in
      Cabol_backend.Cardano_ir_lower.compile ?requested_optimization ?params
        ?debug_labels ?cabol_checks cfg prog
