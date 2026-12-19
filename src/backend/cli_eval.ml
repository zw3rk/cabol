(** Shared [run]/[eval]/[cost] evaluation plumbing (see [Cli_eval.mli]). *)

open Cabol_uplc
module U = Uplc_ast
module Pluc = Pluc_process

type inputs = {
  datum : U.data option;
  redeemer : U.data option;
  context : U.data option;
}

let no_inputs = { datum = None; redeemer = None; context = None }

let read_trimmed path =
  try
    let ic = open_in_bin path in
    Fun.protect
      ~finally:(fun () -> close_in_noerr ic)
      (fun () -> Ok (String.trim (really_input_string ic (in_channel_length ic))))
  with Sys_error msg -> Error msg

let decode_hex_text text =
  let text = String.trim text in
  let text =
    if String.length text > 2 && String.sub text 0 2 = "0x" then
      String.sub text 2 (String.length text - 2)
    else text
  in
  match Cabol_kernel.Plutus_data_cbor.decode_hex text with
  | Ok d -> Ok d
  | Error e ->
      Error
        (Printf.sprintf "not Plutus Data CBOR hex (%s)"
           (Cabol_kernel.Plutus_data_cbor.error_to_string e))

let parse_data s =
  if String.length s > 1 && s.[0] = '@' then
    match read_trimmed (String.sub s 1 (String.length s - 1)) with
    | Error msg -> Error msg
    | Ok text -> decode_hex_text text
  else if Sys.file_exists s then
    match read_trimmed s with
    | Error msg -> Error msg
    | Ok text -> decode_hex_text text
  else decode_hex_text s

let rec term_size = function
  | U.TLocated (_, t) -> term_size t
  | U.Var _ | U.Constant _ | U.Builtin _ | U.Error -> 1
  | U.Delay t | U.Force t | U.Lambda (_, t) ->
      1 + term_size t
  | U.Apply (a, b) -> 1 + term_size a + term_size b
  | U.Constr (_, fields) ->
      1 + List.fold_left (fun n t -> n + term_size t) 0 fields
  | U.Case (scrutinee, branches) ->
      1 + term_size scrutinee
      + List.fold_left (fun n t -> n + term_size t) 0 branches

let ast_size (program : U.program) = term_size program.term

let flat_bytes (arts : Backend_artifacts.t) =
  Option.map Bytes.length
    (Flat_encode.encode_program arts.Backend_artifacts.uplc_program.version
       arts.Backend_artifacts.uplc_program.term)

(** Direct flat emission routed through the gated encoder (never
    [pluc --output-format flat]); [None] fail-closed. *)
let flat_bytes_gated ~(target : Backend_config.target)
    (arts : Backend_artifacts.t) =
  let allow_ffi, allow_ext = Foreign_ffi.gate_for_target target in
  let allow_v2 = Foreign_ffi.gate_for_target_v2 target in
  Flat_encode.encode_program_gated ~allow_uplcrane_ffi:allow_ffi
    ~allow_uplcrane_ext:allow_ext ~allow_uplcrane_v2:allow_v2 arts.Backend_artifacts.uplc_program.version
    arts.Backend_artifacts.uplc_program.term

let spending_context_data ~datum ~redeemer : U.data =
  let base =
    Cabol_kernel.Sc_fixture.to_script_context_data
      (Cabol_kernel.Sc_fixture.Spending
         {
           tx_id = String.make 32 '\000';
           out_index = 0;
           redeemer_int = 0;
           deadline_posix_ms = 0;
           lovelace_have = 0;
           lovelace_need = 0;
           datum_beneficiary = "";
         })
  in
  match base with
  | U.Constr (sc_tag, [ txinfo; _; U.Constr (si_tag, [ txoutref; _ ]) ]) ->
      let maybe_datum : U.data =
        match datum with
        | Some d -> U.Constr (Z.of_int Cabol_common.Plutus_v3.Maybe.just_tag, [ d ])
        | None -> U.Constr (Z.of_int Cabol_common.Plutus_v3.Maybe.nothing_tag, [])
      in
      (U.Constr
        ( sc_tag,
          [
            txinfo;
            (match redeemer with Some r -> r | None -> U.I Z.zero);
            U.Constr (si_tag, [ txoutref; maybe_datum ]);
          ] ))
  | _ -> base

let argument_data (inp : inputs) : U.data option =
  match inp.context with
  | Some c -> Some c
  | None ->
      if inp.datum <> None || inp.redeemer <> None then
        Some (spending_context_data ~datum:inp.datum ~redeemer:inp.redeemer)
      else None

let evaluate arts inp =
  match argument_data inp with
  | Some d -> Eval_reference.evaluate_validator_with_data arts d
  | None -> Eval_reference.evaluate_validator arts

let pluc_evaluate arts inp =
  if String.length arts.Backend_artifacts.uplc_text > Pluc.max_input_bytes then
    Error "pluc input exceeds cap"
  else
    Pluc.with_temp_files ~prefix:"cli_eval_" (fun input _output ->
        match Pluc.try_write_text input arts.Backend_artifacts.uplc_text with
        | Error _ as error -> error
        | Ok () ->
            let arg_flags =
              match argument_data inp with
              | Some d -> [ "--arg"; Pluc.data_constant d ]
              | None -> []
            in
            let argv =
              Array.of_list ([ "pluc" ] @ arg_flags @ [ input ])
            in
            match
              Pluc.run_contained ~program:"pluc" ~argv
                ~environment:(Unix.environment ()) ~cwd:(Sys.getcwd ())
                ~stdin:Pluc.Dev_null_stdin ~wall_seconds:20.0
                ~term_grace_seconds:0.25 ~kill_grace_seconds:0.5
                ~output_bytes:Pluc.max_output_bytes
            with
            | Error failure -> Error (Pluc.contained_failure_message failure)
            | Ok result -> Ok result)

let cost_lines ?cpu_mem arts =
  let flat =
    match flat_bytes arts with
    | Some n -> string_of_int n
    | None -> "none"
  in
  let size = string_of_int (ast_size arts.uplc_program) in
  match cpu_mem with
  | Some (cpu, mem) ->
      [
        Printf.sprintf "flat_bytes=%s" flat;
        Printf.sprintf "ast_size=%s" size;
        Printf.sprintf "cpu=%d mem=%d" cpu mem;
      ]
  | None ->
      [
        Printf.sprintf "flat_bytes=%s" flat;
        Printf.sprintf "ast_size=%s" size;
        "cpu=none mem=none";
        "note: no ExBudget measurement (supply --datum/--redeemer/--context \
         for a pluc evaluation, or pluc is unavailable)";
      ]

let run_outcome_lines cmd outcome =
  [ Printf.sprintf "%s: %s" cmd (Eval_reference.string_of_outcome outcome) ]
