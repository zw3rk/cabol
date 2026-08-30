(** Private self-test for one-parse / one-check / one-owned-lower.

    Runs only when [CABOL_KARDA_INTERNAL_SINGLE_ROUTE_TEST_STATE=pending],
    typically from the [-linkall] handshake executable. Sets the env to
    [passed] only after both FC01 and FC05 route sequences match. This
    module must not be re-exported from {!Cabol_karda}. *)

open Cabol_backend

let env_key = "CABOL_KARDA_INTERNAL_SINGLE_ROUTE_TEST_STATE"

let fc01_source =
  "credentials: credential' tx`outputs`address\n\
   matches: credentials = datum`beneficiary\n\
   selected: tx`outputs`value where matches\n\
   paid: +/ selected\n\
   paid_lovelace: lovelace' paid\n\
   paid_enough: paid_lovelace >= datum`amount\n\
   unlocked: tx`validity`from >= datum`deadline\n\
   claim_ok: paid_enough & unlocked\n\
   require[\"vesting claim failed\"] claim_ok"

let fc05_source =
  "credentials: credential' tx`outputs`address\n\
   matches: credentials = datum`beneficiary\n\
   selected: tx`outputs`value where matches\n\
   paid: +/ selected\n\
   paid_lovelace: lovelace' paid\n\
   beneficiary_signed: datum`beneficiary in tx`signatories\n\
   custodian_signed: datum`custodian in tx`signatories\n\
   paid_enough: paid_lovelace >= datum`amount\n\
   unlocked: tx`validity`from >= datum`deadline\n\
   claim_ok: beneficiary_signed & unlocked & paid_enough\n\
   claim_action: redeemer`action = \"CLAIM\"\n\
   cancel_action: redeemer`action = \"CANCEL\"\n\
   claim_selected: claim_action & claim_ok\n\
   cancel_selected: cancel_action & custodian_signed\n\
   authorized: claim_selected | cancel_selected\n\
   require[\"vault action unauthorized\"] authorized"

let pkh name = Cabol_kernel.Types.Pub_key_hash.of_string name

let require_artifacts_no_errors ~label outcome =
  match outcome.Compile.artifacts with
  | None ->
      let detail =
        match outcome.diagnostics with
        | [] -> "no diagnostics"
        | diagnostics ->
            String.concat "; "
              (List.map Diagnostic.to_string diagnostics)
      in
      failwith
        (Printf.sprintf
           "single-route %s: compile_auto produced no artifacts (%s)" label
           detail)
  | Some _ ->
      let errors =
        List.filter
          (fun diagnostic ->
            match diagnostic.Diagnostic.severity with
            | Diagnostic.Error -> true
            | _ -> false)
          outcome.diagnostics
      in
      if errors <> [] then
        failwith
          (Printf.sprintf
             "single-route %s: compile_auto returned error diagnostics: %s"
             label
             (String.concat "; " (List.map Diagnostic.to_string errors)))

let require_exact_sequence ~label ~expected actual =
  if actual <> expected then
    failwith
      (Printf.sprintf
         "single-route %s: expected events [%s] but got [%s]" label
         (Compile_stage_probe.string_of_events expected)
         (Compile_stage_probe.string_of_events actual))

let check_fc01 () =
  let specialization =
    { Fc01_live.beneficiary = pkh "single-route-fc01-ben";
      minimum = Z.of_int 5;
      deadline = Z.of_int 10 }
  in
  let expected =
    [ Compile_stage_probe.Canonical_parse;
      Compile_stage_probe.Check;
      Compile_stage_probe.Lower_fc01 ]
  in
  let events, outcome =
    Compile_stage_probe.with_capture (fun () ->
        Surface.compile_auto ~path:"single-route-fc01.karda"
          ~fc01_specialization:specialization fc01_source)
  in
  require_artifacts_no_errors ~label:"FC01" outcome;
  require_exact_sequence ~label:"FC01" ~expected events

let check_fc05 () =
  let specialization =
    { Fc05_live.beneficiary = pkh "single-route-fc05-ben";
      custodian = pkh "single-route-fc05-cus";
      minimum = Z.of_int 5;
      deadline = Z.of_int 10 }
  in
  let expected =
    [ Compile_stage_probe.Canonical_parse;
      Compile_stage_probe.Check;
      Compile_stage_probe.Lower_fc05 ]
  in
  let events, outcome =
    Compile_stage_probe.with_capture (fun () ->
        Surface.compile_auto ~path:"single-route-fc05.karda"
          ~fc05_specialization:specialization fc05_source)
  in
  require_artifacts_no_errors ~label:"FC05" outcome;
  require_exact_sequence ~label:"FC05" ~expected events

let () =
  match Sys.getenv_opt env_key with
  | Some "pending" ->
      check_fc01 ();
      check_fc05 ();
      Unix.putenv env_key "passed"
  | _ -> ()
