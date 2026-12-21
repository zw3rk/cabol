(** [spada blaster]: compile the validator together with its SPARK
    [Post]/[Contract_Cases] safety invariants as separately compiled
    predicates, emitted through [Blaster_family.emit_compiled_invariants]
    (accepted validator implies accepted invariant). Each invariant is
    the contract expression with [Fn'Result] replaced by [True] and
    ['Old] by the entry value, so an accepted transaction must satisfy
    the postcondition; [others] cases are skipped (they are the
    negation of the named guards, not a safety property). *)
open Cabol_spada
module BF = Cabol_blaster.Blaster_family
module B = Cabol_backend
module CP = Cabol_common.Check_policy
module A = Spada.Ast
module Vc = Spada.Vc
module Lower = Spada.Lower

let fail ds = failwith (String.concat "\n" (List.map B.Diagnostic.to_string ds))
let get = function Ok x -> x | Error ds -> fail ds

let compile_ir ~optimization ~checks prog =
  let config =
    {
      (B.Backend_config.default ()) with
      B.Backend_config.language_id = "spada";
      language_version = "0.8.0";
    }
  in
  let out =
    get
      (B.Cardano_ir_lower.compile ?requested_optimization:optimization
         ~cabol_checks:checks config prog)
  in
  if B.Diagnostic.has_error out.diagnostics then fail out.diagnostics;
  match out.artifacts with
  | None -> failwith "compiler returned no artifact"
  | Some a ->
      let flat =
        match
          Cabol_uplc.Flat_encode.encode_program a.uplc_program.version
            a.uplc_program.term
        with
        | Some flat -> flat
        | None -> failwith "artifact cannot be encoded as Flat"
      in
      (a.uplc_text, flat)

let program_of_pkg pkg =
  let (ds, ck) = Spada_check.check_package pkg in
  let report = Vc.generate_and_prove ck in
  let all = ds @ Spada.flow_program ck @ report.Vc.diags in
  if B.Diagnostic.has_error all then fail all;
  get (Lower.program_of_ck Vc.Erase_proven report ck)

let aspect_of name_lower aspects =
  List.find_opt (fun (a : A.aspect) -> a.asp_name_lower = name_lower) aspects

let is_validator (sp : A.subprogram) =
  aspect_of "validator_entry" sp.sp_aspects <> None

let true_expr span = { A.e_node = A.E_name "True"; A.e_span = span }

let invariant_expr sub_name e =
  Vc.replace_old
    (Vc.replace_result (A.lower sub_name) (true_expr e.A.e_span) e)

let with_entry_only_aspects (sp : A.subprogram) =
  List.filter
    (fun (a : A.aspect) -> a.asp_name_lower = "validator_entry")
    sp.sp_aspects

(** Package whose validator body is [return <expr>], for compiling one
    contract invariant as a standalone predicate validator. *)
let invariant_pkg (pkg : A.package) ~sub_name ~expr =
  let ret_stmt span =
    { A.s_node = A.S_return (Some expr); A.s_span = span }
  in
  let map_sub (sp : A.subprogram) =
    if A.lower sp.sp_name = A.lower sub_name then
      let sp_aspects =
        if is_validator sp then with_entry_only_aspects sp else []
      in
      let sp_body =
        match sp.sp_body with
        | Some _ -> Some [ ret_stmt sp.sp_span ]
        | None -> sp.sp_body
      in
      { sp with sp_aspects; sp_body }
    else sp
  in
  let pkg_spec =
    List.map
      (function A.Subprogram sp -> A.Subprogram (map_sub sp) | d -> d)
      pkg.pkg_spec
  in
  let pkg_body_subs =
    List.map
      (fun (sp : A.subprogram) ->
        if A.lower sp.sp_name = A.lower sub_name && sp.sp_body <> None then
          map_sub sp
        else sp)
      pkg.pkg_body_subs
  in
  { pkg with pkg_spec; pkg_body_subs }

let validator_sub (pkg : A.package) =
  let subs =
    List.filter_map
      (function A.Subprogram sp -> Some sp | _ -> None)
      pkg.pkg_spec
  in
  List.find_opt is_validator subs

let purpose_of (sp : A.subprogram) =
  match aspect_of "validator_entry" sp.sp_aspects with
  | Some { asp_value = A.A_named entries; _ } ->
      List.find_map
        (fun (k, v, _) ->
          if A.lower k = "purpose" then
            match v with
            | A.A_expr { e_node = A.E_name n; _ } -> (
                match BF.purpose_of_string n with
                | Some p -> Some p
                | None -> failwith ("unknown validator purpose: " ^ n))
            | _ -> None
          else None)
        entries
  | _ -> None

let invariants_of (sp : A.subprogram) =
  let acc = ref [] in
  let add name expr = acc := (name, invariant_expr sp.sp_name expr) :: !acc in
  (match aspect_of "post" sp.sp_aspects with
   | Some { asp_value = A.A_expr e; _ } -> add (sp.sp_name ^ "_post") e
   | _ -> ());
  (match aspect_of "contract_cases" sp.sp_aspects with
   | Some { asp_value = A.A_named entries; _ } ->
       List.iter
         (fun (case_name, v, _) ->
           if A.lower case_name <> "others" then
             match v with
             | A.A_expr e ->
                 add (sp.sp_name ^ "_cc_" ^ A.lower case_name) e
             | _ -> ())
         entries
   | _ -> ());
  List.rev !acc

let run argv =
  match BF.parse_blaster_argv ~language:BF.Spada argv with
  | Error code -> code
  | Ok args -> (
      try
        let source =
          In_channel.with_open_bin args.ba_file In_channel.input_all
        in
        let pkg = get (Spada.parse_source ~path:args.ba_file source) in
        let sp =
          match validator_sub pkg with
          | Some sp -> sp
          | None -> failwith "no Validator_Entry subprogram declared"
        in
        let purpose =
          match purpose_of sp with
          | Some p -> p
          | None -> failwith "Validator_Entry Purpose not declared"
        in
        let invariants = invariants_of sp in
        if invariants = [] then
          failwith "no Post/Contract_Cases invariant declared";
        let level = args.ba_optimization in
        let checks =
          CP.merge ~cli:args.ba_unchecked ~source:[]
          |> CP.with_d2_for_level
               (Option.value level ~default:Cabol_common.Optimization_level.O3)
        in
        CP.report checks;
        let validator =
          compile_ir ~optimization:level ~checks (program_of_pkg pkg)
        in
        let invariants =
          List.map
            (fun (name, expr) ->
              let text, flat =
                compile_ir ~optimization:level ~checks
                  (program_of_pkg
                     (invariant_pkg pkg ~sub_name:sp.sp_name ~expr))
              in
              (name, text, flat))
            invariants
        in
        BF.emit_compiled_invariants ~language:BF.Spada ~purpose ~validator
          ~invariants ~prep_fuel:args.ba_prep_fuel
          ~solver_timeout:args.ba_solver_timeout
          ~output_dir:args.ba_output_dir;
        Printf.printf "Wrote Blaster obligations to %s (not yet proved)\n"
          args.ba_output_dir;
        0
      with
      | Failure message | Sys_error message ->
          prerr_endline ("spada blaster: " ^ message);
          1)
