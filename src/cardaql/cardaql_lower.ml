(** The only CardaQL compilation path: SQL -> Cardano_ir -> CPS -> UPLC. *)
module IR = Cabol_backend.Cardano_ir
module D = Cabol_backend.Diagnostic
let language_id = "cardaql"
let language_version = "0.8.0"
let brand ds = List.map (fun (d:D.t)->{d with language_id=Some language_id}) ds
let program_of_module ?check_policy ast =
  try
    let program=Cardaql_check.build_program ?check_policy ast in
    let invariant_check =
      if ast.Cardaql_ast.validator.invariants=[] then Ok ()
      else
        let validator={ast.Cardaql_ast.validator with
          assertions=ast.validator.invariants;invariants=[]} in
        let obligations=Cardaql_check.build_program ?check_policy {ast with validator} in
        IR.validate obligations in
    match IR.validate program,invariant_check with
    | Ok (),Ok () -> Ok program
    | Error ds,Ok () | Ok (),Error ds -> Error (brand ds)
    | Error ds,Error more -> Error (brand (ds @ more))
  with Cardaql_ast.Refuse(code,span,message,help)->
    Error [D.error ~code ~message ?help ~primary:span ~origin:D.Typing ~language_id ()]
let program_of_source ?check_policy ~path source =
  try program_of_module ?check_policy (Cardaql_parse.parse_module ~path source)
  with Cardaql_ast.Refuse(code,span,message,help)->
    Error [D.error ~code ~message ?help ~primary:span ~origin:D.Parser ~language_id ()]
let compile_source ?requested_optimization ?config ?debug_labels ?check_policy ?cabol_checks ~path source =
  match program_of_source ?check_policy ~path source with
  | Error ds -> Error ds
  | Ok program ->
      let level=Option.value requested_optimization ~default:Cabol_common.Optimization_level.default in
      let cabol_checks=Option.map (Cabol_common.Check_policy.with_d2_for_level level) cabol_checks in
      match Cabol_backend.Cardano_ir_lower.compile ?requested_optimization ?debug_labels ?cabol_checks
        { (Option.value config ~default:(Cabol_backend.Backend_config.default ())) with language_id; language_version } program with
      | Ok result -> Ok {result with diagnostics=brand result.diagnostics}
      | Error ds -> Error (brand ds)
let check_source ?check_policy ~path source =
  match program_of_source ?check_policy ~path source with Error ds->ds|Ok _->[]
