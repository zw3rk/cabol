(** Lane 44 (CBL44) regression: EXIT PERFORM control-flow
    completeness.

    Value cells pin the COBOL result of EXIT PERFORM in every loop
    shape at -O 1 and default. HEAD (CABOL_REVIEW_CLI) is asserted;
    the pre-fix MAIN (CABOL_CBL44_MAIN, lane-41 exe) outcome is
    recorded per cell — repairs show MAIN's old wrong value (or its
    old refusal), controls show identical values. Without a MAIN exe
    its assertions SKIP, never pass.

    Same value-level route as the lane-41 suite (real exes, real pluc
    on PATH). Run with OUNIT_RUNNER=sequential (dune stanza sets
    it). *)

open OUnit2

let first_line s =
  match String.index_opt s '\n' with
  | Some i -> String.sub s 0 i
  | None -> s

let replace_all s ~sub ~rep =
  let ls = String.length s and lsub = String.length sub in
  if lsub = 0 then s
  else (
    let buf = Buffer.create ls in
    let rec go i =
      if i + lsub > ls then (
        Buffer.add_substring buf s i (ls - i))
      else if String.sub s i lsub = sub then (
        Buffer.add_string buf rep;
        go (i + lsub))
      else (
        Buffer.add_char buf s.[i];
        go (i + 1))
    in
    go 0;
    Buffer.contents buf)

let require_head () =
  match Sys.getenv_opt "CABOL_REVIEW_CLI" with
  | Some exe when exe <> "" -> exe
  | _ ->
      failwith
        "CABOL_REVIEW_CLI is required (lane-44 HEAD cabol.exe)"

let main_opt () = Sys.getenv_opt "CABOL_CBL44_MAIN"

let require_pluc () =
  match Sys.getenv_opt "PATH" with
  | Some path ->
      let entries = String.split_on_char ':' path in
      if
        List.exists
          (fun dir ->
            let p = Filename.concat dir "pluc" in
            try
              Unix.access p [ Unix.X_OK ];
              true
            with Unix.Unix_error _ -> false)
          entries
      then ()
      else failwith "pluc not found on PATH"
  | None -> failwith "PATH is not set"

(** Compile [path] with [exe] at [level]; [None] uplc on failure. *)
let compile_path exe path level =
  let out = path ^ ".uplc" in
  let cmd =
    Printf.sprintf "%s compile %s -o %s%s" (Filename.quote exe)
      (Filename.quote path) (Filename.quote out)
      (match level with `O1 -> " -O 1" | `Default -> "")
  in
  let ic = Unix.open_process_in (cmd ^ " 2>&1") in
  let buf = Buffer.create 256 in
  (try
     while true do
       Buffer.add_string buf (input_line ic);
       Buffer.add_char buf '\n'
     done
   with End_of_file -> ());
  let status = Unix.close_process_in ic in
  let rc =
    match status with
    | Unix.WEXITED n -> n
    | _ -> 127
  in
  let uplc =
    if rc = 0 then (
      let ic = open_in_bin out in
      Fun.protect
        ~finally:(fun () -> close_in_noerr ic)
        (fun () ->
          let n = in_channel_length ic in
          let b = Bytes.create n in
          really_input ic b 0 n;
          Some (Bytes.to_string b)))
    else None
  in
  (try Sys.remove out with Sys_error _ -> ());
  (rc, Buffer.contents buf, uplc)

let eval_uplc uplc_text datum =
  let uplc_path = Filename.temp_file "cbl44_eval_" ".uplc" in
  Fun.protect
    ~finally:(fun () -> (try Sys.remove uplc_path with Sys_error _ -> ()))
    (fun () ->
      let oc = open_out_bin uplc_path in
      Fun.protect
        ~finally:(fun () -> close_out_noerr oc)
        (fun () -> output_string oc uplc_text);
      let cmd =
        Printf.sprintf "pluc --timeout 60 %s --arg '%s' 2>&1"
          (Filename.quote uplc_path) datum
      in
      let ic = Unix.open_process_in cmd in
      let buf = Buffer.create 256 in
      (try
         while true do
           Buffer.add_string buf (input_line ic);
           Buffer.add_char buf '\n'
         done
       with End_of_file -> ());
      let status = Unix.close_process_in ic in
      let rc =
        match status with
        | Unix.WEXITED n -> n
        | _ -> 127
      in
      (rc, Buffer.contents buf))

(** Run one exe: compile [source] at [level], evaluate on success.
    Returns [`Eval of line | `Refuse of normalised-line]. *)
let run_exe exe ~label source level datum =
  let path = Filename.temp_file ("cbl44_" ^ label) ".cabol" in
  Fun.protect
    ~finally:(fun () -> (try Sys.remove path with Sys_error _ -> ()))
    (fun () ->
      let oc = open_out_bin path in
      Fun.protect
        ~finally:(fun () -> close_out_noerr oc)
        (fun () -> output_string oc source);
      let rc, out, uplc = compile_path exe path level in
      let norm = replace_all (first_line out) ~sub:path ~rep:"SRC" in
      match (rc, uplc) with
      | 0, Some u -> (
          let erc, eout = eval_uplc u datum in
          match (erc, first_line eout) with
          | 0, "" -> `Eval "<empty stdout>"
          | _, line -> `Eval line)
      | _ -> `Refuse norm)

let levels = [ (`Default, "default"); (`O1, "o1") ]

let starts_with s ~prefix =
  String.length s >= String.length prefix
  && String.sub s 0 (String.length prefix) = prefix

let contains s ~sub =
  let ls = String.length s and lsub = String.length sub in
  if lsub = 0 then true
  else (
    let rec go i =
      if i + lsub > ls then false
      else if String.sub s i lsub = sub then true
      else go (i + 1)
    in
    go 0)

(** Pre-fix MAIN outcome descriptor: [`Value prefix] pins the eval
    first line (prefix match), [`Refuse sub] pins a compile refusal
    (substring of the normalised first line). *)
let check_main label level main_opt desc outcome =
  match main_opt with
  | None -> skip_if true (label ^ ": MAIN exe not provided")
  | Some _ -> (
      let tag =
        Printf.sprintf "%s-%s" label
          (match level with `O1 -> "o1" | `Default -> "default")
      in
      match (desc, outcome) with
      | `Value prefix, `Eval line ->
          assert_bool
            (Printf.sprintf "%s: MAIN value %S lacks prefix %S" tag line prefix)
            (starts_with line ~prefix)
      | `Value prefix, `Refuse line ->
          assert_failure
            (Printf.sprintf "%s: MAIN refused (%s), want value prefix %S" tag
               line prefix)
      | `Refuse sub, `Refuse line ->
          assert_bool
            (Printf.sprintf "%s: MAIN refusal %S lacks %S" tag line sub)
            (contains line ~sub)
      | `Refuse sub, `Eval line ->
          assert_failure
            (Printf.sprintf "%s: MAIN evaluated (%s), want refusal with %S" tag
               line sub))

(** Value cell: HEAD evaluates to [head] (prefix) at both levels;
    the MAIN outcome is recorded, never gating HEAD. [main] gives the
    per-level MAIN descriptor (usually the same for both levels). *)
let check_value name ~source ~datum ~head ~main _ =
  require_pluc ();
  let _head = require_head () in
  let _main = main_opt () in
  List.iter
    (fun (level, lname) ->
      let tag = name ^ "-" ^ lname in
      let h = run_exe _head ~label:(name ^ "-h") source level datum in
      (match h with
      | `Eval line ->
          assert_bool
            (Printf.sprintf "%s: HEAD value %S lacks prefix %S" tag line head)
            (starts_with line ~prefix:head)
      | `Refuse line ->
          assert_failure
            (Printf.sprintf "%s: HEAD refused (%s), want value %S" tag line
               head));
      let outcome =
        match _main with
        | None -> `Refuse "<no main>"
        | Some exe -> run_exe exe ~label:(name ^ "-m") source level datum
      in
      let base_present = match _main with None -> None | Some _ -> Some () in
      check_main tag level base_present main outcome)
    levels

(** Refusal cell: HEAD and MAIN both refuse with [sub] in the
    normalised first line (exit outside any inline loop keeps its
    located refusal). *)
let check_refusal name ~source ~datum ~sub _ =
  require_pluc ();
  let _head = require_head () in
  let _main = main_opt () in
  List.iter
    (fun (level, lname) ->
      let tag = name ^ "-" ^ lname in
      let h = run_exe _head ~label:(name ^ "-h") source level datum in
      (match h with
      | `Refuse line ->
          assert_bool
            (Printf.sprintf "%s: HEAD refusal %S lacks %S" tag line sub)
            (contains line ~sub)
      | `Eval line ->
          assert_failure
            (Printf.sprintf "%s: HEAD evaluated (%s), want refusal with %S" tag
               line sub));
      let outcome =
        match _main with
        | None -> `Refuse "<no main>"
        | Some exe -> run_exe exe ~label:(name ^ "-m") source level datum
      in
      let base_present = match _main with None -> None | Some _ -> Some () in
      check_main tag level base_present (`Refuse sub) outcome)
    levels

(** Shared prelude: N/M accumulators, I/J counters, INPUT-N/M datum
    fields. *)
let prelude =
  {|IDENTIFICATION DIVISION.
CONTRACT-ID. PROBE.
SCRIPT-PURPOSE. SPENDING.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
COMPILER-TARGET. CARDANO-UPLC-V3.
DATA DIVISION.
WORKING-STORAGE SECTION.
01 N PIC 9(5) VALUE 0.
01 M PIC 9(5) VALUE 0.
01 I PIC 9(5) VALUE 0.
01 J PIC 9(5) VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 INPUT-DATA.
15 INPUT-N PIC 9(5).
15 INPUT-M PIC 9(5).
PROCEDURE DIVISION.
MAIN-LOGIC.
|}

let postlude = {|
END CONTRACT PROBE.
|}

(** MAP prelude: MP map datum field instead of INPUT-N/M. *)
let prelude_map =
  {|IDENTIFICATION DIVISION.
CONTRACT-ID. PROBE.
SCRIPT-PURPOSE. SPENDING.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
COMPILER-TARGET. CARDANO-UPLC-V3.
DATA DIVISION.
WORKING-STORAGE SECTION.
01 N PIC 9(5) VALUE 0.
01 M PIC 9(5) VALUE 0.
01 I PIC 9(5) VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 INPUT-DATA.
15 MP MAP-OF INTEGER TO INTEGER.
PROCEDURE DIVISION.
MAIN-LOGIC.
|}

let prog body = prelude ^ body ^ postlude
let prog_map body = prelude_map ^ body ^ postlude

(** pluc output line prefixes for integer results. *)
let int01 = "(program 1.1.0 (con integer 1))"
let int02 = "(program 1.1.0 (con integer 2))"
let int03 = "(program 1.1.0 (con integer 3))"
let int05 = "(program 1.1.0 (con integer 5))"
let int08 = "(program 1.1.0 (con integer 8))"
let int09 = "(program 1.1.0 (con integer 9))"
let int11 = "(program 1.1.0 (con integer 11))"
let int12 = "(program 1.1.0 (con integer 12))"
let int21 = "(program 1.1.0 (con integer 21))"
let int22 = "(program 1.1.0 (con integer 22))"
let int23 = "(program 1.1.0 (con integer 23))"
let int32 = "(program 1.1.0 (con integer 32))"
let int33 = "(program 1.1.0 (con integer 33))"
let int36 = "(program 1.1.0 (con integer 36))"
let int100 = "(program 1.1.0 (con integer 100))"
let int102 = "(program 1.1.0 (con integer 102))"
let int103 = "(program 1.1.0 (con integer 103))"
let int105 = "(program 1.1.0 (con integer 105))"
let int200 = "(program 1.1.0 (con integer 200))"

(** Full script-context datum builder mirroring the lane-41
    probes. *)
let txinfo =
  "Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], Constr 0 \
   [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 \
   []]], List [], Map [], Map [], Constr 0 [B #00], Map [], List [], Constr 1 \
   [], I 0]"

let datum_arg d =
  Printf.sprintf
    "(con data (Constr 0 [%s, Constr 0 [], Constr 1 [Constr 0 [B #00, I 0], \
     Constr 0 [%s]]]))"
    txinfo d

(** Datum with INPUT-N = [n], INPUT-M = [m]. *)
let datum_nm n m = datum_arg (Printf.sprintf "Constr 0 [I %d, I %d]" n m)
let d00 = datum_nm 0 0
let d3_0 = datum_nm 3 0
let d9_0 = datum_nm 9 0
let d3_9 = datum_nm 3 9
let d9_3 = datum_nm 9 3
let d3_2 = datum_nm 3 2

(** Datum with MP = {1:5, 2:7} (first entry takes the exit) and
    MP = {1:6, 2:7} (exit never taken). *)
let dmap_hit = datum_arg "Constr 0 [Map [(I 1, I 5), (I 2, I 7)]]"
let dmap_miss = datum_arg "Constr 0 [Map [(I 1, I 6), (I 2, I 7)]]"

let exit_outside_sub = "EXIT PERFORM outside an enclosing PERFORM loop"

(** R1 (reviewer probe b01): EXIT PERFORM inside an IF skips the rest
    of the iteration. COBOL 2 (MAIN 3: ADD 1 TO N runs past EXIT). *)
let exit_if_skips_rest =
  prog
    {|       PERFORM UNTIL I > 10
         ADD 1 TO I
         IF I = 3 EXIT PERFORM END-IF
         ADD 1 TO N
       END-PERFORM.
       GOBACK RETURNING N.
|}

(** R1 (reviewer probe b02): EXIT PERFORM in a VARYING loop skips
    the rest of the iteration (the VARYING counter drives the
    exit). COBOL 2 (MAIN 3). *)
let exit_varying_skips_rest =
  prog
    {|       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 5
         IF I = 3 EXIT PERFORM END-IF
         ADD 1 TO N
       END-PERFORM.
       GOBACK RETURNING N.
|}

(** R1 (reviewer probe b03): EXIT PERFORM in the ELSE arm skips the
    writes after the IF. COBOL 22 (MAIN 32). *)
let exit_else_arm_skips_rest =
  prog
    {|       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 5
         IF I < 3 ADD 1 TO N ELSE EXIT PERFORM END-IF
         ADD 10 TO M
       END-PERFORM.
       COMPUTE N = N + M.
       GOBACK RETURNING N.
|}

(** R1 (reviewer probe a06): EXIT PERFORM in a PERFORMed paragraph's
    inline loop, GOBACK after the loop. COBOL 22 on INPUT-N=3
    (MAIN 103: the ADD after EXIT ran, so N = 3 and the caller falls
    through to +100); 105 on INPUT-N=9 (exit never taken). *)
let exit_para_halt_after =
  prog
    {|       PERFORM PA.
       ADD 100 TO N.
       GOBACK RETURNING N.
PA.
       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 5
         IF I = INPUT-N EXIT PERFORM END-IF
         ADD 1 TO N
       END-PERFORM.
       IF N = 2 GOBACK RETURNING 22 END-IF.
|}

(** R1 (reviewer probe a14): EXIT PERFORM and a mid-loop halt, loop
    inline. COBOL 102 on (3,9) (MAIN 103); 3 on (9,3) and 2 on
    (3,2) on both (halt wins before EXIT). *)
let exit_inline_halt_after =
  prog
    {|       PERFORM UNTIL I > 10
         ADD 1 TO I
         IF I = INPUT-N EXIT PERFORM END-IF
         ADD 1 TO N
         IF N = INPUT-M GOBACK RETURNING N END-IF
       END-PERFORM.
       ADD 100 TO N.
       GOBACK RETURNING N.
|}

(** EXIT PERFORM in EVALUATE WHEN skips the rest of the iteration.
    COBOL 22 (MAIN 32: ADD 10 TO N runs past EXIT). *)
let exit_evaluate_when =
  prog
    {|       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 5
         EVALUATE I WHEN 3 EXIT PERFORM WHEN OTHER ADD 1 TO N END-EVALUATE
         ADD 10 TO N
       END-PERFORM.
       GOBACK RETURNING N.
|}

(** EXIT PERFORM in a nested IF skips writes at both IF levels and
    after them. COBOL 12 (MAIN 23). *)
let exit_nested_if =
  prog
    {|       PERFORM UNTIL I > 10
         ADD 1 TO I
         IF I > 1
           IF I = 3 EXIT PERFORM END-IF
           ADD 10 TO N
         END-IF
         ADD 1 TO N
       END-PERFORM.
       GOBACK RETURNING N.
|}

(** EXIT PERFORM in the inner of two nested loops: only the inner
    loop ends, the outer continues. COBOL 33 (MAIN 36). *)
let exit_inner_nested_loops =
  prog
    {|       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 3
         PERFORM VARYING J FROM 1 BY 1 UNTIL J > 5
           IF J = 2 EXIT PERFORM END-IF
           ADD 1 TO N
         END-PERFORM
         ADD 10 TO N
       END-PERFORM.
       GOBACK RETURNING N.
|}

(** EXIT PERFORM before any write: the write must not happen.
    COBOL 100 (MAIN 200). *)
let exit_before_write =
  prog
    {|       PERFORM UNTIL I > 5
         ADD 1 TO I
         IF I = 2 EXIT PERFORM END-IF
         ADD 100 TO N
       END-PERFORM.
       GOBACK RETURNING N.
|}

(** Two EXIT PERFORMs in different arms. COBOL 11 (MAIN 21: the
    M write after the IF runs past EXIT). *)
let exit_two_arms =
  prog
    {|       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 6
         IF I = 2 EXIT PERFORM ELSE IF I = 4 EXIT PERFORM ELSE ADD 1 TO N END-IF END-IF
         ADD 10 TO M
       END-PERFORM.
       COMPUTE N = N + M.
       GOBACK RETURNING N.
|}

(** EXIT PERFORM with a halt after the loop. COBOL 2 on INPUT-N=3
    (MAIN 3); COBOL 8 on INPUT-N=9 (MAIN 9). *)
let exit_halt_after_loop =
  prog
    {|       PERFORM UNTIL I > 10
         ADD 1 TO I
         IF I = INPUT-N EXIT PERFORM END-IF
         ADD 1 TO N
       END-PERFORM.
       GOBACK RETURNING N.
|}

(** EXIT PERFORM in the outer loop after a nested loop: binds the
    lexically enclosing loop. COBOL 1. Pre-fix MAIN refuses (the
    inner rest did not inherit the outer exit). *)
let exit_outer_after_inner =
  prog
    {|       PERFORM UNTIL I > 5
         ADD 1 TO I
         PERFORM UNTIL J > 3
           ADD 1 TO J
         END-PERFORM
         IF I = 2 EXIT PERFORM END-IF
         ADD 1 TO N
       END-PERFORM.
       GOBACK RETURNING N.
|}

(** EXIT PERFORM in a VARYING ... IN (MAP) loop: completes at once
    with the current state. COBOL 1 on first-entry hit (N=1, M
    untouched). Pre-fix MAIN refuses (exits unsupported in MAP). *)
let exit_in_map =
  prog_map
    {|       PERFORM VARYING K, V IN MP
         ADD 1 TO N
         IF V = 5 EXIT PERFORM END-IF
         ADD 10 TO M
       END-PERFORM.
       COMPUTE N = N + M.
       GOBACK RETURNING N.
|}

(** MAP exit never taken: both exes that accept it agree on 22.
    (Pre-fix MAIN refuses any EXIT in a MAP body, taken or not.) *)
let exit_map_never_taken = exit_in_map

(** EXIT PERFORM never taken: identical values everywhere. *)
let exit_never_taken =
  prog
    {|       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 5
         IF I = 99 EXIT PERFORM END-IF
         ADD 1 TO N
       END-PERFORM.
       GOBACK RETURNING N.
|}

(** EXIT PERFORM as the last statement of the body (nothing after
    it in the iteration): identical values everywhere. *)
let exit_last_statement =
  prog
    {|       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 5
         IF I = 3 EXIT PERFORM ELSE ADD 1 TO N END-IF
       END-PERFORM.
       GOBACK RETURNING N.
|}

(** Bare EXIT PERFORM in a PERFORMed paragraph called from inside a
    loop: still refused (out-of-line EXIT is not an inline-loop
    exit). *)
let exit_in_performed_para =
  prog
    {|       PERFORM UNTIL I > 5
         ADD 1 TO I
         PERFORM PA
         ADD 1 TO N
       END-PERFORM.
       GOBACK RETURNING N.
PA.
       EXIT PERFORM.
|}

(** Bare EXIT PERFORM in a paragraph performed at top level: still
    refused. *)
let exit_para_toplevel =
  prog
    {|       PERFORM PA.
       GOBACK RETURNING N.
PA.
       ADD 5 TO N.
       EXIT PERFORM.
|}

let suite =
  "cbl44-perform-control"
  >::: [
        (* Reviewer probes (round 1 repairs). *)
        "exit_if_skips_rest"
        >:: check_value "exit_if_skips_rest" ~source:exit_if_skips_rest
               ~datum:d00 ~head:int02 ~main:(`Value int03);
        "exit_varying_skips_rest"
        >:: check_value "exit_varying_skips_rest"
               ~source:exit_varying_skips_rest ~datum:d00 ~head:int02
               ~main:(`Value int03);
        "exit_else_arm_skips_rest"
        >:: check_value "exit_else_arm_skips_rest"
               ~source:exit_else_arm_skips_rest ~datum:d00 ~head:int22
               ~main:(`Value int32);
        "exit_para_halt_after_d1"
        >:: check_value "exit_para_halt_after_d1"
               ~source:exit_para_halt_after ~datum:d3_0 ~head:int22
               ~main:(`Value int103);
        "exit_para_halt_after_d2"
        >:: check_value "exit_para_halt_after_d2"
               ~source:exit_para_halt_after ~datum:d9_0 ~head:int105
               ~main:(`Value int105);
        "exit_inline_halt_after_d1"
        >:: check_value "exit_inline_halt_after_d1"
               ~source:exit_inline_halt_after ~datum:d3_9 ~head:int102
               ~main:(`Value int103);
        "exit_inline_halt_after_d2"
        >:: check_value "exit_inline_halt_after_d2"
               ~source:exit_inline_halt_after ~datum:d9_3 ~head:int03
               ~main:(`Value int03);
        "exit_inline_halt_after_d3"
        >:: check_value "exit_inline_halt_after_d3"
               ~source:exit_inline_halt_after ~datum:d3_2 ~head:int02
               ~main:(`Value int02);
        (* New shapes. *)
        "exit_evaluate_when"
        >:: check_value "exit_evaluate_when" ~source:exit_evaluate_when
               ~datum:d00 ~head:int22 ~main:(`Value int32);
        "exit_nested_if"
        >:: check_value "exit_nested_if" ~source:exit_nested_if ~datum:d00
               ~head:int12 ~main:(`Value int23);
        "exit_inner_nested_loops"
        >:: check_value "exit_inner_nested_loops"
               ~source:exit_inner_nested_loops ~datum:d00 ~head:int33
               ~main:(`Value int36);
        "exit_before_write"
        >:: check_value "exit_before_write" ~source:exit_before_write
               ~datum:d00 ~head:int100 ~main:(`Value int200);
        "exit_two_arms"
        >:: check_value "exit_two_arms" ~source:exit_two_arms ~datum:d00
               ~head:int11 ~main:(`Value int21);
        "exit_halt_after_loop_d1"
        >:: check_value "exit_halt_after_loop_d1"
               ~source:exit_halt_after_loop ~datum:d3_0 ~head:int02
               ~main:(`Value int03);
        "exit_halt_after_loop_d2"
        >:: check_value "exit_halt_after_loop_d2"
               ~source:exit_halt_after_loop ~datum:d9_0 ~head:int08
               ~main:(`Value int09);
        "exit_outer_after_inner"
        >:: check_value "exit_outer_after_inner"
               ~source:exit_outer_after_inner ~datum:d00 ~head:int01
               ~main:(`Refuse exit_outside_sub);
        "exit_in_map"
        >:: check_value "exit_in_map" ~source:exit_in_map ~datum:dmap_hit
               ~head:int01 ~main:(`Refuse exit_outside_sub);
        (* Controls: identical values everywhere. *)
        "exit_never_taken"
        >:: check_value "exit_never_taken" ~source:exit_never_taken
               ~datum:d00 ~head:int05 ~main:(`Value int05);
        "exit_last_statement"
        >:: check_value "exit_last_statement" ~source:exit_last_statement
               ~datum:d00 ~head:int02 ~main:(`Value int02);
        "exit_map_never_taken"
        >:: check_value "exit_map_never_taken"
               ~source:exit_map_never_taken ~datum:dmap_miss ~head:int22
               ~main:(`Refuse exit_outside_sub);
        (* Refusals: exit outside any inline loop. *)
        "exit_in_performed_para"
        >:: check_refusal "exit_in_performed_para"
               ~source:exit_in_performed_para ~datum:d00
               ~sub:exit_outside_sub;
        "exit_para_toplevel"
        >:: check_refusal "exit_para_toplevel" ~source:exit_para_toplevel
               ~datum:d00 ~sub:exit_outside_sub;
      ]

let () = run_test_tt_main suite
