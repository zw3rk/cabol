(** LSP Debug Logger *)

let debug_enabled = ref true

let log_file = ref None

let init_log_file () =
  try
    let home = Sys.getenv "HOME" in
    let log_path = Filename.concat home ".cabol-lsp.log" in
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