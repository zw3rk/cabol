(* Parsed-program fixtures use the same lowering as the public CPS command.
   Keep the exception and binding snapshot assertions local to these tests. *)
module Policy = Cabol_common.Check_policy
module Err = Cabol_cps.Transform_error
module D = Cabol_backend.Diagnostic

let lower ?(optimization = None) ?(check_cli = Policy.empty_cli)
    (program : Cabol_common.Ast.program) =
  Cabol_cps.Source_checks.validate program;
  let source_path = program.identification.loc.filename in
  let policy = Policy.merge ~cli:check_cli ~source:program.environment.node.check_directives in
  let policy = match optimization with
    | None -> policy
    | Some level -> Policy.with_d2_for_level level policy
  in
  match Cabol_cir.lower_cps ~source_path ~policy program with
  | Ok cps -> cps
  | Error [] -> failwith "CABOL lowering failed without a diagnostic"
  | Error (d :: _) ->
      let loc = Option.map (fun (l : D.loc) ->
        { Cabol_common.Ast.filename = l.filename; line_start = l.line_start;
          line_end = l.line_end; col_start = l.col_start; col_end = l.col_end }) d.primary in
      Err.raise_located loc (Printf.sprintf "error: [%s] %s" d.code d.message)

let lower_with_locations ?optimization ?check_cli program =
  let cps = lower ?optimization ?check_cli program in
  cps, Cabol_cps.Add_locations_enhanced.cps_binding_locations cps.body
