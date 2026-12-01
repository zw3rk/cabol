type selected = { state_directory : string; profile_path : string;
                  profile_json : Yojson.Safe.t;
                  tool_profile : Cabol_midnight.Direct_toolchain.profile }
let absolute path = if Filename.is_relative path then Filename.concat (Sys.getcwd ()) path else path
exception Invalid of string
exception Rejected of Midnight_product_bridge.error
let fail kind = raise (Invalid kind)
let guard action = try Ok (action ()) with
  | Rejected error -> Error error
  | Invalid kind -> Error (Midnight_product_bridge.error kind)
  | Sys_error _ | Unix.Unix_error _ -> Error (Midnight_product_bridge.error "ENVIRONMENT")
let unwrap = function Ok value -> value | Error error -> raise (Rejected error)
let object_ = function `Assoc xs -> xs | _ -> fail "INPUT"
let field key json = match List.assoc_opt key (object_ json) with
  | Some value -> value | None -> fail "INPUT"
let string = function `String s when s <> "" && not (String.contains s '\000') -> s | _ -> fail "INPUT"
let read_json kind path = match Midnight_product_json.read_file path with
  | Ok value -> value | Error _ -> fail kind
let exists path = try ignore (Unix.stat path); true with
  | Unix.Unix_error (Unix.ENOENT, _, _) -> false
let path s = ignore (string (`String s)); absolute s
let environment_path getenv key = Option.map path (getenv key)
let state_directory ?(getenv=Sys.getenv_opt) (common:Midnight_product_cli.common) = guard (fun () ->
  match common.state_directory with
  | Some s -> path s
  | None ->
      (match environment_path getenv "CABOL_MIDNIGHT_STATE_DIR" with
       | Some path -> path
       | None ->
           let root, suffix = match getenv "XDG_STATE_HOME" with
             | Some root -> root, "cabol/midnight"
             | None ->
                 (match getenv "HOME" with Some root -> root, ".local/state/cabol/midnight"
                  | None -> fail "ENVIRONMENT") in
           ignore (string (`String root));
           if Filename.is_relative root then fail "INPUT";
           Filename.concat root suffix))

let load ?(getenv=Sys.getenv_opt) (common:Midnight_product_cli.common) = guard (fun () ->
  let state_directory = unwrap (state_directory ~getenv common) in
  Option.iter (fun network -> if not (List.mem network ["devnet";"preprod"]) then fail "INPUT") common.network;
  let selected = match common.profile_path, common.network with
    | Some selected, _ -> path selected
    | None, Some network -> Filename.concat state_directory ("profiles/" ^ network ^ ".json")
    | None, None ->
        let active = Filename.concat state_directory "profiles/active.json" in
        if exists active then begin
          let selected = string (field "profilePath" (read_json "INPUT" active)) in
          if Filename.is_relative selected then fail "INPUT";
          selected
        end else
          let selected = match getenv "CABOL_MIDNIGHT_PROFILE" with
            | Some selected -> Some selected
            | None -> (match getenv "CABOL_MIDNIGHT_OFFICIAL_PROFILE" with
                | Some selected -> Some selected | None -> getenv "CABOL_MIDNIGHT_DEFAULT_PROFILE") in
          (match selected with Some selected -> path selected | None -> fail "ENVIRONMENT") in
  let profile_json = read_json "ENVIRONMENT" selected in
  let tool_profile = match Cabol_midnight.Direct_toolchain.profile_of_json profile_json with
    | Ok profile -> profile | Error _ -> fail "ENVIRONMENT" in
  Option.iter (fun network -> if network <> tool_profile.network_id then fail "INPUT") common.network;
  {state_directory;profile_path=selected;profile_json;tool_profile})

let digest value = Digestif.SHA256.(to_hex (digest_string value))
let is_digest s = String.length s = 64 && String.for_all (function '0'..'9'|'a'..'f' -> true | _ -> false) s
let checked_bundle ~state_directory ~network ~address ~package = guard (fun () ->
  if not (List.mem network ["devnet";"preprod"]) ||
     String.length address < 32 || String.length address > 256 ||
     not (String.for_all (function '0'..'9'|'a'..'f'|'A'..'F' -> true | _ -> false) address)
  then fail "INPUT";
  let key = digest (Yojson.Safe.to_string (`List [`String network;`String address])) in
  let registry_path = Filename.concat state_directory ("deployments/" ^ key ^ ".json") in
  let registry = if exists registry_path then begin
      let registry = read_json "PACKAGE" registry_path in
      if field "format" registry <> `String "cabol-midnight-deployment" ||
         field "version" registry <> `Int 1 || field "networkId" registry <> `String network ||
         field "contractAddress" registry <> `String address then fail "PACKAGE";
      let root = string (field "bundleRoot" registry) in
      let hash = string (field "packageDigest" registry) in
      if Filename.is_relative root || not (is_digest hash) then fail "PACKAGE";
      Some (root, hash)
    end else None in
  let root = match package, registry with
    | Some root, _ -> path root | None, Some (root, _) -> root | _ -> fail "PACKAGE" in
  let descriptor = match Cabol_midnight.Direct_package_check.check ~root with
    | Ok descriptor -> descriptor | Error _ -> fail "PACKAGE" in
  if field "networkId" (field "profile" (field "manifest" descriptor)) <> `String network
  then fail "PACKAGE";
  (match registry with Some (_, expected) when field "packageDigest" descriptor <> `String expected -> fail "PACKAGE" | _ -> ());
  descriptor)

let runner ?(getenv=Sys.getenv_opt) () = guard (fun () ->
  let selected = match getenv "CABOL_MIDNIGHT_RUNTIME_RUNNER" with
    | Some selected -> Some selected | None -> getenv "CABOL_MIDNIGHT_RUNTIME" in
  match selected with
  | Some selected when selected <> "" && not (Filename.is_relative selected) &&
      not (String.contains selected '\000') -> selected
  | _ -> fail "ENVIRONMENT")

let toolchain ?(getenv=Sys.getenv_opt) ?serializer_revision ?zkir_version ?ledger_version ?ir_major selected = guard (fun () ->
  (* WP2: explicit --zkir-version/--ledger-version allowlist gating.
     CLI args win over env; env wins over profile defaults. Unknown versions
     and cross-era mixes fail closed inside Direct_toolchain.resolve. The
     environment half comes from Direct_toolchain.environment_overrides, so
     it has a live production caller; the CLI half carries only the explicit
     flags (canonicalized). IR_MAJOR=3 alone never synthesizes a 3.0.0 pin:
     it matches a 3.1.0 v9 profile cleanly through the profile default. *)
  let environment =
    match Cabol_midnight.Direct_toolchain.environment_overrides ~getenv () with
    | Ok environment -> environment
    | Error _ -> fail "ENVIRONMENT" in
  let canonical_zkir =
    Option.map Cabol_midnight.Official_external_contract.canonical_zkir_version in
  let canonical_ledger =
    Option.map
      Cabol_midnight.Official_external_contract.canonical_ledger_version in
  let installed = match getenv "CABOL_MIDNIGHT_INSTALLED_TOOLS" with
    | None -> None
    | Some path ->
        (match Cabol_midnight.Direct_toolchain.installed_tools_of_json (read_json "ENVIRONMENT" path) with
         | Ok installed -> Some installed | Error _ -> fail "ENVIRONMENT") in
  let cli : Cabol_midnight.Direct_toolchain.overrides =
    {Cabol_midnight.Direct_toolchain.empty_overrides with
     serializer_revision;
     zkir_version=canonical_zkir zkir_version;
     ledger_version=canonical_ledger ledger_version;
     ir_major} in
  match Cabol_midnight.Direct_toolchain.resolve ~cli ~environment ?installed selected.tool_profile with
  | Ok resolved -> resolved | Error _ -> fail "ENVIRONMENT")
