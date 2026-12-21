(** Compile source invariants independently, retaining their full SQL meaning. *)
open Cabol_cardaql
module BF = Cabol_blaster.Blaster_family
module B = Cabol_backend
module CP = Cabol_common.Check_policy
module A = Cardaql_ast

let fail ds = failwith (String.concat "\n" (List.map B.Diagnostic.to_string ds))
let get = function Ok x -> x | Error ds -> fail ds

let compile args checks m =
  let program = get (Cardaql_lower.program_of_module m) in
  let config = { (B.Backend_config.default ()) with
    language_id = "cardaql"; language_version = "0.8.0" } in
  let out = get (B.Cardano_ir_lower.compile
      ?requested_optimization:args.BF.ba_optimization ~cabol_checks:checks config program) in
  if B.Diagnostic.has_error out.diagnostics then fail out.diagnostics;
  match out.artifacts with
  | None -> failwith "compiler returned no artifact"
  | Some a ->
      let flat = match Cabol_uplc.Flat_encode.encode_program a.uplc_program.version a.uplc_program.term with
        | Some flat -> flat
        | None -> failwith "artifact cannot be encoded as Flat" in
      a.uplc_text, flat

let purpose = function
  | Cabol_kernel.Script_context.Spending -> Cabol_common.Ast.Spending
  | Minting -> Minting | Rewarding -> Rewarding | Certifying -> Certifying
  | Voting -> Voting | Proposing -> Proposing

let run argv =
  match BF.parse_blaster_argv ~language:BF.Cardaql argv with
  | Error code -> code
  | Ok args ->
      try
        let source = In_channel.with_open_bin args.ba_file In_channel.input_all in
        let m = Cardaql_parse.parse_module ~path:args.ba_file source in
        if m.validator.invariants = [] then failwith "no BLASTER INVARIANT declared";
        let level = Option.value args.ba_optimization ~default:Cabol_common.Optimization_level.O3 in
        let checks = CP.merge ~cli:args.ba_unchecked ~source:[] |> CP.with_d2_for_level level in
        CP.report checks;
        let validator = compile args checks m in
        let invariants = List.map (fun (invariant : A.assertion) ->
          let predicate = { m with validator = { m.validator with
            assertions = [invariant]; invariants = [] } } in
          let text, flat = compile args checks predicate in
          invariant.label, text, flat) m.validator.invariants in
        BF.emit_compiled_invariants ~language:BF.Cardaql
          ~purpose:(purpose m.validator.purpose) ~validator ~invariants
          ~prep_fuel:args.ba_prep_fuel ~solver_timeout:args.ba_solver_timeout
          ~output_dir:args.ba_output_dir;
        Printf.printf "Wrote Blaster obligations to %s (not yet proved)\n" args.ba_output_dir;
        0
      with
      | A.Refuse (code, span, message, help) ->
          prerr_endline (B.Diagnostic.to_string (B.Diagnostic.error ~code ~primary:span ~message ?help ())); 1
      | Failure message | Sys_error message ->
          prerr_endline ("cardaql blaster: " ^ message); 1
