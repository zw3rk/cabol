type error = { code : string; detail : string }
type runtime = { node_major : int; compact_runtime : string; compact_js : string;
                 midnight_js : string; wallet_facade : string; proof_server : string }
type profile = { name : string; network_id : string; ir_minor : int; ir_major : int;
                 zkir_version : string; ledger_version : string;
                 tool_path : string option; tool_sha256 : string option;
                 serializer_revision : string; runtime : runtime; tool_seconds : int }
type overrides = { tool_path : string option; tool_sha256 : string option;
                   serializer_revision : string option; ir_minor : int option;
                   zkir_version : string option; ledger_version : string option;
                   ir_major : int option }
type installed_tools = { zkir_path : string; zkir_sha256 : string }
type resolved = { profile : profile; executable : string; sha256 : string }
type tool_identity = { path : string; version : string; sha256 : string }
type status = Exited of int | Signaled of int | Timed_out | Output_limit | Interrupted of int
type output_identity = { bytes : int; sha256 : string }
type process_result = { status : status; stdout : output_identity;
                        stderr : output_identity; elapsed_seconds : float; diagnostic : string }
let serializer_revision = "b3551952593f44e82308ca4802bfb849453ea199"
let empty_overrides = { tool_path=None; tool_sha256=None; serializer_revision=None; ir_minor=None; zkir_version=None; ledger_version=None; ir_major=None }
exception Invalid of error
let fail code detail = raise (Invalid {code;detail})
let guard f = try Ok (f ()) with
  | Invalid e -> Error e
  | Sys_error _ | Unix.Unix_error _ -> Error {code="tool-unavailable";detail="Cannot access the configured tool or file"}
  | Yojson.Json_error _ -> Error {code="profile-invalid";detail="Invalid JSON"}
let object_ = function
  | `Assoc fields ->
    let names = List.map fst fields in
    if List.length (List.sort_uniq String.compare names) <> List.length names then fail "profile-invalid" "Duplicate JSON field";
    fields
  | _ -> fail "profile-invalid" "Expected object"
let field name json = match List.assoc_opt name (object_ json) with
  | Some v -> v | None -> fail "profile-invalid" ("Missing " ^ name)
let string = function `String s when s <> "" -> s | _ -> fail "profile-invalid" "Expected nonempty string"
let int = function `Int n -> n | _ -> fail "profile-invalid" "Expected integer"
let optional_string = function `Null -> None | x -> Some (string x)
let is_digest s = String.length s = 64 && String.for_all (function '0'..'9'|'a'..'f' -> true | _ -> false) s
let check_digest s = if not (is_digest s) then fail "configuration-invalid" "Expected lowercase SHA-256 digest"
let check_path s = if s = "" || Filename.is_relative s || String.contains s '\000' then fail "configuration-invalid" "Tool path must be absolute"
let v8_runtime = {node_major=24;compact_runtime="0.16.0";compact_js="2.5.0";midnight_js="4.0.4";wallet_facade="3.0.0";proof_server="8.0.3"}
let v9_runtime = {node_major=24;compact_runtime="0.21.0";compact_js="3.0.0";midnight_js="5.0.0";wallet_facade="2.0.0";proof_server="9.0.0"}
let ledger_version_of_runtime runtime =
  if runtime.proof_server = "9.0.0" then "9.1.0.1" else "8.0.3"
let ir_major_of_zkir_version v =
  match Official_external_contract.era_of_zkir_version v with
  | Some Official_external_contract.V3_ledger9 -> 3
  | _ -> 2
(* WP2: explicit version allowlist gating. Defaults preserve ledger-v8 + zkir 2.1.0.
   v3/v9 values require both flag/env selection AND a matching v9 profile fixture. *)
let supported_zkir_versions = Official_external_contract.supported_zkir_versions
let supported_ledger_versions = Official_external_contract.supported_ledger_versions
let check_requested_versions ~zkir_version ~ledger_version =
  match Official_external_contract.check_compatible ~zkir_version ~ledger_version with
  | Ok era -> era
  | Error detail -> fail "profile-incompatible" detail
let profile_of_json json = guard (fun () ->
    if string(field "format" json) <> "cabol-midnight-profile" || int(field "version" json) <> 1 then fail "profile-invalid" "Unsupported profile format/version";
    let network_id = string(field "networkId" json) in
    if not (List.mem network_id ["preprod";"devnet"]) then fail "profile-incompatible" "Network has no supported product tool profile";
    let ir_minor = int(field "irMinor" json) in
    let ir_major = match List.assoc_opt "irMajor" (object_ json) with
      | None -> None | Some (`Int n) -> Some n | Some _ -> fail "profile-invalid" "Expected integer" in
    let serializer = field "serializer" json in
    let ser_major = int(field "major" serializer) in
    let ser_minor = int(field "minor" serializer) in
    let ser_format = string(field "format" serializer) in
    if string(field "kind" serializer) <> "cabol-ocaml" then fail "profile-incompatible" "Serializer and tool IR versions are incompatible";
    let expect_major = match ir_major with
      | Some 3 -> 3 | Some 2 -> 2 | Some _ -> fail "profile-incompatible" "Unsupported IR major (want 2 or 3)"
      | None -> ser_major in
    if ser_major <> expect_major then fail "profile-incompatible" "Serializer and tool IR versions are incompatible";
    if expect_major = 2 then begin
      if ser_format <> "ir-source-v2" || ser_major <> 2 || ser_minor <> ir_minor || ir_minor <> 0 then fail "profile-incompatible" "Serializer and tool IR versions are incompatible"
    end else begin
      if ser_format <> "ir-source-v3" || ser_major <> 3 || ser_minor <> ir_minor || not (List.mem ir_minor [0;1]) then fail "profile-incompatible" "Serializer and tool IR versions are incompatible"
    end;
    (match List.assoc_opt "revision" (object_ serializer) with
     | None -> ()
     | Some value when string value = serializer_revision -> ()
     | Some _ -> fail "serializer-pin-invalid" "Serializer revision contradicts the installed serializer");
    let zkir = field "zkir" json in
    let zkir_version = string(field "version" zkir) in
    if not (Official_external_contract.is_supported_zkir_version zkir_version) then fail "profile-incompatible" ("Unsupported ZKIR version " ^ zkir_version ^ "; supported set: 2.1.0 (default), 3.0/3.1 (explicit v3/v9 selection required)");
    let tool_path = optional_string(field "path" zkir) and tool_sha256 = optional_string(field "sha256" zkir) in
    Option.iter check_path tool_path; Option.iter check_digest tool_sha256;
    let r = field "runtime" json in
    let runtime = {node_major=int(field "nodeMajor" r); compact_runtime=string(field "compactRuntime" r); compact_js=string(field "compactJs" r); midnight_js=string(field "midnightJs" r); wallet_facade=string(field "walletFacade" r); proof_server=string(field "proofServer" r)} in
    let v8_ok = runtime = v8_runtime in
    let v9_ok = runtime = v9_runtime in
    if not (v8_ok || v9_ok) then fail "profile-incompatible" "Runtime pins do not match the supported compatibility set (ledger-v8 8.0.3 set or ledger-v9 9.0.0 set)";
    let ledger_version = match List.assoc_opt "ledgerVersion" (object_ json) with
      | None -> ledger_version_of_runtime runtime
      | Some (`String v) ->
          if not (Official_external_contract.is_supported_ledger_version v) then fail "profile-incompatible" ("Unsupported ledger version " ^ v ^ "; supported set: 8.0.3/8.1.x (default), 9.1.0.x (explicit v3/v9 selection required)");
          v
      | Some _ -> fail "profile-invalid" "Expected nonempty string" in
    (* Cross-era consistency is fail-closed with an actionable message. *)
    ignore (check_requested_versions ~zkir_version ~ledger_version);
    let profile_major = ir_major_of_zkir_version zkir_version in
    if profile_major <> expect_major then fail "profile-incompatible" "ZKIR version era contradicts the serializer IR major (pair zkir 2.x with ir-source-v2 and zkir 3.x with ir-source-v3)";
    if v9_ok && profile_major <> 3 then fail "profile-incompatible" "ledger-v9 runtime requires zkir 3.x (explicit v3/v9 selection required)";
    if v8_ok && profile_major <> 2 then fail "profile-incompatible" "ledger-v8 runtime requires zkir 2.x (pair ledger 8.x with zkir 2.x)";
    let tool_seconds = int(field "toolSeconds" (field "timeouts" json)) in
    if tool_seconds < 1 || tool_seconds > 86400 then fail "profile-invalid" "Tool deadline is outside 1..86400 seconds";
    {name=string(field "name" json);network_id;ir_minor;ir_major=expect_major;zkir_version;ledger_version;tool_path;tool_sha256;serializer_revision;runtime;tool_seconds})
let choose xs = List.find_map Fun.id xs
let normalize_opt = Option.map String.trim
let resolve ?(cli=empty_overrides) ?(environment=empty_overrides) ?installed (profile:profile) = guard (fun () ->
    let required code detail = function Some s -> s | None -> fail code detail in
    let executable = choose [cli.tool_path;profile.tool_path;environment.tool_path;Option.map (fun i->i.zkir_path) installed] |> required "tool-pin-missing" "Install midnight-tools or configure a pinned ZKIR tool" in
    let sha256 = choose [cli.tool_sha256;profile.tool_sha256;environment.tool_sha256;Option.map (fun i->i.zkir_sha256) installed] |> required "tool-pin-missing" "ZKIR binary digest is required" in
    check_path executable; check_digest sha256;
    (* Revision and minor belong to the profile. Overrides may confirm them but
       cannot silently construct an untested compatibility set. *)
    let revision = choose [cli.serializer_revision;environment.serializer_revision] in
    Option.iter (fun r -> if r <> profile.serializer_revision then fail "serializer-pin-invalid" "Serializer revision contradicts the selected profile") revision;
    let minor = choose [cli.ir_minor;environment.ir_minor] in
    Option.iter (fun m -> if m <> profile.ir_minor then fail "profile-incompatible" "IR minor contradicts the selected profile") minor;
    (* WP2: explicit --zkir-version/--ledger-version/--ir-major gating.
       Overrides may confirm the profile era but cannot silently cross eras. *)
    let req_zkir = choose [normalize_opt cli.zkir_version; normalize_opt environment.zkir_version] in
    let req_ledger = choose [normalize_opt cli.ledger_version; normalize_opt environment.ledger_version] in
    let req_major = choose [cli.ir_major; environment.ir_major] in
    (* Mixed CLI+env conflicts fail closed here with the shared diagnostic
       before any comparison against profile fields. *)
    (match Official_external_contract.resolve_version_selection ?zkir_version:req_zkir ?ledger_version:req_ledger ?ir_major:req_major () with
    | Ok _ -> ()
    | Error detail -> fail "profile-incompatible" detail);
    Option.iter (fun v ->
      if not (Official_external_contract.is_supported_zkir_version v) then fail "profile-incompatible" ("Unsupported ZKIR version " ^ v ^ "; supported set: " ^ String.concat ", " Official_external_contract.supported_zkir_versions ^ " (default " ^ Official_external_contract.default_zkir_version ^ ")")) req_zkir;
    Option.iter (fun v ->
      if not (Official_external_contract.is_supported_ledger_version v) then fail "profile-incompatible" ("Unsupported ledger version " ^ v ^ "; supported set: " ^ String.concat ", " Official_external_contract.supported_ledger_versions ^ " (default " ^ Official_external_contract.default_ledger_version ^ ")")) req_ledger;
    Option.iter (fun m -> if m <> 2 && m <> 3 then fail "profile-incompatible" "Unsupported IR major (want 2 or 3)") req_major;
    let eff_zkir = Option.value req_zkir ~default:profile.zkir_version in
    let eff_ledger = Option.value req_ledger ~default:profile.ledger_version in
    let eff_major = Option.value req_major ~default:profile.ir_major in
    ignore (check_requested_versions ~zkir_version:eff_zkir ~ledger_version:eff_ledger);
    (* Short/long spellings of one release compare equal, so `--zkir-version
       3.1` is accepted against a fixture pinning `"3.1.0"` (and likewise
       `2.0`/`2.0.0`, `3.0`/`3.0.0`, `9.1.0`/`9.1.0.1`). *)
    if Official_external_contract.canonical_zkir_version eff_zkir <> Official_external_contract.canonical_zkir_version profile.zkir_version then fail "profile-incompatible" ("Requested ZKIR version " ^ eff_zkir ^ " contradicts the selected profile (" ^ profile.zkir_version ^ "); select a matching v9/v3 profile fixture for explicit v3/v9 use");
    if Official_external_contract.canonical_ledger_version eff_ledger <> Official_external_contract.canonical_ledger_version profile.ledger_version then fail "profile-incompatible" ("Requested ledger version " ^ eff_ledger ^ " contradicts the selected profile (" ^ profile.ledger_version ^ "); select a matching v9/v3 profile fixture for explicit v3/v9 use");
    if eff_major <> profile.ir_major then fail "profile-incompatible" "Requested IR major contradicts the selected profile";
    {profile;executable;sha256})
let parse_int_opt name = function None -> None | Some s -> (match int_of_string_opt (String.trim s) with Some n -> Some n | None -> fail "configuration-invalid" ("Invalid " ^ name ^ " override"))
let nonblank = function None -> None | Some s -> let t = String.trim s in if t = "" then None else Some t
let environment_overrides ?(getenv = Sys.getenv_opt) () = guard (fun () ->
    let get suffix = getenv ("CABOL_MIDNIGHT_" ^ suffix) in
    let get2 a b = match get a with Some _ as v -> v | None -> get b in
    let ir_minor = parse_int_opt "IR minor" (get "IR_MINOR") in
    let from_zkir_version () =
      match get "ZKIR_VERSION" with
      | None -> None
      | Some v when String.trim v = "" -> None
      | Some v -> (match Official_external_contract.era_of_zkir_version v with
        | Some Official_external_contract.V3_ledger9 -> Some 3
        | Some Official_external_contract.V2_ledger8 -> Some 2
        | None -> None) in
    let ir_major = match get2 "IR_MAJOR" "IR_MAJOR_VERSION" with
      | None -> from_zkir_version ()
      | Some s when String.trim s = "" -> from_zkir_version ()
      | Some s -> parse_int_opt "IR major" (Some s) in
    let zkir_version = nonblank (get2 "ZKIR_VERSION" "ZKIR_VERSION_OVERRIDE") in
    let ledger_version = nonblank (get2 "LEDGER_VERSION" "LEDGER_VERSION_OVERRIDE") in
    (* The same single authority as every other route: unknown versions,
       ZKIR/IR_MAJOR conflicts, and cross-era mixes fail closed here with
       the shared diagnostic instead of silently picking one side. *)
    let () =
      match
        Official_external_contract.resolve_version_selection
          ?zkir_version
          ?ledger_version
          ?ir_major
          ()
      with
      | Ok _ -> ()
      | Error detail -> fail "configuration-invalid" detail
    in
    (* The env combination was validated above but is never synthesized:
       an unset CABOL_MIDNIGHT_ZKIR_VERSION stays None (even with
       IR_MAJOR=3) so resolve() falls back to the selected profile's own
       pin instead of a hardcoded default that contradicts a 3.1.0
       profile. Present values are canonicalized (3.1 = 3.1.0). *)
    let zkir_version =
      Option.map Official_external_contract.canonical_zkir_version zkir_version
    in
    let ledger_version =
      Option.map Official_external_contract.canonical_ledger_version
        ledger_version
    in
    {tool_path=get "ZKIR";tool_sha256=get "ZKIR_SHA256";serializer_revision=get "SERIALIZER_REVISION";ir_minor;zkir_version;ledger_version;ir_major})
let installed_tools_of_json json = guard(fun () ->
    if string(field "format" json) <> "cabol-midnight-installed-tools" || int(field "version" json) <> 1 then fail "profile-invalid" "Unsupported installed tools metadata";
    let zkir_path = string(field "path" json) and zkir_sha256 = string(field "sha256" json) in
    check_path zkir_path; check_digest zkir_sha256; {zkir_path;zkir_sha256})
let file_sha256 path = guard(fun () ->
    if (Unix.stat path).Unix.st_kind <> Unix.S_REG then fail "tool-unavailable" "Expected a regular file";
    let ch = open_in_bin path in
    Fun.protect ~finally:(fun () -> close_in_noerr ch) (fun () ->
        let buf = Bytes.create 65536 in
        let rec loop ctx = let count = input ch buf 0 (Bytes.length buf) in
          if count=0 then Digestif.SHA256.(to_hex (get ctx)) else loop (Digestif.SHA256.feed_bytes ctx ~off:0 ~len:count buf) in
        loop Digestif.SHA256.empty))
let unwrap = function Ok x -> x | Error e -> raise(Invalid e)

(* Raw stdout is private transport for version probes and the JSON bridge.
   Normal tool execution exposes only identities and fixed diagnostics, so
   failures cannot echo seed, witness or token values from argv/environment. *)
let execute ?(on_diagnostic=fun _ -> ()) ?(stdin="") ?environment ~timeout_seconds ~executable ~args () = guard(fun () ->
    if not (Float.is_finite timeout_seconds) || timeout_seconds <= 0. || timeout_seconds > 86400. then fail "configuration-invalid" "Tool timeout must be in (0,86400]";
    check_path executable;
    if String.length stdin > 16*1024*1024 then fail "configuration-invalid" "Tool input exceeds 16 MiB";
    Option.iter (Array.iter (fun s -> if String.contains s '\000' || not (String.contains s '=') then fail "configuration-invalid" "Invalid environment entry")) environment;
    if List.exists (fun s -> String.contains s '\000') args then fail "configuration-invalid" "Invalid tool argument";
    if (Unix.stat executable).Unix.st_kind <> Unix.S_REG then fail "tool-unavailable" "Tool is not a regular executable";
    Unix.access executable [Unix.X_OK];
    let out_r,out_w = Unix.pipe ~cloexec:true () in
    let err_r,err_w = Unix.pipe ~cloexec:true () in
    let in_r,in_w = Unix.pipe ~cloexec:true () in
    let close fd = try Unix.close fd with Unix.Unix_error _ -> () in
    let start = Unix.gettimeofday () in
    let pid = try Unix.fork () with exn -> List.iter close [out_r;out_w;err_r;err_w;in_r;in_w]; raise exn in
    if pid=0 then (try
                     ignore(Unix.setsid ());
                     Unix.dup2 in_r Unix.stdin; Unix.dup2 out_w Unix.stdout; Unix.dup2 err_w Unix.stderr;
                     List.iter close [out_r;out_w;err_r;err_w;in_r;in_w];
                     Unix.execve executable (Array.of_list (executable::args)) (Option.value environment ~default:(Unix.environment ()))
                   with _ -> Unix._exit 127);
    List.iter close [out_w;err_w;in_r];
    let input_open = ref true in
    let close_input () = if !input_open then (input_open:=false; close in_w) in
    let child_status = ref None and interrupt = ref None in
    let handlers = List.map (fun s -> s, Sys.signal s (Sys.Signal_handle(fun n -> interrupt:=Some n))) [Sys.sigint;Sys.sigterm] in
    let sigpipe = Sys.signal Sys.sigpipe Sys.Signal_ignore in
    let progress message = try on_diagnostic message with _ -> () in
    progress "Tool started";
    let cleaned = ref false in
    let rec reap () =
      try let _,s=Unix.waitpid [] pid in child_status:=Some s
      with Unix.Unix_error(Unix.EINTR,_,_)->reap ()
         | Unix.Unix_error(Unix.ECHILD,_,_)->() in
    let terminate () = if not !cleaned then (
        cleaned:=true;
        (try Unix.kill (-pid) Sys.sigkill with Unix.Unix_error _ -> ());
        if !child_status=None then (try Unix.kill pid Sys.sigkill with Unix.Unix_error _ -> ());
        if !child_status=None then reap ()) in
    Fun.protect ~finally:(fun () -> terminate (); close_input (); List.iter close [out_r;err_r]; ignore(Sys.signal Sys.sigpipe sigpipe); List.iter (fun (s,h)->ignore(Sys.signal s h)) handlers) (fun () ->
        Unix.set_nonblock out_r; Unix.set_nonblock err_r; Unix.set_nonblock in_w;
        let input_position = ref 0 in
        if stdin="" then close_input ();
        let out = Buffer.create 256 and err = Buffer.create 256 in
        let open_fds = ref [out_r;err_r] and forced = ref None in
        let buf = Bytes.create 8192 and cap = 1024*1024 in
        let last_progress = ref start in
        let rec loop () =
          if !child_status=None then (try let p,s = Unix.waitpid [Unix.WNOHANG] pid in if p<>0 then child_status:=Some s with Unix.Unix_error(Unix.EINTR,_,_)->());
          if !interrupt<>None then forced:=Option.map(fun s->Interrupted s) !interrupt
          else if Unix.gettimeofday() -. start >= timeout_seconds then forced:=Some Timed_out;
          if !forced=None && (!child_status=None || !open_fds<>[]) then (
            let readable,writable = try
                let r,w,_=Unix.select !open_fds (if !input_open then [in_w] else []) [] 0.02 in r,w
              with Unix.Unix_error(Unix.EINTR,_,_)->[],[] in
            if writable<>[] then (try
                                    let n = Unix.write_substring in_w stdin !input_position (min 8192 (String.length stdin - !input_position)) in
                                    input_position:= !input_position+n;
                                    if !input_position=String.length stdin then close_input ()
                                  with Unix.Unix_error(Unix.EPIPE,_,_)->close_input ()
                                     | Unix.Unix_error((Unix.EAGAIN|Unix.EWOULDBLOCK|Unix.EINTR),_,_)->());
            List.iter (fun fd -> try
                          let n=Unix.read fd buf 0 (Bytes.length buf) in
                          if n=0 then open_fds:=List.filter ((<>) fd) !open_fds
                          else let target=if fd=out_r then out else err in
                            if Buffer.length target+n > cap then forced:=Some Output_limit
                            else Buffer.add_subbytes target buf 0 n
                        with Unix.Unix_error((Unix.EAGAIN|Unix.EWOULDBLOCK|Unix.EINTR),_,_)->()) readable;
            let now = Unix.gettimeofday() in
            if now -. !last_progress >= 1. then (
              last_progress:=now;
              progress (Printf.sprintf "Tool running: %d stdout bytes, %d stderr bytes" (Buffer.length out) (Buffer.length err)));
            (* A tool may leave children holding the pipes. Clean the group as soon as
               its leader exits; still drain already buffered data. *)
            if !child_status<>None then (try Unix.kill (-pid) Sys.sigkill with Unix.Unix_error _ -> ());
            loop ())
        in loop (); terminate ();
        let status = match !forced,!child_status with Some s,_->s | _,Some(Unix.WEXITED n)->Exited n | _,Some(Unix.WSIGNALED n|Unix.WSTOPPED n)->Signaled n | _->Exited 127 in
        let identity b = let text=Buffer.contents b in {bytes=String.length text;sha256=Digestif.SHA256.(to_hex(digest_string text))} in
        let diagnostic = match status with Exited 0 -> "Tool completed" | Exited _->"Tool exited unsuccessfully" | Timed_out->"Tool deadline exceeded" | Signaled _|Interrupted _->"Tool interrupted" | Output_limit->"Tool output limit exceeded" in
        progress diagnostic;
        ({status;stdout=identity out;stderr=identity err;elapsed_seconds=Unix.gettimeofday()-.start;diagnostic},Buffer.contents out)))
let run_capture ?on_diagnostic ?stdin ?environment ~timeout_seconds ~executable ~args () =
  execute ?on_diagnostic ?stdin ?environment ~timeout_seconds ~executable ~args ()
let run ?on_diagnostic ?stdin ?environment ~timeout_seconds ~executable ~args () =
  run_capture ?on_diagnostic ?stdin ?environment ~timeout_seconds ~executable ~args () |> Result.map fst
let validate_tool (r:resolved) = guard(fun () ->
    if unwrap(file_sha256 r.executable) <> r.sha256 then fail "tool-digest-mismatch" "ZKIR binary does not match its pinned digest";
    let result,stdout = unwrap(execute ~timeout_seconds:5. ~executable:r.executable ~args:["--version"] ()) in
    if result.status <> Exited 0 then fail "tool-version-unavailable" "ZKIR version probe failed";
    if String.trim stdout <> "midnight-zkir " ^ r.profile.zkir_version then fail "tool-version-mismatch" "ZKIR version does not match the profile";
    {path=r.executable;version=r.profile.zkir_version;sha256=r.sha256})
let run_zkir ?on_diagnostic r ~args () = match validate_tool r with
  | Error e -> Error e
  | Ok _ -> run ?on_diagnostic ~timeout_seconds:(float_of_int r.profile.tool_seconds) ~executable:r.executable ~args ()
