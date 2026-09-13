(** LSP Debug Logger.

    M17: logging used to be always-on with an unbounded [$HOME/.cabol-lsp.log]
    and the advertised CABOL_LSP_LOG knob was read by no code. The knob is
    now wired: logging is OFF unless CABOL_LSP_LOG is one of
    {i debug, 1, true}, and an oversized log is rotated to
    [.cabol-lsp.log.1] before appending (single-generation rotation). *)

let max_log_bytes = 5 * 1024 * 1024

let debug_enabled = ref false

let log_file = ref None

(** The advertised knob values that turn debug logging on. Exposed as a
    pure function so tests can pin the mapping without mutating the
    process environment. *)
let parse_knob = function
  | Some ("debug" | "1" | "true") -> true
  | _ -> false

let init_log_file ?knob () =
  let knob = match knob with Some k -> Some k | None -> Sys.getenv_opt "CABOL_LSP_LOG" in
  debug_enabled := parse_knob knob;
  if !debug_enabled then
    try
      let home = Sys.getenv "HOME" in
      let log_path = Filename.concat home ".cabol-lsp.log" in
      let rotate_if_large path =
        match Unix.stat path with
        | st when st.Unix.st_size > max_log_bytes ->
            (try Sys.rename path (path ^ ".1") with Sys_error _ -> ())
        | _ -> ()
      in
      (try rotate_if_large log_path with _ -> ());
      let oc = open_out_gen [Open_creat; Open_append; Open_text] 0o644 log_path in
      log_file := Some oc;
      let tm = Unix.localtime (Unix.time ()) in
      output_string oc (Printf.sprintf "\n=== CABOL LSP Started at %04d-%02d-%02d %02d:%02d:%02d ===\n" 
        (tm.tm_year + 1900) (tm.tm_mon + 1) tm.tm_mday
        tm.tm_hour tm.tm_min tm.tm_sec);
      flush oc
    with _ -> ()

let log msg =
  if !debug_enabled then begin
    let tm = Unix.localtime (Unix.time ()) in
    let timestamp = Printf.sprintf "%02d:%02d:%02d" tm.tm_hour tm.tm_min tm.tm_sec in
    let formatted = Printf.sprintf "[%s] %s\n" timestamp msg in
    
    (* Log to file if available *)
    (match !log_file with
    | Some oc -> 
        output_string oc formatted;
        flush oc
    | None -> ());
    
    (* Also log to stderr for VSCode output panel *)
    prerr_string formatted;
    flush stderr
  end

let log_request method_name params =
  log (Printf.sprintf "REQUEST: %s - %s" method_name 
    (Yojson.Safe.to_string params))

let log_response method_name result =
  log (Printf.sprintf "RESPONSE: %s - %s" method_name 
    (match result with
     | Some json -> Yojson.Safe.to_string json
     | None -> "null"))

let log_notification method_name params =
  log (Printf.sprintf "NOTIFICATION: %s - %s" method_name 
    (Yojson.Safe.to_string params))

let log_error msg =
  log (Printf.sprintf "ERROR: %s" msg)

let close_log () =
  match !log_file with
  | Some oc -> close_out oc; log_file := None
  | None -> ()