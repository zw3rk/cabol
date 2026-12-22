(** See [check_policy.mli]. *)

type klass =
  | Ledger_context
  | Fault_guards
  | Purpose
  | Payload_shape
  | Purpose_tag
  | Scriptinfo_payload
  | Txinfo_arity
  | Txoutref_walk
  | Field_kinds

let all =
  [
    Ledger_context;
    Fault_guards;
    Purpose;
    Payload_shape;
    Purpose_tag;
    Scriptinfo_payload;
    Txinfo_arity;
    Txoutref_walk;
    Field_kinds;
  ]

let name = function
  | Ledger_context -> "ledger-context"
  | Fault_guards -> "fault-guards"
  | Purpose -> "purpose"
  | Payload_shape -> "payload-shape"
  | Purpose_tag -> "purpose-tag"
  | Scriptinfo_payload -> "scriptinfo-payload"
  | Txinfo_arity -> "txinfo-arity"
  | Txoutref_walk -> "txoutref-walk"
  | Field_kinds -> "field-kinds"

let known_list =
  "ledger-context, fault-guards, purpose, payload-shape, purpose-tag, \
   scriptinfo-payload, txinfo-arity, txoutref-walk, field-kinds"

let parse_class s =
  match s with
  | "ledger-context" -> Ok Ledger_context
  | "fault-guards" -> Ok Fault_guards
  | "purpose" -> Ok Purpose
  | "payload-shape" -> Ok Payload_shape
  | "purpose-tag" -> Ok Purpose_tag
  | "scriptinfo-payload" -> Ok Scriptinfo_payload
  | "txinfo-arity" -> Ok Txinfo_arity
  | "txoutref-walk" -> Ok Txoutref_walk
  | "field-kinds" -> Ok Field_kinds
  | other ->
      Error
        (Printf.sprintf "unknown check class %S (known: %s)" other known_list)

type origin =
  | Command_line
  | Source of { file : string; line : int; column : int }

(** A [Source] column is stored 0-based (every language's construction
    site normalizes to the CABOL loc convention) and printed 1-based
    (D4, user decision 2026-10-27; lane 36 R3). *)
let origin_text = function
  | Command_line -> "command line"
  | Source { file; line; column } ->
      Printf.sprintf "%s:%d:%d" file line (column + 1)

type source_directive = {
  klass : klass;
  file : string;
  line : int;
  column : int;
}

type cli = {
  unchecked : klass list;
  checked : klass list;
  checked_all : bool;
}

let empty_cli = { unchecked = []; checked = []; checked_all = false }

let cli_requested cli =
  cli.unchecked <> [] || cli.checked <> [] || cli.checked_all

type t = {
  ledger_context : bool;
  fault_guards : bool;
  purpose : bool;
  payload_shape : bool;
  purpose_tag : bool;
  scriptinfo_payload : bool;
  txinfo_arity : bool;
  txoutref_walk : bool;
  field_kinds : bool;
  d2 : bool;
  suppressed : (klass * origin) list;
}

let all_on =
  {
    ledger_context = true;
    fault_guards = true;
    purpose = true;
    payload_shape = true;
    purpose_tag = true;
    scriptinfo_payload = true;
    txinfo_arity = true;
    txoutref_walk = true;
    field_kinds = true;
    d2 = false;
    suppressed = [];
  }

let d2_on policy = policy.d2

(** Debug-only cross-version bisection: [CABOL_DEBUG_D2_DISABLE=1] keeps
    the D2 bit clear at every level, restoring the pre-D2 bytes. Only the
    byte-identity comparisons use it (never shipped builds); like
    [CABOL_DEBUG_UPLC_DISABLE] it affects only the process that sets it. *)
let d2_disabled_by_env () =
  Debug_env.getenv_opt "CABOL_DEBUG_D2_DISABLE" = Some "1"

(** Debug-only cross-version bisection: [CABOL_DEBUG_P4_ROUNDTRIP_KEEP=1]
    restores the pre-P4 (333fe80be) SI payload roundtrips in the CABOL
    preamble (the mint-currency unBData/bData/equalsData/error arm and the
    certifying/proposing unIData/iData/equalsData/error arms), recovering
    the pre-P4 bytes. Only the byte-identity comparisons use it (never
    shipped builds); like [CABOL_DEBUG_UPLC_DISABLE] it affects only the
    process that sets it. *)
let p4_roundtrip_keep () =
  Debug_env.getenv_opt "CABOL_DEBUG_P4_ROUNDTRIP_KEEP" = Some "1"

(** Debug-only cross-version bisection: [CABOL_DEBUG_DATUMNONE_DISABLE=1]
    forces the require-Just datum path in the V3 spending preamble even
    when the body never reads its datum, restoring the pre-lane-95 bytes.
    Only the byte-identity comparisons use it (never shipped builds); like
    [CABOL_DEBUG_D2_DISABLE] it affects only the process that sets it. *)
let datumnone_disabled_by_env () =
  Debug_env.getenv_opt "CABOL_DEBUG_DATUMNONE_DISABLE" = Some "1"

let with_d2_for_level level policy =
  if d2_disabled_by_env () then { policy with d2 = false }
  else
    match level with
    | Optimization_level.O3 -> { policy with d2 = true }
    | Optimization_level.O0 | Optimization_level.O1 | Optimization_level.O2 ->
        { policy with d2 = false }

let d2_checks_wanted level =
  let l = Option.value level ~default:Optimization_level.default in
  not (d2_on (with_d2_for_level l all_on))

let class_on policy = function
  | Ledger_context -> policy.ledger_context
  | Fault_guards -> policy.fault_guards
  | Purpose -> policy.purpose
  | Payload_shape -> policy.payload_shape
  | Purpose_tag -> policy.purpose_tag
  | Scriptinfo_payload -> policy.scriptinfo_payload
  | Txinfo_arity -> policy.txinfo_arity
  | Txoutref_walk -> policy.txoutref_walk
  | Field_kinds -> policy.field_kinds

let any_off policy = policy.suppressed <> []

let merge ~cli ~source =
  let mem k xs = List.exists (( = ) k) xs in
  let mentioned k = List.exists (fun d -> d.klass = k) source in
  let first_source k = List.find_opt (fun d -> d.klass = k) source in
  let off k =
    let requested = mem k cli.unchecked || mentioned k in
    let forced = cli.checked_all || mem k cli.checked in
    requested && not forced
  in
  let origin_of k =
    match first_source k with
    | Some d -> Source { file = d.file; line = d.line; column = d.column }
    | None -> Command_line
  in
  let suppressed =
    List.filter_map
      (fun k -> if off k then Some (k, origin_of k) else None)
      all
  in
  {
    ledger_context = not (off Ledger_context);
    fault_guards = not (off Fault_guards);
    purpose = not (off Purpose);
    payload_shape = not (off Payload_shape);
    purpose_tag = not (off Purpose_tag);
    scriptinfo_payload = not (off Scriptinfo_payload);
    txinfo_arity = not (off Txinfo_arity);
    txoutref_walk = not (off Txoutref_walk);
    field_kinds = not (off Field_kinds);
    d2 = false;
    suppressed;
  }

let split_csv text =
  let tokens = List.map String.trim (String.split_on_char ',' text) in
  if tokens = [] || List.exists (fun token -> token = "") tokens then
    Error "empty check class name"
  else Ok tokens

let add_classes ~allow_all cli_of_class cli text =
  match split_csv text with
  | Error _ as error -> error
  | Ok tokens ->
      List.fold_left
        (fun acc token ->
          match acc with
          | Error _ as error -> error
          | Ok cli ->
              if allow_all && token = "all" then Ok (cli_of_class cli None)
              else
                match parse_class token with
                | Ok klass -> Ok (cli_of_class cli (Some klass))
                | Error _ as error -> error)
        (Ok cli) tokens

let add_unchecked cli text =
  (* [--unchecked=all] (and a bare [--unchecked], see [extract]) erase
     every class, matching the newer family CLIs; explicit class lists
     keep their established spelling. *)
  add_classes ~allow_all:true
    (fun cli -> function
      | None -> { cli with unchecked = all @ cli.unchecked }
      | Some klass -> { cli with unchecked = klass :: cli.unchecked })
    cli text

let add_checked cli text =
  add_classes ~allow_all:true
    (fun cli -> function
      | None -> { cli with checked_all = true }
      | Some klass -> { cli with checked = klass :: cli.checked })
    cli text

let has_prefix text prefix =
  let n = String.length prefix in
  String.length text >= n && String.sub text 0 n = prefix

let value_after text prefix =
  let n = String.length prefix in
  String.sub text n (String.length text - n)

let flag_position_mem flag ~value_options args =
  let rec loop = function
    | [] -> false
    | "--" :: _ -> false
    | token :: rest ->
        if String.equal token flag then true
        else if List.mem token value_options then
          match rest with [] -> false | _ :: tail -> loop tail
        else loop rest
  in
  loop args

let extract ~value_options args =
  let rec go cli acc = function
    | [] -> Ok (cli, List.rev acc)
    | "--" :: _ as rest -> Ok (cli, List.rev_append acc rest)
    | "--unchecked" :: [] ->
        Ok ({ cli with unchecked = all @ cli.unchecked }, List.rev acc)
    | "--checked" :: [] -> Error (2, "option '--checked' needs an argument.")
    | "--unchecked" :: value :: rest -> (
        (* Bare [--unchecked] (next token is not a class list, e.g. a
           flag or the FILE) erases every class; a valid class list
           keeps the established [--unchecked CLASSES] spelling. *)
        match add_unchecked empty_cli value with
        | Ok _ -> (
            match add_unchecked cli value with
            | Ok cli -> go cli acc rest
            | Error message -> Error (1, message))
        | Error _ ->
            go { cli with unchecked = all @ cli.unchecked } acc (value :: rest))
    | "--checked" :: value :: rest -> (
        match add_checked cli value with
        | Ok cli -> go cli acc rest
        | Error message -> Error (1, message))
    | token :: rest when has_prefix token "--unchecked=" -> (
        match add_unchecked cli (value_after token "--unchecked=") with
        | Ok cli -> go cli acc rest
        | Error message -> Error (1, message))
    | token :: rest when has_prefix token "--checked=" -> (
        match add_checked cli (value_after token "--checked=") with
        | Ok cli -> go cli acc rest
        | Error message -> Error (1, message))
    | opt :: value :: rest when List.mem opt value_options ->
        go cli (value :: opt :: acc) rest
    | arg :: rest -> go cli (arg :: acc) rest
  in
  go empty_cli [] args

let consume ~tool ~value_options args =
  match extract ~value_options args with
  | Ok pair -> Ok pair
  | Error (code, message) ->
      prerr_endline (Printf.sprintf "%s: %s" tool message);
      Error code

(* Kept in step with [Backend_config.public_profile_value_options]. *)
let public_profile_values =
  [ "--source"; "--out"; "--compact-out"; "--map"; "--fingerprint";
    "--blueprint" ]

let consume_compile ~tool ~legacy_values args =
  let union = legacy_values @ public_profile_values in
  let selected =
    if flag_position_mem "--source" ~value_options:union args then
      public_profile_values
    else legacy_values
  in
  consume ~tool ~value_options:("-O" :: selected) args

let warning_lines policy =
  List.map
    (fun (klass, origin) ->
      Printf.sprintf "warning: check class %s is off (%s)" (name klass)
        (origin_text origin))
    policy.suppressed

let report policy = List.iter prerr_endline (warning_lines policy)

let unchecked_names policy = List.map (fun (klass, _) -> name klass) policy.suppressed

let annotate_json json policy =
  match unchecked_names policy with
  | [] -> json
  | names -> (
      let field =
        "\"unchecked\":["
        ^ String.concat "," (List.map (fun n -> "\"" ^ n ^ "\"") names)
        ^ "]"
      in
      match String.rindex_opt json '}' with
      | None -> json
      | Some brace ->
          let rec rend j =
            if
              j > 0
              && (json.[j - 1] = ' ' || json.[j - 1] = '\t'
                 || json.[j - 1] = '\n' || json.[j - 1] = '\r')
            then rend (j - 1)
            else j
          in
          let body_end = rend brace in
          let needs_comma =
            body_end > 0
            && json.[body_end - 1] <> '{'
            && json.[body_end - 1] <> '['
          in
          let insert = (if needs_comma then "," else "") ^ field in
          String.sub json 0 body_end
          ^ insert
          ^ String.sub json body_end (String.length json - body_end))

let refusal ~route policy =
  match policy.suppressed with
  | [] -> None
  | items ->
      let detail =
        items
        |> List.map (fun (klass, origin) ->
               Printf.sprintf "%s (%s)" (name klass) (origin_text origin))
        |> String.concat ", "
      in
      Some
        (Printf.sprintf "route %s refuses unchecked check classes: %s" route
           detail)

let suppressed_classes policy =
  List.filter_map
    (fun k ->
      if List.exists (fun (klass, _) -> klass = k) policy.suppressed then
        Some k
      else None)
    all

let refusal_for ~route honoured policy =
  match
    List.filter
      (fun (klass, _) -> not (List.exists (( = ) klass) honoured))
      policy.suppressed
  with
  | [] -> None
  | items ->
      let detail =
        items
        |> List.map (fun (klass, origin) ->
               Printf.sprintf "%s (%s)" (name klass) (origin_text origin))
        |> String.concat ", "
      in
      Some
        (Printf.sprintf "route %s refuses unchecked check classes: %s" route
           detail)
