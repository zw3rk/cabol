(** R2 DAP pinned triggers (8): stepOut caller location, basename
    breakpoints, pause honesty, noDebug, stackTrace duplicate frame,
    presentationHint, launch object-shape validation, and
    clean-terminate-after-framing-error (framing suite). *)

open OUnit2

module DC = Cabol_dap.Dap_compile
module DE = Cabol_dap.Dap_engine
module U = Cabol_uplc.Uplc_ast

(* ── Engine-level: path matching ───────────────────────────────────── *)

let test_file_matches_normalized _ =
  assert_bool "exact" (DE.file_matches "/a/b.cabol" "/a/b.cabol");
  assert_bool "dot collapse" (DE.file_matches "/a/./b.cabol" "/a/b.cabol");
  assert_bool "dotdot collapse" (DE.file_matches "/a/x/../b.cabol" "/a/b.cabol");
  assert_bool "wrong dir same basename rejected"
    (not (DE.file_matches "/wrong/b.cabol" "/right/b.cabol"));
  assert_bool "relative vs absolute rejected"
    (not (DE.file_matches "b.cabol" "/right/b.cabol"));
  (* R2: leading [..] segments in relative paths are preserved. *)
  assert_bool "single leading .. preserved"
    (DE.file_matches "../a/b.cabol" "../a/b.cabol");
  assert_bool "double leading .. preserved"
    (DE.file_matches "../../a/b.cabol" "../../a/b.cabol");
  assert_bool "leading .. not collapsed away"
    (not (DE.file_matches "../a/b.cabol" "a/b.cabol"));
  assert_bool "interior .. still cancels one normal segment"
    (DE.file_matches "a/../../b.cabol" "../b.cabol")

(* ── Engine-level: Pascal fixture with a real call ─────────────────── *)

let pascard_source =
  String.concat "\n"
    [
      "program ProbePas;";
      "uses PlutusV3;";
      "plutus v3;";
      "params ctx: PlutusV3.ScriptContext;";
      "function IsBig(x: Integer): Boolean;";
      "var";
      "  Y: Integer;";
      "begin";
      "  Y := x;";
      "  IsBig := Y >= 1";
      "end;";
      "begin";
      "  require(IsBig(1));";
      "  accept";
      "end.";
      "";
    ]

let compile_fixture () =
  match DC.compile ~source_path:"probe.pascard" pascard_source with
  | Error e -> assert_failure ("compile failed: " ^ e)
  | Ok compiled -> compiled

let make_engine () =
  let datum =
    match Cabol_backend.Cli_eval.parse_data "d87980" with
    | Ok d -> Some d
    | Error e -> assert_failure ("datum parse: " ^ e)
  in
  let redeemer =
    match Cabol_backend.Cli_eval.parse_data "00" with
    | Ok d -> Some d
    | Error e -> assert_failure ("redeemer parse: " ^ e)
  in
  let arg =
    U.Data (Cabol_backend.Cli_eval.spending_context_data ~datum ~redeemer)
  in
  DE.create (compile_fixture ()) ~arg

let step_until_depth_gt1 t =
  let rec go n =
    if DE.depth t > 1 then true
    else if n <= 0 then false
    else (
      (match DE.step_in t with DE.Stopped _ -> () | DE.Finished _ -> ());
      go (n - 1))
  in
  go 500

let test_frames_no_duplicate _ =
  let t = make_engine () in
  ignore (DE.run_to_entry t);
  assert_bool "reached a nested call" (step_until_depth_gt1 t);
  let frames = DE.frames t in
  assert_equal ~msg:"frame count equals call depth (no duplicate top)"
    (DE.depth t) (List.length frames);
  (match frames with
  | a :: b :: _ ->
      assert_bool "top two frame names differ"
        (a.DE.frame_name <> b.DE.frame_name)
  | _ -> assert_failure "expected at least two frames")

let test_step_out_caller_loc _ =
  let t = make_engine () in
  ignore (DE.run_to_entry t);
  assert_bool "reached a nested call" (step_until_depth_gt1 t);
  let entry_loc = DE.current_loc t in
  let entry_depth = DE.depth t in
  (match DE.step_out t with
  | DE.Stopped _ -> ()
  | DE.Finished _ -> assert_failure "stepOut finished instead of returning");
  assert_bool "depth decreased" (DE.depth t < entry_depth);
  assert_bool "stopped at caller location (not entry loc)"
    (DE.current_loc t <> None && DE.current_loc t <> entry_loc)

(* R2: stepOut stops AT the return transition (first depth drop),
   even when the caller location equals the callee location — the
   old predicate also demanded a location change and overshot.
   The step delta to the depth-drop stop is pinned exactly. *)
let test_step_out_stops_at_depth_drop _ =
  let t = make_engine () in
  ignore (DE.run_to_entry t);
  assert_bool "reached a nested call" (step_until_depth_gt1 t);
  let entry_depth = DE.depth t in
  let entry_steps = (DE.budget t).DE.steps in
  (match DE.step_out t with
   | DE.Stopped _ -> ()
   | DE.Finished _ -> assert_failure "stepOut finished instead of stopping");
  (* The stop lands on the FIRST depth-drop step (27 engine steps
     from this entry point in the pinned fixture): any predicate
     that also waits for a location change — or otherwise overshoots
     the return transition — takes strictly more steps. *)
  assert_equal ~msg:"stepOut stops at the first depth-drop step" 27
    ((DE.budget t).DE.steps - entry_steps);
  assert_equal ~msg:"stepOut lands exactly one frame out" (entry_depth - 1)
    (DE.depth t)

let test_no_debug_breakpoints_inert _ =
  let t = make_engine () in
  let lines = DC.mappable_lines (compile_fixture ()) ~file:"probe.pascard" in
  (match lines with
  | bp :: _ ->
      ignore (DE.set_breakpoints t ~file:"probe.pascard" [ bp ]);
      DE.set_no_debug t true;
      (match DE.continue_run t with
      | DE.Stopped "breakpoint" ->
          assert_failure "noDebug still stopped at breakpoint"
      | _ -> ())
  | [] -> assert_failure "no mappable lines in fixture")

let test_wrong_dir_breakpoint_unresolved _ =
  let t = make_engine () in
  let lines = DC.mappable_lines (compile_fixture ()) ~file:"probe.pascard" in
  (match lines with
  | bp :: _ ->
      let resolved =
        DE.set_breakpoints t ~file:"/elsewhere/probe.pascard" [ bp ]
      in
      assert_equal ~msg:"wrong-directory basename breakpoint unresolved"
        [ (bp, None) ] resolved
  | [] -> assert_failure "no mappable lines in fixture")

(* ── Transcript-level (spawned cabol-dap) ──────────────────────────── *)

let exe_path () =
  match Sys.getenv_opt "CABOL_DAP_EXE" with
  | Some p -> if Filename.is_relative p then Filename.concat (Sys.getcwd ()) p else p
  | None ->
      let p =
        Filename.concat (Filename.dirname Sys.executable_name)
          "../../src/dap/cabol_dap_main.exe"
      in
      if Filename.is_relative p then Filename.concat (Sys.getcwd ()) p else p

type client = {
  ic : in_channel;
  oc : out_channel;
  ec : in_channel;
  mutable seq : int;
  queue : (string * Yojson.Safe.t) list ref;
}

let spawn () =
  let cmd = Filename.quote_command (exe_path ()) [] ^ " 2>/dev/null" in
  let ic, oc, ec = Unix.open_process_full cmd (Unix.environment ()) in
  { ic; oc; ec; seq = 0; queue = ref [] }

let close_client c =
  (try
     let _ = Unix.close_process_full (c.ic, c.oc, c.ec) in
     ()
   with _ -> ())

let read_message c =
  let len = ref None in
  let rec headers () =
    (match input_line c.ic with
    | line ->
        let line =
          if String.length line > 0 && line.[String.length line - 1] = '\r' then
            String.sub line 0 (String.length line - 1)
          else line
        in
        if line = "" then ()
        else (
          (match String.split_on_char ':' line with
           | k :: v :: _ ->
               if String.lowercase_ascii (String.trim k) = "content-length" then
                 len := Some (int_of_string (String.trim v))
           | _ -> ());
          headers ()))
  in
  (try headers () with End_of_file -> assert_failure "dap closed stream");
  let n = Option.value !len ~default:0 in
  let buf = Bytes.create n in
  (try really_input c.ic buf 0 n
   with End_of_file -> assert_failure "dap closed mid-message");
  Yojson.Safe.from_string (Bytes.to_string buf)

let jget n = function `Assoc f -> List.assoc_opt n f | _ -> None
let jstring n j = match jget n j with Some (`String s) -> Some s | _ -> None
let jint n j = match jget n j with Some (`Int i) -> Some i | _ -> None
let jbool n j = match jget n j with Some (`Bool b) -> Some b | _ -> None

let record c m =
  (match jstring "event" m with
  | Some name ->
      let body = Option.value (jget "body" m) ~default:`Null in
      c.queue := !(c.queue) @ [ (name, body) ]
  | None -> ())

let send c command arguments =
  c.seq <- c.seq + 1;
  let seq = c.seq in
  let body =
    Yojson.Safe.to_string
      (`Assoc
         [
           ("seq", `Int seq);
           ("type", `String "request");
           ("command", `String command);
           ("arguments", arguments);
         ])
  in
  output_string c.oc
    (Printf.sprintf "Content-Length: %d\r\n\r\n%s" (String.length body) body);
  flush c.oc;
  let rec loop () =
    let m = read_message c in
    match (jstring "type" m, jint "request_seq" m) with
    | Some "response", Some rs when rs = seq -> m
    | Some "event", _ ->
        record c m;
        loop ()
    | _ -> loop ()
  in
  loop ()

let wait_event c name =
  let find () =
    let rec go acc = function
      | [] -> None
      | (n, b) :: rest ->
          if n = name then begin
            c.queue := List.rev acc @ rest;
            Some b
          end
          else go ((n, b) :: acc) rest
    in
    go [] !(c.queue)
  in
  match find () with
  | Some b -> b
  | None ->
      let rec loop budget =
        if budget <= 0 then assert_failure ("timeout waiting for " ^ name);
        record c (read_message c);
        (match find () with Some b -> b | None -> loop (budget - 1))
      in
      loop 300

let write_tmp_source () =
  let path =
    Filename.concat (Option.value (Sys.getenv_opt "TMPDIR") ~default:"/tmp")
      (Printf.sprintf "dap_r2_%d.clog" (Unix.getpid ()))
  in
  let oc = open_out path in
  output_string oc
    ":- module(probe, [spend/1]).\n:- use_module(cardano_plutus_v3).\n\
     spend(script_context(Tx, _, spending_script(_, _))) :-\n    X is 1 + 1,\n    X =:= 2.\n";
  close_out oc;
  path

let with_client f =
  let path = write_tmp_source () in
  let c = spawn () in
  Fun.protect ~finally:(fun () ->
      close_client c;
      (try Sys.remove path with _ -> ()))
    (fun () -> f c path)

let initialize c =
  let r =
    send c "initialize"
      (`Assoc [ ("adapterID", `String "cabol"); ("pathFormat", `String "path") ])
  in
  assert_bool "initialize ok" (jbool "success" r = Some true)

let test_launch_non_object_rejected _ =
  with_client (fun c _path ->
      initialize c;
      let r = send c "launch" (`String "not-an-object") in
      assert_bool "non-object launch arguments rejected"
        (jbool "success" r = Some false);
      let r2 = send c "launch" (`Assoc [ ("noDebug", `String "yes") ]) in
      assert_bool "mistyped noDebug rejected"
        (jbool "success" r2 = Some false);
      (* R2: a non-list [unchecked] is mistyped, not coerced. *)
      let r3 = send c "launch" (`Assoc [ ("unchecked", `Bool true) ]) in
      assert_bool "non-list unchecked (bool) rejected"
        (jbool "success" r3 = Some false);
      let r4 = send c "launch" (`Assoc [ ("unchecked", `String "all") ]) in
      assert_bool "non-list unchecked (string) rejected"
        (jbool "success" r4 = Some false))

let test_pause_honesty_and_stepback _ =
  with_client (fun c path ->
      initialize c;
      let r =
        send c "launch"
          (`Assoc
             [
               ("program", `String path);
               ("stopOnEntry", `Bool true);
             ])
      in
      assert_bool "launch ok" (jbool "success" r = Some true);
      ignore (wait_event c "initialized");
      ignore (send c "configurationDone" (`Assoc []));
      ignore (wait_event c "stopped");
      let r = send c "pause" (`Assoc []) in
      assert_bool "pause answered" (jbool "success" r = Some true);
      let body = wait_event c "stopped" in
      assert_equal ~msg:"pause stopped reason" (Some "pause") (jstring "reason" body);
      let r = send c "stepBack" (`Assoc []) in
      assert_bool "stepBack honestly refused"
        (jbool "success" r = Some false);
      (* R2: [Variable.presentationHint] is an object
         [{kind: "data"}], never the schema-invalid bare string
         "normal". Budget scope (ref 20001) always exists. *)
      let r = send c "variables" (`Assoc [ ("variablesReference", `Int 20001) ]) in
      assert_bool "variables answered" (jbool "success" r = Some true);
      (match jget "body" r with
       | Some (`Assoc bf) -> (
           match List.assoc_opt "variables" bf with
           | Some (`List vars) ->
               assert_bool "budget variables present" (vars <> []);
               List.iter
                 (fun v ->
                    assert_bool "presentationHint is {kind:data} object"
                      (match jget "presentationHint" v with
                       | Some (`Assoc hf) ->
                           List.assoc_opt "kind" hf = Some (`String "data")
                       | _ -> false))
                 vars
           | _ -> assert_failure "expected variables list")
       | _ -> assert_failure "expected variables body"))

let test_no_debug_runs_through _ =
  with_client (fun c path ->
      initialize c;
      let r =
        send c "launch"
          (`Assoc
             [
               ("program", `String path);
               ("noDebug", `Bool true);
               ("stopOnEntry", `Bool true);
             ])
      in
      assert_bool "launch ok" (jbool "success" r = Some true);
      ignore (wait_event c "initialized");
      ignore (send c "configurationDone" (`Assoc []));
      ignore (wait_event c "terminated"))

let test_stacktrace_hints_and_wrong_dir_bp _ =
  with_client (fun c path ->
      initialize c;
      let r =
        send c "launch"
          (`Assoc
             [
               ("program", `String path);
               ("stopOnEntry", `Bool true);
             ])
      in
      assert_bool "launch ok" (jbool "success" r = Some true);
      ignore (wait_event c "initialized");
      (* Wrong-directory same-basename breakpoint: unverified. *)
      let wrong = "/nonexistent_" ^ Filename.basename path in
      let r =
        send c "setBreakpoints"
          (`Assoc
             [
               ("source", `Assoc [ ("path", `String wrong) ]);
               ("breakpoints", `List [ `Assoc [ ("line", `Int 5) ] ]);
             ])
      in
      assert_bool "setBreakpoints answered" (jbool "success" r = Some true);
      (match jget "body" r with
      | Some (`Assoc bf) -> (
          match List.assoc_opt "breakpoints" bf with
          | Some (`List [ bp ]) ->
              assert_bool "wrong-dir breakpoint unverified"
                (jbool "verified" bp = Some false);
              assert_bool "breakpoint presentationHint normal"
                (jstring "presentationHint" bp = Some "normal")
          | _ -> assert_failure "expected one breakpoint object")
      | _ -> assert_failure "expected setBreakpoints body");
      ignore (send c "configurationDone" (`Assoc []));
      ignore (wait_event c "stopped");
      let r = send c "stackTrace" (`Assoc [ ("threadId", `Int 1) ]) in
      (match jget "body" r with
      | Some (`Assoc bf) -> (
          match List.assoc_opt "stackFrames" bf with
          | Some (`List frames) ->
              assert_bool "frames present" (frames <> []);
              List.iter
                (fun f ->
                  assert_bool "frame presentationHint normal"
                    (jstring "presentationHint" f = Some "normal"))
                frames;
              (match frames with
              | a :: b :: _ ->
                  assert_bool "no duplicate top frame name"
                    (jstring "name" a <> jstring "name" b)
              | _ -> ())
          | _ -> assert_failure "expected stackFrames")
      | _ -> assert_failure "expected stackTrace body"))

let tests =
  [
    ("file_matches normalized exact" >:: test_file_matches_normalized);
    ("frames no duplicate top" >:: test_frames_no_duplicate);
    ("stepOut caller location" >:: test_step_out_caller_loc);
    ("stepOut stops at depth drop (R2)" >:: test_step_out_stops_at_depth_drop);
    ("noDebug breakpoints inert" >:: test_no_debug_breakpoints_inert);
    ("wrong-dir breakpoint unresolved" >:: test_wrong_dir_breakpoint_unresolved);
    ("launch non-object rejected" >:: test_launch_non_object_rejected);
    ("pause honesty + stepBack refused" >:: test_pause_honesty_and_stepback);
    ("noDebug runs through" >:: test_no_debug_runs_through);
    ("stackTrace hints + wrong-dir bp" >:: test_stacktrace_hints_and_wrong_dir_bp);
  ]

let () = run_test_tt_main ("dap-r2" >::: tests)
