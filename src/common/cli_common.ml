(** Shared uniform-CLI argument normalization (see [Cli_common.mli]). *)

type partition = {
  positionals : string list;
  options : (string * string option) list;
  trailing : string list;
  saw_dashdash : bool;
}

let partition ~value_options args =
  let short_value_options =
    List.filter (fun v -> String.length v = 2 && v.[0] = '-') value_options
  in
  let attached_short token =
    List.find_map
      (fun v ->
        if
          String.length token > 2
          && String.sub token 0 2 = v
        then
          Some (v, String.sub token 2 (String.length token - 2))
        else None)
      short_value_options
  in
  let eq_form token =
    match String.index_opt token '=' with
    | Some i when i > 0 ->
        let name = String.sub token 0 i in
        Some (name, String.sub token (i + 1) (String.length token - i - 1))
    | _ -> None
  in
  let rec go positionals options = function
    | [] ->
        Ok
          {
            positionals = List.rev positionals;
            options = List.rev options;
            trailing = [];
            saw_dashdash = false;
          }
    | "--" :: rest ->
        Ok
          {
            positionals = List.rev positionals;
            options = List.rev options;
            trailing = rest;
            saw_dashdash = true;
          }
    | token :: rest when List.mem token value_options -> (
        match rest with
        | [] -> Error (Printf.sprintf "option %s requires a value" token)
        | value :: rest' -> go positionals ((token, Some value) :: options) rest')
    | token :: rest when String.length token > 2 && token.[0] = '-' && token.[1] = '-' -> (
        match eq_form token with
        | Some (name, value) ->
            go positionals ((name, Some value) :: options) rest
        | None -> go positionals ((token, None) :: options) rest)
    | token :: rest -> (
        match attached_short token with
        | Some (name, value) ->
            go positionals ((name, Some value) :: options) rest
        | None ->
            if String.length token > 1 && token.[0] = '-' then
              go positionals ((token, None) :: options) rest
            else go (token :: positionals) options rest)
  in
  go [] [] args

let opt_values name p =
  List.filter_map
    (fun (n, v) -> if String.equal n name then v else None)
    p.options

let opt_present name p =
  List.exists (fun (n, _) -> String.equal n name) p.options

let last_opt name p =
  match List.rev (opt_values name p) with
  | [] -> None
  | v :: _ -> Some v

let single_file p =
  match p.positionals with
  | [ f ] -> Ok f
  | [] -> Error "missing FILE"
  | _ -> Error "more than one input file"

let level_of_options options =
  let fold acc (name, value) =
    match acc with
    | Error _ -> acc
    | Ok current -> (
        match (name, value) with
        | "-O", Some s -> (
            try Ok (Some (Optimization_level.of_string s))
            with Failure msg -> Error msg)
        | "-O0", _ -> Ok (Some Optimization_level.O0)
        | "-O1", _ -> Ok (Some Optimization_level.O1)
        | "-O2", _ -> Ok (Some Optimization_level.O2)
        | "-O3", _ -> Ok (Some Optimization_level.O3)
        | "--no-optimize", _ -> Ok (Some Optimization_level.O0)
        | _ -> Ok current)
  in
  List.fold_left fold (Ok None) options

let normalize_command = function
  | "eval" -> "run"
  | c -> c

let version_banner ~tool ~version ~language_id =
  Printf.sprintf "%s %s (language_id=%s)" tool version language_id
