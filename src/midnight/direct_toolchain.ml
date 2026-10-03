type error = { code : string; detail : string }
type runtime = { node_major : int; compact_runtime : string; compact_js : string;
                 midnight_js : string; wallet_facade : string; proof_server : string }
type profile = { name : string; network_id : string; ir_minor : int;
                 zkir_version : string; tool_path : string option; tool_sha256 : string option;
                 serializer_revision : string; runtime : runtime; tool_seconds : int }
type overrides = { tool_path : string option; tool_sha256 : string option;
                   serializer_revision : string option; ir_minor : int option }
type installed_tools = { zkir_path : string; zkir_sha256 : string }
type resolved = { profile : profile; executable : string; sha256 : string }
type tool_identity = { path : string; version : string; sha256 : string }
type status = Exited of int | Signaled of int | Timed_out | Output_limit | Interrupted of int
type output_identity = { bytes : int; sha256 : string }
type process_result = { status : status; stdout : output_identity;
                        stderr : output_identity; elapsed_seconds : float; diagnostic : string }
let serializer_revision = "b3551952593f44e82308ca4802bfb849453ea199"
let empty_overrides = { tool_path=None; tool_sha256=None; serializer_revision=None; ir_minor=None }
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
let profile_of_json json = guard (fun () ->
    if string(field "format" json) <> "cabol-midnight-profile" || int(field "version" json) <> 1 then fail "profile-invalid" "Unsupported profile format/version";
    let network_id = string(field "networkId" json) in
    if not (List.mem network_id ["preprod";"devnet"]) then fail "profile-incompatible" "Network has no supported product tool profile";
    let ir_minor = int(field "irMinor" json) in
    let serializer = field "serializer" json in
    if string(field "kind" serializer) <> "cabol-ocaml" || string(field "format" serializer) <> "ir-source-v2" || int(field "major" serializer) <> 2 || int(field "minor" serializer) <> ir_minor || ir_minor <> 0 then fail "profile-incompatible" "Serializer and tool IR versions are incompatible";
    (match List.assoc_opt "revision" (object_ serializer) with
     | None -> ()
     | Some value when string value = serializer_revision -> ()
     | Some _ -> fail "serializer-pin-invalid" "Serializer revision contradicts the installed serializer");
    let zkir = field "zkir" json in
    let zkir_version = string(field "version" zkir) in
    if zkir_version <> "2.1.0" then fail "profile-incompatible" "Unsupported ZKIR version";
    let tool_path = optional_string(field "path" zkir) and tool_sha256 = optional_string(field "sha256" zkir) in
    Option.iter check_path tool_path; Option.iter check_digest tool_sha256;
    let r = field "runtime" json in
    let runtime = {node_major=int(field "nodeMajor" r); compact_runtime=string(field "compactRuntime" r); compact_js=string(field "compactJs" r); midnight_js=string(field "midnightJs" r); wallet_facade=string(field "walletFacade" r); proof_server=string(field "proofServer" r)} in
    if runtime <> {node_major=24;compact_runtime="0.16.0";compact_js="2.5.0";midnight_js="4.0.4";wallet_facade="3.0.0";proof_server="8.0.3"} then fail "profile-incompatible" "Runtime pins do not match the supported compatibility set";
    let tool_seconds = int(field "toolSeconds" (field "timeouts" json)) in
    if tool_seconds < 1 || tool_seconds > 86400 then fail "profile-invalid" "Tool deadline is outside 1..86400 seconds";
    {name=string(field "name" json);network_id;ir_minor;zkir_version;tool_path;tool_sha256;serializer_revision;runtime;tool_seconds})
let choose xs = List.find_map Fun.id xs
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
    {profile;executable;sha256})
let environment_overrides () = guard (fun () ->
    let get suffix = Sys.getenv_opt ("CABOL_MIDNIGHT_" ^ suffix) in
    let ir_minor = match get "IR_MINOR" with None -> None | Some s -> (match int_of_string_opt s with Some n -> Some n | None -> fail "configuration-invalid" "Invalid IR minor override") in
    {tool_path=get "ZKIR";tool_sha256=get "ZKIR_SHA256";serializer_revision=get "SERIALIZER_REVISION";ir_minor})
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

(* Private raw output is used only for the version probe. Public execution
   exposes identities and fixed diagnostics, so tool failures cannot echo seed,
   witness or token values inherited from environment or command arguments. *)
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
