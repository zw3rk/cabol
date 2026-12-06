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

let compile_source ?requested_optimization ?params ?check_policy ?debug_labels
    ~filename source =
  match ir_of_source ?check_policy ~filename source with
  | Error ds -> Error ds
  | Ok (_, prog) ->
      let cfg =
        { (Cabol_backend.Backend_config.default ()) with
          language_id;
          language_version }
      in
      Cabol_backend.Cardano_ir_lower.compile ?requested_optimization ?params
        ?debug_labels cfg prog
