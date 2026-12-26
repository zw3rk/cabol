(** Standard stdio DAP server for [cabol-dap] (see [.mli]). *)

module U = Cabol_uplc.Uplc_ast
module ER = Cabol_backend.Eval_reference

let thread_id = 1
let locals_ref_base = 10_000
let budget_ref_base = 20_000

type session = {
  engine : Dap_engine.t;
  mutable entry_done : bool;
  mutable terminated_sent : bool;
}

type state = {
  out : out_channel;
  mutable seq : int;
  mutable session : session option;
  mutable pending_breakpoints : (string * int list) list;
  mutable stop_on_entry : bool;
  mutable no_debug : bool;
  mutable should_exit : bool;
}

let next_seq st =
  st.seq <- st.seq + 1;
  st.seq

let send_json st (json : Yojson.Safe.t) =
  let body = Yojson.Safe.to_string json in
  let header = Printf.sprintf "Content-Length: %d\r\n\r\n" (String.length body) in
  output_string st.out header;
  output_string st.out body;
  flush st.out

let send_response st ~request_seq ~command ~success ?message ?body () =
  let fields =
    [
      ("seq", `Int (next_seq st));
      ("type", `String "response");
      ("request_seq", `Int request_seq);
      ("command", `String command);
      ("success", `Bool success);
    ]
  in
  let fields =
    match message with Some m -> fields @ [ ("message", `String m) ] | None -> fields
  in
  let fields =
    match body with Some b -> fields @ [ ("body", b) ] | None -> fields
  in
  send_json st (`Assoc fields)

let send_error st ~request_seq ~command message =
  send_response st ~request_seq ~command ~success:false ~message ()

let send_event st ~event ~body =
  send_json st
    (`Assoc
       [
         ("seq", `Int (next_seq st));
         ("type", `String "event");
         ("event", `String event);
         ("body", body);
       ])

(* ── JSON helpers ────────────────────────────────────────────────────── *)

let jget name = function `Assoc fields -> List.assoc_opt name fields | _ -> None
let jstring name json = match jget name json with Some (`String s) -> Some s | _ -> None
let jint name json = match jget name json with Some (`Int i) -> Some i | _ -> None
let jbool name json = match jget name json with Some (`Bool b) -> Some b | _ -> None

let opt_string_list = function
  | `List xs -> List.filter_map (function `String s -> Some s | _ -> None) xs
  | `String s -> [ s ]
  | _ -> []

let zo_of_int = function `Int i -> Z.of_int i | `String s -> Z.of_string s | _ -> Z.zero

let bytes_of_hex (s : string) : bytes =
  let digit c =
    if c >= '0' && c <= '9' then Char.code c - Char.code '0'
    else if c >= 'a' && c <= 'f' then 10 + Char.code c - Char.code 'a'
    else if c >= 'A' && c <= 'F' then 10 + Char.code c - Char.code 'A'
    else 0
  in
  let n = String.length s / 2 in
  Bytes.init n (fun i ->
      Char.chr ((digit s.[2 * i] lsl 4) lor digit s.[(2 * i) + 1]))

let rec data_of_json (json : Yojson.Safe.t) : U.data =
  match json with
  | `Assoc fields -> (
      match List.assoc_opt "Constr" fields with
      | Some (`List [ tag; `List fields ]) ->
          (U.Constr (zo_of_int tag, List.map data_of_json fields) : U.data)
      | _ -> (
          match List.assoc_opt "Map" fields with
          | Some (`List pairs) ->
              U.Map
                (List.filter_map
                   (function
                     | `List [ k; v ] -> Some (data_of_json k, data_of_json v)
                     | _ -> None)
                   pairs)
          | _ -> (
              match List.assoc_opt "List" fields with
              | Some (`List xs) -> U.DataList (List.map data_of_json xs)
              | _ -> (
                  match List.assoc_opt "I" fields with
                  | Some v -> U.I (zo_of_int v)
                  | None -> (
                      match List.assoc_opt "B" fields with
                      | Some (`String hex) -> U.B (bytes_of_hex hex)
                      | _ -> U.I Z.zero)))))
  | `Int i -> U.I (Z.of_int i)
  | _ -> U.I Z.zero

let hex_arg = function
  | `String s -> (match Cabol_backend.Cli_eval.parse_data s with
    | Ok d -> Ok d
    | Error e -> Error e)
  | other -> Ok (data_of_json other)

let data_arg name args =
  match jget name args with
  | None -> Ok None
  | Some v -> (
      match hex_arg v with Ok d -> Ok (Some d) | Error e -> Error e)

let opt_level_of = function
  | Some (`Int i) -> (
      match i with 0 -> Some Cabol_common.Optimization_level.O0
      | 1 -> Some Cabol_common.Optimization_level.O1
      | 2 -> Some Cabol_common.Optimization_level.O2
      | 3 -> Some Cabol_common.Optimization_level.O3
      | _ -> None)
  | Some (`String s) -> (
      let s =
        if String.length s > 0 && s.[0] = '-' then String.sub s 1 (String.length s - 1)
        else s
      in
      let s =
        if String.length s > 0 && (s.[0] = 'O' || s.[0] = 'o') then
          String.sub s 1 (String.length s - 1)
        else s
      in
      (try Some (Cabol_common.Optimization_level.of_string s) with _ -> None))
  | _ -> None

(* ── Events out ──────────────────────────────────────────────────────── *)

let send_output st text =
  send_event st ~event:"output"
    ~body:(`Assoc [ ("category", `String "console"); ("output", `String text) ])

let send_budget_output st (engine : Dap_engine.t) prefix =
  let b = Dap_engine.budget engine in
  send_output st
    (Printf.sprintf
       "%s delta_cpu=%s delta_mem=%s cpu=%s mem=%s steps=%d kind=%s\n" prefix
       (Int64.to_string b.Dap_engine.delta_cpu)
       (Int64.to_string b.Dap_engine.delta_mem)
       (Int64.to_string b.Dap_engine.cpu) (Int64.to_string b.Dap_engine.mem)
       b.Dap_engine.steps b.Dap_engine.last_kind)

let emit_outcome st (sess : session) outcome =
  if sess.terminated_sent then ()
  else
    match outcome with
    | Dap_engine.Stopped reason ->
        send_budget_output st sess.engine
          (Printf.sprintf "stopped (%s)" reason);
        let () =
          send_event st ~event:"stopped"
            ~body:
              (`Assoc
                 [
                   ("reason", `String reason);
                   ("threadId", `Int thread_id);
                   ("allThreadsStopped", `Bool true);
                 ])
        in
        ()
    | Dap_engine.Finished (ER.Success v) ->
        send_output st
          (Printf.sprintf "terminated: Success(%s)\n"
             (Dap_engine.format_value v));
        send_budget_output st sess.engine "final";
        send_event st ~event:"exited" ~body:(`Assoc [ ("exitCode", `Int 0) ]);
        send_event st ~event:"terminated" ~body:(`Assoc []);
        sess.terminated_sent <- true
    | Dap_engine.Finished (ER.Failure msg) ->
        send_output st (Printf.sprintf "terminated: Failure(%S)\n" msg);
        send_budget_output st sess.engine "final";
        send_event st ~event:"stopped"
          ~body:
            (`Assoc
               [
                 ("reason", `String "exception");
                 ("description", `String msg);
                 ("text", `String msg);
                 ("threadId", `Int thread_id);
                 ("allThreadsStopped", `Bool true);
               ]);
        send_event st ~event:"exited" ~body:(`Assoc [ ("exitCode", `Int 1) ]);
        send_event st ~event:"terminated" ~body:(`Assoc []);
        sess.terminated_sent <- true
    | Dap_engine.Finished (ER.Unsupported msg) ->
        send_output st (Printf.sprintf "terminated: Unsupported(%S)\n" msg);
        send_budget_output st sess.engine "final";
        send_event st ~event:"stopped"
          ~body:
            (`Assoc
               [
                 ("reason", `String "exception");
                 ("description", `String msg);
                 ("text", `String msg);
                 ("threadId", `Int thread_id);
                 ("allThreadsStopped", `Bool true);
               ]);
        send_event st ~event:"exited" ~body:(`Assoc [ ("exitCode", `Int 1) ]);
        send_event st ~event:"terminated" ~body:(`Assoc []);
        sess.terminated_sent <- true

(* ── Request handlers ────────────────────────────────────────────────── *)

let read_file path =
  try
    let ic = open_in_bin path in
    let s = really_input_string ic (in_channel_length ic) in
    close_in ic;
    Ok s
  with Sys_error msg -> Error msg

let apply_pending_breakpoints st sess =
  List.iter
    (fun (file, lines) ->
      ignore (Dap_engine.set_breakpoints sess.engine ~file lines))
    st.pending_breakpoints

let handle_launch st ~request_seq ~command args =
  (* R2 DAP: object-shape validation. A non-object [arguments] value
     (string/list/number) previously fell through every [jget] and
     silently defaulted; reject it (and mistyped known fields)
     cleanly instead. *)
  let shape_error =
    match args with
    | `Assoc _ -> (
        let bad =
          match jget "program" args with Some (`String _) | None -> false | _ -> true
        in
        let bad2 =
          match jget "noDebug" args with Some (`Bool _) | None -> false | _ -> true
        in
        let bad3 =
          match jget "stopOnEntry" args with Some (`Bool _) | None -> false | _ -> true
        in
        let bad4 =
          match jget "unchecked" args with
          | None -> false
          | Some (`List xs) -> not (List.for_all (function `String _ -> true | _ -> false) xs)
          (* R2: a non-list [unchecked] (bool/string/number) is
             mistyped, not silently coerced to "no checks". *)
          | Some _ -> true
        in
        if bad || bad2 || bad3 || bad4 then
          Some "launch arguments have mistyped fields (program/noDebug/stopOnEntry must be string/bool/bool, unchecked a string list)"
        else if
          (match jget "optLevel" args with
           | None -> false
           | Some v -> opt_level_of (Some v) = None)
        then Some "launch argument optLevel is invalid (expected 0-3 or O0-O3)"
        else None)
    | _ -> Some "launch arguments must be a JSON object"
  in
  match shape_error with
  | Some msg -> send_error st ~request_seq ~command msg
  | None -> (
  let program =
    match jstring "program" args with
    | Some p -> Some p
    | None -> (
        match jget "source" args with
        | Some src -> jstring "path" src
        | None -> None)
  in
  match program with
  | None ->
      send_error st ~request_seq ~command
        "launch requires a string `program` (source file path)"
  | Some program -> (
      let opt_level =
        match opt_level_of (jget "optLevel" args) with
        | Some l -> l
        | None -> Cabol_common.Optimization_level.O1
      in
      let unchecked =
        match jget "unchecked" args with
        | Some v -> opt_string_list v
        | None -> []
      in
      let stop_on_entry = Option.value (jbool "stopOnEntry" args) ~default:false in
      st.stop_on_entry <- stop_on_entry;
      (* R2 DAP: honor [noDebug] — run without entry/breakpoint stops. *)
      let no_debug = Option.value (jbool "noDebug" args) ~default:false in
      st.no_debug <- no_debug;
      let data_result =
        match data_arg "datum" args with
        | Error e -> Error e
        | Ok datum -> (
            match data_arg "redeemer" args with
            | Error e -> Error e
            | Ok redeemer -> (
                match data_arg "context" args with
                | Error e -> Error e
                | Ok context -> Ok (datum, redeemer, context)))
      in
      match (read_file program, data_result) with
      | Error e, _ ->
          send_error st ~request_seq ~command
            (Printf.sprintf "cannot read program %S: %s" program e)
      | _, Error e ->
          send_error st ~request_seq ~command
            (Printf.sprintf "invalid launch data: %s" e)
      | Ok content, Ok (datum, redeemer, context) -> (
          match
            Dap_compile.compile ~opt_level ~unchecked ~source_path:program
              content
          with
          | Error msg ->
              send_output st (Printf.sprintf "compile failed: %s\n" msg);
              send_error st ~request_seq ~command msg
          | Ok compiled ->
              let arg : U.constant =
                match context with
                | Some d -> U.Data d
                | None ->
                    if datum <> None || redeemer <> None then
                      U.Data
                        (Cabol_backend.Cli_eval.spending_context_data
                           ~datum ~redeemer)
                    else U.Unit
              in
              let engine = Dap_engine.create compiled ~arg in
              Dap_engine.set_no_debug engine no_debug;
              let sess =
                { engine; entry_done = false; terminated_sent = false }
              in
              st.session <- Some sess;
              apply_pending_breakpoints st sess;
              send_response st ~request_seq ~command ~success:true ~body:(`Assoc [])
                ();
              send_output st
                (Printf.sprintf "cabol-dap: compiled %s as %s at O%d\n" program
                   compiled.Dap_compile.language_id
                   (Cabol_common.Optimization_level.rank opt_level));
              send_event st ~event:"initialized" ~body:(`Assoc []))))

let with_session st ~request_seq ~command f =
  match st.session with
  | None -> send_error st ~request_seq ~command "no active debug session (launch first)"
  | Some sess -> f sess

let run_step st sess f =
  let outcome = f sess.engine in
  emit_outcome st sess outcome

let handle_set_breakpoints st ~request_seq ~command args =
  let source = match jget "source" args with Some s -> s | None -> `Assoc [] in
  let path =
    match jstring "path" source with Some p -> p | None -> "<unknown>"
  in
  let lines =
    match jget "breakpoints" args with
    | Some (`List bps) ->
        List.filter_map
          (fun bp -> match jint "line" bp with Some l -> Some l | None -> None)
          bps
    | _ -> (
        match jget "lines" args with
        | Some (`List xs) ->
            List.filter_map
              (function `Int i -> Some i | _ -> None)
              xs
        | _ -> [])
  in
  let name = Filename.basename path in
  let body_of resolved =
    `Assoc
      [
        ( "breakpoints",
          `List
            (List.map
               (fun (requested, resolved_line) ->
                 let verified = resolved_line <> None in
                 let line =
                   match resolved_line with Some l -> l | None -> requested
                 in
                 `Assoc
                   [
                     ("verified", `Bool verified);
                     ("presentationHint", `String "normal");
                     ("line", `Int line);
                     ( "source",
                       `Assoc
                         [ ("name", `String name); ("path", `String path) ] );
                     ("message", `String
                        (if verified then
                           Printf.sprintf "resolved to line %d" line
                         else "no mappable line in this file"));
                   ])
               resolved) );
      ]
  in
  match st.session with
  | Some sess ->
      let resolved = Dap_engine.set_breakpoints sess.engine ~file:path lines in
      st.pending_breakpoints <-
        (path, lines)
        :: List.remove_assoc path st.pending_breakpoints;
      send_response st ~request_seq ~command ~success:true ~body:(body_of resolved) ()
  | None ->
      st.pending_breakpoints <-
        (path, lines)
        :: List.remove_assoc path st.pending_breakpoints;
      send_response st ~request_seq ~command ~success:true
        ~body:(body_of (List.map (fun l -> (l, None)) lines))
        ()

let stack_trace_body (engine : Dap_engine.t) args =
  let start = Option.value (jint "startFrame" args) ~default:0 in
  let levels = Option.value (jint "levels" args) ~default:0 in
  let all = Dap_engine.frames engine in
  let total = List.length all in
  let sliced =
    let dropped = if start > 0 then List.filteri (fun i _ -> i >= start) all else all in
    if levels > 0 then
      let rec take n = function
        | [] -> []
        | x :: xs -> if n <= 0 then [] else x :: take (n - 1) xs
      in
      take levels dropped
    else dropped
  in
  `Assoc
    [
      ( "stackFrames",
        `List
          (List.map
             (fun (f : Dap_engine.frame) ->
               let file, line, col =
                 match f.Dap_engine.frame_loc with
                 | Some l -> (l.Dap_engine.file, l.Dap_engine.line, l.Dap_engine.column)
                 | None -> ("<unknown>", 1, 1)
               in
               `Assoc
                 [
                   ("id", `Int f.Dap_engine.frame_id);
                   ("name", `String f.Dap_engine.frame_name);
                   ( "source",
                     `Assoc
                       [
                         ("name", `String (Filename.basename file));
                         ("path", `String file);
                       ] );
                   ("line", `Int line);
                   ("column", `Int col);
                   (* R2 DAP: valid DAP enum ([normal]); budget detail
                      lives in the ExBudget scope, not here. *)
                   ("presentationHint", `String "normal");
                 ])
             sliced) );
      ("totalFrames", `Int total);
    ]

let type_name_of_value = function
  | ER.VConst (U.Integer _) -> "Int"
  | ER.VConst (U.ByteString _) -> "Bytes"
  | ER.VConst (U.String _) -> "String"
  | ER.VConst U.Unit -> "Unit"
  | ER.VConst (U.Bool _) -> "Bool"
  | ER.VConst (U.Data _) -> "Data"
  | ER.VConst (U.List _) -> "List"
  | ER.VConst (U.Pair _) -> "Pair"
  | ER.VValue _ -> "Value"
  | ER.VClosure _ -> "closure"
  | ER.VBuiltin _ -> "builtin"
  | ER.VDelay _ -> "delay"
  | ER.VConstr _ -> "Constr"
  | ER.VBlsG1 _ | ER.VBlsG2 _ | ER.VBlsMl _ -> "bls"

let variable_json name value =
  `Assoc
    [
      ("name", `String name);
      ("value", `String (Dap_engine.format_value value));
      ("type", `String (type_name_of_value value));
      ("variablesReference", `Int 0);
      (* R2: [Variable.presentationHint] is an OBJECT
         ([VariablePresentationHint {kind}] or omitted) — the bare
         string "normal" is schema-invalid. *)
      ("presentationHint", `Assoc [ ("kind", `String "data") ]);
      ("evaluateName", `String name);
    ]

let budget_variables (engine : Dap_engine.t) =
  let b = Dap_engine.budget engine in
  let mk name v =
    `Assoc
      [
        ("name", `String name);
        ("value", `String v);
        ("type", `String "ExBudget");
        ("variablesReference", `Int 0);
        ("presentationHint", `Assoc [ ("kind", `String "data") ]);
      ]
  in
  [
    mk "cpu" (Int64.to_string b.Dap_engine.cpu);
    mk "mem" (Int64.to_string b.Dap_engine.mem);
    mk "delta_cpu" (Int64.to_string b.Dap_engine.delta_cpu);
    mk "delta_mem" (Int64.to_string b.Dap_engine.delta_mem);
    mk "step" (string_of_int b.Dap_engine.steps);
    mk "kind" b.Dap_engine.last_kind;
  ]

let handle_request st (msg : Yojson.Safe.t) : unit =
  let request_seq = Option.value (jint "seq" msg) ~default:0 in
  let command = Option.value (jstring "command" msg) ~default:"" in
  let args =
    match jget "arguments" msg with Some a -> a | None -> `Assoc []
  in
  (match command with
  | "initialize" ->
      let body =
        `Assoc
          [
            ("supportsConfigurationDoneRequest", `Bool true);
            ("supportsEvaluateForHovers", `Bool true);
            ("supportsStepBack", `Bool false);
            ("supportTerminateDebuggee", `Bool true);
            ("supportsFunctionBreakpoints", `Bool false);
            ("supportsConditionalBreakpoints", `Bool false);
          ]
      in
      send_response st ~request_seq ~command ~success:true ~body ()
  | "launch" -> handle_launch st ~request_seq ~command args
  | "disconnect" ->
      send_response st ~request_seq ~command ~success:true ~body:(`Assoc []) ();
      flush st.out;
      st.should_exit <- true
  | "setBreakpoints" -> handle_set_breakpoints st ~request_seq ~command args
  | "configurationDone" ->
      send_response st ~request_seq ~command ~success:true ~body:(`Assoc []) ();
      with_session st ~request_seq ~command (fun sess ->
          if st.no_debug && not sess.entry_done then begin
            (* R2 DAP: [noDebug] runs straight through (breakpoints
               are inert via the engine flag) instead of stopping. *)
            sess.entry_done <- true;
            run_step st sess Dap_engine.continue_run
          end
          else if st.stop_on_entry && not sess.entry_done then begin
            sess.entry_done <- true;
            run_step st sess Dap_engine.run_to_entry
          end)
  | "threads" ->
      let body =
        `Assoc
          [
            ( "threads",
              `List [ `Assoc [ ("id", `Int thread_id); ("name", `String "main") ] ] );
          ]
      in
      send_response st ~request_seq ~command ~success:true ~body ()
  | "stackTrace" ->
      with_session st ~request_seq ~command (fun sess ->
          let body = stack_trace_body sess.engine args in
          send_response st ~request_seq ~command ~success:true ~body ())
  | "scopes" ->
      with_session st ~request_seq ~command (fun sess ->
          ignore sess;
          let frame_id = Option.value (jint "frameId" args) ~default:1 in
          let body =
            `Assoc
              [
                ( "scopes",
                  `List
                    [
                      `Assoc
                        [
                          ("name", `String "Locals");
                          ("variablesReference", `Int (locals_ref_base + frame_id));
                          ("expensive", `Bool false);
                        ];
                      `Assoc
                        [
                          ("name", `String "ExBudget");
                          ("variablesReference", `Int (budget_ref_base + frame_id));
                          ("expensive", `Bool false);
                        ];
                    ] );
              ]
          in
          send_response st ~request_seq ~command ~success:true ~body ())
  | "variables" ->
      with_session st ~request_seq ~command (fun sess ->
          let vref = Option.value (jint "variablesReference" args) ~default:0 in
          let vars =
            if vref >= budget_ref_base then budget_variables sess.engine
            else if vref >= locals_ref_base then begin
              let frame_id = vref - locals_ref_base in
              let frames = Dap_engine.frames sess.engine in
              match
                List.find_opt
                  (fun (f : Dap_engine.frame) -> f.Dap_engine.frame_id = frame_id)
                  frames
              with
              | Some f ->
                  List.map (fun (n, v) -> variable_json n v)
                    (Dap_engine.locals_of_frame f)
              | None -> List.map (fun (n, v) -> variable_json n v) []
            end
            else []
          in
          let body = `Assoc [ ("variables", `List vars) ] in
          send_response st ~request_seq ~command ~success:true ~body ())
  | "evaluate" ->
      with_session st ~request_seq ~command (fun sess ->
          let expr = Option.value (jstring "expression" args) ~default:"" in
          let frame_id = Option.value (jint "frameId" args) ~default:1 in
          match Dap_engine.evaluate sess.engine ~frame_id expr with
          | Ok result ->
              let body =
                `Assoc [ ("result", `String result); ("variablesReference", `Int 0) ]
              in
              send_response st ~request_seq ~command ~success:true ~body ()
          | Error e -> send_error st ~request_seq ~command e)
  | "continue" ->
      with_session st ~request_seq ~command (fun sess ->
          let body = `Assoc [ ("allThreadsContinued", `Bool true) ] in
          send_response st ~request_seq ~command ~success:true ~body ();
          if not sess.terminated_sent then
            run_step st sess Dap_engine.continue_run)
  | "next" ->
      with_session st ~request_seq ~command (fun sess ->
          send_response st ~request_seq ~command ~success:true ~body:(`Assoc []) ();
          if not sess.terminated_sent then
            run_step st sess Dap_engine.step_over)
  | "stepIn" ->
      with_session st ~request_seq ~command (fun sess ->
          send_response st ~request_seq ~command ~success:true ~body:(`Assoc []) ();
          if not sess.terminated_sent then
            run_step st sess Dap_engine.step_in)
  | "stepOut" ->
      with_session st ~request_seq ~command (fun sess ->
          send_response st ~request_seq ~command ~success:true ~body:(`Assoc []) ();
          if not sess.terminated_sent then
            run_step st sess Dap_engine.step_out)
  | "pause" ->
      (* R2 DAP pause honesty: execution only moves inside
         synchronous stepping requests, so between requests the
         machine is already stopped. Answer honestly with a
         [stopped] event (reason [pause]) when a live session
         exists; refuse success when there is nothing to pause
         (no session / already terminated) instead of a blanket
         no-op acknowledgement. *)
      with_session st ~request_seq ~command (fun sess ->
          if sess.terminated_sent then
            send_error st ~request_seq ~command
              "cannot pause: program has terminated"
          else (
            send_response st ~request_seq ~command ~success:true
              ~body:(`Assoc []) ();
            send_event st ~event:"stopped"
              ~body:
                (`Assoc
                   [
                     ("reason", `String "pause");
                     ("threadId", `Int thread_id);
                     ("allThreadsStopped", `Bool true);
                   ])))
  | "stepBack" | "restart" ->
      send_error st ~request_seq ~command
        (Printf.sprintf
           "unsupported DAP request %S: the synchronous CEK machine cannot step back or restart"
           command)
  | _ ->
      send_error st ~request_seq ~command
        (Printf.sprintf "unsupported DAP request %S" command))

(** Framing outcome: clean EOF at a message boundary is distinct from
    malformed framing (bad/oversized/negative Content-Length, truncated
    headers or body, invalid JSON), which is a structured error -- never
    an uncaught exception (negative/huge lengths previously crashed in
    [Bytes.create]) and never a silent zero-filled body. *)
type read_result =
  | Message of Yojson.Safe.t
  | Clean_eof
  | Framing_error of string

let max_body_bytes = 16 * 1024 * 1024

let read_message_result ic : read_result =
  let content_length = ref None in
  let framing_error = ref None in
  let saw_any_header = ref false in
  let rec read_headers () =
    match (try Some (input_line ic) with End_of_file -> None) with
    | None ->
        if !saw_any_header then framing_error := Some "truncated headers"
    | Some line ->
        let line =
          if String.length line > 0 && line.[String.length line - 1] = '\r' then
            String.sub line 0 (String.length line - 1)
          else line
        in
        if line = "" then ()
        else begin
          saw_any_header := true;
          (match String.split_on_char ':' line with
          | k :: v :: _ ->
              if String.lowercase_ascii (String.trim k) = "content-length" then
                content_length :=
                  (try Some (int_of_string (String.trim (String.concat ":" (v :: [])))) with _ -> None)
          | _ -> framing_error := Some ("malformed header line: " ^ line));
          if !framing_error = None then read_headers ()
        end
  in
  read_headers ();
  match !framing_error with
  | Some msg -> Framing_error msg
  | None ->
      (match !content_length with
       | None ->
           if !saw_any_header then Framing_error "missing Content-Length"
           else Clean_eof
       | Some len when len < 0 || len > max_body_bytes ->
           Framing_error
             (Printf.sprintf "invalid Content-Length %d" len)
       | Some len ->
           let buf = Bytes.create len in
           (try really_input ic buf 0 len;
                Message (Yojson.Safe.from_string (Bytes.to_string buf))
            with
            | End_of_file -> Framing_error "truncated body"
            | Yojson.Json_error msg -> Framing_error ("invalid JSON: " ^ msg)
            | Failure msg -> Framing_error ("invalid JSON: " ^ msg)))

let run ~stdin ~stdout =
  let st =
    {
      out = stdout;
      seq = 0;
      session = None;
      pending_breakpoints = [];
      stop_on_entry = false;
      no_debug = false;
      should_exit = false;
    }
  in
  let keep_going = ref true in
  while !keep_going && not st.should_exit do
    match read_message_result stdin with
    | Clean_eof -> keep_going := false
    | Framing_error msg ->
        (* Structured DAP error, then deterministic clean termination:
           malformed framing must not crash or silently loop. *)
        keep_going := false;
        (try
           send_error st ~request_seq:0 ~command:""
             ("malformed DAP framing: " ^ msg)
         with _ -> ())
    | Message msg ->
        (try handle_request st msg with e ->
           (* A handler exception becomes a structured error response for
              this request; the server keeps serving. *)
           let request_seq = Option.value (jint "seq" msg) ~default:0 in
           let command = Option.value (jstring "command" msg) ~default:"" in
           (try
              send_error st ~request_seq ~command
                ("internal error: " ^ Printexc.to_string e)
            with _ -> ()))
  done;
  (try flush stdout with _ -> ())
