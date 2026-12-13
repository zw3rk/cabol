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
    it). No hand-set env needed: CABOL_REVIEW_CLI comes from the dune
    stanza, CABOL_CBL44_MAIN resolves via test/ref_exe.ml (`make
    reference-exes` cache). *)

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

(** The pre-fix MAIN compiler: the pinned lane-41 exe, via
    test/ref_exe.ml ($CABOL_CBL44_MAIN override, else the `make
    reference-exes` cache). A missing MAIN FAILS (never silently
    skips: every MAIN leg is a recorded oracle). *)
let main_opt () = Some (Ref_exe.resolve Ref_exe.Cbl44_main)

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

(** Full-output refusal cell (lane 44 r3, B5): parse errors put
    the diagnostic on later lines, past the normalised first line
    [run_exe] keeps. [sub]/[mainsub] pin substrings of HEAD's/MAIN's
    full compile output. [absent] (lane 44 r7, N2) pins a
    substring HEAD's full output must NOT contain (a hint that must
    not fire); empty disables the check and keeps older call sites
    unchanged. *)
let check_refusal_full name ~source ~sub ~mainsub ?(absent = "") _ =
  require_pluc ();
  let _head = require_head () in
  let _main = main_opt () in
  List.iter
    (fun (level, lname) ->
      let tag = name ^ "-" ^ lname in
      let check exe label want =
        let path = Filename.temp_file ("cbl44_" ^ label) ".cabol" in
        Fun.protect
          ~finally:(fun () -> (try Sys.remove path with Sys_error _ -> ()))
          (fun () ->
            let oc = open_out_bin path in
            Fun.protect
              ~finally:(fun () -> close_out_noerr oc)
              (fun () -> output_string oc source);
            let rc, out, _ = compile_path exe path level in
            let norm = replace_all out ~sub:path ~rep:"SRC" in
            assert_bool
              (Printf.sprintf "%s: rc=%d, want refusal" tag rc)
              (rc <> 0);
            assert_bool
              (Printf.sprintf "%s: full output lacks %S" tag want)
              (contains norm ~sub:want))
      in
      check _head (name ^ "-h") sub;
      (match _main with
      | None -> ()
      | Some exe -> check exe (name ^ "-m") mainsub);
      (if absent <> "" then (
         let apath = Filename.temp_file ("cbl44_" ^ name ^ "-a") ".cabol" in
         Fun.protect
           ~finally:(fun () -> (try Sys.remove apath with Sys_error _ -> ()))
           (fun () ->
             let oc = open_out_bin apath in
             Fun.protect
               ~finally:(fun () -> close_out_noerr oc)
               (fun () -> output_string oc source);
             let _, out, _ = compile_path _head apath level in
             let norm = replace_all out ~sub:apath ~rep:"SRC" in
             assert_bool
               (Printf.sprintf "%s: full output unexpectedly contains %S" tag
                  absent)
               (not (contains norm ~sub:absent))))))
    levels

(** Refusal cell: HEAD refuses with [sub] in the normalised first
    line. [mainsub] (default [sub]) pins the pre-fix MAIN refusal
    text — they differ since lane 44 r3 names the construct (A3)
    while MAIN keeps the old wording. [main_value], when given,
    asserts MAIN instead evaluates to that UPLC prefix (a repair
    whose pre-fix behavior evaluated, e.g. lane 44 r3 B4). *)
let check_refusal name ~source ~datum ~sub ?(mainsub = sub) ?main_value _ =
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
      check_main tag level base_present
        (match main_value with
        | Some v -> `Value v
        | None -> `Refuse mainsub)
        outcome)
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
let int13 = "(program 1.1.0 (con integer 13))"
let int37 = "(program 1.1.0 (con integer 37))"
let int61 = "(program 1.1.0 (con integer 61))"
let int303 = "(program 1.1.0 (con integer 303))"
let int337 = "(program 1.1.0 (con integer 337))"
let int399 = "(program 1.1.0 (con integer 399))"
let int20 = "(program 1.1.0 (con integer 20))"
let intn05 = "(program 1.1.0 (con integer -5))"

(** MAIN first-line tag for programs the pre-G1 exe cannot parse
    (lane 44 r7): MAIN reports a generic syntax error at the new
    form. *)
let mainsub_syntax = "CABOL-SYNTAX-ERROR"
let int04 = "(program 1.1.0 (con integer 4))"
let int06 = "(program 1.1.0 (con integer 6))"
let int10 = "(program 1.1.0 (con integer 10))"
let int07 = "(program 1.1.0 (con integer 7))"
let int19 = "(program 1.1.0 (con integer 19))"
let int69 = "(program 1.1.0 (con integer 69))"
let int116 = "(program 1.1.0 (con integer 116))"
let int403 = "(program 1.1.0 (con integer 403))"
let int423 = "(program 1.1.0 (con integer 423))"
let int603 = "(program 1.1.0 (con integer 603))"
let int643 = "(program 1.1.0 (con integer 643))"
let int42 = "(program 1.1.0 (con integer 42))"
let int44 = "(program 1.1.0 (con integer 44))"
let int40 = "(program 1.1.0 (con integer 40))"
let int84 = "(program 1.1.0 (con integer 84))"
let int306 = "(program 1.1.0 (con integer 306))"
let int404 = "(program 1.1.0 (con integer 404))"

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
let d7_0 = datum_nm 7 0
let d9_0 = datum_nm 9 0
let d3_9 = datum_nm 3 9
let d9_3 = datum_nm 9 3
let d3_2 = datum_nm 3 2
let d2_0 = datum_nm 2 0
let d9_2 = datum_nm 9 2

(** Datum with MP = {1:5, 2:7} (first entry takes the exit) and
    MP = {1:6, 2:7} (exit never taken). *)
let dmap_hit = datum_arg "Constr 0 [Map [(I 1, I 5), (I 2, I 7)]]"
let dmap_miss = datum_arg "Constr 0 [Map [(I 1, I 6), (I 2, I 7)]]"

(** Pre-fix MAIN wording (kept by the lane-41 exe). *)
let exit_outside_sub = "EXIT PERFORM outside an enclosing PERFORM loop"

(** HEAD wording since lane 44 r3 (A3): the refusal names the
    construct and the supported inline-loop form. *)
let exit_outside_sub_head = "only supported directly inside an inline PERFORM"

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

(** Lane 44 r3 (A1/B1): SEARCH programs need the NUMS table and the
    K accumulator. *)
let prelude_search =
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
01 K PIC 9(5) VALUE 0.
01 WS-TABLE.
   05 NUMS PIC 9(5) OCCURS 4 TIMES VALUE ZERO.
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

let prog_search body = prelude_search ^ body ^ postlude

(** Lane 44 r3 (A1/N3): EVALUATE MATCHING needs a USAGE DATA datum
    field and a bind target. *)
let prelude_data =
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
01 X PIC 9(5) VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 INPUT-DATA.
15 D USAGE DATA.
PROCEDURE DIVISION.
MAIN-LOGIC.
|}

let prog_data body = prelude_data ^ body ^ postlude

(** Datum with D = Constr 0 [42] (arm 0 hits) / Constr 1 [42]
    (falls to WHEN OTHER). *)
let dmatch_hit = datum_arg "Constr 0 [Constr 0 [I 42]]"
let dmatch_miss = datum_arg "Constr 0 [Constr 1 [I 42]]"

(** Lane 44 r3 (B4): alphanumeric items for EVALUATE value arms. *)
let prelude_alpha =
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
01 CODE-X PIC X(5) VALUE "HELLO".
01 CODE-Y PIC X(5) VALUE "WORLD".
01 CODE-Z PIC X(5) VALUE "HELLO".
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 INPUT-DATA.
15 INPUT-N PIC 9(5).
PROCEDURE DIVISION.
MAIN-LOGIC.
|}

let prog_alpha body = prelude_alpha ^ body ^ postlude

(** Lane 44 r3 (B4): an 88 condition-name for the WHEN refusal. *)
let prelude_88 =
  {|IDENTIFICATION DIVISION.
CONTRACT-ID. PROBE.
SCRIPT-PURPOSE. SPENDING.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
COMPILER-TARGET. CARDANO-UPLC-V3.
DATA DIVISION.
WORKING-STORAGE SECTION.
01 N PIC 9(5) VALUE 0.
01 FLAG-X PIC X(1) VALUE "N".
   88 IS-YES VALUE "Y".
01 I PIC 9(5) VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 INPUT-DATA.
15 INPUT-N PIC 9(5).
PROCEDURE DIVISION.
MAIN-LOGIC.
|}

let prog_88 body = prelude_88 ^ body ^ postlude

(** Lane 44 r3 (B4): alphanumeric literal and data-item value arms.
    COBOL 1 (CODE-X = "HELLO" hits the literal arm). Pre-fix MAIN
    refuses the whole program (the data-item arm is an undefined
    condition there). *)
let evaluate_alpha_literal =
  prog_alpha
    {|       EVALUATE CODE-X WHEN "HELLO" ADD 1 TO N WHEN CODE-Y ADD 2 TO N WHEN OTHER ADD 4 TO N END-EVALUATE.
       GOBACK RETURNING N.
|}

(** Lane 44 r3 (B4): data-item arm taken (CODE-X = CODE-Z =
    "HELLO"). COBOL 1. Pre-fix MAIN refuses. *)
let evaluate_alpha_item =
  prog_alpha
    {|       EVALUATE CODE-X WHEN CODE-Z ADD 1 TO N WHEN OTHER ADD 4 TO N END-EVALUATE.
       GOBACK RETURNING N.
|}

(** Lane 44 r3 (B4): data-item comparison misses (CODE-Y =
    "WORLD" vs CODE-X = "HELLO"), falls to WHEN OTHER. COBOL 4.
    Pre-fix MAIN refuses. *)
let evaluate_alpha_other =
  prog_alpha
    {|       EVALUATE CODE-Y WHEN CODE-X ADD 1 TO N WHEN OTHER ADD 4 TO N END-EVALUATE.
       GOBACK RETURNING N.
|}

(** Lane 44 r3 (B4): numeric subject vs alphanumeric data item is
    a located kind mismatch. Identical refusal on every exe,
    including pre-fix MAIN (CBL-67 predates the lane). *)
let evaluate_alpha_mismatch =
  prog_alpha
    {|       EVALUATE N WHEN CODE-X ADD 1 TO N WHEN OTHER ADD 2 TO N END-EVALUATE.
       GOBACK RETURNING N.
|}

(** Lane 44 r3 (B4): WHEN <condition-name> under a non-TRUE subject
    refuses with a located error suggesting EVALUATE TRUE.
    Pre-fix MAIN instead tests the condition and takes WHEN OTHER
    (FLAG-X = "N"): 2. *)
let evaluate_cond_name_refused =
  prog_88
    {|       EVALUATE N WHEN IS-YES ADD 1 TO N WHEN OTHER ADD 2 TO N END-EVALUATE.
       GOBACK RETURNING N.
|}

(** Lane 44 r3 (B4) control: EVALUATE TRUE WHEN <condition-name>
    is unchanged (FLAG-X set to "Y", arm taken). COBOL 1 on every
    exe. *)
let evaluate_true_cond_name =
  prog_88
    {|       MOVE "Y" TO FLAG-X.
       EVALUATE TRUE WHEN IS-YES ADD 1 TO N WHEN OTHER ADD 2 TO N END-EVALUATE.
       GOBACK RETURNING N.
|}

(** Lane 44 r3 (B4): WHEN <low> THRU <high> range comparison (the
    parser already accepts THRU in EVALUATE). COBOL 1 on INPUT-N=3
    (in [3,7]), 10 on INPUT-N=9 (OTHER). Same on every exe. *)
let evaluate_thru_range =
  prog
    {|       EVALUATE INPUT-N WHEN 3 THRU 7 ADD 1 TO N WHEN OTHER ADD 10 TO N END-EVALUATE.
       GOBACK RETURNING N.
|}

(** Lane 44 r3 (B5): unsupported jumps stay unsupported, but the
    parser reports a located error naming the structured
    alternative (pre-fix MAIN already refuses as a generic syntax
    error — no new refusal, clearer message). *)
let parse_go_to =
  prog
    {|       GO TO DONE-PARA.
       GOBACK RETURNING N.
|}
let parse_stop_run =
  prog
    {|       STOP RUN.
       GOBACK RETURNING N.
|}
let parse_exit_paragraph =
  prog
    {|       EXIT PARAGRAPH.
       GOBACK RETURNING N.
|}
let parse_exit_section =
  prog
    {|       EXIT SECTION.
       GOBACK RETURNING N.
|}

let int18 = "(program 1.1.0 (con integer 18))"
let int24 = "(program 1.1.0 (con integer 24))"

(** Shared prelude with NO declared counters: nested VARYING loops
    use implicit (undeclared) counters. *)
let prelude_implicit =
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

let prog_implicit body = prelude_implicit ^ body ^ postlude

(** Lane 44 r5 (F1, min/v1): nested inline PERFORM VARYING with
    UNDECLARED (implicit) counters keeps main's loop-local binding —
    the inner counter is the inner loop's own fix parameter, in no
    outer accumulator set. COBOL 18 (inner J sums 1+2+3 per outer
    iteration). Pre-fix MAIN and HEADL1 give 18; the f6 threading
    crashed with a free binder. *)
let implicit_nested_counter_read =
  prog_implicit
    {|       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 3
           PERFORM VARYING J FROM 1 BY 1 UNTIL J > 3
               ADD J TO N
           END-PERFORM
       END-PERFORM.
       GOBACK RETURNING N.
|}

(** Lane 44 r5 (F1, min/v4): same shape with the inner counter never
    read (write-free inner body). COBOL 9. Pre-fix MAIN and HEADL1
    give 9. *)
let implicit_nested_counter_unread =
  prog_implicit
    {|       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 3
           PERFORM VARYING J FROM 1 BY 1 UNTIL J > 3
               ADD 1 TO N
           END-PERFORM
       END-PERFORM.
       GOBACK RETURNING N.
|}

(** Lane 44 r5 (F1, min/v5): an implicit stand-alone counter loop
    followed by implicit nested counters. COBOL 24 (K sums 1+2+3,
    then 18 as above). Pre-fix MAIN and HEADL1 give 24. *)
let implicit_nested_outer_counter =
  prog_implicit
    {|       PERFORM VARYING K FROM 1 BY 1 UNTIL K > 3
           ADD K TO N
       END-PERFORM.
       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 3
           PERFORM VARYING J FROM 1 BY 1 UNTIL J > 3
               ADD J TO N
           END-PERFORM
       END-PERFORM.
       GOBACK RETURNING N.
|}

(** Lane 44 r5 (F1, r1 p2/c07b): the outer IF condition names
    INPUT-M, which the map linkage does not declare. Every loop exit
    is threadable now (inner map EXIT, outer EXIT after the inner
    loop), so the compiler reaches the condition and must refuse it
    located instead of lowering an unbound read to a free CPS
    binder. Pre-fix MAIN refuses on the EXIT position (old scanner
    text); the lane-44 exes up to HEAD3 crash with a free binder. *)
let implicit_counter_in_map_outer =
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
01 K PIC 9(5) VALUE 0.
01 KK PIC 9(5).
01 VV PIC 9(5).
01 WS-TABLE.
   05 NUMS PIC 9(5) OCCURS 4 TIMES VALUE ZERO.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 INPUT-DATA.
15 MP MAP-OF INTEGER TO INTEGER.
PROCEDURE DIVISION.
MAIN-LOGIC.
       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 3
         PERFORM VARYING KK, VV IN MP
           IF VV > I EXIT PERFORM END-IF
           ADD 1 TO N
         END-PERFORM
         ADD 10 TO M
         IF I = INPUT-M EXIT PERFORM END-IF
       END-PERFORM.
       COMPUTE N = N + M + I.
       GOBACK RETURNING N.
END CONTRACT PROBE.
|}

(** Lane 44 r5 (F2/N1, r2 q3/e11): WHEN <undeclared name> under a
    subject is main's located UndefinedCondition refusal, not a free
    CPS binder. Pre-fix MAIN refuses unlocated with the historical
    text; HEAD3 crashes with a free binder. *)
let evaluate_undeclared_when_item =
  {|IDENTIFICATION DIVISION.
CONTRACT-ID. PROBE.
SCRIPT-PURPOSE. SPENDING.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
COMPILER-TARGET. CARDANO-UPLC-V3.
DATA DIVISION.
WORKING-STORAGE SECTION.
01 N PIC 9(5) VALUE 0.
01 W PIC 9(3) VALUE 7.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 INPUT-DATA.
15 INPUT-N PIC 9(5).
PROCEDURE DIVISION.
MAIN-LOGIC.
       EVALUATE W WHEN NOPE ADD 1 TO N WHEN OTHER ADD 9 TO N END-EVALUATE.
       GOBACK RETURNING N.
END CONTRACT PROBE.
|}

(** Lane 86 r31 (ex F3/N6 refusal, now repaired): the EXIT PERFORM
    after a completed inner loop is threadable after all. COBOL
    oracle, hand-traced: I = 1 runs the inner loop to J = 4, I <> 2;
    I = 2 runs the inner loop to J = 4, then EXIT PERFORM leaves
    the outer loop with I = 2; N = J * 10 + I = 4 * 10 + 2 = 42.
    The r30 join repair (f5ac4a576) threads this shape, so HEAD
    evaluates 42 at default and -O1 (main-vs-branch evidence
    lane-86 r31: MAIN refuses / HEAD 42, pluc). MAIN keeps the
    pre-fix refusal (exit_outside_sub: EXIT PERFORM outside an
    enclosing PERFORM loop), pinned as the pre-fix record. *)
let exit_unthreadable_located =
  prog_search
    {|       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 5
         PERFORM VARYING J FROM 1 BY 1 UNTIL J > 3
           CONTINUE
         END-PERFORM
         IF I = 2 EXIT PERFORM END-IF
       END-PERFORM.
       COMPUTE N = J * 10 + I.
       GOBACK RETURNING N.
|}

(** Lane 44 r3 (REVIEW B1, p3/d01): EXIT PERFORM in a SEARCH AT END
    arm of the inner of two nested loops binds the inner loop now
    (the outer loop's own IF EXIT still binds the outer loop).
    COBOL 303 on INPUT-N=9 (AT END exits each inner first
    iteration: N=3, M=0, K=300), 399 on INPUT-N=7 (WHEN hits every
    inner iteration: N=9, M=90, K=300). Pre-fix MAIN refuses;
    HEADL1 bound the outer join on d1 (1). *)
let exit_search_inner_outer =
  prog_search
    {|       MOVE 7 TO NUMS(2).
       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 3
         PERFORM VARYING J FROM 1 BY 1 UNTIL J > 3
           ADD 1 TO N
           SEARCH NUMS
             AT END EXIT PERFORM
             WHEN NUMS(NUMS_IDX) = INPUT-N CONTINUE
           END-SEARCH
           ADD 10 TO M
         END-PERFORM
         ADD 100 TO K
         IF I = 9 EXIT PERFORM END-IF
       END-PERFORM.
       COMPUTE N = N + M + K.
       GOBACK RETURNING N.
|}

(** Lane 44 r3 (REVIEW N2, p2/c10): EXIT PERFORM in a SEARCH AT END
    arm of a single loop. COBOL 337 on INPUT-N=7 (WHEN hits every
    iteration: N=3, M=330, I=4), 2 on INPUT-N=9 (AT END exits the
    first iteration: N=1, M=0, I=1). Pre-fix MAIN and HEADL1
    refuse. *)
let exit_search_at_end_single =
  prog_search
    {|       MOVE 7 TO NUMS(2).
       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 3
         ADD 1 TO N
         SEARCH NUMS
           AT END EXIT PERFORM
           WHEN NUMS(NUMS_IDX) = INPUT-N ADD 10 TO M
         END-SEARCH
         ADD 100 TO M
       END-PERFORM.
       COMPUTE N = N + M + I.
       GOBACK RETURNING N.
|}

(** Lane 44 r3 (REVIEW B1, p3/d03): EXIT PERFORM in a SEARCH WHEN
    arm of a single loop. COBOL 2 on INPUT-N=7 (WHEN hits at I=1:
    N=1, M=0, I=1), 337 on INPUT-N=9 (AT END every iteration: N=3,
    M=330, I=4). Pre-fix MAIN and HEADL1 refuse. *)
let exit_search_when_single =
  prog_search
    {|       MOVE 7 TO NUMS(2).
       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 3
         ADD 1 TO N
         SEARCH NUMS
           AT END ADD 10 TO M
           WHEN NUMS(NUMS_IDX) = INPUT-N EXIT PERFORM
         END-SEARCH
         ADD 100 TO M
       END-PERFORM.
       COMPUTE N = N + M + I.
       GOBACK RETURNING N.
|}

(** Lane 44 r3 (p5/e02): single loop whose join exists through an
    IF EXIT; the SEARCH AT END EXIT binds the same loop. COBOL 2
    on INPUT-N=9 (N=1, M=0, I=1), 37 on INPUT-N=7 (N=3, M=30,
    I=4). Pre-fix MAIN gives 13 on d1 (flag-era fall-through). *)
let exit_search_if_join =
  prog_search
    {|       MOVE 7 TO NUMS(2).
       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 3
         ADD 1 TO N
         SEARCH NUMS
           AT END EXIT PERFORM
           WHEN NUMS(NUMS_IDX) = INPUT-N CONTINUE
         END-SEARCH
         ADD 10 TO M
         IF I = 9 EXIT PERFORM END-IF
       END-PERFORM.
       COMPUTE N = N + M + I.
       GOBACK RETURNING N.
|}

(** Lane 44 r3 (REVIEW N3): EXIT PERFORM in an EVALUATE MATCHING
    arm. COBOL 1 on the Constr-0 datum (EXIT at I=1: N=0, I=1),
    61 on the Constr-1 datum (OTHER then +10 every iteration:
    N=55, I=6). Pre-fix MAIN and HEADL1 refuse. *)
let exit_matching_arm =
  prog_data
    {|       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 5
         EVALUATE MATCHING D WHEN CONSTR 0 (X) EXIT PERFORM WHEN OTHER ADD 1 TO N END-EVALUATE
         ADD 10 TO N
       END-PERFORM.
       COMPUTE N = N + I.
       GOBACK RETURNING N.
|}

(** Lane 44 r3 (A1): EXIT PERFORM in a NOT ON SIZE ERROR arm fires:
    the handler is sequenced unconditionally, so the first
    iteration exits at once. COBOL 2 (N=1, M=0, I=1). Pre-fix MAIN
    and HEADL1 refuse (the old scanner missed size-error arms). *)
let exit_not_on_size_error =
  prog
    {|       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 3
         ADD 1 TO N NOT ON SIZE ERROR EXIT PERFORM END-ADD
         ADD 10 TO M
       END-PERFORM.
       COMPUTE N = N + M + I.
       GOBACK RETURNING N.
|}

(** Lane 44 r3 (A1): EXIT PERFORM in an ON SIZE ERROR arm is dead
    code by documented design — UPLC integers are unbounded, so
    SIZE ERROR can never trigger natively and the ON handler is
    dropped at lowering (transform.ml: "UPLC has unbounded integers
    — ON SIZE ERROR can never trigger natively"); the loop runs to
    completion. COBOL 37 with small operands (no overflow either):
    N=3, M=30, I=4. Identical on every exe, including pre-fix
    MAIN. *)
let exit_on_size_error_dead =
  prog
    {|       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 3
         ADD 1 TO N ON SIZE ERROR EXIT PERFORM END-ADD
         ADD 10 TO M
       END-PERFORM.
       COMPUTE N = N + M + I.
       GOBACK RETURNING N.
|}

(** Lane 44 r3 (A4/P1, p3/d07): the inner VARYING counter survives
    the outer loop — the outer write set threads it. COBOL 643
    (N=6, J=4, I=3). Pre-fix MAIN and HEADL1 read a stale J (603). *)
let exit_nested_counter_after =
  prog_search
    {|       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 2
         PERFORM VARYING J FROM 1 BY 1 UNTIL J > 3
           ADD 1 TO N
         END-PERFORM
       END-PERFORM.
       COMPUTE N = N * 100 + J * 10 + I.
       GOBACK RETURNING N.
|}

(** Lane 44 r3 (A4/P1, p3/d08): inner EXIT plus the counter read
    after the outer loop. COBOL 423 (N=4, J=2, I=3). Pre-fix MAIN
    and HEADL1 read a stale J (403). *)
let exit_nested_counter_inner_exit =
  prog_search
    {|       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 2
         PERFORM VARYING J FROM 1 BY 1 UNTIL J > 3
           ADD 1 TO N
           IF J = 2 EXIT PERFORM END-IF
         END-PERFORM
       END-PERFORM.
       COMPUTE N = N * 100 + J * 10 + I.
       GOBACK RETURNING N.
|}

(** Lane 44 r3 (A4/P2, p3/d10): OCCURS element writes inside a loop
    are visible after the loop — the write set threads the base
    table. COBOL 6 (1+2+0+0+3). Pre-fix MAIN and HEADL1 lose the
    writes (3). *)
let exit_table_write_after =
  prog_search
    {|       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 2
         MOVE I TO NUMS(I)
       END-PERFORM.
       COMPUTE N = NUMS(1) + NUMS(2) + NUMS(3) + NUMS(4) + I.
       GOBACK RETURNING N.
|}

(** Lane 44 r3 (A4/P2, p2/c28): table write with an EXIT in the
    loop. COBOL 6. Pre-fix MAIN gives 4, HEADL1 3 (writes lost). *)
let exit_table_write_inner_exit =
  prog_search
    {|       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 4
         IF I = 3 EXIT PERFORM END-IF
         MOVE I TO NUMS(I)
       END-PERFORM.
       COMPUTE N = NUMS(1) + NUMS(2) + NUMS(3) + NUMS(4) + I.
       GOBACK RETURNING N.
|}

(** Lane 44 r3 (A4/P1, p2/c23): inner and outer EXITs with the
    counter read after both loops. COBOL 116. Pre-fix MAIN refuses
    (old scanner), HEADL1 reads a stale J (114). *)
let exit_nested_counter_outer_else =
  prog_search
    {|       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 5
         PERFORM VARYING J FROM 1 BY 1 UNTIL J > 5
           IF J = 2 EXIT PERFORM END-IF
           ADD 1 TO N
         END-PERFORM
         IF I = 2
           EXIT PERFORM
         ELSE
           ADD 10 TO M
         END-IF
         ADD 100 TO K
       END-PERFORM.
       COMPUTE N = N + M + K + I + J.
       GOBACK RETURNING N.
|}

(** Lane 44 r3 (A4/P1, p2/c35): UNTIL outer loop with an inner
    VARYING loop, counter read after. COBOL 11. Pre-fix MAIN and
    HEADL1 read a stale J (7). *)
let exit_nested_until_reads_counter =
  prog_search
    {|       PERFORM UNTIL N > 4
         ADD 1 TO I
         PERFORM VARYING J FROM 1 BY 1 UNTIL J > 3
           ADD 1 TO N
           IF N = 2 EXIT PERFORM END-IF
         END-PERFORM
       END-PERFORM.
       COMPUTE N = N + I + J.
       GOBACK RETURNING N.
|}

(** Lane 44 r3 (A4/P1, p2/c40): inner EXIT and halt arms with the
    counter read after. COBOL 19 on (2,0), 1 on (9,2) (halt at J=2
    in the first iteration), 69 on (0,0). Pre-fix MAIN refuses (old
    scanner); HEADL1 reads a stale J (16/1/66). *)
let exit_nested_exit_halt_arms =
  prog_search
    {|       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 5
         PERFORM VARYING J FROM 1 BY 1 UNTIL J > 5
           IF J = INPUT-M GOBACK RETURNING N END-IF
           IF J > 2 EXIT PERFORM END-IF
           ADD 1 TO N
         END-PERFORM
         IF I = INPUT-N EXIT PERFORM END-IF
         ADD 10 TO M
       END-PERFORM.
       COMPUTE N = N + M + I + J.
       GOBACK RETURNING N.
|}

(** Lane 44 r3 (A4/P1, p2/c43): both loops exit with the counter
    read after. COBOL 32. Pre-fix MAIN refuses (old scanner),
    HEADL1 reads a stale J (29). *)
let exit_nested_same_iter =
  prog_search
    {|       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 4
         PERFORM VARYING J FROM 1 BY 1 UNTIL J > 4
           ADD 1 TO N
           IF J = I EXIT PERFORM END-IF
         END-PERFORM
         IF J = 3 EXIT PERFORM END-IF
         ADD 10 TO M
       END-PERFORM.
       COMPUTE N = N + M + I + J.
       GOBACK RETURNING N.
|}

(** Lane 44 r6 (review R3 B2): probe header with MP MAP-OF and D
    USAGE DATA linkage fields, shared by the MATCHING review
    program. *)
let prelude_probe =
  {|IDENTIFICATION DIVISION.
CONTRACT-ID. PROBE.
SCRIPT-PURPOSE. SPENDING.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
COMPILER-TARGET. CARDANO-UPLC-V3.
DATA DIVISION.
WORKING-STORAGE SECTION.
01 N PIC 9(6) VALUE 0.
01 M PIC 9(6) VALUE 0.
01 W PIC 9(3) VALUE 7.
01 TXT PIC X(8) VALUE "ABC ABC ".
01 FLAG-X PIC X(1) VALUE "Y".
  88 IS-YES VALUE "Y".
01 REC-X.
  05 FIELD-X PIC 9(3) VALUE 7.
01 TAB-X.
  05 NUMS PIC 9(3) OCCURS 3 TIMES VALUE 7.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 INPUT-DATA.
15 INPUT-N PIC 9(5).
15 MP MAP-OF INTEGER TO INTEGER.
15 D USAGE DATA.
PROCEDURE DIVISION.
MAIN-LOGIC.
|}

let prog_probe body = prelude_probe ^ body ^ postlude

(** Datum with D = Constr 0 [TxOutRef #00/0] (the review's .args). *)
let dprobe_utxo =
  datum_arg "Constr 0 [I 0, Map [], Constr 0 [Constr 0 [B #00, I 0]]]"

let int00 = "(program 1.1.0 (con integer 0))"

(** Lane 44 r6 (review R3 B1): implicit local bound by MOVE inside
    a NOT ON SIZE ERROR handler, read in the same handler (ADD).
    COBOL 1 (M=1). Pre-fix HEAD (r5) newly refused; MAIN compiles. *)
let handler_add_not_on_size =
  prog
    {|       ADD 1 TO N
        NOT ON SIZE ERROR
        MOVE 7 TO LOCAL-X
        IF LOCAL-X = 7 ADD 1 TO M END-IF
        END-ADD.
       GOBACK RETURNING M.
|}

(** Lane 44 r6 (review R3 B1): SUBTRACT variant. COBOL 1.
   Lane 86: SUBTRACT 1 FROM N with N PIC 9(5) VALUE 0 is a size error
   (unsigned receiver rejects the negative result), so the NOT ON SIZE
   ERROR handler is skipped and M stays 0 (probe-verified pluc:
   HEAD (con integer 0), BASE (con integer 1)). *)
let handler_subtract_not_on_size =
  prog
    {|       SUBTRACT 1 FROM N
        NOT ON SIZE ERROR
        MOVE 7 TO LOCAL-X
        IF LOCAL-X = 7 ADD 1 TO M END-IF
        END-SUBTRACT.
       GOBACK RETURNING M.
|}

(** Lane 44 r6 (review R3 B1): COMPUTE variant. COBOL 1. *)
let handler_compute_not_on_size =
  prog
    {|       COMPUTE N = 1
        NOT ON SIZE ERROR
        MOVE 7 TO LOCAL-X
        IF LOCAL-X = 7 ADD 1 TO M END-IF
        END-COMPUTE.
       GOBACK RETURNING M.
|}

(** Lane 44 r6 (review R3 B1, other hook arm): the literal on the
    left, the handler-bound name on the right. COBOL 1. *)
let handler_rhs =
  prog
    {|       ADD 1 TO N NOT ON SIZE ERROR MOVE 7 TO LOCAL-X IF 7 = LOCAL-X ADD 1 TO M END-IF END-ADD.
       GOBACK RETURNING M.
|}

(** Lane 44 r6 (review R3 B1, boolean hook arm): MOVE TRUE binds,
    LOCAL-X = TRUE reads. COBOL 1. *)
let handler_bool =
  prog
    {|       ADD 1 TO N NOT ON SIZE ERROR MOVE TRUE TO LOCAL-X IF LOCAL-X = TRUE ADD 1 TO M END-IF END-ADD.
       GOBACK RETURNING M.
|}

(** Lane 44 r6 (B1 control): the ON SIZE ERROR handler is dropped
    at lowering (UPLC integers are unbounded), so the MOVE and the
    read vanish with it — M stays 0 on every exe. *)
let handler_on_size_dropped =
  prog
    {|       ADD 1 TO N
        ON SIZE ERROR
        MOVE 7 TO LOCAL-X
        IF LOCAL-X = 7 ADD 1 TO M END-IF
        END-ADD.
       GOBACK RETURNING M.
|}

(** Lane 44 r6 (review R3 B2): MATCHING arm binder read in a
    PERFORMed paragraph (BIND-X = CURRENT-SPENDING-UTXO holds for
    the Constr-0 datum). COBOL 1. Pre-fix HEAD newly refused. *)
let matching_para_utxo =
  prog_probe
    {|       EVALUATE MATCHING D WHEN CONSTR 0 (BIND-X)
       PERFORM CHECK-X
       WHEN OTHER CONTINUE END-EVALUATE.
       GOBACK RETURNING N.
CHECK-X.
       IF BIND-X = CURRENT-SPENDING-UTXO ADD 1 TO N END-IF.
|}

(** Lane 44 r6 (review R3 B3): explicit SEARCH VARYING binder read
    in a PERFORMed paragraph (index 1 hits). COBOL 1. *)
let search_para_index =
  prog_search
    {|       SEARCH NUMS VARYING SEARCH-X AT END CONTINUE WHEN SEARCH-X = 1 PERFORM CHECK-X END-SEARCH.
       GOBACK RETURNING N.
CHECK-X.
       IF SEARCH-X = 1 ADD 1 TO N END-IF.
|}

(** Lane 44 r6 (review R3 B3): generated TABLE_IDX binder read in
    a PERFORMed paragraph. COBOL 1. *)
let search_auto_para_index =
  prog_search
    {|       SEARCH NUMS AT END CONTINUE WHEN NUMS_IDX = 1 PERFORM CHECK-X END-SEARCH.
       GOBACK RETURNING N.
CHECK-X.
       IF NUMS_IDX = 1 ADD 1 TO N END-IF.
|}

(** Lane 44 r6: genuinely undeclared name in IF (LHS) keeps the
    located refusal (no BE-CPS-WF). Pre-fix MAIN crashes with a
    free-variable compiler bug. *)
let undeclared_if =
  prog
    {|       IF NOPE = 1 ADD 1 TO N END-IF.
       GOBACK RETURNING N.
|}

(** Lane 44 r6: genuinely undeclared name on the RHS keeps the
    located refusal. *)
let undeclared_rhs =
  prog
    {|       IF N = NOPE ADD 1 TO N END-IF.
       GOBACK RETURNING N.
|}

(** Lane 44 r6: genuinely undeclared name in UNTIL keeps the
    located refusal. *)
let undeclared_until =
  prog
    {|       PERFORM UNTIL NOPE > 3
         ADD 1 TO N
       END-PERFORM.
       GOBACK RETURNING N.
|}

(** Lane 44 r7 (G1): PERFORM 3 TIMES runs the body exactly three
    times. COBOL 3. MAIN cannot parse TIMES. *)
let times_literal =
  prog
    {|       PERFORM 3 TIMES
         ADD 1 TO N
       END-PERFORM.
       GOBACK RETURNING N.
|}

(** Lane 44 r7 (G1): PERFORM 0 TIMES runs zero times. COBOL 0. *)
let times_zero =
  prog
    {|       PERFORM 0 TIMES
         ADD 1 TO N
       END-PERFORM.
       GOBACK RETURNING N.
|}

(** Lane 44 r7 (G1): a negative count runs zero times (n <= 0 runs
    zero times). COBOL 0. *)
let times_neg =
  prog
    {|       COMPUTE K = 0 - 5.
       PERFORM K TIMES
         ADD 1 TO N
       END-PERFORM.
       GOBACK RETURNING N.
|}

(** Lane 44 r7 (G1): the count reads a LINKAGE data item
    (INPUT-N = 3). COBOL 3. *)
let times_dataitem =
  prog
    {|       PERFORM INPUT-N TIMES
         ADD 1 TO N
       END-PERFORM.
       GOBACK RETURNING N.
|}

(** Lane 44 r7 (G1): out-of-line PERFORM para n TIMES runs the
    paragraph n times (desugared at parse time). COBOL 103. *)
let times_outline =
  prog
    {|       PERFORM PA 3 TIMES.
       ADD 100 TO N.
       GOBACK RETURNING N.
PA.
       ADD 1 TO N.
|}

(** Lane 44 r7 (G1): TIMES nested in VARYING multiplies the trips.
    COBOL 6. *)
let times_nested_varying =
  prog
    {|       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 2
         PERFORM 3 TIMES
           ADD 1 TO N
         END-PERFORM
       END-PERFORM.
       GOBACK RETURNING N.
|}

(** Lane 44 r7 (G1): the trip count is bound once at loop entry — a
    body write to the count item does not change the trip count
    (K = 3 at entry, body raises K to 6). COBOL 3. *)
let times_count_fixed =
  prog
    {|       MOVE 3 TO K.
       PERFORM K TIMES
         ADD 1 TO K
         ADD 1 TO N
       END-PERFORM.
       GOBACK RETURNING N.
|}

(** Lane 44 r7 (G1): WITH TEST AFTER runs the body before the first
    test — the condition holds at entry (0 < 2) yet the body still
    runs once. COBOL 1. *)
let times_after_once =
  prog
    {|       PERFORM WITH TEST AFTER UNTIL I < 2
         ADD 1 TO I
         ADD 1 TO N
       END-PERFORM.
       GOBACK RETURNING N.
|}

(** Lane 44 r7 (G1): WITH TEST AFTER normal termination. COBOL 3. *)
let times_after_normal =
  prog
    {|       PERFORM WITH TEST AFTER UNTIL I > 2
         ADD 1 TO I
         ADD 1 TO N
       END-PERFORM.
       GOBACK RETURNING N.
|}

(** Lane 44 r7 (G1), re-pinned lane 86 r34: EXIT PERFORM CYCLE
    skips the rest of the iteration (I = 3 adds nothing). COBOL 5:
    I = 1,2 add (N = 2), I = 3 cycles, I = 4,5 add (N = 4), I = 6
    adds (N = 5), then the test at I = 6 passes and the loop ends.
    WITH TEST AFTER tests the pre-step counter (body, test,
    step-if-false — GnuCOBOL §7.8.29.3, review r33 B1), so the
    I = 6 body runs; the r33 pin of 4 stepped before testing. *)
let cycle_test_after =
  prog
    {|       PERFORM WITH TEST AFTER VARYING I FROM 1 BY 1 UNTIL I > 5
         IF I = 3 EXIT PERFORM CYCLE END-IF
         ADD 1 TO N
       END-PERFORM.
       GOBACK RETURNING N.
|}

(** Lane 44 r7 (G1): CYCLE on the last iteration ends the loop with
    the accumulated state (I = 3 adds nothing). COBOL 2. *)
let cycle_last =
  prog
    {|       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 3
         IF I = 3 EXIT PERFORM CYCLE END-IF
         ADD 1 TO N
       END-PERFORM.
       GOBACK RETURNING N.
|}

(** Lane 44 r7 (G1): CYCLE inside an inline loop of a PERFORMed
    paragraph threads the paragraph caller's rest (regression cell
    for the r7 splice fix: the cycle join's exits live in the join
    argument, which [splice_kernel] used to ignore, dropping the
    loop's writes). COBOL 2. *)
let cycle_para_inline =
  prog
    {|       PERFORM PA.
       GOBACK RETURNING N.
PA.
       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 3
         IF I = 2 EXIT PERFORM CYCLE END-IF
         ADD 1 TO N
       END-PERFORM.
|}

(** Lane 44 r7 (G1): EXIT PERFORM inside TIMES ends the loop early.
    COBOL 20. *)
let exit_in_times =
  prog
    {|       PERFORM 5 TIMES
         ADD 1 TO I
         IF I = 3 EXIT PERFORM END-IF
         ADD 10 TO N
       END-PERFORM.
       GOBACK RETURNING N.
|}

(** Lane 44 r7 (G1): nested TIMES inside VARYING with writes after
    the inner loop — the round-3 write-set repair in combination
    (2 per outer iteration, M = 10/20, N = 2/4). COBOL 24. *)
let times_nested_writes =
  prog
    {|       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 2
         PERFORM 2 TIMES
           ADD 1 TO N
         END-PERFORM
         ADD 10 TO M
       END-PERFORM.
       COMPUTE N = N + M.
       GOBACK RETURNING N.
|}

(** Lane 44 r7 (G1): EXIT PERFORM CYCLE outside any inline loop is
    a located refusal. MAIN cannot parse CYCLE. *)
let cycle_outside =
  prog
    {|       IF INPUT-N = 0 EXIT PERFORM CYCLE END-IF.
       GOBACK RETURNING N.
|}

(** Lane 44 r7 (G1): EXIT PERFORM CYCLE directly in a paragraph body
    (not in an inline loop) is a located refusal. *)
let cycle_para_bare =
  prog
    {|       PERFORM PA.
       GOBACK RETURNING N.
PA.
       EXIT PERFORM CYCLE.
|}

(** Lane 86 r33, re-pinned lane 86 r34 (review r33 B1): WITH
    TEST AFTER VARYING runs body, test, step-if-false (GnuCOBOL
    §7.8.29.3) — four bodies at I = 1,2,3,4 (N = 4); the test at
    I = 4 passes, so the loop exits with I = 4. COBOL 44; the r33
    pin of 34 stepped before testing (review r30 y12 oracle 230
    was wrong; COBOL and main give 330). *)
let after_varying_16 =
  prog
    {|       PERFORM WITH TEST AFTER VARYING I FROM 1 BY 1 UNTIL I > 3
         ADD 1 TO N
       END-PERFORM.
       COMPUTE M = N * 10 + I.
       GOBACK RETURNING M.
|}

(** Lane 86 r33, re-pinned lane 86 r34 (review r33 B1): the
    first test already holds, yet the body runs once (N = 1);
    the test at I = 1 passes, so the loop exits with I = 1.
    COBOL 11; the r33 pin of 12 stepped before testing. *)
let after_varying_17 =
  prog
    {|       PERFORM WITH TEST AFTER VARYING I FROM 1 BY 1 UNTIL I >= 1
         ADD 1 TO N
       END-PERFORM.
       COMPUTE M = N * 10 + I.
       GOBACK RETURNING M.
|}

(** Lane 86 r33, re-pinned lane 86 r34 (review r33 B1):
    UNTIL I = 1 holds at entry and the body runs once (N = 1) —
    then the test at I = 1 passes, so the loop exits with I = 1
    (GnuCOBOL §7.8.29.3 body-test-step). COBOL 1; the r33
    diverge pin stepped before testing (the t03 probe terminates
    with 101). *)
let after_eq_initial =
  prog
    {|       PERFORM WITH TEST AFTER VARYING I FROM 1 BY 1 UNTIL I = 1
         ADD 1 TO N
       END-PERFORM.
       GOBACK RETURNING N.
|}

(** Lane 86 r33, re-pinned lane 86 r34 (review r33 B1):
    CYCLE under TEST AFTER skips the I = 2 add; the pre-step
    counter is tested, so the I = 4 body runs (N = 1+3+4 = 8,
    I = 4). COBOL 84; the r33 pin of 44 stepped before testing. *)
let cycle_after =
  prog
    {|       PERFORM WITH TEST AFTER VARYING I FROM 1 BY 1 UNTIL I > 3
         IF I = 2 EXIT PERFORM CYCLE END-IF
         ADD I TO N
       END-PERFORM.
       COMPUTE M = N * 10 + I.
       GOBACK RETURNING M.
|}

(** Lane 86 r33, re-pinned lane 86 r34 (review r33 B1): the
    CYCLE / TEST AFTER loop nested in TIMES (the inner counter
    restarts per trip; per trip N gains 8 with I = 4, M gains 10:
    N = 16, M = 20 at the end). COBOL 40; the r33 pin of 32
    stepped before testing. *)
let cycle_after_in_times =
  prog
    {|       PERFORM 2 TIMES
         PERFORM WITH TEST AFTER VARYING I FROM 1 BY 1 UNTIL I > 3
           IF I = 2 EXIT PERFORM CYCLE END-IF
           ADD I TO N
         END-PERFORM
         ADD 10 TO M
       END-PERFORM.
       COMPUTE N = N + M + I.
       GOBACK RETURNING N.
|}

(** Lane 86 r34 (review r33 B1, probe t01): WITH TEST AFTER
    VARYING tests the pre-step counter (GnuCOBOL §7.8.29.3
    body-test-step) — four bodies at I = 1,2,3,4 (N = 4); the
    test at I = 4 passes, so the loop exits with I = 4. COBOL
    404; the r33 step-before-testing order gave 304, and review
    r30 y12 oracle 230 was wrong (COBOL and main give 330). *)
let after_varying_t01 =
  prog
    {|       PERFORM WITH TEST AFTER VARYING I FROM 1 BY 1 UNTIL I > 3
         ADD 1 TO N
       END-PERFORM.
       COMPUTE M = N * 100 + I.
       GOBACK RETURNING M.
|}

(** Lane 86 r34 (review r33 B1, probe t06): a TEST AFTER body
    that writes the loop counter through a checked ON SIZE ERROR
    arm compiles (the r33 [CBL-86] interim refusal is lifted —
    main gives 306) and follows the COBOL body-test-step order:
    each iteration steps I by 1 in the body and the VARYING step
    advances it past the body, so after three bodies I = 6 passes
    the test and the loop exits with N = 3. COBOL 306. *)
let after_arm_counter_value =
  prog
    {|       PERFORM WITH TEST AFTER VARYING I FROM 1 BY 1 UNTIL I > 5
         ADD 1 TO I ON SIZE ERROR MOVE 1 TO M END-ADD
         ADD 1 TO N
       END-PERFORM.
       COMPUTE J = N * 100 + I.
       GOBACK RETURNING J.
|}

(** Lane 44 r9 (review R5 B2): a negative literal count out-of-line
    runs zero times, like the inline form. COBOL 0. *)
let negative_outline =
  prog
    {|       PERFORM PA -2 TIMES.
       GOBACK RETURNING N.
PA.
       ADD 1 TO N.
|}

(** Lane 44 r9 (review R5 B3): an alphanumeric TIMES count is a
    located refusal (it used to compile, then fault in the
    backend with a type mismatch). MAIN cannot parse TIMES. *)
let times_alnum =
  replace_all prelude ~sub:"01 J PIC 9(5) VALUE 0."
    ~rep:"01 J PIC 9(5) VALUE 0.\n01 TXT PIC X(1) VALUE \"A\"."
  ^ {|       PERFORM TXT TIMES
         ADD 1 TO N
       END-PERFORM.
       GOBACK RETURNING N.
|}
  ^ postlude

(** Lane 44 r9 (review R5 B3): an undeclared TIMES count is the
    located undeclared-name refusal (it used to die as an
    unlocated BE-CPS-WF free variable). MAIN cannot parse TIMES. *)
let times_missing =
  prog
    {|       PERFORM NOPE TIMES
         ADD 1 TO N
       END-PERFORM.
       GOBACK RETURNING N.
|}

(** Lane 44 r7 (N2): a jump phrase opening a statement still hints.
    MAIN reports a generic syntax error for FOO. *)
let n2_pos =
  prog
    {|       GO TO FOO.
       GOBACK RETURNING N.
|}

(** Lane 44 r7 (N2): a `*` that is not followed by `>` never starts
    a comment — the multiply star stays code, the `*>` comment is
    cut, and no STOP RUN hint fires from the comment. The absent
    pin fails if the hint regresses. MAIN agrees. *)
let n2_j08b =
  prog
    {|       COMPUTE N = N * 2 2 *> STOP RUN here
       GOBACK RETURNING N.
|}

(** Lane 44 r7 (N2): a data item named GO mid-statement
    (`MOVE GO TO N M.`) is not a jump — no GO TO hint fires. The
    absent pin fails if the hint regresses. MAIN agrees. *)
let n2_go =
  replace_all prelude ~sub:"01 K PIC 9(5) VALUE 0."
    ~rep:"01 K PIC 9(5) VALUE 0.\n01 GO PIC 9(5) VALUE 2."
  ^ {|       MOVE GO TO N M.
       GOBACK RETURNING N.
|}
  ^ postlude

(** Lane 44 r7 (N3/P7): EVALUATE FALSE is a located refusal (TRUE
    semantics would silently test the wrong polarity). MAIN
    evaluates it with TRUE semantics (N = 1). *)
let n3_false =
  prog
    {|       EVALUATE FALSE WHEN 1 = 1 ADD 1 TO N END-EVALUATE.
       GOBACK RETURNING N.
|}

(** Lane 44 r7 (N3/P7): EVALUATE FALSE WHEN <condition> is the same
    located refusal (MAIN evaluates with TRUE semantics, N = 1). *)
let n3_false_when =
  prog
    {|       EVALUATE FALSE WHEN I = INPUT-N ADD 1 TO N WHEN OTHER ADD 10 TO N END-EVALUATE.
       GOBACK RETURNING N.
|}

(** Lane 86 r31 (ex N4/P5 limit, now repaired): a trailing
    write-free inline inner loop. COBOL oracle, hand-traced: the
    outer loop runs I = 1,2,3 and exits with I = 4; the inner loop
    completes each time and exits with J = 4 (its CONTINUE body
    writes nothing but the counter still advances); N = J * 10 + I
    = 4 * 10 + 4 = 44. The r30 join repair (f5ac4a576, threading
    enclosing body-read names as join params) threads the counter
    out of unit-valued loops, so HEAD evaluates 44 at default and
    -O1 (main-vs-branch evidence lane-86 r31: MAIN 4 / HEAD 44,
    pluc). MAIN keeps the old wrong 4, pinned as the pre-fix
    record. *)
let n4_writefree =
  prog
    {|       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 3
         PERFORM VARYING J FROM 1 BY 1 UNTIL J > 3 CONTINUE END-PERFORM
       END-PERFORM.
       COMPUTE N = J * 10 + I.
       GOBACK RETURNING N.
|}

(** Lane 44 r7 (P6): ADD into a numeric OCCURS element unwraps the
    element (pre-fix: compiles, pluc faults with a type
    mismatch). COBOL 5. *)
let p6_add_dest =
  prog_search
    {|       ADD 5 TO NUMS (2)
       MOVE NUMS (2) TO N
       GOBACK RETURNING N.
|}

(** Lane 44 r7 (P6): SUBTRACT with a numeric OCCURS element source
    (and ADD into an element: -10 + 5). COBOL -5. *)
let p6_sub_src =
  prog_search
    {|       ADD 10 TO NUMS (3)
       SUBTRACT NUMS (3) FROM N
       ADD 5 TO N
       GOBACK RETURNING N.
|}

(** Lane 44 r7 (P6): ADD with an alphanumeric (PIC X) element
    source is a located TYPE001 refusal on both exes (the type
    checker fires before lowering). *)
let p6_alnum_src =
  replace_all prelude_search
    ~sub:"05 NUMS PIC 9(5) OCCURS 4 TIMES VALUE ZERO."
    ~rep:"05 WORDS PIC X(4) OCCURS 4 TIMES."
  ^ {|       ADD WORDS (2) TO N
       GOBACK RETURNING N.
|}
  ^ postlude

(** Lane 44 r7 (P6): ADD into an alphanumeric element destination
    is the same located TYPE001 refusal on both exes. *)
let p6_alnum_dest =
  replace_all prelude_search
    ~sub:"05 NUMS PIC 9(5) OCCURS 4 TIMES VALUE ZERO."
    ~rep:"05 WORDS PIC X(4) OCCURS 4 TIMES."
  ^ {|       ADD 5 TO WORDS (2)
       GOBACK RETURNING N.
|}
  ^ postlude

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
               ~sub:exit_outside_sub_head ~mainsub:exit_outside_sub;
        "exit_para_toplevel"
        >:: check_refusal "exit_para_toplevel" ~source:exit_para_toplevel
               ~datum:d00 ~sub:exit_outside_sub_head
               ~mainsub:exit_outside_sub;
        (* Lane 44 r3 (A1/B1): SEARCH-arm exits bind the right loop. *)
        "exit_search_inner_outer_d1"
        >:: check_value "exit_search_inner_outer_d1"
               ~source:exit_search_inner_outer ~datum:d9_0 ~head:int303
               ~main:(`Refuse exit_outside_sub);
        "exit_search_inner_outer_d2"
        >:: check_value "exit_search_inner_outer_d2"
               ~source:exit_search_inner_outer ~datum:d7_0 ~head:int399
               ~main:(`Refuse exit_outside_sub);
        "exit_search_at_end_single_d1"
        >:: check_value "exit_search_at_end_single_d1"
               ~source:exit_search_at_end_single ~datum:d7_0 ~head:int337
               ~main:(`Refuse exit_outside_sub);
        "exit_search_at_end_single_d2"
        >:: check_value "exit_search_at_end_single_d2"
               ~source:exit_search_at_end_single ~datum:d9_0 ~head:int02
               ~main:(`Refuse exit_outside_sub);
        "exit_search_when_single_d1"
        >:: check_value "exit_search_when_single_d1"
               ~source:exit_search_when_single ~datum:d7_0 ~head:int02
               ~main:(`Refuse exit_outside_sub);
        "exit_search_when_single_d2"
        >:: check_value "exit_search_when_single_d2"
               ~source:exit_search_when_single ~datum:d9_0 ~head:int337
               ~main:(`Refuse exit_outside_sub);
        "exit_search_if_join_d1"
        >:: check_value "exit_search_if_join_d1"
               ~source:exit_search_if_join ~datum:d9_0 ~head:int02
               ~main:(`Value int13);
        "exit_search_if_join_d2"
        >:: check_value "exit_search_if_join_d2"
               ~source:exit_search_if_join ~datum:d7_0 ~head:int37
               ~main:(`Value int37);
        (* Lane 44 r3 (A1/N3): EVALUATE MATCHING arm exit. *)
        "exit_matching_arm_d1"
        >:: check_value "exit_matching_arm_d1" ~source:exit_matching_arm
               ~datum:dmatch_hit ~head:int01
               ~main:(`Refuse exit_outside_sub);
        "exit_matching_arm_d2"
        >:: check_value "exit_matching_arm_d2" ~source:exit_matching_arm
               ~datum:dmatch_miss ~head:int61
               ~main:(`Refuse exit_outside_sub);
        (* Lane 44 r3 (A1): size-error arms. *)
        "exit_not_on_size_error"
        >:: check_value "exit_not_on_size_error"
               ~source:exit_not_on_size_error ~datum:d00 ~head:int02
               ~main:(`Refuse exit_outside_sub);
        "exit_on_size_error_dead"
        >:: check_value "exit_on_size_error_dead"
               ~source:exit_on_size_error_dead ~datum:d00 ~head:int37
               ~main:(`Value int37);
        (* Lane 44 r3 (A4): inner-counter and table-write threading. *)
        "exit_nested_counter_after"
        >:: check_value "exit_nested_counter_after"
               ~source:exit_nested_counter_after ~datum:d00 ~head:int643
               ~main:(`Value int603);
        "exit_nested_counter_inner_exit"
        >:: check_value "exit_nested_counter_inner_exit"
               ~source:exit_nested_counter_inner_exit ~datum:d00
               ~head:int423 ~main:(`Value int403);
        "exit_table_write_after"
        >:: check_value "exit_table_write_after"
               ~source:exit_table_write_after ~datum:d00 ~head:int06
               ~main:(`Value int03);
        "exit_table_write_inner_exit"
        >:: check_value "exit_table_write_inner_exit"
               ~source:exit_table_write_inner_exit ~datum:d00 ~head:int06
               ~main:(`Value int04);
        "exit_nested_counter_outer_else"
        >:: check_value "exit_nested_counter_outer_else"
               ~source:exit_nested_counter_outer_else ~datum:d00
               ~head:int116 ~main:(`Refuse exit_outside_sub);
        "exit_nested_until_reads_counter"
        >:: check_value "exit_nested_until_reads_counter"
               ~source:exit_nested_until_reads_counter ~datum:d00
               ~head:int11 ~main:(`Value int07);
        "exit_nested_exit_halt_arms_d1"
        >:: check_value "exit_nested_exit_halt_arms_d1"
               ~source:exit_nested_exit_halt_arms ~datum:d2_0 ~head:int19
               ~main:(`Refuse exit_outside_sub);
        "exit_nested_exit_halt_arms_d2"
        >:: check_value "exit_nested_exit_halt_arms_d2"
               ~source:exit_nested_exit_halt_arms ~datum:d9_2 ~head:int01
               ~main:(`Refuse exit_outside_sub);
        "exit_nested_exit_halt_arms_d3"
        >:: check_value "exit_nested_exit_halt_arms_d3"
               ~source:exit_nested_exit_halt_arms ~datum:d00 ~head:int69
               ~main:(`Refuse exit_outside_sub);
        "exit_nested_same_iter"
        >:: check_value "exit_nested_same_iter"
               ~source:exit_nested_same_iter ~datum:d00 ~head:int32
               ~main:(`Refuse exit_outside_sub);
        (* Lane 44 r3 (B4): EVALUATE value arms. *)
        "evaluate_alpha_literal"
        >:: check_value "evaluate_alpha_literal"
               ~source:evaluate_alpha_literal ~datum:d00 ~head:int01
               ~main:(`Refuse "Undefined condition name");
        "evaluate_alpha_item"
        >:: check_value "evaluate_alpha_item"
               ~source:evaluate_alpha_item ~datum:d00 ~head:int01
               ~main:(`Refuse "Undefined condition name");
        "evaluate_alpha_other"
        >:: check_value "evaluate_alpha_other"
               ~source:evaluate_alpha_other ~datum:d00 ~head:int04
               ~main:(`Refuse "Undefined condition name");
        "evaluate_alpha_mismatch"
        >:: check_refusal "evaluate_alpha_mismatch"
               ~source:evaluate_alpha_mismatch ~datum:d00
               ~sub:"cannot compare numeric N"
               ~mainsub:"Undefined condition name";
        "evaluate_cond_name_refused"
        >:: check_refusal "evaluate_cond_name_refused"
               ~source:evaluate_cond_name_refused ~datum:d00
               ~sub:"condition-names are tested only under EVALUATE TRUE"
               ~main_value:int02;
        "evaluate_true_cond_name"
        >:: check_value "evaluate_true_cond_name"
               ~source:evaluate_true_cond_name ~datum:d00 ~head:int01
               ~main:(`Value int01);
        "evaluate_thru_range_in"
        >:: check_value "evaluate_thru_range_in"
               ~source:evaluate_thru_range ~datum:d3_0 ~head:int01
               ~main:(`Value int01);
        "evaluate_thru_range_out"
        >:: check_value "evaluate_thru_range_out"
               ~source:evaluate_thru_range ~datum:d9_0 ~head:int10
               ~main:(`Value int10);
        (* Lane 44 r3 (B5): jump errors name the alternative. *)
        "parse_go_to"
        >:: check_refusal_full "parse_go_to" ~source:parse_go_to
               ~sub:"GO TO is not supported: use PERFORM / EVALUATE"
               ~mainsub:"Syntax error";
        "parse_stop_run"
        >:: check_refusal_full "parse_stop_run" ~source:parse_stop_run
               ~sub:"STOP RUN is not supported: use GOBACK"
               ~mainsub:"Syntax error";
        "parse_exit_paragraph"
        >:: check_refusal_full "parse_exit_paragraph"
               ~source:parse_exit_paragraph
               ~sub:
                 "EXIT PARAGRAPH is not supported: restructure with IF"
               ~mainsub:"Syntax error";
        "parse_exit_section"
        >:: check_refusal_full "parse_exit_section"
               ~source:parse_exit_section
               ~sub:
                 "EXIT SECTION is not supported: restructure with IF"
               ~mainsub:"Syntax error";
        (* Lane 44 r5 (F1): implicit counters keep main's loop-local
           binding (min/v1, v4, v5 shapes). *)
        "implicit_nested_counter_read"
        >:: check_value "implicit_nested_counter_read"
               ~source:implicit_nested_counter_read ~datum:d00 ~head:int18
               ~main:(`Value int18);
        "implicit_nested_counter_unread"
        >:: check_value "implicit_nested_counter_unread"
               ~source:implicit_nested_counter_unread ~datum:d00 ~head:int09
               ~main:(`Value int09);
        "implicit_nested_outer_counter"
        >:: check_value "implicit_nested_outer_counter"
               ~source:implicit_nested_outer_counter ~datum:d00 ~head:int24
               ~main:(`Value int24);
        (* Lane 44 r5 (F1/c07b, F2, F3): located refusals replace
           free binders. Subs span the SRC line:col prefix and the
           wording, pinning the location itself. *)
        "implicit_counter_in_map_outer"
        >:: check_refusal "implicit_counter_in_map_outer"
               ~source:implicit_counter_in_map_outer ~datum:dmap_hit
               ~sub:"SRC:33:13: error: [CBL-SOURCE] Undefined condition name 'INPUT-M'"
               ~mainsub:exit_outside_sub;
        "evaluate_undeclared_when_item"
        >:: check_refusal "evaluate_undeclared_when_item"
               ~source:evaluate_undeclared_when_item ~datum:d00
               ~sub:"SRC:20:24: error: [CBL-SOURCE] Undefined condition name 'NOPE'"
               ~mainsub:"Undefined condition name 'NOPE' for variable '<unknown>'";
        "exit_unthreadable_located"
        >:: check_value "exit_unthreadable_located"
               ~source:exit_unthreadable_located ~datum:d00 ~head:int42
               ~main:(`Refuse exit_outside_sub);
        (* Lane 44 r6 (review R3 B1): handler-bound implicit locals. *)
        "handler_add_not_on_size"
        >:: check_value "handler_add_not_on_size"
               ~source:handler_add_not_on_size ~datum:d00 ~head:int01
               ~main:(`Value int01);
        "handler_subtract_not_on_size"
        >:: check_value "handler_subtract_not_on_size"
               ~source:handler_subtract_not_on_size ~datum:d00 ~head:int00
               ~main:(`Value int01);
        "handler_compute_not_on_size"
        >:: check_value "handler_compute_not_on_size"
               ~source:handler_compute_not_on_size ~datum:d00 ~head:int01
               ~main:(`Value int01);
        "handler_rhs"
        >:: check_value "handler_rhs" ~source:handler_rhs ~datum:d00
               ~head:int01 ~main:(`Value int01);
        "handler_bool"
        >:: check_value "handler_bool" ~source:handler_bool ~datum:d00
               ~head:int01 ~main:(`Value int01);
        "handler_on_size_dropped"
        >:: check_value "handler_on_size_dropped"
               ~source:handler_on_size_dropped ~datum:d00 ~head:int00
               ~main:(`Value int00);
        (* Lane 44 r6 (review R3 B2/B3): binder reads in PERFORMed
           paragraphs. *)
        "matching_para_utxo"
        >:: check_value "matching_para_utxo" ~source:matching_para_utxo
               ~datum:dprobe_utxo ~head:int01 ~main:(`Value int01);
        "search_para_index"
        >:: check_value "search_para_index" ~source:search_para_index
               ~datum:d00 ~head:int01 ~main:(`Value int01);
        "search_auto_para_index"
        >:: check_value "search_auto_para_index"
               ~source:search_auto_para_index ~datum:d00 ~head:int01
               ~main:(`Value int01);
        (* Lane 44 r6: genuinely undeclared controls keep the located
           refusal (MAIN crashes with a free-variable compiler bug). *)
        "undeclared_if"
        >:: check_refusal_full "undeclared_if" ~source:undeclared_if
               ~sub:"SRC:23:11: error: [CBL-SOURCE] Undefined condition name 'NOPE'"
               ~mainsub:"Free variable in CPS (compiler bug): NOPE";
        "undeclared_rhs"
        >:: check_refusal_full "undeclared_rhs" ~source:undeclared_rhs
               ~sub:"SRC:23:11: error: [CBL-SOURCE] Undefined condition name 'NOPE'"
               ~mainsub:"Free variable in CPS (compiler bug): NOPE";
        "undeclared_until"
        >:: check_refusal_full "undeclared_until"
               ~source:undeclared_until
               ~sub:"SRC:23:22: error: [CBL-SOURCE] Undefined condition name 'NOPE'"
               ~mainsub:"Free variable in CPS (compiler bug): NOPE";
        (* Lane 44 r7 (G1): PERFORM n TIMES value cells. *)
        "times_literal"
        >:: check_value "times_literal" ~source:times_literal ~datum:d00
               ~head:int03 ~main:(`Refuse mainsub_syntax);
        "times_zero"
        >:: check_value "times_zero" ~source:times_zero ~datum:d00
               ~head:int00 ~main:(`Refuse mainsub_syntax);
        "times_neg"
        >:: check_value "times_neg" ~source:times_neg ~datum:d00
               ~head:int00 ~main:(`Refuse mainsub_syntax);
        "times_dataitem"
        >:: check_value "times_dataitem" ~source:times_dataitem ~datum:d3_0
               ~head:int03 ~main:(`Refuse mainsub_syntax);
        "times_outline"
        >:: check_value "times_outline" ~source:times_outline ~datum:d00
               ~head:int103 ~main:(`Refuse mainsub_syntax);
        "times_nested_varying"
        >:: check_value "times_nested_varying" ~source:times_nested_varying
               ~datum:d00 ~head:int06 ~main:(`Refuse mainsub_syntax);
        "times_count_fixed"
        >:: check_value "times_count_fixed" ~source:times_count_fixed
               ~datum:d00 ~head:int03 ~main:(`Refuse mainsub_syntax);
        "times_after_once"
        >:: check_value "times_after_once" ~source:times_after_once
               ~datum:d00 ~head:int01 ~main:(`Refuse mainsub_syntax);
        "times_after_normal"
        >:: check_value "times_after_normal" ~source:times_after_normal
               ~datum:d00 ~head:int03 ~main:(`Refuse mainsub_syntax);
        "times_nested_writes"
        >:: check_value "times_nested_writes" ~source:times_nested_writes
               ~datum:d00 ~head:int24 ~main:(`Refuse mainsub_syntax);
        (* Lane 44 r7 (G1): EXIT PERFORM CYCLE value cells. *)
        "cycle_test_after"
        >:: check_value "cycle_test_after" ~source:cycle_test_after
               ~datum:d00 ~head:int05 ~main:(`Refuse mainsub_syntax);
        (* Lane 86 r34 (review r33 B1): TEST AFTER VARYING probes
           pin the COBOL order (body, test, step-if-false —
           GnuCOBOL §7.8.29.3): the r33 pins (34/12/diverge/44/32/4)
           stepped before testing (review r30 y12 oracle 230 was
           wrong; COBOL and main give 330). after_eq_initial
           terminates (an entry-true UNTIL is tested before the
           step). MAIN cannot parse WITH TEST AFTER. *)
        "after_varying_16"
        >:: check_value "after_varying_16" ~source:after_varying_16
               ~datum:d00 ~head:int44 ~main:(`Refuse mainsub_syntax);
        "after_varying_17"
        >:: check_value "after_varying_17" ~source:after_varying_17
               ~datum:d00 ~head:int11 ~main:(`Refuse mainsub_syntax);
        "after_eq_initial"
        >:: check_value "after_eq_initial" ~source:after_eq_initial
               ~datum:d00 ~head:int01 ~main:(`Refuse mainsub_syntax);
        "cycle_after"
        >:: check_value "cycle_after" ~source:cycle_after ~datum:d00
               ~head:int84 ~main:(`Refuse mainsub_syntax);
        "cycle_after_in_times"
        >:: check_value "cycle_after_in_times"
               ~source:cycle_after_in_times ~datum:d00 ~head:int40
               ~main:(`Refuse mainsub_syntax);
        (* Lane 86 r34 (review r33 B1): TEST AFTER VARYING probes
           pin the COBOL body-test-step order (t01 = 404; t06 =
           306 with the lifted arm-counter refusal). MAIN cannot
           parse WITH TEST AFTER. *)
        "after_varying_t01"
        >:: check_value "after_varying_t01" ~source:after_varying_t01
               ~datum:d00 ~head:int404 ~main:(`Refuse mainsub_syntax);
        "after_arm_counter_value"
        >:: check_value "after_arm_counter_value"
               ~source:after_arm_counter_value ~datum:d00 ~head:int306
               ~main:(`Refuse mainsub_syntax);
        (* Lane 44 r9 (review R5 B2): negative outline literal. *)
        "negative_outline"
        >:: check_value "negative_outline" ~source:negative_outline
               ~datum:d00 ~head:int00 ~main:(`Refuse mainsub_syntax);
        (* Lane 44 r9 (review R5 B3): TIMES count refusals. *)
        "times_alnum"
        >:: check_refusal "times_alnum" ~source:times_alnum ~datum:d00
               ~sub:"SRC:24:16: error: [CBL-SOURCE] PERFORM TIMES count TXT is not numeric"
               ~mainsub:mainsub_syntax;
        "times_missing"
        >:: check_refusal "times_missing" ~source:times_missing
               ~datum:d00
               ~sub:"SRC:23:16: error: [CBL-SOURCE] Undefined condition name 'NOPE'"
               ~mainsub:mainsub_syntax;
        "cycle_last"
        >:: check_value "cycle_last" ~source:cycle_last ~datum:d00
               ~head:int02 ~main:(`Refuse mainsub_syntax);
        "cycle_para_inline"
        >:: check_value "cycle_para_inline" ~source:cycle_para_inline
               ~datum:d00 ~head:int02 ~main:(`Refuse mainsub_syntax);
        "exit_in_times"
        >:: check_value "exit_in_times" ~source:exit_in_times ~datum:d00
               ~head:int20 ~main:(`Refuse mainsub_syntax);
        (* Lane 44 r7 (G1): CYCLE refusals outside inline loops. *)
        "cycle_outside"
        >:: check_refusal "cycle_outside" ~source:cycle_outside ~datum:d00
               ~sub:
                 "SRC:23:23: error: [CBL-SOURCE] EXIT PERFORM CYCLE is only supported \
                  directly inside"
               ~mainsub:mainsub_syntax;
        "cycle_para_bare"
        >:: check_refusal "cycle_para_bare" ~source:cycle_para_bare
               ~datum:d00
               ~sub:
                 "SRC:26:8: error: [CBL-SOURCE] EXIT PERFORM CYCLE is only supported directly \
                  inside"
               ~mainsub:mainsub_syntax;
        (* Lane 44 r7 (G3 N2): jump-hint fires-or-not cells. *)
        "n2_pos"
        >:: check_refusal_full "n2_pos" ~source:n2_pos
               ~sub:"GO TO is not supported" ~mainsub:"Unknown keyword 'FOO'";
        "n2_j08b"
        >:: check_refusal_full "n2_j08b" ~source:n2_j08b
               ~sub:"Unknown keyword 'here'" ~mainsub:"Unknown keyword 'here'"
               ~absent:"STOP RUN is not supported";
        "n2_go"
        >:: check_refusal_full "n2_go" ~source:n2_go
               ~sub:"Unknown keyword 'M'" ~mainsub:"Unknown keyword 'M'"
               ~absent:"GO TO is not supported";
        (* Lane 44 r7 (G3 N3/P7): EVALUATE FALSE refusals. *)
        "n3_false"
        >:: check_refusal "n3_false" ~source:n3_false ~datum:d00
               ~sub:"EVALUATE FALSE is not supported" ~main_value:int01;
        "n3_false_when"
        >:: check_refusal "n3_false_when" ~source:n3_false_when ~datum:d00
               ~sub:"EVALUATE FALSE is not supported" ~main_value:int01;
        (* Lane 44 r7 (G3 N4/P5, KNOWN LIMIT): write-free trailing
           inner loop. *)
        "n4_writefree"
        >:: check_value "n4_writefree" ~source:n4_writefree ~datum:d00
               ~head:int44 ~main:(`Value int04);
        (* Lane 44 r7 (G3 P6): OCCURS element in ADD/SUBTRACT. *)
        "p6_add_dest"
        >:: check_value "p6_add_dest" ~source:p6_add_dest ~datum:d00
               ~head:int05
               ~main:(`Value "Type mismatch: Expected integer constant");
        "p6_sub_src"
        >:: check_value "p6_sub_src" ~source:p6_sub_src ~datum:d00
               ~head:intn05
               ~main:(`Value "Type mismatch: Expected integer constant");
        "p6_alnum_src"
        >:: check_refusal "p6_alnum_src" ~source:p6_alnum_src ~datum:d00
               ~sub:"TYPE001";
        "p6_alnum_dest"
        >:: check_refusal "p6_alnum_dest" ~source:p6_alnum_dest ~datum:d00
               ~sub:"TYPE001";
      ]

let () = run_test_tt_main suite
