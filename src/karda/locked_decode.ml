(* Karda locked surface: the policy assembly (M2 split; M4: the library
   lambdas decode, check and reject; this module only wires the entry). *)
open Locked_ast
open Locked_emit

(** The whole exported script: the checked statements (the combinator's
    library lambda inlined over the script's one argument, the raw
    context) followed by the Boolean-to-Unit conversion. R1 never reads
    its argument; the library [require] rejects a false result before the
    conversion sees it. *)
let build_policy_with ?requested_optimization ~(path : string) ~(source : string)
    ?(check_policy = Cabol_common.Check_policy.all_on)
    ?(output_file : string option)
    (checked : checked_program)
    : Compile.compile_outcome =
  (* D2 keys off the effective level: requested, else the backend
     default (O3 per Ruling 6, the same default [compile_from_cps]
     below compiles at). *)
  let level =
    Option.value requested_optimization
      ~default:Cabol_common.Optimization_level.default
  in
  let check_policy =
    Cabol_common.Check_policy.with_d2_for_level level check_policy
  in
  with_policy check_policy (fun () ->
  let program_name =
    match checked.cp_kind with
    | KSpending -> "karda-locked-surface"
    | KRewarding -> "karda-locked-rewarding"
    | KMinting -> "karda-locked-minting"
    | KCertifying -> "karda-locked-certifying"
    | KVoting -> "karda-locked-voting"
    | KProposing -> "karda-locked-proposing"
    | KNoPurpose -> "karda-locked-validator"
    | KAnyPurpose -> "karda-locked-any"
  in
  let unused = H.fresh_var "lk_unused" in
  reset_openings ();
  let source_lines = Locked_emit.source_line_lengths source in
  let cps_program =
    Cps_builder.program ~name:program_name ~params:[ "ctx" ]
      ~body:
        (emit_stmts ~path ~source_lines
           ~anchor_span:checked.cp_combinator_span
           ~env:[ (rawctx_name, "ctx", RData) ]
           ~txinfo:unused ~own_policy:None
           ~is_r2:(checked.cp_kind = KAnyPurpose)
           checked.cp_stmts checked.cp_final
           ~k_result:(fun result ->
             C.TIf (C.TVar result,
               C.THalt (C.TValue C.VUnit),
               C.TError "karda: the validator returned false")))
      ()
  in
  let backend_purpose =
    match checked.cp_kind with
    | KSpending -> Some Cabol_kernel.Script_context.Spending
    | KRewarding -> Some Cabol_kernel.Script_context.Rewarding
    | KMinting -> Some Cabol_kernel.Script_context.Minting
    | KCertifying -> Some Cabol_kernel.Script_context.Certifying
    | KVoting -> Some Cabol_kernel.Script_context.Voting
    | KProposing -> Some Cabol_kernel.Script_context.Proposing
    | KNoPurpose | KAnyPurpose -> None
  in
  (* The owning Source Map [file] is the caller's output file when one is
     given (the [compile_located_for_output] contract), else [path ^ ".uplc".
     Empty loc lists keep the backend's derived mappings byte-identical;
     only the [file] field changes. *)
  let output_file = Option.value output_file ~default:(path ^ ".uplc") in
  let input : Backend_input.t =
    { Backend_input.program = cps_program;
      source_files = [ { Backend_input.path; content = Some source } ];
      field_strategy = Backend_input.No_fields;
      language_id = "karda";
      language_version = "0.0.0";
      purpose = backend_purpose;
      source_map_locs =
        Some
          { Backend_input.loc_map = [];
            use_locs = [];
            use_site_names = [];
            output_file } }
  in
  let config =
    let c = Backend_config.default () in
    { c with
      Backend_config.language_id = "karda";
      language_version = "0.0.0";
      compiler_version = "karda-locked-surface";
      deterministic_seed = "karda-locked-surface";
      residual_mode = Some Arts.Residual;
      emit_source_map = true }
  in
  Compile.compile_from_cps ?requested_optimization config input)
let build_policy ~path ~source __p1 =
  build_policy_with ~path ~source __p1

