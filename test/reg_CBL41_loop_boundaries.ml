(** Lane 41 regression suite: loop-boundary write threading.

    L1 (nested loops): the inner loop's writes (accumulators, counters,
    any storage) flow to the rest of the outer body, to later
    iterations and after the outer loop, for PERFORM UNTIL / VARYING /
    VARYING-IN-MAP, depth 2 and 3, distinct and shared counters, inline
    and paragraph loops. L2 (loops inside PERFORMed paragraphs): a
    paragraph containing a loop keeps every write before, in and after
    the loop, once / from a loop / through THRU, on the shared-function
    and inline paths. L3 (group MOVE): plain MOVE between WS groups of
    different structure copies the sending bytes into the receiving
    leaves; unsupported shapes refuse with a located error.

    Each cell pins HEAD (CABOL_REVIEW_CLI) at -O 1 and default and
    records BASE3 (CABOL_CBL41_BASE3, r13 weight baseline) and L40
    (CABOL_CBL41_L40, lane-40 base) outcomes. Run with
    CABOL_REVIEW_CLI (HEAD exe), CABOL_CBL41_BASE3, CABOL_CBL41_L40
    and pluc on PATH; without a base exe its assertions SKIP, never
    pass. *)

open OUnit2

let head_exe = Sys.getenv_opt "CABOL_REVIEW_CLI"

let base3_exe = Sys.getenv_opt "CABOL_CBL41_BASE3"

let baseL40_exe = Sys.getenv_opt "CABOL_CBL41_L40"

let require_pluc () =
  if Sys.command "command -v pluc >/dev/null 2>&1" <> 0 then
    failwith
      "reg_CBL41_loop_boundaries requires pluc on PATH; refusing to pass \
       without the real evaluator"

let require_head () =
  match head_exe with
  | None ->
      failwith
        "reg_CBL41_loop_boundaries requires CABOL_REVIEW_CLI (HEAD exe)"
  | Some exe -> exe

let txinfo =
  "Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], Constr 0 \
   [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 \
   []]], List [], Map [], Map [], Constr 0 [B #00], Map [], List [], Constr 1 \
   [], I 0]"

(** Datum builder mirroring the lane-41 probes: INPUT-DATA/UNUSED is
    PIC 9 holding 0. *)
let datum_arg d =
  Printf.sprintf
    "(con data (Constr 0 [%s, Constr 0 [], Constr 1 [Constr 0 [B #00, I 0], \
     Constr 0 [%s]]]))"
    txinfo d

let d0 = datum_arg "Constr 0 [I 0]"

let int0 = "(program 1.1.0 (con integer 0))"
let int1 = "(program 1.1.0 (con integer 1))"
let int2 = "(program 1.1.0 (con integer 2))"
let int4 = "(program 1.1.0 (con integer 4))"
let int5 = "(program 1.1.0 (con integer 5))"
let int6 = "(program 1.1.0 (con integer 6))"
let int7 = "(program 1.1.0 (con integer 7))"
let int8 = "(program 1.1.0 (con integer 8))"
let int9 = "(program 1.1.0 (con integer 9))"
let int10 = "(program 1.1.0 (con integer 10))"
let int11 = "(program 1.1.0 (con integer 11))"
let int12 = "(program 1.1.0 (con integer 12))"
let int13 = "(program 1.1.0 (con integer 13))"
let int20 = "(program 1.1.0 (con integer 20))"
let int21 = "(program 1.1.0 (con integer 21))"
let int22 = "(program 1.1.0 (con integer 22))"
let int24 = "(program 1.1.0 (con integer 24))"
let int28 = "(program 1.1.0 (con integer 28))"
let int212 = "(program 1.1.0 (con integer 212))"
let int1200 = "(program 1.1.0 (con integer 1200))"
let bs4142 = "(program 1.1.0 (con bytestring #4142))"
let bs41422020 = "(program 1.1.0 (con bytestring #41422020))"
let bs414243 = "(program 1.1.0 (con bytestring #414243))"
let bs4344 = "(program 1.1.0 (con bytestring #4344))"
let bs5a5a = "(program 1.1.0 (con bytestring #5a5a))"
let bs5a5a5a = "(program 1.1.0 (con bytestring #5a5a5a))"
let bs5a5a5a5a = "(program 1.1.0 (con bytestring #5a5a5a5a))"
let unitv = "(program 1.1.0 (con unit ())"
let memlimit = "Memory limit exceeded"

let prog ~id source =
  Printf.sprintf
    {|IDENTIFICATION DIVISION.
CONTRACT-ID. %s.
SCRIPT-PURPOSE. SPENDING.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
COMPILER-TARGET. CARDANO-UPLC-V3.
%s
END CONTRACT %s.
|}
    id source id

(** Replace every occurrence of [sub] in [s] with [rep] (no Str
    dependency): temp paths differ per compile, so refusal lines are
    compared with the source path normalised away. *)
let replace_all s ~sub ~rep =
  let ls = String.length s and lsub = String.length sub in
  if lsub = 0 then s
  else (
    let buf = Buffer.create (String.length s) in
    let rec go i =
      if i + lsub > ls then Buffer.add_substring buf s i (ls - i)
      else if String.sub s i lsub = sub then (
        Buffer.add_string buf rep;
        go (i + lsub))
      else (
        Buffer.add_char buf s.[i];
        go (i + 1))
    in
    go 0;
    Buffer.contents buf)

let first_line s =
  match String.split_on_char '\n' s with
  | h :: _ -> String.trim h
  | [] -> ""

(** Compile [path] with [exe] at [level]; [None] uplc on failure.
    [env_prefix] is prepended to the shell command (child-only
    environment, so OUnit's environment check stays quiet). *)
let compile_path ?(env_prefix = "") exe path level =
  let out = path ^ ".uplc" in
  let cmd =
    Printf.sprintf "%s%s compile %s -o %s%s" env_prefix (Filename.quote exe)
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
  let uplc_path = Filename.temp_file "cbl41_eval_" ".uplc" in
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

(** Run one exe: write the source once per cell (same path for all
    three exes), compile at [level], evaluate on success. Returns
    [`Eval of line | `Refuse of normalised-line]. *)
let run_exe ?(env_prefix = "") exe ~label source level datum =
  let path = Filename.temp_file ("cbl41_" ^ label) ".cabol" in
  Fun.protect
    ~finally:(fun () -> (try Sys.remove path with Sys_error _ -> ()))
    (fun () ->
      let oc = open_out_bin path in
      Fun.protect
        ~finally:(fun () -> close_out_noerr oc)
        (fun () -> output_string oc source);
      let rc, out, uplc = compile_path ~env_prefix exe path level in
      let norm = replace_all (first_line out) ~sub:path ~rep:"SRC" in
      match (rc, uplc) with
      | 0, Some u -> (
          let erc, eout = eval_uplc u datum in
          match (erc, first_line eout) with
          | 0, "" -> `Eval "<empty stdout>"
          | _, line -> `Eval line)
      | _ -> `Refuse norm)

(** Run one exe with the shared-function path forced
    ([CABOL_DEBUG_PERFORM_CALL_BUDGET=0], child process only). *)
let run_exe_forced_function exe ~label source level datum =
  run_exe
    ~env_prefix:"CABOL_DEBUG_PERFORM_CALL_BUDGET=0 "
    exe ~label source level datum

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

(** Base outcome descriptor: [`Value prefix] pins the eval first
    line (prefix match), [`Refuse sub] pins a compile refusal
    (substring of the normalised first line), [`Compiled] pins
    compile success. *)
let check_base label level base_opt desc outcome =
  match base_opt with
  | None -> skip_if true (label ^ ": base exe not provided")
  | Some exe -> (
      let tag =
        Printf.sprintf "%s-%s" label
          (match level with `O1 -> "o1" | `Default -> "default")
      in
      ignore exe;
      match (desc, outcome) with
      | `Value prefix, `Eval line ->
          assert_bool
            (Printf.sprintf "%s: base value %S lacks prefix %S" tag line prefix)
            (starts_with line ~prefix)
      | `Value prefix, `Refuse line ->
          assert_failure
            (Printf.sprintf "%s: base refused (%s), want value prefix %S" tag
               line prefix)
      | `Refuse sub, `Refuse line ->
          assert_bool
            (Printf.sprintf "%s: base refusal %S lacks %S" tag line sub)
            (contains line ~sub)
      | `Refuse sub, `Eval line ->
          assert_failure
            (Printf.sprintf "%s: base evaluated (%s), want refusal with %S" tag
               line sub)
      | `Compiled, `Eval _ -> ()
      | `Compiled, `Refuse line ->
          assert_failure
            (Printf.sprintf "%s: base refused (%s), want COMPILED" tag line))

(** Value cell: HEAD evaluates to [head] (prefix) at both levels;
    BASE3/L40 outcomes are recorded, never gating HEAD. *)
let check_value name ~source ~datum ~head ~base3 ~baseL40
    ?(force_function = false) _ =
  require_pluc ();
  let _head = require_head () in
  List.iter
    (fun (level, lname) ->
      let tag = name ^ "-" ^ lname in
      let run =
        if force_function then run_exe_forced_function
        else run_exe ~env_prefix:""
      in
      let h =
        run _head ~label:(name ^ "-h") source level datum
      in
      (match h with
      | `Eval line ->
          assert_bool
            (Printf.sprintf "%s: HEAD value %S lacks prefix %S" tag line head)
            (starts_with line ~prefix:head)
      | `Refuse line ->
          assert_failure
            (Printf.sprintf "%s: HEAD refused (%s), want value %S" tag line
               head));
      (match base3_exe with
      | None -> skip_if true (tag ^ ": BASE3 not provided")
      | Some exe ->
          check_base tag level base3_exe base3
            (run exe ~label:(name ^ "-b3") source level datum));
      (match baseL40_exe with
      | None -> skip_if true (tag ^ ": L40 not provided")
      | Some exe ->
          check_base tag level baseL40_exe baseL40
            (run exe ~label:(name ^ "-bL") source level datum)))
    levels

(** Refusal cell: HEAD refuses with [sub]; BASE3/L40 outcomes are
    recorded, never gating HEAD. *)
let check_refuse name ~source ~sub ~base3 ~baseL40 _ =
  require_pluc ();
  let _head = require_head () in
  List.iter
    (fun (level, lname) ->
      let tag = name ^ "-" ^ lname in
      let h = run_exe _head ~label:(name ^ "-h") source level "" in
      (match h with
      | `Refuse line ->
          assert_bool
            (Printf.sprintf "%s: HEAD refusal %S lacks %S" tag line sub)
            (contains line ~sub)
      | `Eval line ->
          assert_failure
            (Printf.sprintf "%s: HEAD evaluated (%s), want refusal with %S" tag
               line sub));
      (match base3_exe with
      | None -> skip_if true (tag ^ ": BASE3 not provided")
      | Some exe ->
          check_base tag level base3_exe base3
            (run_exe exe ~label:(name ^ "-b3") source level ""));
      (match baseL40_exe with
      | None -> ()
      | Some exe ->
          check_base tag level baseL40_exe baseL40
            (run_exe exe ~label:(name ^ "-bL") source level "")))
    levels

(** Shared WORKING-STORAGE / LINKAGE prelude for the loop cells. *)
let loop_prelude =
  {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 N PIC 9(4) VALUE 0.
01 I PIC 9(4) VALUE 0.
01 J PIC 9(4) VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 INPUT-DATA.
15 UNUSED PIC 9.
PROCEDURE DIVISION.
|}

(** Controller probe: paragraph with a pre-loop ADD and an inner
    VARYING loop (7 on HEAD; 0 on BASE3/L40 — even the ADD was
    lost). *)
let l1_para_loop =
  prog ~id:"L41-PARA-LOOP"
    (loop_prelude
   ^ {|MAIN-LOGIC.
       PERFORM DO-INC.
       GOBACK RETURNING N.
DO-INC.
       ADD 5 TO N.
       PERFORM VARYING J FROM 1 BY 1 UNTIL J > 2 ADD 1 TO N END-PERFORM.
|})

(** Controller probe: the same paragraph performed from inside a
    loop (21 on HEAD; 0 on BASE3/L40). *)
let l1_loop_para_loop =
  prog ~id:"L41-LOOP-PARA-LOOP"
    (loop_prelude
   ^ {|MAIN-LOGIC.
       PERFORM UNTIL I > 2 PERFORM DO-INC ADD 1 TO I END-PERFORM.
       GOBACK RETURNING N.
DO-INC.
       ADD 5 TO N.
       PERFORM VARYING J FROM 1 BY 1 UNTIL J > 2 ADD 1 TO N END-PERFORM.
|})

(** Controller probe: nested VARYING loops, distinct counters (12 on
    HEAD; 0 on BASE3/L40). *)
let l1_nest_ij =
  prog ~id:"L41-NEST-IJ"
    (loop_prelude
   ^ {|MAIN-LOGIC.
       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 3 PERFORM VARYING J FROM 1 BY 1 UNTIL J > 4 ADD 1 TO N END-PERFORM END-PERFORM.
       GOBACK RETURNING N.
|})

(** The loop_test golden nest: a simple 1..3 loop (6) followed by the
    nested 1..3 I/J loops adding J (18), totalling 24 on HEAD. The old
    lowering lost the nested contribution (6 on BASE3/L40); the
    test/golden loop_test goldens pin the repaired 24-value UPLC. *)
let l1_looptest_nest =
  prog ~id:"L41-LOOPTEST-NEST"
    (loop_prelude
   ^ {|MAIN-LOGIC.
       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 3 ADD I TO N END-PERFORM.
       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 3 PERFORM VARYING J FROM 1 BY 1 UNTIL J > 3 ADD J TO N END-PERFORM END-PERFORM.
       GOBACK RETURNING N.
|})

(** Controller probe: nested loops sharing one counter (2 on HEAD —
    the inner loop leaves I = 3, the outer increment makes 4 and
    ends; 0 on BASE3/L40). *)
let l1_nest_samei =
  prog ~id:"L41-NEST-SAMEI"
    (loop_prelude
   ^ {|MAIN-LOGIC.
       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 2 PERFORM VARYING I FROM 1 BY 1 UNTIL I > 2 ADD 1 TO N END-PERFORM END-PERFORM.
       GOBACK RETURNING N.
|})

(** Controller probe: nested UNTIL loops (9 on HEAD; out-of-memory
    non-termination on BASE3/L40 — the stale counter never
    advances). *)
let l1_nest_until =
  prog ~id:"L41-NEST-UNTIL"
    (loop_prelude
   ^ {|MAIN-LOGIC.
       PERFORM UNTIL I > 2 ADD 1 TO I MOVE 0 TO J PERFORM UNTIL J > 2 ADD 1 TO J ADD 1 TO N END-PERFORM END-PERFORM.
       GOBACK RETURNING N.
|})

(** Depth-3 nesting, bounds 2 (8 on HEAD; 0 on BASE3/L40). *)
let l1_depth3 =
  prog ~id:"L41-DEPTH3"
    (loop_prelude
   ^ {|MAIN-LOGIC.
       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 2 PERFORM VARYING J FROM 1 BY 1 UNTIL J > 2 PERFORM VARYING K FROM 1 BY 1 UNTIL K > 2 ADD 1 TO N END-PERFORM END-PERFORM END-PERFORM.
       GOBACK RETURNING N.
|})

(** Minimal depth-2 nest, bounds 1 (1 on HEAD; 0 on BASE3/L40). *)
let l1_mini =
  prog ~id:"L41-MINI"
    (loop_prelude
   ^ {|MAIN-LOGIC.
       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 1 PERFORM VARYING J FROM 1 BY 1 UNTIL J > 1 ADD 1 TO N END-PERFORM END-PERFORM.
       GOBACK RETURNING N.
|})

(** q3b: nested loop over a paragraph-style counter walk (2 on HEAD;
    0 on BASE3/L40). *)
let l1_nested_counter =
  prog ~id:"L41-NESTED-COUNTER"
    (loop_prelude
   ^ {|MAIN-LOGIC.
       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 2 PERFORM VARYING I FROM 1 BY 1 UNTIL I > 2 ADD 1 TO N END-PERFORM END-PERFORM.
       GOBACK RETURNING N.
|})

(** q3b2: shared counter written by the inner body too — the body
    increment and the VARYING step compose (1 on HEAD; 0 on
    BASE3/L40). *)
let l1_q3b2 =
  prog ~id:"L41-Q3B2"
    {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 G.
05 A.
10 N PIC 9 VALUE 0.
01 I PIC 9 VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 INPUT-DATA.
15 UNUSED PIC 9.
PROCEDURE DIVISION.
MAIN-LOGIC.
       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 2 PERFORM VARYING I FROM 1 BY 1 UNTIL I > 2 ADD 1 TO N ADD 1 TO I END-PERFORM END-PERFORM.
       GOBACK RETURNING N.
|}

(** q3b10: shared counter, bounds 10 — the inner run leaves I = 11
    so the outer exits after one iteration (10 on HEAD; 0 on
    BASE3/L40). *)
let l1_q3b10 =
  prog ~id:"L41-Q3B10"
    {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 G.
05 A.
10 N PIC 9 VALUE 0.
01 I PIC 9 VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 INPUT-DATA.
15 UNUSED PIC 9.
PROCEDURE DIVISION.
MAIN-LOGIC.
       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 10 PERFORM VARYING I FROM 1 BY 1 UNTIL I > 10 ADD 1 TO N END-PERFORM END-PERFORM.
       GOBACK RETURNING N.
|}

(** Nested loop in the middle of an outer body (6 on HEAD; 0 on
    BASE3/L40). *)
let l1_midloop =
  prog ~id:"L41-MIDLOOP"
    (loop_prelude
   ^ {|MAIN-LOGIC.
       PERFORM P-OUTER.
       GOBACK RETURNING N.
P-OUTER.
       PERFORM VARYING J FROM 1 BY 1 UNTIL J > 2 ADD 1 TO N PERFORM VARYING K FROM 1 BY 1 UNTIL K > 2 ADD 1 TO N END-PERFORM END-PERFORM.
|})

(** Loop as an IF arm inside a loop body (212 on HEAD; the program
    evaluates to unit on BASE3/L40). *)
let l1_ifloop =
  prog ~id:"L41-IFLOOP"
    (loop_prelude
   ^ {|MAIN-LOGIC.
       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 2 IF I = 1 PERFORM VARYING J FROM 1 BY 1 UNTIL J > 2 ADD 1 TO N END-PERFORM ELSE ADD 10 TO N END-IF ADD 100 TO N END-PERFORM.
       GOBACK RETURNING N.
|})

(** Loop in the middle of a loop body (22 on HEAD; 0 on
    BASE3/L40). *)
let l1_loopif =
  prog ~id:"L41-LOOPIF"
    (loop_prelude
   ^ {|MAIN-LOGIC.
       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 2 PERFORM VARYING J FROM 1 BY 1 UNTIL J > 1 ADD 1 TO N END-PERFORM ADD 10 TO N END-PERFORM.
       GOBACK RETURNING N.
|})

(** Loop as an EVALUATE arm inside a loop body (12 on HEAD; unit on
    BASE3/L40). *)
let l1_evaloop =
  prog ~id:"L41-EVALOOP"
    (loop_prelude
   ^ {|MAIN-LOGIC.
       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 2 EVALUATE I WHEN 1 PERFORM VARYING J FROM 1 BY 1 UNTIL J > 2 ADD 1 TO N END-PERFORM WHEN OTHER ADD 10 TO N END-EVALUATE END-PERFORM.
       GOBACK RETURNING N.
|})

(** PERFORM THRU across a loop-bearing paragraph (13 on HEAD; 11 on
    BASE3/L40 — the loop's writes were lost). *)
let l1_thruloop =
  prog ~id:"L41-THRULOOP"
    (loop_prelude
   ^ {|MAIN-LOGIC.
       PERFORM A-PARA THRU C-PARA.
       GOBACK RETURNING N.
A-PARA.
       ADD 1 TO N.
B-PARA.
       PERFORM VARYING J FROM 1 BY 1 UNTIL J > 2 ADD 1 TO N END-PERFORM.
C-PARA.
       ADD 10 TO N.
|})

(** GOBACK inside a loop body halts (2 everywhere). *)
let l1_gobackloop =
  prog ~id:"L41-GOBACKLOOP"
    (loop_prelude
   ^ {|MAIN-LOGIC.
       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 5 IF I = 3 GOBACK RETURNING N ELSE ADD 1 TO N END-IF END-PERFORM.
       GOBACK RETURNING N.
|})

(** EXIT PERFORM inside a loop body ends the loop (2 everywhere). *)
let l1_exitloop =
  prog ~id:"L41-EXITLOOP"
    (loop_prelude
   ^ {|MAIN-LOGIC.
       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 5 IF I = 3 EXIT PERFORM ELSE ADD 1 TO N END-IF END-PERFORM.
       GOBACK RETURNING N.
|})

(** Loop in the middle of a PERFORMed paragraph: writes before, in
    and after the loop all survive (13 on HEAD; 0 on BASE3/L40). *)
let l2_midpara =
  prog ~id:"L41-MIDPARA"
    (loop_prelude
   ^ {|MAIN-LOGIC.
       PERFORM P-MID.
       GOBACK RETURNING N.
P-MID.
       ADD 1 TO N.
       PERFORM VARYING J FROM 1 BY 1 UNTIL J > 2 ADD 1 TO N END-PERFORM.
       ADD 10 TO N.
|})

(** q3c2: paragraph performed once then from inside a loop (28 on
    HEAD; 0 on BASE3/L40). The forced-function cell below pins the
    shared-function path at 28 on all three exes. *)
let l2_q3c2 =
  prog ~id:"L41-Q3C2"
    (loop_prelude
   ^ {|MAIN-LOGIC.
       PERFORM DO-INC.
       PERFORM UNTIL I > 2 PERFORM DO-INC ADD 1 TO I END-PERFORM.
       GOBACK RETURNING N.
DO-INC.
       ADD 5 TO N.
       PERFORM VARYING J FROM 1 BY 1 UNTIL J > 2 ADD 1 TO N END-PERFORM.
|})

(** q3c-func-para: paragraph without a loop, loop of paragraphs
    (20 on HEAD/L40; 5 on BASE3 — lane 40's paragraph-write
    threading, preserved). *)
let l2_q3c_func_para =
  prog ~id:"L41-Q3C-FUNC-PARA"
    (loop_prelude
   ^ {|MAIN-LOGIC.
       PERFORM DO-INC.
       PERFORM UNTIL I > 2 PERFORM DO-INC ADD 1 TO I END-PERFORM.
       GOBACK RETURNING N.
DO-INC.
       ADD 5 TO N.
|})

(** N3 prelude: loop_prelude plus a result cell M for the
    paragraph-tail reads. *)
let loop_prelude_m =
  {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 N PIC 9(4) VALUE 0.
01 M PIC 9(4) VALUE 0.
01 I PIC 9(4) VALUE 0.
01 J PIC 9(4) VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 INPUT-DATA.
15 UNUSED PIC 9.
PROCEDURE DIVISION.
|}

(** N3 (reviewer p2_lip_direct_mid): loop first in the PERFORMed
    paragraph, post-loop MOVE reads the loop's write (7 on HEAD; 0
    on BASE3/L40 — the caller continuation missed the tail write). *)
let l2_n3_lip_direct_mid =
  prog ~id:"L41-N3-LIP-DIRECT-MID"
    (loop_prelude_m
   ^ {|MAIN-LOGIC.
       PERFORM P.
       GOBACK RETURNING M.
P.
       PERFORM UNTIL I > 0 MOVE 7 TO N ADD 1 TO I END-PERFORM.
       MOVE N TO M.
|})

(** N3 (reviewer p2_lip_direct_mid_vary): VARYING form of the above
    (6 on HEAD; 0 on BASE3/L40). *)
let l2_n3_lip_direct_mid_vary =
  prog ~id:"L41-N3-LIP-DIRECT-MID-VARY"
    (loop_prelude_m
   ^ {|MAIN-LOGIC.
       PERFORM P.
       GOBACK RETURNING M.
P.
       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 2 ADD 3 TO N END-PERFORM.
       MOVE N TO M.
|})

(** N3 (reviewer p2_lip_para_first_stmt): pre-loop write, loop
    through a further PERFORM, post-loop ADD (8 on HEAD; 0 on
    BASE3/L40). *)
let l2_n3_lip_para_first_stmt =
  prog ~id:"L41-N3-LIP-PARA-FIRST-STMT"
    (loop_prelude_m
   ^ {|MAIN-LOGIC.
       PERFORM P.
       GOBACK RETURNING M.
P.
       MOVE 1 TO M.
       PERFORM UNTIL I > 0 PERFORM Q ADD 1 TO I END-PERFORM.
       ADD N TO M.
Q.
       MOVE 7 TO N.
|})

(** N3 (reviewer p2_lip_para_mid_vary): loop through a further
    PERFORM mid-paragraph, post-loop MOVE (6 on HEAD; 0 on
    BASE3/L40). *)
let l2_n3_lip_para_mid_vary =
  prog ~id:"L41-N3-LIP-PARA-MID-VARY"
    (loop_prelude_m
   ^ {|MAIN-LOGIC.
       PERFORM P.
       GOBACK RETURNING M.
P.
       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 2 PERFORM Q END-PERFORM.
       MOVE N TO M.
Q.
       ADD 3 TO N.
|})

(** N3 (own variant): two loops in one paragraph, the second and the
    post-loop MOVE read the first loop's writes (22 on HEAD; 0 on
    BASE3/L40). *)
let l2_n3_two_loops =
  prog ~id:"L41-N3-TWO-LOOPS"
    (loop_prelude_m
   ^ {|MAIN-LOGIC.
       PERFORM P.
       GOBACK RETURNING M.
P.
       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 2 ADD 1 TO N END-PERFORM.
       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 2 ADD 10 TO N END-PERFORM.
       MOVE N TO M.
|})

(** N3 (own variant): loop inside a paragraph PERFORMed from inside a
    loop (6 on HEAD; 0 on BASE3/L40; the round-2 exe already gives
    6 — the lane-41 gate commit fixed this sub-shape). *)
let l2_n3_loop_in_para_from_loop =
  prog ~id:"L41-N3-LOOP-IN-PARA-FROM-LOOP"
    (loop_prelude_m
   ^ {|MAIN-LOGIC.
       PERFORM UNTIL I > 2 PERFORM P ADD 1 TO I END-PERFORM.
       GOBACK RETURNING M.
P.
       PERFORM VARYING J FROM 1 BY 1 UNTIL J > 2 ADD 1 TO N END-PERFORM.
       MOVE N TO M.
|})

(** N3 (own variant): VARYING ... IN loop inside a PERFORMed
    paragraph, post-loop MOVE reads the iteration writes (9 on
    HEAD; 0 on BASE3/L40). *)
let l2_n3_varying_in_para =
  prog ~id:"L41-N3-VARYING-IN-PARA"
    {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 N PIC 9(4) VALUE 0.
01 M PIC 9(4) VALUE 0.
01 K PIC 9(4).
01 V PIC 9(4).
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 INPUT-DATA.
15 MP MAP-OF INTEGER TO INTEGER.
PROCEDURE DIVISION.
MAIN-LOGIC.
       PERFORM P.
       GOBACK RETURNING M.
P.
       PERFORM VARYING K, V IN MP ADD V TO N END-PERFORM.
       MOVE N TO M.
|}

(** Datum for l2_n3_varying_in_para: one map entry 1 -> 9. *)
let d_map1 = datum_arg "Constr 0 [Map [(I 1, I 9)]]"

(** R4 merge (lane 40 S1 x lane 41 completion-point append): a THRU
    range as a loop's only statement, where the range itself
    contains a nested loop. The inner loop's writes must reach the
    rest of the range and the next outer iteration (24 on HEAD; 0
    on BASE3/L40; lane 40 alone gives 20 — the inner ADDs are
    lost — because S1 splices without loop-exit threading). *)
let l2_r4_thru_nested_loop =
  prog ~id:"L41-R4-THRU-NESTED-LOOP"
    (loop_prelude_m
   ^ {|MAIN-LOGIC.
       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 2 PERFORM PA THRU PB END-PERFORM.
       GOBACK RETURNING N.
PA.
       PERFORM VARYING J FROM 1 BY 1 UNTIL J > 2 ADD 1 TO N END-PERFORM.
PB.
       ADD 10 TO N.
|})

(** R4 merge (lane 40 S1 x lane 41 N3 tail): a THRU-only loop body
    inside a PERFORMed paragraph, with a tail after the loop that
    reads the range's write (4 on HEAD; 0 on BASE3/L40, which lose
    either the range splice or the tail write). *)
let l2_r4_thru_in_para_tail =
  prog ~id:"L41-R4-THRU-IN-PARA-TAIL"
    (loop_prelude_m
   ^ {|MAIN-LOGIC.
       PERFORM PC.
       GOBACK RETURNING M.
PC.
       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 2 PERFORM PA THRU PB END-PERFORM.
       MOVE N TO M.
PA.
       CONTINUE.
PB.
       ADD 2 TO N.
|})

(** R4 merge (lane 40 S1 x lane 41 group MOVE): a group MOVE inside
    a THRU range called as a loop's only statement; each iteration
    copies the live sending bytes (6 on HEAD; 0 on BASE3/L40). *)
let l2_r4_thru_group_move =
  prog ~id:"L41-R4-THRU-GROUP-MOVE"
    {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 G.
05 A.
10 N PIC 9 VALUE 5.
01 H.
05 B.
10 M PIC 9 VALUE 0.
01 I PIC 9 VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 INPUT-DATA.
15 UNUSED PIC 9.
PROCEDURE DIVISION.
MAIN-LOGIC.
       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 2 PERFORM PA THRU PB END-PERFORM.
       GOBACK RETURNING M.
PA.
       MOVE G TO H.
PB.
       ADD 1 TO N.
|}

(** Group-MOVE cells share this prelude (single-leaf groups). *)
let group_prelude =
  {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 G.
05 A.
10 N PIC 9 VALUE 1.
01 H.
05 B.
10 M PIC 9 VALUE 2.
01 I PIC 9 VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 INPUT-DATA.
15 UNUSED PIC 9.
PROCEDURE DIVISION.
|}

(** q3a: MOVE G TO H, straight line (1 on HEAD; 2 on BASE3/L40). *)
let l3_q3a_direct =
  prog ~id:"L41-Q3A-DIRECT"
    (group_prelude ^ {|MAIN-LOGIC.
       MOVE G TO H.
       GOBACK RETURNING M.
|})

(** q3a in a loop (1 on HEAD; 2 on BASE3/L40). *)
let l3_q3a_group_move =
  prog ~id:"L41-Q3A-GROUP-MOVE"
    (group_prelude
   ^ {|MAIN-LOGIC.
       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 1 MOVE G TO H END-PERFORM.
       GOBACK RETURNING M.
|})

(** Group MOVE in a varying loop, leaf threading (1 on HEAD; 2 on
    BASE3/L40). *)
let l3_gm_loop =
  prog ~id:"L41-GM-LOOP"
    (group_prelude
   ^ {|MAIN-LOGIC.
       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 2 MOVE G TO H ADD 1 TO I END-PERFORM.
       GOBACK RETURNING M.
|})

(** Equal alphanumeric widths (AB on HEAD; CD on BASE3/L40). *)
let l3_gm_aeq =
  prog ~id:"L41-GM-AEQ"
    {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 G.
05 A PIC X(2) VALUE "AB".
01 H.
05 B PIC X(2) VALUE "CD".
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 INPUT-DATA.
15 UNUSED PIC 9.
PROCEDURE DIVISION.
MAIN-LOGIC.
       MOVE G TO H.
       GOBACK RETURNING B.
|}

(** Wider sending alphanumeric (AB on HEAD; ZZ on BASE3/L40). *)
let l3_gm_awide =
  prog ~id:"L41-GM-AWIDE"
    {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 G.
05 A PIC X(4) VALUE "ABCD".
01 H.
05 B PIC X(2) VALUE "ZZ".
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 INPUT-DATA.
15 UNUSED PIC 9.
PROCEDURE DIVISION.
MAIN-LOGIC.
       MOVE G TO H.
       GOBACK RETURNING B.
|}

(** Narrower sending alphanumeric, space-padded (AB + 2 spaces on
    HEAD; ZZZZ on BASE3/L40). *)
let l3_gm_anarrow =
  prog ~id:"L41-GM-ANARROW"
    {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 G.
05 A PIC X(2) VALUE "AB".
01 H.
05 B PIC X(4) VALUE "ZZZZ".
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 INPUT-DATA.
15 UNUSED PIC 9.
PROCEDURE DIVISION.
MAIN-LOGIC.
       MOVE G TO H.
       GOBACK RETURNING B.
|}

(** Wider sending numeric: leftmost bytes (12 on HEAD; 0 on
    BASE3/L40). *)
let l3_gm_nwide =
  prog ~id:"L41-GM-NWIDE"
    {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 G.
05 A PIC 9(4) VALUE 1234.
01 H.
05 B PIC 9(2) VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 INPUT-DATA.
15 UNUSED PIC 9.
PROCEDURE DIVISION.
MAIN-LOGIC.
       MOVE G TO H.
       GOBACK RETURNING B.
|}

(** Narrower sending numeric, space-padded (1200 on HEAD; 0 on
    BASE3/L40 — trailing spaces parse as zero). *)
let l3_gm_nnarrow =
  prog ~id:"L41-GM-NNARROW"
    {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 G.
05 A PIC 9(2) VALUE 12.
01 H.
05 B PIC 9(4) VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 INPUT-DATA.
15 UNUSED PIC 9.
PROCEDURE DIVISION.
MAIN-LOGIC.
       MOVE G TO H.
       GOBACK RETURNING B.
|}

(** Mixed leaves, resplit across the boundary: AB12 into X(1) + 9(3)
    (D = 12 on HEAD — B is not a digit; 0 on BASE3/L40). *)
let l3_gm_multi =
  prog ~id:"L41-GM-MULTI"
    {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 G.
05 A PIC X(2) VALUE "AB".
05 C PIC 9(2) VALUE 12.
01 H.
05 B PIC X(1) VALUE "Z".
05 D PIC 9(3) VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 INPUT-DATA.
15 UNUSED PIC 9.
PROCEDURE DIVISION.
MAIN-LOGIC.
       MOVE G TO H.
       GOBACK RETURNING D.
|}

(** Multiply-declared leaf: qualified read after the move (1 on
    HEAD; 2 on BASE3/L40). *)
let l3_gm_dup =
  prog ~id:"L41-GM-DUP"
    {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 G.
05 N PIC 9 VALUE 1.
01 H.
05 N PIC 9 VALUE 2.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 INPUT-DATA.
15 UNUSED PIC 9.
PROCEDURE DIVISION.
MAIN-LOGIC.
       MOVE G TO H.
       GOBACK RETURNING N OF H.
|}

(** Direct-child alphanumeric leaves (ABC on HEAD; ZZZ on
    BASE3/L40). *)
let l3_gm_direct =
  prog ~id:"L41-GM-DIRECT"
    {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 G.
05 X PIC X(3) VALUE "ABC".
01 H.
05 Y PIC X(3) VALUE "ZZZ".
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 INPUT-DATA.
15 UNUSED PIC 9.
PROCEDURE DIVISION.
MAIN-LOGIC.
       MOVE G TO H.
       GOBACK RETURNING Y OF H.
|}

(** Signed leaf: no byte form, located refusal (compiles silently on
    BASE3/L40). *)
let l3_gm_refuse =
  prog ~id:"L41-GM-REFUSE"
    {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 G.
05 A PIC S9(4) VALUE 0.
01 H.
05 B PIC 9(4) VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 INPUT-DATA.
15 UNUSED PIC 9.
PROCEDURE DIVISION.
MAIN-LOGIC.
       MOVE G TO H.
       GOBACK RETURNING B.
|}

(** Control: single loop (2 everywhere). *)
let c_one_loop =
  prog ~id:"L41-ONE-LOOP"
    (loop_prelude
   ^ {|MAIN-LOGIC.
       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 2 ADD 1 TO N END-PERFORM.
       GOBACK RETURNING N.
|})

(** Control: ADD then loop at top level (7 everywhere). *)
let c_add_then_loop =
  prog ~id:"L41-ADD-THEN-LOOP"
    (loop_prelude
   ^ {|MAIN-LOGIC.
       ADD 5 TO N.
       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 2 ADD 1 TO N END-PERFORM.
       GOBACK RETURNING N.
|})

(** Control: paragraph without a loop (5 everywhere). *)
let c_para_add =
  prog ~id:"L41-PARA-ADD"
    (loop_prelude
   ^ {|MAIN-LOGIC.
       PERFORM DO-ADD.
       GOBACK RETURNING N.
DO-ADD.
       ADD 5 TO N.
|})

(** Control: straight line (5 everywhere). *)
let c_straight =
  prog ~id:"L41-STRAIGHT"
    (loop_prelude
   ^ {|MAIN-LOGIC.
       ADD 5 TO N.
       GOBACK RETURNING N.
|})

let int3 = "(program 1.1.0 (con integer 3))"

let int36 = "(program 1.1.0 (con integer 36))"

let int99 = "(program 1.1.0 (con integer 99))"

let int100 = "(program 1.1.0 (con integer 100))"

let bs585930 = "(program 1.1.0 (con bytestring #585930))"

let d_in3 = datum_arg "Constr 0 [I 3]"

(** Lane 41 r7 (review B1): group-MOVE source leaves read live. Shared
    sending group G1 (A X(2) "AB", B 9(3) 1), receiving group G2 (C
    X(3) "ZZZ", D 9(2) 99). *)
let r7_gm_prelude =
  {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 G1.
   05 A PIC X(2) VALUE "AB".
   05 B PIC 9(3) VALUE 1.
01 G2.
   05 C PIC X(3) VALUE "ZZZ".
   05 D PIC 9(2) VALUE 99.
01 I PIC 9 VALUE 0.
01 M PIC 9(3) VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 INPUT-DATA.
15 INPUT-N PIC 9(5).
PROCEDURE DIVISION.
|}

(** B08 variant: B starts at 0, no M. *)
let r7_gm_prelude_b0 =
  {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 G1.
   05 A PIC X(2) VALUE "AB".
   05 B PIC 9(3) VALUE 0.
01 G2.
   05 C PIC X(3) VALUE "ZZZ".
   05 D PIC 9(2) VALUE 99.
01 I PIC 9 VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 INPUT-DATA.
15 INPUT-N PIC 9(5).
PROCEDURE DIVISION.
|}

(** B12 variant: B starts at 1, no M. *)
let r7_gm_prelude_nom =
  {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 G1.
   05 A PIC X(2) VALUE "AB".
   05 B PIC 9(3) VALUE 1.
01 G2.
   05 C PIC X(3) VALUE "ZZZ".
   05 D PIC 9(2) VALUE 99.
01 I PIC 9 VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 INPUT-DATA.
15 INPUT-N PIC 9(5).
PROCEDURE DIVISION.
|}

(** B08b: ADD then group MOVE reads the written leaf (6 on HEAD;
    1 on L41R6; 99 on MAIN). *)
let l3_r7_gm_straight_add =
  prog ~id:"L41-R7-GM-STRAIGHT-ADD"
    (r7_gm_prelude
   ^ {|MAIN-LOGIC.
       ADD 5 TO B.
       MOVE G1 TO G2.
       GOBACK RETURNING D.
|})

(** B08e: MOVE to a leaf then group MOVE (7 on HEAD; 1 on L41R6;
    99 on MAIN). *)
let l3_r7_gm_move_leaf =
  prog ~id:"L41-R7-GM-MOVE-LEAF"
    (r7_gm_prelude
   ^ {|MAIN-LOGIC.
       MOVE 7 TO B.
       MOVE G1 TO G2.
       GOBACK RETURNING D.
|})

(** B08f: MOVE to an alphanumeric leaf then group MOVE ("XY0" on
    HEAD; #414230 on L41R6; "ZZZ" on MAIN). *)
let l3_r7_gm_move_leaf_x =
  prog ~id:"L41-R7-GM-MOVE-LEAF-X"
    (r7_gm_prelude
   ^ {|MAIN-LOGIC.
       MOVE "XY" TO A.
       MOVE G1 TO G2.
       GOBACK RETURNING C.
|})

(** B08: group MOVE inside a loop reads the accumulating leaf
    (6 on HEAD; 0 on L41R6; 99 on MAIN). *)
let l3_r7_gm_in_loop =
  prog ~id:"L41-R7-GM-IN-LOOP"
    (r7_gm_prelude_b0
   ^ {|MAIN-LOGIC.
       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 3
         ADD I TO B
         MOVE G1 TO G2
       END-PERFORM.
       GOBACK RETURNING D.
|})

(** B12: group MOVE after a loop in a paragraph (21 on HEAD;
    1 on L41R6; 99 on MAIN). *)
let l3_r7_gm_after_loop =
  prog ~id:"L41-R7-GM-AFTER-LOOP"
    (r7_gm_prelude_nom
   ^ {|MAIN-LOGIC.
       PERFORM PA.
       GOBACK RETURNING D.
PA.
       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 2 ADD 10 TO B END-PERFORM.
       MOVE G1 TO G2.
|})

(** B12b: ADD then group MOVE in a paragraph (21 on HEAD;
    1 on L41R6; 99 on MAIN). *)
let l3_r7_gm_para_add =
  prog ~id:"L41-R7-GM-PARA-ADD"
    (r7_gm_prelude
   ^ {|MAIN-LOGIC.
       PERFORM PA.
       GOBACK RETURNING D.
PA.
       ADD 20 TO B.
       MOVE G1 TO G2.
|})

(** B15: group round trip G1->G2, write, G2->G1 (4 on HEAD;
    1 on L41R6 and MAIN). *)
let l3_r7_gm_roundtrip =
  prog ~id:"L41-R7-GM-ROUNDTRIP"
    (r7_gm_prelude
   ^ {|MAIN-LOGIC.
       MOVE G1 TO G2.
       MOVE 4 TO D.
       MOVE G2 TO G1.
       GOBACK RETURNING B.
|})

(** Lane 41 r7 (review B2/B3): loop-boundary halt and recursion
    threading. N/M/I/J/K working storage; INPUT-N selects the
    datum-driven arms. *)
let r7_loop_prelude =
  {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 N PIC 9(5) VALUE 0.
01 M PIC 9(5) VALUE 0.
01 I PIC 9(5) VALUE 0.
01 J PIC 9(5) VALUE 0.
01 K PIC 9(5) VALUE 0.
01 FL PIC 9 VALUE 0.
   88 FL-ON VALUE 1.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 INPUT-DATA.
15 INPUT-N PIC 9(5).
PROCEDURE DIVISION.
|}

(** A16: GOBACK after a loop in a PERFORMed paragraph (3 on HEAD;
    99 on L41R6; 99 on MAIN). *)
let l2_r7_halt_after_loop =
  prog ~id:"L41-R7-HALT-AFTER-LOOP"
    (r7_loop_prelude
   ^ {|MAIN-LOGIC.
       PERFORM PA.
       GOBACK RETURNING 99.
PA.
       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 3 ADD 1 TO N END-PERFORM.
       GOBACK RETURNING N.
|})

(** A16d: caller writes after a halted loop paragraph (3 on HEAD;
    100 on L41R6 and MAIN). *)
let l2_r7_halt_add_after =
  prog ~id:"L41-R7-HALT-ADD-AFTER"
    (r7_loop_prelude
   ^ {|MAIN-LOGIC.
       PERFORM PA.
       ADD 100 TO N.
       GOBACK RETURNING N.
PA.
       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 3 ADD 1 TO N END-PERFORM.
       GOBACK RETURNING N.
|})

(** A16e: GOBACK inside a loop in a PERFORMed paragraph (2 on HEAD;
    99 on L41R6 and MAIN). *)
let l2_r7_halt_in_loop =
  prog ~id:"L41-R7-HALT-IN-LOOP"
    (r7_loop_prelude
   ^ {|MAIN-LOGIC.
       PERFORM PA.
       GOBACK RETURNING 99.
PA.
       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 3 ADD 1 TO N IF I = 2 GOBACK RETURNING N END-IF END-PERFORM.
|})

(** A16f: conditional GOBACK after a loop, datum 3 (3 on HEAD;
    99 on L41R6 and MAIN). *)
let l2_r7_halt_if_after =
  prog ~id:"L41-R7-HALT-IF-AFTER"
    (r7_loop_prelude
   ^ {|MAIN-LOGIC.
       PERFORM PA.
       GOBACK RETURNING 99.
PA.
       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 3 ADD 1 TO N END-PERFORM.
       IF N = INPUT-N GOBACK RETURNING N END-IF.
|})

(** A16m: rejecting caller after a GOBACK paragraph (7 on HEAD;
    0 on L41R6 and MAIN). *)
let l2_r7_halt_reject_caller =
  prog ~id:"L41-R7-HALT-REJECT-CALLER"
    (r7_loop_prelude
   ^ {|MAIN-LOGIC.
       PERFORM PA.
       IF N = 3 REJECT END-IF.
       GOBACK RETURNING N.
PA.
       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 3 ADD 1 TO N END-PERFORM.
       GOBACK RETURNING 7.
|})

(** A16k: MOVE then GOBACK after a loop (3 on HEAD; 99 on L41R6
    and MAIN). *)
let l2_r7_halt_move_after =
  prog ~id:"L41-R7-HALT-MOVE-AFTER"
    (r7_loop_prelude
   ^ {|MAIN-LOGIC.
       PERFORM PA.
       GOBACK RETURNING 99.
PA.
       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 3 ADD 1 TO N END-PERFORM.
       MOVE N TO M.
       GOBACK RETURNING M.
|})

(** A16b control: GOBACK paragraph without a loop (3 on HEAD and
    L41R6; 99 on BASE3/L40 — repaired by the r5 halt-drop). *)
let c_r7_goback_noloop =
  prog ~id:"L41-R7-GOBACK-NOLOOP"
    (r7_loop_prelude
   ^ {|MAIN-LOGIC.
       PERFORM PA.
       GOBACK RETURNING 99.
PA.
       ADD 3 TO N.
       GOBACK RETURNING N.
|})

(** A16c control: inline loop then two GOBACKs (3 on HEAD and
    L41R6; 99 on BASE3/L40 — repaired by lane 41). *)
let c_r7_inline_mid =
  prog ~id:"L41-R7-INLINE-MID"
    (r7_loop_prelude
   ^ {|MAIN-LOGIC.
       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 3 ADD 1 TO N END-PERFORM.
       GOBACK RETURNING N.
       GOBACK RETURNING 99.
|})

(** A16l control: GOBACK paragraph, no caller rest (3 everywhere). *)
let c_r7_no_rest =
  prog ~id:"L41-R7-NO-REST"
    (r7_loop_prelude
   ^ {|MAIN-LOGIC.
       PERFORM PA.
PA.
       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 3 ADD 1 TO N END-PERFORM.
       GOBACK RETURNING N.
|})

(** A07e: UNTIL body [write; PERFORM paragraph loop] (6 on HEAD;
    non-termination on L41R6 and MAIN). *)
let l1_r7_until_inner_para =
  prog ~id:"L41-R7-UNTIL-INNER-PARA"
    (r7_loop_prelude
   ^ {|MAIN-LOGIC.
       PERFORM UNTIL I >= 3 ADD 1 TO I PERFORM INNER END-PERFORM.
       GOBACK RETURNING N.
INNER.
       PERFORM VARYING J FROM 1 BY 1 UNTIL J > 2 ADD 1 TO N END-PERFORM.
|})

(** A07f: UNTIL body ending in a paragraph UNTIL loop (12 on HEAD;
    non-termination on L41R6 and MAIN). *)
let l1_r7_until_inner_until =
  prog ~id:"L41-R7-UNTIL-INNER-UNTIL"
    (r7_loop_prelude
   ^ {|MAIN-LOGIC.
       PERFORM UNTIL I >= 3 ADD 1 TO I PERFORM INNER END-PERFORM.
       GOBACK RETURNING N.
INNER.
       MOVE 0 TO J.
       PERFORM UNTIL J > 1 ADD 1 TO J ADD I TO N END-PERFORM.
|})

(** A07l: UNTIL body ending in PERFORM THRU (36 on HEAD;
    non-termination on L41R6 and MAIN). *)
let l1_r7_until_thru =
  prog ~id:"L41-R7-UNTIL-THRU"
    (r7_loop_prelude
   ^ {|MAIN-LOGIC.
       PERFORM UNTIL I >= 3 ADD 1 TO I PERFORM INNER THRU INNER2 END-PERFORM.
       GOBACK RETURNING N.
INNER.
       PERFORM VARYING J FROM 1 BY 1 UNTIL J > 2 ADD 1 TO N END-PERFORM.
INNER2.
       ADD 10 TO N.
|})

(** A07m: UNTIL nest inside a PERFORMed paragraph (6 on HEAD;
    non-termination on L41R6 and MAIN). *)
let l1_r7_outer_para =
  prog ~id:"L41-R7-OUTER-PARA"
    (r7_loop_prelude
   ^ {|MAIN-LOGIC.
       PERFORM OUTER.
       GOBACK RETURNING N.
OUTER.
       PERFORM UNTIL I >= 3 ADD 1 TO I PERFORM INNER END-PERFORM.
INNER.
       PERFORM VARYING J FROM 1 BY 1 UNTIL J > 2 ADD 1 TO N END-PERFORM.
|})

(** A07h: VARYING body [write; PERFORM paragraph loop] (3 on HEAD;
    0 on L41R6 and MAIN). *)
let l1_r7_varying_addk_para =
  prog ~id:"L41-R7-VARYING-ADDK-PARA"
    (r7_loop_prelude
   ^ {|MAIN-LOGIC.
       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 3 ADD 1 TO K PERFORM INNER END-PERFORM.
       GOBACK RETURNING K.
INNER.
       PERFORM VARYING J FROM 1 BY 1 UNTIL J > 2 ADD 1 TO N END-PERFORM.
|})

(** A07i: minimal UNTIL body [write; PERFORM scalar paragraph]
    (6 on HEAD; non-termination on L41R6 and MAIN). *)
let l1_r7_until_addi =
  prog ~id:"L41-R7-UNTIL-ADDI"
    (r7_loop_prelude
   ^ {|MAIN-LOGIC.
       PERFORM UNTIL I >= 3 ADD 1 TO I PERFORM INNER END-PERFORM.
       GOBACK RETURNING N.
INNER.
       ADD 2 TO N.
|})

(** A07o: VARYING body [write; PERFORM scalar paragraph], return K
    (3 on HEAD; 0 on L41R6 and MAIN). *)
let l1_r7_varying_addk_noloop =
  prog ~id:"L41-R7-VARYING-ADDK-NOLOOP"
    (r7_loop_prelude
   ^ {|MAIN-LOGIC.
       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 3 ADD 1 TO K PERFORM INNER END-PERFORM.
       GOBACK RETURNING K.
INNER.
       ADD 2 TO N.
|})

(** A07p: VARYING body [write; PERFORM scalar paragraph], return N
    (6 on HEAD; 0 on L41R6 and MAIN). *)
let l1_r7_varying_addk_retn =
  prog ~id:"L41-R7-VARYING-ADDK-RETN"
    (r7_loop_prelude
   ^ {|MAIN-LOGIC.
       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 3 ADD 1 TO K PERFORM INNER END-PERFORM.
       GOBACK RETURNING N.
INNER.
       ADD 2 TO N.
|})

(** A07b control: UNTIL outer, inline inner loop (12 on L41R6 and
    HEAD; non-termination on BASE3/L40). *)
let c_r7_until_inline =
  prog ~id:"L41-R7-UNTIL-INLINE"
    (r7_loop_prelude
   ^ {|MAIN-LOGIC.
       PERFORM UNTIL I >= 3 ADD 1 TO I PERFORM VARYING J FROM 1 BY 1 UNTIL J > 2 ADD I TO N END-PERFORM END-PERFORM.
       GOBACK RETURNING N.
|})

(** A07c control: write after the PERFORM (6 on L41R6 and HEAD;
    0 on MAIN). *)
let c_r7_para_add_after =
  prog ~id:"L41-R7-PARA-ADD-AFTER"
    (r7_loop_prelude
   ^ {|MAIN-LOGIC.
       PERFORM UNTIL I >= 3 PERFORM INNER ADD 1 TO I END-PERFORM.
       GOBACK RETURNING N.
INNER.
       PERFORM VARYING J FROM 1 BY 1 UNTIL J > 2 ADD I TO N END-PERFORM.
|})

(** A07d control: VARYING body is only PERFORM (12 on L41R6 and
    HEAD; 0 on MAIN). *)
let c_r7_varying_para =
  prog ~id:"L41-R7-VARYING-PARA"
    (r7_loop_prelude
   ^ {|MAIN-LOGIC.
       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 3 PERFORM INNER END-PERFORM.
       GOBACK RETURNING N.
INNER.
       PERFORM VARYING J FROM 1 BY 1 UNTIL J > 2 ADD I TO N END-PERFORM.
|})

(** A07k control: write, PERFORM, write (6 on L41R6 and HEAD;
    0 on MAIN). *)
let c_r7_para_then_add =
  prog ~id:"L41-R7-PARA-THEN-ADD"
    (r7_loop_prelude
   ^ {|MAIN-LOGIC.
       PERFORM UNTIL I >= 3 ADD 1 TO I PERFORM INNER ADD 1 TO K END-PERFORM.
       GOBACK RETURNING N.
INNER.
       PERFORM VARYING J FROM 1 BY 1 UNTIL J > 2 ADD 1 TO N END-PERFORM.
|})

(** A07q control: VARYING body [write; PERFORM; CONTINUE]
    (3 on L41R6, HEAD and MAIN). *)
let c_r7_para_continue =
  prog ~id:"L41-R7-PARA-CONTINUE"
    (r7_loop_prelude
   ^ {|MAIN-LOGIC.
       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 3 ADD 1 TO K PERFORM INNER CONTINUE END-PERFORM.
       GOBACK RETURNING K.
INNER.
       ADD 2 TO N.
|})

(******************************************************************************)
(* Lane 41 r9 (REVIEW-R2 B4/B5/B6): halt erasure is impossible by construction. *)
(******************************************************************************)

let int44 = "(program 1.1.0 (con integer 44))"
let int77 = "(program 1.1.0 (con integer 77))"
let int103 = "(program 1.1.0 (con integer 103))"
let int14 = "(program 1.1.0 (con integer 14))"

let d_in1 = datum_arg "Constr 0 [I 1]"
let d_in2 = datum_arg "Constr 0 [I 2]"
let d_in4 = datum_arg "Constr 0 [I 4]"
let d_in6 = datum_arg "Constr 0 [I 6]"
let d_in7 = datum_arg "Constr 0 [I 7]"
let d_in9 = datum_arg "Constr 0 [I 9]"
let d_in100 = datum_arg "Constr 0 [I 100]"
let d_map19_25 = datum_arg "Constr 0 [Map [(I 1, I 9), (I 2, I 5)]]"
let d_map39_25 = datum_arg "Constr 0 [Map [(I 3, I 9), (I 2, I 5)]]"

(** Lane 41 r9 (B4: loop body ends in an IF/ELSE join with both arms recursing; all real exits halt). *)
let l2_r9_halt_join_if =
  prog ~id:"CBL41-R9-HALT-JOIN-IF"
    {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 N PIC 9(5) VALUE 0.
01 M PIC 9(5) VALUE 0.
01 I PIC 9(5) VALUE 0.
01 J PIC 9(5) VALUE 0.
01 K PIC 9(5) VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 INPUT-DATA.
15 INPUT-N PIC 9(5).
PROCEDURE DIVISION.
MAIN-LOGIC.
       PERFORM PA.
       GOBACK RETURNING 99.
PA.
       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 3
         IF I = 2 ADD 1 TO N ELSE ADD 2 TO N END-IF
       END-PERFORM.
       GOBACK RETURNING N.
|}

(** Lane 41 r9 (B4: same join without ELSE). *)
let l2_r9_halt_join_if_noelse =
  prog ~id:"CBL41-R9-HALT-JOIN-IF-NOELSE"
    {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 N PIC 9(5) VALUE 0.
01 M PIC 9(5) VALUE 0.
01 I PIC 9(5) VALUE 0.
01 J PIC 9(5) VALUE 0.
01 K PIC 9(5) VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 INPUT-DATA.
15 INPUT-N PIC 9(5).
PROCEDURE DIVISION.
MAIN-LOGIC.
       PERFORM PA.
       GOBACK RETURNING 99.
PA.
       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 3
         ADD 2 TO N
         IF I = 2 ADD 1 TO N END-IF
       END-PERFORM.
       GOBACK RETURNING N.
|}

(** Lane 41 r9 (B4: EVALUATE join). *)
let l2_r9_halt_join_evaluate =
  prog ~id:"CBL41-R9-HALT-JOIN-EVALUATE"
    {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 N PIC 9(5) VALUE 0.
01 M PIC 9(5) VALUE 0.
01 I PIC 9(5) VALUE 0.
01 J PIC 9(5) VALUE 0.
01 K PIC 9(5) VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 INPUT-DATA.
15 INPUT-N PIC 9(5).
PROCEDURE DIVISION.
MAIN-LOGIC.
       PERFORM PA.
       GOBACK RETURNING 99.
PA.
       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 3
         EVALUATE I
           WHEN 2 ADD 1 TO N
           WHEN OTHER ADD 2 TO N
         END-EVALUATE
       END-PERFORM.
       GOBACK RETURNING N.
|}

(** Lane 41 r9 (B4: UNTIL variant). *)
let l2_r9_halt_join_until =
  prog ~id:"CBL41-R9-HALT-JOIN-UNTIL"
    {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 N PIC 9(5) VALUE 0.
01 M PIC 9(5) VALUE 0.
01 I PIC 9(5) VALUE 0.
01 J PIC 9(5) VALUE 0.
01 K PIC 9(5) VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 INPUT-DATA.
15 INPUT-N PIC 9(5).
PROCEDURE DIVISION.
MAIN-LOGIC.
       PERFORM PA.
       GOBACK RETURNING 99.
PA.
       PERFORM UNTIL I >= 3
         ADD 1 TO I
         IF I = 2 ADD 1 TO N ELSE ADD 2 TO N END-IF
       END-PERFORM.
       GOBACK RETURNING N.
|}

(** Lane 41 r9 (B4: caller reads N after the PERFORM). *)
let l2_r9_halt_join_caller_reads =
  prog ~id:"CBL41-R9-HALT-JOIN-CALLER-READS"
    {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 N PIC 9(5) VALUE 0.
01 M PIC 9(5) VALUE 0.
01 I PIC 9(5) VALUE 0.
01 J PIC 9(5) VALUE 0.
01 K PIC 9(5) VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 INPUT-DATA.
15 INPUT-N PIC 9(5).
PROCEDURE DIVISION.
MAIN-LOGIC.
       PERFORM PA.
       ADD 100 TO N.
       GOBACK RETURNING N.
PA.
       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 3
         IF I = 2 ADD 1 TO N ELSE ADD 2 TO N END-IF
       END-PERFORM.
       GOBACK RETURNING N.
|}

(** Lane 41 r9 (B4: PERFORM in an IF arm; datum 1 runs it (MAIN agrees: 5)). *)
let l2_r9_halt_join_if_arm_caller =
  prog ~id:"CBL41-R9-HALT-JOIN-IF-ARM-CALLER"
    {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 N PIC 9(5) VALUE 0.
01 M PIC 9(5) VALUE 0.
01 I PIC 9(5) VALUE 0.
01 J PIC 9(5) VALUE 0.
01 K PIC 9(5) VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 INPUT-DATA.
15 INPUT-N PIC 9(5).
PROCEDURE DIVISION.
MAIN-LOGIC.
       IF INPUT-N > 0 PERFORM PA END-IF.
       GOBACK RETURNING 99.
PA.
       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 3
         IF I = 2 ADD 1 TO N ELSE ADD 2 TO N END-IF
       END-PERFORM.
       GOBACK RETURNING N.
|}

(** Lane 41 r9 (B4: EXIT PERFORM inside a loop before the paragraph halt). *)
let l2_r9_exit_perform_halt =
  prog ~id:"CBL41-R9-EXIT-PERFORM-HALT"
    {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 N PIC 9(5) VALUE 0.
01 M PIC 9(5) VALUE 0.
01 I PIC 9(5) VALUE 0.
01 J PIC 9(5) VALUE 0.
01 K PIC 9(5) VALUE 0.
01 FL PIC 9 VALUE 0.
   88 FL-ON VALUE 1.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 INPUT-DATA.
15 INPUT-N PIC 9(5).
PROCEDURE DIVISION.
MAIN-LOGIC.
       PERFORM PA.
       GOBACK RETURNING 99.
PA.
       PERFORM UNTIL I > 5
         ADD 1 TO I
         IF I = 3 EXIT PERFORM END-IF
       END-PERFORM.
       GOBACK RETURNING I.
|}

(** Lane 41 r9 (B4: EXIT PERFORM at INPUT-N + GOBACK in body). *)
let l2_r9_exit_perform_before_halt =
  prog ~id:"CBL41-R9-EXIT-PERFORM-BEFORE-HALT"
    {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 N PIC 9(5) VALUE 0.
01 M PIC 9(5) VALUE 0.
01 I PIC 9(5) VALUE 0.
01 J PIC 9(5) VALUE 0.
01 K PIC 9(5) VALUE 0.
01 FL PIC 9 VALUE 0.
   88 FL-ON VALUE 1.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 INPUT-DATA.
15 INPUT-N PIC 9(5).
PROCEDURE DIVISION.
MAIN-LOGIC.
       PERFORM PA.
       GOBACK RETURNING 99.
PA.
       PERFORM UNTIL I > 5
         ADD 1 TO I
         IF I = INPUT-N EXIT PERFORM END-IF
         IF I = 4 GOBACK RETURNING 44 END-IF
       END-PERFORM.
       GOBACK RETURNING I.
|}

(** Lane 41 r9 (B4: SEARCH inside a loop; WHEN matches (datum 7) or AT END halts (datum 9)). *)
let l2_r9_search_in_loop =
  prog ~id:"CBL41-R9-SEARCH-IN-LOOP"
    {|DATA DIVISION.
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
15 INPUT-N PIC 9(5).
PROCEDURE DIVISION.
MAIN-LOGIC.
       PERFORM PA.
       GOBACK RETURNING 99.
PA.
       MOVE 7 TO NUMS(3).
       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 2
         SEARCH NUMS
           AT END GOBACK RETURNING 77
           WHEN NUMS(NUMS_IDX) = INPUT-N ADD 1 TO N
         END-SEARCH
       END-PERFORM.
       GOBACK RETURNING N.
|}

(** Lane 41 r9 (B5a: halt inside the inner loop's exit rest). *)
let l2_r9_nested_halt_inner_exit =
  prog ~id:"CBL41-R9-NESTED-HALT-INNER-EXIT"
    {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 N PIC 9(5) VALUE 0.
01 M PIC 9(5) VALUE 0.
01 I PIC 9(5) VALUE 0.
01 J PIC 9(5) VALUE 0.
01 K PIC 9(5) VALUE 0.
01 FL PIC 9 VALUE 0.
   88 FL-ON VALUE 1.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 INPUT-DATA.
15 INPUT-N PIC 9(5).
PROCEDURE DIVISION.
MAIN-LOGIC.
       PERFORM PA.
       GOBACK RETURNING 99.
PA.
       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 3
         PERFORM VARYING J FROM 1 BY 1 UNTIL J > 2 ADD 1 TO N END-PERFORM
         IF N = INPUT-N GOBACK RETURNING N END-IF
       END-PERFORM.
|}

(** Lane 41 r9 (B5b: mixed exits; the completing exit trails a loop whose gate stays shut). *)
let l2_r9_mixed_exit_trailing_loop =
  prog ~id:"CBL41-R9-MIXED-EXIT-TRAILING-LOOP"
    {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 N PIC 9(5) VALUE 0.
01 M PIC 9(5) VALUE 0.
01 I PIC 9(5) VALUE 0.
01 J PIC 9(5) VALUE 0.
01 K PIC 9(5) VALUE 0.
01 FL PIC 9 VALUE 0.
   88 FL-ON VALUE 1.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 INPUT-DATA.
15 INPUT-N PIC 9(5).
PROCEDURE DIVISION.
MAIN-LOGIC.
       PERFORM PA.
       GOBACK RETURNING 99.
PA.
       PERFORM UNTIL I > 3
         ADD 1 TO I
         IF I = INPUT-N GOBACK RETURNING I END-IF
       END-PERFORM.
       PERFORM VARYING J FROM 1 BY 1 UNTIL J > 2 ADD 1 TO K END-PERFORM.
|}

(** Lane 41 r9 (B5b: mixed exits trailing a paragraph call with a loop). *)
let l2_r9_mixed_exit_trailing_para =
  prog ~id:"CBL41-R9-MIXED-EXIT-TRAILING-PARA"
    {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 N PIC 9(5) VALUE 0.
01 M PIC 9(5) VALUE 0.
01 I PIC 9(5) VALUE 0.
01 J PIC 9(5) VALUE 0.
01 K PIC 9(5) VALUE 0.
01 FL PIC 9 VALUE 0.
   88 FL-ON VALUE 1.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 INPUT-DATA.
15 INPUT-N PIC 9(5).
PROCEDURE DIVISION.
MAIN-LOGIC.
       PERFORM PA.
       GOBACK RETURNING 99.
PA.
       PERFORM UNTIL I > 3
         ADD 1 TO I
         IF I = INPUT-N GOBACK RETURNING I END-IF
       END-PERFORM.
       PERFORM PB.
PB.
       PERFORM VARYING J FROM 1 BY 1 UNTIL J > 2 ADD 1 TO K END-PERFORM.
|}

(** Lane 41 r9 (B6: THRU range with a loop in P and the halt in Q). *)
let l2_r9_thru_loop_halt =
  prog ~id:"CBL41-R9-THRU-LOOP-HALT"
    {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 N PIC 9(5) VALUE 0.
01 M PIC 9(5) VALUE 0.
01 I PIC 9(5) VALUE 0.
01 J PIC 9(5) VALUE 0.
01 K PIC 9(5) VALUE 0.
01 FL PIC 9 VALUE 0.
   88 FL-ON VALUE 1.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 INPUT-DATA.
15 INPUT-N PIC 9(5).
PROCEDURE DIVISION.
MAIN-LOGIC.
       PERFORM PA THRU PB.
       GOBACK RETURNING 99.
PA.
       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 3 ADD 1 TO N END-PERFORM.
PB.
       GOBACK RETURNING N.
|}

(** Lane 41 r9 (B6: THRU with no loop, halt in Q, caller rest). *)
let l2_r9_thru_no_loop_halt =
  prog ~id:"CBL41-R9-THRU-NO-LOOP-HALT"
    {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 N PIC 9(5) VALUE 0.
01 M PIC 9(5) VALUE 0.
01 I PIC 9(5) VALUE 0.
01 J PIC 9(5) VALUE 0.
01 K PIC 9(5) VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 INPUT-DATA.
15 INPUT-N PIC 9(5).
PROCEDURE DIVISION.
MAIN-LOGIC.
       PERFORM PA THRU PB.
       GOBACK RETURNING 99.
PA.
       ADD 3 TO N.
PB.
       GOBACK RETURNING N.
|}

(** Lane 41 r9 (B6: loop and halt both in Q). *)
let l2_r9_thru_loop_both_halt =
  prog ~id:"CBL41-R9-THRU-LOOP-BOTH-HALT"
    {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 N PIC 9(5) VALUE 0.
01 M PIC 9(5) VALUE 0.
01 I PIC 9(5) VALUE 0.
01 J PIC 9(5) VALUE 0.
01 K PIC 9(5) VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 INPUT-DATA.
15 INPUT-N PIC 9(5).
PROCEDURE DIVISION.
MAIN-LOGIC.
       PERFORM PA THRU PB.
       GOBACK RETURNING 99.
PA.
       ADD 3 TO N.
PB.
       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 3 ADD 1 TO N END-PERFORM.
       GOBACK RETURNING N.
|}

(** Lane 41 r9 (control: join loop with no caller rest). *)
let l2_r9_ctrl_no_caller_rest =
  prog ~id:"CBL41-R9-CTRL-NO-CALLER-REST"
    {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 N PIC 9(5) VALUE 0.
01 M PIC 9(5) VALUE 0.
01 I PIC 9(5) VALUE 0.
01 J PIC 9(5) VALUE 0.
01 K PIC 9(5) VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 INPUT-DATA.
15 INPUT-N PIC 9(5).
PROCEDURE DIVISION.
MAIN-LOGIC.
       PERFORM PA.
PA.
       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 3
         IF I = 2 ADD 1 TO N ELSE ADD 2 TO N END-IF
       END-PERFORM.
       GOBACK RETURNING N.
|}

(** Lane 41 r9 (control: inline loop then rest (no paragraph boundary)). *)
let l2_r9_ctrl_inline_loop =
  prog ~id:"CBL41-R9-CTRL-INLINE-LOOP"
    {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 N PIC 9(5) VALUE 0.
01 M PIC 9(5) VALUE 0.
01 I PIC 9(5) VALUE 0.
01 J PIC 9(5) VALUE 0.
01 K PIC 9(5) VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 INPUT-DATA.
15 INPUT-N PIC 9(5).
PROCEDURE DIVISION.
MAIN-LOGIC.
       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 3
         IF I = 2 ADD 1 TO N ELSE ADD 2 TO N END-IF
       END-PERFORM.
       GOBACK RETURNING N.
       GOBACK RETURNING 99.
|}

(** Lane 41 r9 (control: mixed exits, caller reads K). *)
let l2_r9_ctrl_caller_reads_K =
  prog ~id:"CBL41-R9-CTRL-CALLER-READS-K"
    {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 N PIC 9(5) VALUE 0.
01 M PIC 9(5) VALUE 0.
01 I PIC 9(5) VALUE 0.
01 J PIC 9(5) VALUE 0.
01 K PIC 9(5) VALUE 0.
01 FL PIC 9 VALUE 0.
   88 FL-ON VALUE 1.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 INPUT-DATA.
15 INPUT-N PIC 9(5).
PROCEDURE DIVISION.
MAIN-LOGIC.
       PERFORM PA.
       GOBACK RETURNING K.
PA.
       PERFORM UNTIL I > 3
         ADD 1 TO I
         IF I = INPUT-N GOBACK RETURNING I END-IF
       END-PERFORM.
       PERFORM VARYING J FROM 1 BY 1 UNTIL J > 2 ADD 1 TO K END-PERFORM.
|}

(** Lane 41 r9 (control: halt inside the inner loop's body). *)
let l2_r9_ctrl_nested_inner =
  prog ~id:"CBL41-R9-CTRL-NESTED-INNER"
    {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 N PIC 9(5) VALUE 0.
01 M PIC 9(5) VALUE 0.
01 I PIC 9(5) VALUE 0.
01 J PIC 9(5) VALUE 0.
01 K PIC 9(5) VALUE 0.
01 FL PIC 9 VALUE 0.
   88 FL-ON VALUE 1.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 INPUT-DATA.
15 INPUT-N PIC 9(5).
PROCEDURE DIVISION.
MAIN-LOGIC.
       PERFORM PA.
       GOBACK RETURNING 99.
PA.
       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 3
         PERFORM VARYING J FROM 1 BY 1 UNTIL J > 2
           ADD 1 TO N
           IF N = INPUT-N GOBACK RETURNING N END-IF
         END-PERFORM
       END-PERFORM.
       GOBACK RETURNING N.
|}

(** Lane 41 r9 (control: SEARCH not inside a loop (regressed in r8, repaired here)). *)
let l2_r9_ctrl_search_atend =
  prog ~id:"CBL41-R9-CTRL-SEARCH-ATEND"
    {|DATA DIVISION.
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
15 INPUT-N PIC 9(5).
PROCEDURE DIVISION.
MAIN-LOGIC.
       PERFORM PA.
       GOBACK RETURNING 99.
PA.
       MOVE 7 TO NUMS(3).
       SEARCH NUMS
         AT END GOBACK RETURNING 77
         WHEN NUMS(NUMS_IDX) = INPUT-N ADD 1 TO N
       END-SEARCH.
       GOBACK RETURNING N.
|}

(** Lane 41 r9 (control: THRU with no caller rest). *)
let l2_r9_ctrl_thru_no_caller =
  prog ~id:"CBL41-R9-CTRL-THRU-NO-CALLER"
    {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 N PIC 9(5) VALUE 0.
01 M PIC 9(5) VALUE 0.
01 I PIC 9(5) VALUE 0.
01 J PIC 9(5) VALUE 0.
01 K PIC 9(5) VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 INPUT-DATA.
15 INPUT-N PIC 9(5).
PROCEDURE DIVISION.
MAIN-LOGIC.
       PERFORM PA THRU PB.
PA.
       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 3 ADD 1 TO N END-PERFORM.
PB.
       GOBACK RETURNING N.
|}

(** Lane 41 r9 (control: THRU performed twice (completion path on datum 100)). *)
let l2_r9_ctrl_thru_twice =
  prog ~id:"CBL41-R9-CTRL-THRU-TWICE"
    {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 N PIC 9(5) VALUE 0.
01 M PIC 9(5) VALUE 0.
01 I PIC 9(5) VALUE 0.
01 J PIC 9(5) VALUE 0.
01 K PIC 9(5) VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 INPUT-DATA.
15 INPUT-N PIC 9(5).
PROCEDURE DIVISION.
MAIN-LOGIC.
       PERFORM VARYING K FROM 1 BY 1 UNTIL K > 2 PERFORM PA THRU PB END-PERFORM.
       GOBACK RETURNING 99.
PA.
       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 3 ADD 1 TO N END-PERFORM.
PB.
       IF N >= INPUT-N GOBACK RETURNING N END-IF.
|}

(** Lane 41 r9 (control: mixed exits, caller reads N). *)
let l2_r9_ctrl_thru_two_loops =
  prog ~id:"CBL41-R9-CTRL-THRU-TWO-LOOPS"
    {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 N PIC 9(5) VALUE 0.
01 M PIC 9(5) VALUE 0.
01 I PIC 9(5) VALUE 0.
01 J PIC 9(5) VALUE 0.
01 K PIC 9(5) VALUE 0.
01 FL PIC 9 VALUE 0.
   88 FL-ON VALUE 1.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 INPUT-DATA.
15 INPUT-N PIC 9(5).
PROCEDURE DIVISION.
MAIN-LOGIC.
       PERFORM PA.
       ADD 100 TO N.
       GOBACK RETURNING N.
PA.
       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 3 ADD 1 TO N END-PERFORM.
       IF N = INPUT-N GOBACK RETURNING N END-IF.
|}

(** Lane 41 r9 (control: conditional halt in Q). *)
let l2_r9_ctrl_thru_cond =
  prog ~id:"CBL41-R9-CTRL-THRU-COND"
    {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 N PIC 9(5) VALUE 0.
01 M PIC 9(5) VALUE 0.
01 I PIC 9(5) VALUE 0.
01 J PIC 9(5) VALUE 0.
01 K PIC 9(5) VALUE 0.
01 FL PIC 9 VALUE 0.
   88 FL-ON VALUE 1.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 INPUT-DATA.
15 INPUT-N PIC 9(5).
PROCEDURE DIVISION.
MAIN-LOGIC.
       PERFORM PA THRU PB.
       ADD 100 TO N.
       GOBACK RETURNING N.
PA.
       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 3 ADD 1 TO N END-PERFORM.
PB.
       IF N = INPUT-N GOBACK RETURNING N END-IF.
|}

(** Lane 41 r9 (control: outer loop in caller, halt in inner paragraph). *)
let l2_r9_ctrl_outer_inner =
  prog ~id:"CBL41-R9-CTRL-OUTER-INNER"
    {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 N PIC 9(5) VALUE 0.
01 M PIC 9(5) VALUE 0.
01 I PIC 9(5) VALUE 0.
01 J PIC 9(5) VALUE 0.
01 K PIC 9(5) VALUE 0.
01 FL PIC 9 VALUE 0.
   88 FL-ON VALUE 1.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 INPUT-DATA.
15 INPUT-N PIC 9(5).
PROCEDURE DIVISION.
MAIN-LOGIC.
       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 3 PERFORM PA END-PERFORM.
       GOBACK RETURNING 99.
PA.
       PERFORM VARYING J FROM 1 BY 1 UNTIL J > 2 ADD 1 TO N END-PERFORM.
       IF N >= INPUT-N GOBACK RETURNING N END-IF.
|}

(** Lane 41 r9 (control: PERFORM of a halting paragraph in an IF arm). *)
let l2_r9_ctrl_if_arm_para =
  prog ~id:"CBL41-R9-CTRL-IF-ARM-PARA"
    {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 N PIC 9(5) VALUE 0.
01 M PIC 9(5) VALUE 0.
01 I PIC 9(5) VALUE 0.
01 J PIC 9(5) VALUE 0.
01 K PIC 9(5) VALUE 0.
01 FL PIC 9 VALUE 0.
   88 FL-ON VALUE 1.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 INPUT-DATA.
15 INPUT-N PIC 9(5).
PROCEDURE DIVISION.
MAIN-LOGIC.
       IF INPUT-N > 0 PERFORM PA END-IF.
       GOBACK RETURNING 99.
PA.
       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 3 ADD 1 TO N END-PERFORM.
       GOBACK RETURNING N.
|}

(** Lane 41 r9 (control: halting paragraph performed twice). *)
let l2_r9_ctrl_halting_para_twice =
  prog ~id:"CBL41-R9-CTRL-HALTING-PARA-TWICE"
    {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 N PIC 9(5) VALUE 0.
01 M PIC 9(5) VALUE 0.
01 I PIC 9(5) VALUE 0.
01 J PIC 9(5) VALUE 0.
01 K PIC 9(5) VALUE 0.
01 FL PIC 9 VALUE 0.
   88 FL-ON VALUE 1.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 INPUT-DATA.
15 INPUT-N PIC 9(5).
PROCEDURE DIVISION.
MAIN-LOGIC.
       PERFORM PA.
       PERFORM PA.
       GOBACK RETURNING 99.
PA.
       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 3 ADD 1 TO N END-PERFORM.
       IF N = INPUT-N GOBACK RETURNING N END-IF.
|}

(** Lane 41 r9 (control: VARYING-IN-MAP loop in a paragraph). *)
let l2_r9_ctrl_map_in_para =
  prog ~id:"CBL41-R9-CTRL-MAP-IN-PARA"
    {|DATA DIVISION.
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
       PERFORM PA.
       GOBACK RETURNING 99.
PA.
       PERFORM VARYING KK, VV IN MP ADD VV TO N END-PERFORM.
       GOBACK RETURNING N.
|}

(** Lane 41 r9 (control: halt inside a VARYING-IN-MAP body). *)
let l2_r9_ctrl_map_halt_body =
  prog ~id:"CBL41-R9-CTRL-MAP-HALT-BODY"
    {|DATA DIVISION.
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
       PERFORM PA.
       GOBACK RETURNING 99.
PA.
       PERFORM VARYING KK, VV IN MP
         ADD VV TO N
         IF KK = 1 GOBACK RETURNING N END-IF
       END-PERFORM.
|}

(** Lane 41 r9 (control: SEARCH WHEN halt in a paragraph). *)
let l2_r9_ctrl_search_when =
  prog ~id:"CBL41-R9-CTRL-SEARCH-WHEN"
    {|DATA DIVISION.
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
15 INPUT-N PIC 9(5).
PROCEDURE DIVISION.
MAIN-LOGIC.
       PERFORM PA.
       GOBACK RETURNING 99.
PA.
       MOVE 7 TO NUMS(3).
       SEARCH NUMS
         WHEN NUMS(NUMS_IDX) = INPUT-N
           MOVE NUMS(NUMS_IDX) TO N
           GOBACK RETURNING N
       END-SEARCH.
|}

(** Lane 41 r9 (control: SEARCH WHEN halt mid-paragraph). *)
let l2_r9_ctrl_search_inline =
  prog ~id:"CBL41-R9-CTRL-SEARCH-INLINE"
    {|DATA DIVISION.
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
15 INPUT-N PIC 9(5).
PROCEDURE DIVISION.
MAIN-LOGIC.
       MOVE 7 TO NUMS(3).
       SEARCH NUMS
         WHEN NUMS(NUMS_IDX) = INPUT-N
           MOVE NUMS(NUMS_IDX) TO N
           GOBACK RETURNING N
       END-SEARCH.
       GOBACK RETURNING 99.
|}

(** Lane 41 r9 (control: SEARCH WHEN halt, caller reads N). *)
let l2_r9_ctrl_search_caller_reads =
  prog ~id:"CBL41-R9-CTRL-SEARCH-CALLER-READS"
    {|DATA DIVISION.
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
15 INPUT-N PIC 9(5).
PROCEDURE DIVISION.
MAIN-LOGIC.
       PERFORM PA.
       ADD 100 TO N.
       GOBACK RETURNING N.
PA.
       MOVE 7 TO NUMS(3).
       SEARCH NUMS
         WHEN NUMS(NUMS_IDX) = INPUT-N
           MOVE NUMS(NUMS_IDX) TO N
           GOBACK RETURNING N
       END-SEARCH.
|}
(* Lane 41 r10 (REVIEW-R3 B7/B8/B9): all-halting loop bodies drop dead recursion; payload-agreement wraps deleted. *)
let int33 = "(program 1.1.0 (con integer 33))"

let l2_r10_x01 =
  prog ~id:"CBL41-R10-X01" {|DATA DIVISION.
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
15 INPUT-N PIC 9(5).
PROCEDURE DIVISION.
MAIN-LOGIC.
       PERFORM PA.
       GOBACK RETURNING 99.
PA.
       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 3
         IF INPUT-N = 1 GOBACK RETURNING 5 ELSE GOBACK RETURNING 6 END-IF
       END-PERFORM.
       GOBACK RETURNING 50.
|}

let l2_r10_x01b =
  prog ~id:"CBL41-R10-X01B" {|DATA DIVISION.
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
15 INPUT-N PIC 9(5).
PROCEDURE DIVISION.
MAIN-LOGIC.
       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 3
         IF INPUT-N = 1 GOBACK RETURNING 5 ELSE GOBACK RETURNING 6 END-IF
       END-PERFORM.
       GOBACK RETURNING 99.
|}

let l2_r10_x01c =
  prog ~id:"CBL41-R10-X01C" {|DATA DIVISION.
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
15 INPUT-N PIC 9(5).
PROCEDURE DIVISION.
MAIN-LOGIC.
       PERFORM PA.
       GOBACK RETURNING 99.
PA.
       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 3
         ADD 1 TO N
         IF N = INPUT-N GOBACK RETURNING N ELSE GOBACK RETURNING 77 END-IF
       END-PERFORM.
       GOBACK RETURNING N.
|}

let l2_r10_x01d =
  prog ~id:"CBL41-R10-X01D" {|DATA DIVISION.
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
15 INPUT-N PIC 9(5).
PROCEDURE DIVISION.
MAIN-LOGIC.
       PERFORM PA.
       GOBACK RETURNING 99.
PA.
       PERFORM UNTIL I > 3
         ADD 1 TO I
         IF INPUT-N = 1 GOBACK RETURNING 5 ELSE GOBACK RETURNING 6 END-IF
       END-PERFORM.
       GOBACK RETURNING 50.
|}

let l2_r10_x01e =
  prog ~id:"CBL41-R10-X01E" {|DATA DIVISION.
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
15 INPUT-N PIC 9(5).
PROCEDURE DIVISION.
MAIN-LOGIC.
       PERFORM PA.
       REJECT.
PA.
       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 3
         IF INPUT-N = 1 ACCEPT ELSE REJECT END-IF
       END-PERFORM.
|}

let l2_r10_x01f =
  prog ~id:"CBL41-R10-X01F" {|DATA DIVISION.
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
15 INPUT-N PIC 9(5).
PROCEDURE DIVISION.
MAIN-LOGIC.
       MOVE 10 TO N.
       PERFORM PA.
       ADD 100 TO N.
       GOBACK RETURNING N.
PA.
       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 3
         ADD 1 TO N
         IF INPUT-N = 1 GOBACK RETURNING N ELSE GOBACK RETURNING 6 END-IF
       END-PERFORM.
|}

let l2_r10_x01g =
  prog ~id:"CBL41-R10-X01G" {|DATA DIVISION.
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
15 INPUT-N PIC 9(5).
PROCEDURE DIVISION.
MAIN-LOGIC.
       PERFORM PA.
       GOBACK RETURNING 99.
PA.
       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 3
         PERFORM VARYING J FROM 1 BY 1 UNTIL J > 2
           IF INPUT-N = 1 GOBACK RETURNING 11 ELSE GOBACK RETURNING 22 END-IF
         END-PERFORM
       END-PERFORM.
       GOBACK RETURNING 50.
|}

let l2_r10_x01h =
  prog ~id:"CBL41-R10-X01H" {|DATA DIVISION.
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
15 INPUT-N PIC 9(5).
PROCEDURE DIVISION.
MAIN-LOGIC.
       PERFORM PA.
PA.
       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 3
         IF INPUT-N = 1 GOBACK RETURNING 5 ELSE GOBACK RETURNING 6 END-IF
       END-PERFORM.
       GOBACK RETURNING 50.
|}

let l2_r10_x01i =
  prog ~id:"CBL41-R10-X01I" {|DATA DIVISION.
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
15 INPUT-N PIC 9(5).
PROCEDURE DIVISION.
MAIN-LOGIC.
       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 3
         ADD 1 TO N
         IF INPUT-N = 1 GOBACK RETURNING N ELSE GOBACK RETURNING 6 END-IF
       END-PERFORM.
       GOBACK RETURNING 99.
|}

let l2_r10_x01j =
  prog ~id:"CBL41-R10-X01J" {|DATA DIVISION.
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
15 INPUT-N PIC 9(5).
PROCEDURE DIVISION.
MAIN-LOGIC.
       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 3
         IF INPUT-N = 1 ACCEPT ELSE REJECT END-IF
       END-PERFORM.
       REJECT.
|}

let l2_r10_x05b_goback =
  prog ~id:"CBL41-R10-X05B_GOBACK" {|DATA DIVISION.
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
15 INPUT-N PIC 9(5).
PROCEDURE DIVISION.
MAIN-LOGIC.
       PERFORM PA.
       GOBACK RETURNING 99.
PA.
       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 3
         IF INPUT-N = 1 GOBACK RETURNING 7 ELSE GOBACK RETURNING 7 END-IF
       END-PERFORM.
       GOBACK RETURNING 50.
|}

let l2_r10_x05b_accept =
  prog ~id:"CBL41-R10-X05B_ACCEPT" {|DATA DIVISION.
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
15 INPUT-N PIC 9(5).
PROCEDURE DIVISION.
MAIN-LOGIC.
       PERFORM PA.
       GOBACK RETURNING 99.
PA.
       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 3
         IF INPUT-N = 1 ACCEPT ELSE ACCEPT END-IF
       END-PERFORM.
       GOBACK RETURNING 50.
|}

let l2_r10_x07f =
  prog ~id:"CBL41-R10-X07F" {|DATA DIVISION.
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
15 INPUT-N PIC 9(5).
PROCEDURE DIVISION.
MAIN-LOGIC.
       MOVE 10 TO N.
       PERFORM PA.
       GOBACK RETURNING N.
PA.
       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 3
         ADD 1 TO N
         IF I = INPUT-N GOBACK RETURNING N ELSE GOBACK RETURNING N END-IF
       END-PERFORM.
|}

let l2_r10_r07 =
  prog ~id:"CBL41-R10-R07" {|DATA DIVISION.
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
15 INPUT-N PIC 9(5).
PROCEDURE DIVISION.
MAIN-LOGIC.
       PERFORM PA THRU PB.
       GOBACK RETURNING 99.
PA.
       ADD 1 TO N.
PB.
       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 3
         IF INPUT-N = 1 GOBACK RETURNING N ELSE GOBACK RETURNING 6 END-IF
       END-PERFORM.
       GOBACK RETURNING 50.
|}

let l2_r10_x02c =
  prog ~id:"CBL41-R10-X02C" {|DATA DIVISION.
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
15 INPUT-N PIC 9(5).
PROCEDURE DIVISION.
MAIN-LOGIC.
       PERFORM PA.
       GOBACK RETURNING 99.
PA.
       PERFORM UNTIL I > 3
         ADD 1 TO I
         PERFORM PB
       END-PERFORM.
       GOBACK RETURNING 50.
PB.
       IF INPUT-N = 1 GOBACK RETURNING 22 ELSE GOBACK RETURNING 33 END-IF.
|}

let l2_r10_x07 =
  prog ~id:"CBL41-R10-X07" {|DATA DIVISION.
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
15 INPUT-N PIC 9(5).
PROCEDURE DIVISION.
MAIN-LOGIC.
       MOVE 10 TO N.
       PERFORM PA.
       GOBACK RETURNING N.
PA.
       ADD 1 TO N.
       IF INPUT-N = 1 GOBACK RETURNING N ELSE GOBACK RETURNING N END-IF.
|}

let l2_r10_x07c =
  prog ~id:"CBL41-R10-X07C" {|DATA DIVISION.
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
15 INPUT-N PIC 9(5).
PROCEDURE DIVISION.
MAIN-LOGIC.
       MOVE 10 TO N.
       PERFORM PA.
       GOBACK RETURNING N.
PA.
       ADD 1 TO N.
       IF INPUT-N = 1 GOBACK RETURNING N END-IF.
       GOBACK RETURNING N.
|}

let l2_r10_x07h =
  prog ~id:"CBL41-R10-X07H" {|DATA DIVISION.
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
15 INPUT-N PIC 9(5).
PROCEDURE DIVISION.
MAIN-LOGIC.
       MOVE 10 TO N.
       PERFORM PA.
       GOBACK RETURNING N.
PA.
       MOVE 11 TO N.
       IF INPUT-N = 1 GOBACK RETURNING N ELSE GOBACK RETURNING N END-IF.
|}

let l2_r10_x07k =
  prog ~id:"CBL41-R10-X07K" {|DATA DIVISION.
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
15 INPUT-N PIC 9(5).
PROCEDURE DIVISION.
MAIN-LOGIC.
       MOVE 10 TO N.
       PERFORM PA.
       GOBACK RETURNING N.
PA.
       ADD 1 TO N.
       IF INPUT-N = 1 GOBACK RETURNING N ELSE REJECT END-IF.
|}

let l2_r10_x07n =
  prog ~id:"CBL41-R10-X07N" {|DATA DIVISION.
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
15 INPUT-N PIC 9(5).
PROCEDURE DIVISION.
MAIN-LOGIC.
       MOVE 10 TO N.
       PERFORM PA.
       GOBACK RETURNING N.
PA.
       ADD 1 TO N.
       IF INPUT-N = 1
         GOBACK RETURNING N
       ELSE
         ADD 1 TO N
         GOBACK RETURNING N
       END-IF.
|}

let l2_r10_x07e =
  prog ~id:"CBL41-R10-X07E" {|DATA DIVISION.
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
15 INPUT-N PIC 9(5).
PROCEDURE DIVISION.
MAIN-LOGIC.
       MOVE 10 TO N.
       PERFORM PA THRU PB.
       GOBACK RETURNING N.
PA.
       ADD 1 TO N.
PB.
       IF INPUT-N = 1 GOBACK RETURNING N ELSE GOBACK RETURNING N END-IF.
|}

let l2_r10_x07i4 =
  prog ~id:"CBL41-R10-X07I4" {|DATA DIVISION.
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
15 INPUT-N PIC 9(5).
PROCEDURE DIVISION.
MAIN-LOGIC.
       MOVE 10 TO N.
       PERFORM PX.
       GOBACK RETURNING N.
PX.
       PERFORM PA.
       GOBACK RETURNING N.
PA.
       IF INPUT-N = 1 GOBACK RETURNING N END-IF.
       ADD 1 TO N.
|}

let l2_r10_x07i =
  prog ~id:"CBL41-R10-X07I" {|DATA DIVISION.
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
15 INPUT-N PIC 9(5).
PROCEDURE DIVISION.
MAIN-LOGIC.
       MOVE 10 TO N.
       PERFORM PX.
       GOBACK RETURNING N.
PX.
       PERFORM PA.
       GOBACK RETURNING N.
PA.
       ADD 1 TO N.
       IF INPUT-N = 1 GOBACK RETURNING N ELSE GOBACK RETURNING N END-IF.
|}

let l2_r10_x07i6 =
  prog ~id:"CBL41-R10-X07I6" {|DATA DIVISION.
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
15 INPUT-N PIC 9(5).
PROCEDURE DIVISION.
MAIN-LOGIC.
       MOVE 10 TO N.
       PERFORM PX.
       GOBACK RETURNING N.
PX.
       PERFORM PA.
       GOBACK RETURNING N.
PA.
       IF INPUT-N = 1 GOBACK RETURNING N ELSE GOBACK RETURNING N END-IF.
|}

let l2_r10_x07i7 =
  prog ~id:"CBL41-R10-X07I7" {|DATA DIVISION.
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
15 INPUT-N PIC 9(5).
PROCEDURE DIVISION.
MAIN-LOGIC.
       MOVE 10 TO N.
       PERFORM PX.
       GOBACK RETURNING 99.
PX.
       PERFORM PA.
       GOBACK RETURNING N.
PA.
       ADD 1 TO N.
       IF INPUT-N = 1 GOBACK RETURNING N ELSE GOBACK RETURNING N END-IF.
|}

let suite =
  "cbl41-loop-boundaries"
  >::: [
         (* L1: nested loops. *)
         "l1_para_loop"
         >:: check_value "l1_para_loop" ~source:l1_para_loop ~datum:d0
                ~head:int7 ~base3:(`Value int0) ~baseL40:(`Value int0);
         "l1_loop_para_loop"
         >:: check_value "l1_loop_para_loop" ~source:l1_loop_para_loop
                ~datum:d0 ~head:int21 ~base3:(`Value int0)
                ~baseL40:(`Value int0);
         "l1_nest_ij"
         >:: check_value "l1_nest_ij" ~source:l1_nest_ij ~datum:d0 ~head:int12
                ~base3:(`Value int0) ~baseL40:(`Value int0);
         "l1_nest_samei"
         >:: check_value "l1_nest_samei" ~source:l1_nest_samei ~datum:d0
                ~head:int2 ~base3:(`Value int0) ~baseL40:(`Value int0);
         "l1_looptest_nest"
         >:: check_value "l1_looptest_nest" ~source:l1_looptest_nest
                ~datum:d0 ~head:int24 ~base3:(`Value int6)
                ~baseL40:(`Value int6);
         "l1_nest_until"
         >:: check_value "l1_nest_until" ~source:l1_nest_until ~datum:d0
                ~head:int9 ~base3:(`Value memlimit) ~baseL40:(`Value memlimit);
         "l1_depth3"
         >:: check_value "l1_depth3" ~source:l1_depth3 ~datum:d0 ~head:int8
                ~base3:(`Value int0) ~baseL40:(`Value int0);
         "l1_mini"
         >:: check_value "l1_mini" ~source:l1_mini ~datum:d0 ~head:int1
                ~base3:(`Value int0) ~baseL40:(`Value int0);
         "l1_nested_counter"
         >:: check_value "l1_nested_counter" ~source:l1_nested_counter
                ~datum:d0 ~head:int2 ~base3:(`Value int0)
                ~baseL40:(`Value int0);
         "l1_q3b2"
         >:: check_value "l1_q3b2" ~source:l1_q3b2 ~datum:d0 ~head:int1
                ~base3:(`Value int0) ~baseL40:(`Value int0);
         "l1_q3b10"
         >:: check_value "l1_q3b10" ~source:l1_q3b10 ~datum:d0 ~head:int10
                ~base3:(`Value int0) ~baseL40:(`Value int0);
         "l1_midloop"
         >:: check_value "l1_midloop" ~source:l1_midloop ~datum:d0 ~head:int6
                ~base3:(`Value int0) ~baseL40:(`Value int0);
         "l1_loopif"
         >:: check_value "l1_loopif" ~source:l1_loopif ~datum:d0 ~head:int22
                ~base3:(`Value int0) ~baseL40:(`Value int0);
         "l1_ifloop"
         >:: check_value "l1_ifloop" ~source:l1_ifloop ~datum:d0 ~head:int212
                ~base3:(`Value unitv) ~baseL40:(`Value unitv);
         "l1_evaloop"
         >:: check_value "l1_evaloop" ~source:l1_evaloop ~datum:d0 ~head:int12
                ~base3:(`Value unitv) ~baseL40:(`Value unitv);
         "l1_thruloop"
         >:: check_value "l1_thruloop" ~source:l1_thruloop ~datum:d0
                ~head:int13 ~base3:(`Value int11) ~baseL40:(`Value int11);
         "l1_gobackloop"
         >:: check_value "l1_gobackloop" ~source:l1_gobackloop ~datum:d0
                ~head:int2 ~base3:(`Value int2) ~baseL40:(`Value int2);
         "l1_exitloop"
         >:: check_value "l1_exitloop" ~source:l1_exitloop ~datum:d0
                ~head:int2 ~base3:(`Value int2) ~baseL40:(`Value int2);
         (* L2: loops inside PERFORMed paragraphs. *)
         "l2_midpara"
         >:: check_value "l2_midpara" ~source:l2_midpara ~datum:d0
                ~head:int13 ~base3:(`Value int0) ~baseL40:(`Value int0);
         "l2_q3c2"
         >:: check_value "l2_q3c2" ~source:l2_q3c2 ~datum:d0 ~head:int28
                ~base3:(`Value int0) ~baseL40:(`Value int0);
         "l2_q3c2_forced_function"
         >:: check_value "l2_q3c2_forced_function" ~source:l2_q3c2 ~datum:d0
                ~head:int28 ~base3:(`Value int28) ~baseL40:(`Value int28)
                ~force_function:true;
         "l2_q3c_func_para"
         >:: check_value "l2_q3c_func_para" ~source:l2_q3c_func_para ~datum:d0
                ~head:int20 ~base3:(`Value int5) ~baseL40:(`Value int20);
         (* V1 (round 3): loops inside PERFORMed paragraphs. *)
         "l2_n3_lip_direct_mid"
         >:: check_value "l2_n3_lip_direct_mid" ~source:l2_n3_lip_direct_mid
                ~datum:d0 ~head:int7 ~base3:(`Value int0)
                ~baseL40:(`Value int0);
         "l2_n3_lip_direct_mid_vary"
         >:: check_value "l2_n3_lip_direct_mid_vary"
                ~source:l2_n3_lip_direct_mid_vary ~datum:d0 ~head:int6
                ~base3:(`Value int0) ~baseL40:(`Value int0);
         "l2_n3_lip_para_first_stmt"
         >:: check_value "l2_n3_lip_para_first_stmt"
                ~source:l2_n3_lip_para_first_stmt ~datum:d0 ~head:int8
                ~base3:(`Value int0) ~baseL40:(`Value int0);
         "l2_n3_lip_para_mid_vary"
         >:: check_value "l2_n3_lip_para_mid_vary"
                ~source:l2_n3_lip_para_mid_vary ~datum:d0 ~head:int6
                ~base3:(`Value int0) ~baseL40:(`Value int0);
         "l2_n3_two_loops"
         >:: check_value "l2_n3_two_loops" ~source:l2_n3_two_loops ~datum:d0
                ~head:int22 ~base3:(`Value int0) ~baseL40:(`Value int0);
         "l2_n3_loop_in_para_from_loop"
         >:: check_value "l2_n3_loop_in_para_from_loop"
                ~source:l2_n3_loop_in_para_from_loop ~datum:d0 ~head:int6
                ~base3:(`Value int0) ~baseL40:(`Value int0);
         "l2_n3_varying_in_para"
         >:: check_value "l2_n3_varying_in_para" ~source:l2_n3_varying_in_para
                ~datum:d_map1 ~head:int9 ~base3:(`Value int0)
                ~baseL40:(`Value int0);
         (* R4 merge: THRU-range loop-body combinations. *)
         "l2_r4_thru_nested_loop"
         >:: check_value "l2_r4_thru_nested_loop"
                ~source:l2_r4_thru_nested_loop ~datum:d0 ~head:int24
                ~base3:(`Value int0) ~baseL40:(`Value int0);
         (* Lane 41 r9 backlog N10: the baseL40 pin above is the
            lane-40 base l40-28097b952. *)
         "l2_r4_thru_in_para_tail"
         >:: check_value "l2_r4_thru_in_para_tail"
                ~source:l2_r4_thru_in_para_tail ~datum:d0 ~head:int4
                ~base3:(`Value int0) ~baseL40:(`Value int0);
         "l2_r4_thru_group_move"
         >:: check_value "l2_r4_thru_group_move"
                ~source:l2_r4_thru_group_move ~datum:d0 ~head:int6
                ~base3:(`Value int0) ~baseL40:(`Value int0);
         (* L3: group MOVE. *)
         "l3_q3a_direct"
         >:: check_value "l3_q3a_direct" ~source:l3_q3a_direct ~datum:d0
                ~head:int1 ~base3:(`Value int2) ~baseL40:(`Value int2);
         "l3_q3a_group_move"
         >:: check_value "l3_q3a_group_move" ~source:l3_q3a_group_move
                ~datum:d0 ~head:int1 ~base3:(`Value int2)
                ~baseL40:(`Value int2);
         "l3_gm_loop"
         >:: check_value "l3_gm_loop" ~source:l3_gm_loop ~datum:d0 ~head:int1
                ~base3:(`Value int2) ~baseL40:(`Value int2);
         "l3_gm_aeq"
         >:: check_value "l3_gm_aeq" ~source:l3_gm_aeq ~datum:d0 ~head:bs4142
                ~base3:(`Value bs4344) ~baseL40:(`Value bs4344);
         "l3_gm_awide"
         >:: check_value "l3_gm_awide" ~source:l3_gm_awide ~datum:d0
                ~head:bs4142 ~base3:(`Value bs5a5a) ~baseL40:(`Value bs5a5a);
         "l3_gm_anarrow"
         >:: check_value "l3_gm_anarrow" ~source:l3_gm_anarrow ~datum:d0
                ~head:bs41422020 ~base3:(`Value bs5a5a5a5a)
                ~baseL40:(`Value bs5a5a5a5a);
         "l3_gm_nwide"
         >:: check_value "l3_gm_nwide" ~source:l3_gm_nwide ~datum:d0
                ~head:int12 ~base3:(`Value int0) ~baseL40:(`Value int0);
         "l3_gm_nnarrow"
         >:: check_value "l3_gm_nnarrow" ~source:l3_gm_nnarrow ~datum:d0
                ~head:int1200 ~base3:(`Value int0) ~baseL40:(`Value int0);
         "l3_gm_multi"
         >:: check_value "l3_gm_multi" ~source:l3_gm_multi ~datum:d0
                ~head:int12 ~base3:(`Value int0) ~baseL40:(`Value int0);
         "l3_gm_dup"
         >:: check_value "l3_gm_dup" ~source:l3_gm_dup ~datum:d0 ~head:int1
                ~base3:(`Value int2) ~baseL40:(`Value int2);
         "l3_gm_direct"
         >:: check_value "l3_gm_direct" ~source:l3_gm_direct ~datum:d0
                ~head:bs414243 ~base3:(`Value bs5a5a5a)
                ~baseL40:(`Value bs5a5a5a);
         "l3_gm_refuse"
         >:: check_refuse "l3_gm_refuse" ~source:l3_gm_refuse
                ~sub:"Cannot MOVE group" ~base3:`Compiled ~baseL40:`Compiled;
         (* Lane 41 r7 (review B3): loop bodies ending in a paragraph
            call recurse with live bindings. *)
         "l1_r7_until_inner_para"
         >:: check_value "l1_r7_until_inner_para"
                ~source:l1_r7_until_inner_para ~datum:d0 ~head:int6
                ~base3:(`Value memlimit) ~baseL40:(`Value memlimit);
         "l1_r7_until_inner_until"
         >:: check_value "l1_r7_until_inner_until"
                ~source:l1_r7_until_inner_until ~datum:d0 ~head:int12
                ~base3:(`Value memlimit) ~baseL40:(`Value memlimit);
         "l1_r7_until_thru"
         >:: check_value "l1_r7_until_thru" ~source:l1_r7_until_thru
                ~datum:d0 ~head:int36 ~base3:(`Value memlimit)
                ~baseL40:(`Value memlimit);
         "l1_r7_outer_para"
         >:: check_value "l1_r7_outer_para" ~source:l1_r7_outer_para
                ~datum:d0 ~head:int6 ~base3:(`Value memlimit)
                ~baseL40:(`Value memlimit);
         "l1_r7_varying_addk_para"
         >:: check_value "l1_r7_varying_addk_para"
                ~source:l1_r7_varying_addk_para ~datum:d0 ~head:int3
                ~base3:(`Value int0) ~baseL40:(`Value int0);
         "l1_r7_until_addi"
         >:: check_value "l1_r7_until_addi" ~source:l1_r7_until_addi
                ~datum:d0 ~head:int6 ~base3:(`Value memlimit)
                ~baseL40:(`Value memlimit);
         "l1_r7_varying_addk_noloop"
         >:: check_value "l1_r7_varying_addk_noloop"
                ~source:l1_r7_varying_addk_noloop ~datum:d0 ~head:int3
                ~base3:(`Value int0) ~baseL40:(`Value int0);
         "l1_r7_varying_addk_retn"
         >:: check_value "l1_r7_varying_addk_retn"
                ~source:l1_r7_varying_addk_retn ~datum:d0 ~head:int6
                ~base3:(`Value int0) ~baseL40:(`Value int0);
         (* Lane 41 r7 (review B2): halts after or inside a loop in a
            PERFORMed paragraph stand; completing exits keep the rest. *)
         "l2_r7_halt_after_loop"
         >:: check_value "l2_r7_halt_after_loop"
                ~source:l2_r7_halt_after_loop ~datum:d0 ~head:int3
                ~base3:(`Value int99) ~baseL40:(`Value int99);
         "l2_r7_halt_add_after"
         >:: check_value "l2_r7_halt_add_after"
                ~source:l2_r7_halt_add_after ~datum:d0 ~head:int3
                ~base3:(`Value int100) ~baseL40:(`Value int100);
         "l2_r7_halt_in_loop"
         >:: check_value "l2_r7_halt_in_loop" ~source:l2_r7_halt_in_loop
                ~datum:d0 ~head:int2 ~base3:(`Value int99)
                ~baseL40:(`Value int99);
         "l2_r7_halt_if_after"
         >:: check_value "l2_r7_halt_if_after" ~source:l2_r7_halt_if_after
                ~datum:d_in3 ~head:int3 ~base3:(`Value int99)
                ~baseL40:(`Value int99);
         "l2_r7_halt_reject_caller"
         >:: check_value "l2_r7_halt_reject_caller"
                ~source:l2_r7_halt_reject_caller ~datum:d0 ~head:int7
                ~base3:(`Value int0) ~baseL40:(`Value int0);
         "l2_r7_halt_move_after"
         >:: check_value "l2_r7_halt_move_after"
                ~source:l2_r7_halt_move_after ~datum:d0 ~head:int3
                ~base3:(`Value int99) ~baseL40:(`Value int99);
         (* Lane 41 r7 (review B1): group-MOVE source leaves read live. *)
         "l3_r7_gm_straight_add"
         >:: check_value "l3_r7_gm_straight_add"
                ~source:l3_r7_gm_straight_add ~datum:d0 ~head:int6
                ~base3:(`Value int99) ~baseL40:(`Value int99);
         "l3_r7_gm_move_leaf"
         >:: check_value "l3_r7_gm_move_leaf" ~source:l3_r7_gm_move_leaf
                ~datum:d0 ~head:int7 ~base3:(`Value int99)
                ~baseL40:(`Value int99);
         "l3_r7_gm_move_leaf_x"
         >:: check_value "l3_r7_gm_move_leaf_x" ~source:l3_r7_gm_move_leaf_x
                ~datum:d0 ~head:bs585930 ~base3:(`Value bs5a5a5a)
                ~baseL40:(`Value bs5a5a5a);
         "l3_r7_gm_in_loop"
         >:: check_value "l3_r7_gm_in_loop" ~source:l3_r7_gm_in_loop
                ~datum:d0 ~head:int6 ~base3:(`Value int99)
                ~baseL40:(`Value int99);
         "l3_r7_gm_after_loop"
         >:: check_value "l3_r7_gm_after_loop" ~source:l3_r7_gm_after_loop
                ~datum:d0 ~head:int21 ~base3:(`Value int99)
                ~baseL40:(`Value int99);
         "l3_r7_gm_para_add"
         >:: check_value "l3_r7_gm_para_add" ~source:l3_r7_gm_para_add
                ~datum:d0 ~head:int21 ~base3:(`Value int99)
                ~baseL40:(`Value int99);
         "l3_r7_gm_roundtrip"
         >:: check_value "l3_r7_gm_roundtrip" ~source:l3_r7_gm_roundtrip
                ~datum:d0 ~head:int4 ~base3:(`Value int1)
                ~baseL40:(`Value int1);
         (* Controls. *)
         "c_one_loop"
         >:: check_value "c_one_loop" ~source:c_one_loop ~datum:d0 ~head:int2
                ~base3:(`Value int2) ~baseL40:(`Value int2);
         "c_add_then_loop"
         >:: check_value "c_add_then_loop" ~source:c_add_then_loop ~datum:d0
                ~head:int7 ~base3:(`Value int7) ~baseL40:(`Value int7);
         "c_para_add"
         >:: check_value "c_para_add" ~source:c_para_add ~datum:d0 ~head:int5
                ~base3:(`Value int5) ~baseL40:(`Value int5);
         "c_straight"
         >:: check_value "c_straight" ~source:c_straight ~datum:d0 ~head:int5
                ~base3:(`Value int5) ~baseL40:(`Value int5);
         (* Lane 41 r7 controls: unchanged by B1/B2/B3. *)
         "c_r7_goback_noloop"
         >:: check_value "c_r7_goback_noloop" ~source:c_r7_goback_noloop
                ~datum:d0 ~head:int3 ~base3:(`Value int99)
                ~baseL40:(`Value int99);
         "c_r7_inline_mid"
         >:: check_value "c_r7_inline_mid" ~source:c_r7_inline_mid ~datum:d0
                ~head:int3 ~base3:(`Value int99) ~baseL40:(`Value int99);
         "c_r7_no_rest"
         >:: check_value "c_r7_no_rest" ~source:c_r7_no_rest ~datum:d0
                ~head:int3 ~base3:(`Value int3) ~baseL40:(`Value int3);
         "c_r7_until_inline"
         >:: check_value "c_r7_until_inline" ~source:c_r7_until_inline
                ~datum:d0 ~head:int12 ~base3:(`Value memlimit)
                ~baseL40:(`Value memlimit);
         "c_r7_para_add_after"
         >:: check_value "c_r7_para_add_after" ~source:c_r7_para_add_after
                ~datum:d0 ~head:int6 ~base3:(`Value int0)
                ~baseL40:(`Value int0);
         "c_r7_varying_para"
         >:: check_value "c_r7_varying_para" ~source:c_r7_varying_para
                ~datum:d0 ~head:int12 ~base3:(`Value int0)
                ~baseL40:(`Value int0);
         "c_r7_para_then_add"
         >:: check_value "c_r7_para_then_add" ~source:c_r7_para_then_add
                ~datum:d0 ~head:int6 ~base3:(`Value int0)
                ~baseL40:(`Value int0);
         "c_r7_para_continue"
         >:: check_value "c_r7_para_continue" ~source:c_r7_para_continue
                ~datum:d0 ~head:int3 ~base3:(`Value int3)
                ~baseL40:(`Value int3);
         (* Lane 41 r9 (REVIEW-R2 B4/B5/B6): halt erasure is impossible by
            construction. Each row pins HEAD (-O 1 and default) to the
            COBOL value against the BASE3 (l39) and L40 pins measured for
            this round; every H2 row fails on L41R7 (99, or 100 for
            l2_r9_halt_join_caller_reads). *)
         "l2_r9_halt_join_if"
         >:: check_value "l2_r9_halt_join_if" ~source:l2_r9_halt_join_if
                ~datum:d0 ~head:int5 ~base3:(`Value int99)
                ~baseL40:(`Value int99);
         "l2_r9_halt_join_if_noelse"
         >:: check_value "l2_r9_halt_join_if_noelse"
                ~source:l2_r9_halt_join_if_noelse ~datum:d0 ~head:int7
                ~base3:(`Value int99) ~baseL40:(`Value int99);
         "l2_r9_halt_join_evaluate"
         >:: check_value "l2_r9_halt_join_evaluate"
                ~source:l2_r9_halt_join_evaluate ~datum:d0 ~head:int5
                ~base3:(`Value int99) ~baseL40:(`Value int99);
         "l2_r9_halt_join_until"
         >:: check_value "l2_r9_halt_join_until"
                ~source:l2_r9_halt_join_until ~datum:d0 ~head:int5
                ~base3:(`Value int99) ~baseL40:(`Value int99);
         "l2_r9_halt_join_caller_reads"
         >:: check_value "l2_r9_halt_join_caller_reads"
                ~source:l2_r9_halt_join_caller_reads ~datum:d0 ~head:int5
                ~base3:(`Value int100) ~baseL40:(`Value int100);
         "l2_r9_halt_join_if_arm_caller"
         >:: check_value "l2_r9_halt_join_if_arm_caller"
                ~source:l2_r9_halt_join_if_arm_caller ~datum:d_in1
                ~head:int5 ~base3:(`Value int5) ~baseL40:(`Value int5);
         "l2_r9_exit_perform_halt"
         >:: check_value "l2_r9_exit_perform_halt"
                ~source:l2_r9_exit_perform_halt ~datum:d0 ~head:int3
                ~base3:(`Value int99) ~baseL40:(`Value int99);
         "l2_r9_exit_perform_before_halt_d1"
         >:: check_value "l2_r9_exit_perform_before_halt_d1"
                ~source:l2_r9_exit_perform_before_halt ~datum:d_in2
                ~head:int2 ~base3:(`Value int99) ~baseL40:(`Value int99);
         "l2_r9_exit_perform_before_halt_d2"
         >:: check_value "l2_r9_exit_perform_before_halt_d2"
                ~source:l2_r9_exit_perform_before_halt ~datum:d_in9
                ~head:int44 ~base3:(`Value int99) ~baseL40:(`Value int99);
         "l2_r9_search_in_loop_d1"
         >:: check_value "l2_r9_search_in_loop_d1"
                ~source:l2_r9_search_in_loop ~datum:d_in7 ~head:int2
                ~base3:(`Value int99) ~baseL40:(`Value int99);
         "l2_r9_search_in_loop_d2"
         >:: check_value "l2_r9_search_in_loop_d2"
                ~source:l2_r9_search_in_loop ~datum:d_in9 ~head:int77
                ~base3:(`Value int99) ~baseL40:(`Value int99);
         "l2_r9_nested_halt_inner_exit"
         >:: check_value "l2_r9_nested_halt_inner_exit"
                ~source:l2_r9_nested_halt_inner_exit ~datum:d_in4
                ~head:int4 ~base3:(`Value int99) ~baseL40:(`Value int99);
         "l2_r9_mixed_exit_trailing_loop"
         >:: check_value "l2_r9_mixed_exit_trailing_loop"
                ~source:l2_r9_mixed_exit_trailing_loop ~datum:d_in2
                ~head:int2 ~base3:(`Value int99) ~baseL40:(`Value int99);
         "l2_r9_mixed_exit_trailing_para"
         >:: check_value "l2_r9_mixed_exit_trailing_para"
                ~source:l2_r9_mixed_exit_trailing_para ~datum:d_in2
                ~head:int2 ~base3:(`Value int99) ~baseL40:(`Value int99);
         "l2_r9_thru_loop_halt"
         >:: check_value "l2_r9_thru_loop_halt" ~source:l2_r9_thru_loop_halt
                ~datum:d0 ~head:int3 ~base3:(`Value int99)
                ~baseL40:(`Value int99);
         "l2_r9_thru_no_loop_halt"
         >:: check_value "l2_r9_thru_no_loop_halt"
                ~source:l2_r9_thru_no_loop_halt ~datum:d0 ~head:int3
                ~base3:(`Value int99) ~baseL40:(`Value int99);
         "l2_r9_thru_loop_both_halt"
         >:: check_value "l2_r9_thru_loop_both_halt"
                ~source:l2_r9_thru_loop_both_halt ~datum:d0 ~head:int6
                ~base3:(`Value int99) ~baseL40:(`Value int99);
         "l2_r9_ctrl_no_caller_rest"
         >:: check_value "l2_r9_ctrl_no_caller_rest"
                ~source:l2_r9_ctrl_no_caller_rest ~datum:d0 ~head:int5
                ~base3:(`Value int5) ~baseL40:(`Value int5);
         "l2_r9_ctrl_inline_loop"
         >:: check_value "l2_r9_ctrl_inline_loop"
                ~source:l2_r9_ctrl_inline_loop ~datum:d0 ~head:int5
                ~base3:(`Value int99) ~baseL40:(`Value int99);
         "l2_r9_ctrl_caller_reads_K_d1"
         >:: check_value "l2_r9_ctrl_caller_reads_K_d1"
                ~source:l2_r9_ctrl_caller_reads_K ~datum:d_in2 ~head:int2
                ~base3:(`Value int0) ~baseL40:(`Value int0);
         "l2_r9_ctrl_caller_reads_K_d2"
         >:: check_value "l2_r9_ctrl_caller_reads_K_d2"
                ~source:l2_r9_ctrl_caller_reads_K ~datum:d_in9 ~head:int2
                ~base3:(`Value int0) ~baseL40:(`Value int0);
         "l2_r9_ctrl_nested_inner_d1"
         >:: check_value "l2_r9_ctrl_nested_inner_d1"
                ~source:l2_r9_ctrl_nested_inner ~datum:d_in3 ~head:int3
                ~base3:(`Value int99) ~baseL40:(`Value int99);
         "l2_r9_ctrl_nested_inner_d2"
         >:: check_value "l2_r9_ctrl_nested_inner_d2"
                ~source:l2_r9_ctrl_nested_inner ~datum:d_in100 ~head:int6
                ~base3:(`Value int99) ~baseL40:(`Value int99);
         "l2_r9_ctrl_search_atend_d1"
         >:: check_value "l2_r9_ctrl_search_atend_d1"
                ~source:l2_r9_ctrl_search_atend ~datum:d_in7 ~head:int1
                ~base3:(`Value int99) ~baseL40:(`Value int99);
         "l2_r9_ctrl_search_atend_d2"
         >:: check_value "l2_r9_ctrl_search_atend_d2"
                ~source:l2_r9_ctrl_search_atend ~datum:d_in9 ~head:int77
                ~base3:(`Value int99) ~baseL40:(`Value int99);
         "l2_r9_ctrl_thru_no_caller"
         >:: check_value "l2_r9_ctrl_thru_no_caller"
                ~source:l2_r9_ctrl_thru_no_caller ~datum:d0 ~head:int3
                ~base3:(`Value int0) ~baseL40:(`Value int0);
         "l2_r9_ctrl_thru_twice_d1"
         >:: check_value "l2_r9_ctrl_thru_twice_d1"
                ~source:l2_r9_ctrl_thru_twice ~datum:d_in3 ~head:int3
                ~base3:(`Value int99) ~baseL40:(`Value int99);
         "l2_r9_ctrl_thru_twice_d2"
         >:: check_value "l2_r9_ctrl_thru_twice_d2"
                ~source:l2_r9_ctrl_thru_twice ~datum:d_in6 ~head:int6
                ~base3:(`Value int99) ~baseL40:(`Value int99);
         "l2_r9_ctrl_thru_twice_d3"
         >:: check_value "l2_r9_ctrl_thru_twice_d3"
                ~source:l2_r9_ctrl_thru_twice ~datum:d_in100 ~head:int99
                ~base3:(`Value int99) ~baseL40:(`Value int99);
         "l2_r9_ctrl_thru_two_loops_d1"
         >:: check_value "l2_r9_ctrl_thru_two_loops_d1"
                ~source:l2_r9_ctrl_thru_two_loops ~datum:d_in3 ~head:int3
                ~base3:(`Value int100) ~baseL40:(`Value int100);
         "l2_r9_ctrl_thru_two_loops_d2"
         >:: check_value "l2_r9_ctrl_thru_two_loops_d2"
                ~source:l2_r9_ctrl_thru_two_loops ~datum:d_in4 ~head:int103
                ~base3:(`Value int100) ~baseL40:(`Value int100);
         "l2_r9_ctrl_thru_cond_d1"
         >:: check_value "l2_r9_ctrl_thru_cond_d1"
                ~source:l2_r9_ctrl_thru_cond ~datum:d_in3 ~head:int3
                ~base3:(`Value int100) ~baseL40:(`Value int100);
         "l2_r9_ctrl_thru_cond_d2"
         >:: check_value "l2_r9_ctrl_thru_cond_d2"
                ~source:l2_r9_ctrl_thru_cond ~datum:d_in4 ~head:int103
                ~base3:(`Value int100) ~baseL40:(`Value int100);
         "l2_r9_ctrl_outer_inner_d1"
         >:: check_value "l2_r9_ctrl_outer_inner_d1"
                ~source:l2_r9_ctrl_outer_inner ~datum:d_in4 ~head:int4
                ~base3:(`Value int99) ~baseL40:(`Value int99);
         "l2_r9_ctrl_outer_inner_d2"
         >:: check_value "l2_r9_ctrl_outer_inner_d2"
                ~source:l2_r9_ctrl_outer_inner ~datum:d_in100 ~head:int99
                ~base3:(`Value int99) ~baseL40:(`Value int99);
         "l2_r9_ctrl_if_arm_para_d1"
         >:: check_value "l2_r9_ctrl_if_arm_para_d1"
                ~source:l2_r9_ctrl_if_arm_para ~datum:d_in1 ~head:int3
                ~base3:(`Value int3) ~baseL40:(`Value int3);
         "l2_r9_ctrl_if_arm_para_d2"
         >:: check_value "l2_r9_ctrl_if_arm_para_d2"
                ~source:l2_r9_ctrl_if_arm_para ~datum:d0 ~head:int99
                ~base3:(`Value int99) ~baseL40:(`Value int99);
         "l2_r9_ctrl_halting_para_twice_d1"
         >:: check_value "l2_r9_ctrl_halting_para_twice_d1"
                ~source:l2_r9_ctrl_halting_para_twice ~datum:d_in3
                ~head:int3 ~base3:(`Value int99) ~baseL40:(`Value int99);
         "l2_r9_ctrl_halting_para_twice_d2"
         >:: check_value "l2_r9_ctrl_halting_para_twice_d2"
                ~source:l2_r9_ctrl_halting_para_twice ~datum:d_in6
                ~head:int6 ~base3:(`Value int99) ~baseL40:(`Value int99);
         "l2_r9_ctrl_halting_para_twice_d3"
         >:: check_value "l2_r9_ctrl_halting_para_twice_d3"
                ~source:l2_r9_ctrl_halting_para_twice ~datum:d_in9
                ~head:int99 ~base3:(`Value int99) ~baseL40:(`Value int99);
         "l2_r9_ctrl_map_in_para"
         >:: check_value "l2_r9_ctrl_map_in_para"
                ~source:l2_r9_ctrl_map_in_para ~datum:d_map19_25
                ~head:int14 ~base3:(`Value int99) ~baseL40:(`Value int99);
         "l2_r9_ctrl_map_halt_body_d1"
         >:: check_value "l2_r9_ctrl_map_halt_body_d1"
                ~source:l2_r9_ctrl_map_halt_body ~datum:d_map19_25
                ~head:int9 ~base3:(`Value int99) ~baseL40:(`Value int99);
         "l2_r9_ctrl_map_halt_body_d2"
         >:: check_value "l2_r9_ctrl_map_halt_body_d2"
                ~source:l2_r9_ctrl_map_halt_body ~datum:d_map39_25
                ~head:int99 ~base3:(`Value int99) ~baseL40:(`Value int99);
         "l2_r9_ctrl_search_when_d1"
         >:: check_value "l2_r9_ctrl_search_when_d1"
                ~source:l2_r9_ctrl_search_when ~datum:d_in7 ~head:int7
                ~base3:(`Value int7) ~baseL40:(`Value int7);
         "l2_r9_ctrl_search_when_d2"
         >:: check_value "l2_r9_ctrl_search_when_d2"
                ~source:l2_r9_ctrl_search_when ~datum:d_in9 ~head:int99
                ~base3:(`Value int99) ~baseL40:(`Value int99);
         "l2_r9_ctrl_search_inline_d1"
         >:: check_value "l2_r9_ctrl_search_inline_d1"
                ~source:l2_r9_ctrl_search_inline ~datum:d_in7 ~head:int7
                ~base3:(`Value int7) ~baseL40:(`Value int7);
         "l2_r9_ctrl_search_inline_d2"
         >:: check_value "l2_r9_ctrl_search_inline_d2"
                ~source:l2_r9_ctrl_search_inline ~datum:d_in9 ~head:int99
                ~base3:(`Value int99) ~baseL40:(`Value int99);
         "l2_r9_ctrl_search_caller_reads_d1"
         >:: check_value "l2_r9_ctrl_search_caller_reads_d1"
                ~source:l2_r9_ctrl_search_caller_reads ~datum:d_in7
                ~head:int7 ~base3:(`Value int7) ~baseL40:(`Value int7);
         "l2_r9_ctrl_search_caller_reads_d2"
         >:: check_value "l2_r9_ctrl_search_caller_reads_d2"
                ~source:l2_r9_ctrl_search_caller_reads ~datum:d_in9
                ~head:int100 ~base3:(`Value int100)
                ~baseL40:(`Value int100);
         "l2_r9_ctrl_nested_completion"
         >:: check_value "l2_r9_ctrl_nested_completion"
                ~source:l2_r9_nested_halt_inner_exit ~datum:d_in100
                ~head:int99 ~base3:(`Value int99) ~baseL40:(`Value int99);
         "l2_r9_ctrl_mixed_completion"
         >:: check_value "l2_r9_ctrl_mixed_completion"
                ~source:l2_r9_mixed_exit_trailing_loop ~datum:d_in9
                ~head:int99 ~base3:(`Value int99) ~baseL40:(`Value int99);
         "l2_r9_ctrl_trailing_para_completion"
         >:: check_value "l2_r9_ctrl_trailing_para_completion"
                ~source:l2_r9_mixed_exit_trailing_para ~datum:d_in9
                ~head:int99 ~base3:(`Value int99) ~baseL40:(`Value int99);
         "l2_r9_ctrl_if_arm_skip"
         >:: check_value "l2_r9_ctrl_if_arm_skip"
                ~source:l2_r9_halt_join_if_arm_caller ~datum:d0 ~head:int99
                ~base3:(`Value int99) ~baseL40:(`Value int99);

         (* Lane 41 r10 B7/B8/B9 (REVIEW-R3): all-halting bodies, payload agreement, three-para converge. *)
         "l2_r10_x01_d_in1"
         >:: check_value "l2_r10_x01_d_in1" ~source:l2_r10_x01 ~datum:d_in1 ~head:int5 ~base3:`Compiled ~baseL40:`Compiled;
         "l2_r10_x01_d_in2"
         >:: check_value "l2_r10_x01_d_in2" ~source:l2_r10_x01 ~datum:d_in2 ~head:int6 ~base3:`Compiled ~baseL40:`Compiled;
         "l2_r10_x01b_d_in1"
         >:: check_value "l2_r10_x01b_d_in1" ~source:l2_r10_x01b ~datum:d_in1 ~head:int5 ~base3:`Compiled ~baseL40:`Compiled;
         "l2_r10_x01b_d_in2"
         >:: check_value "l2_r10_x01b_d_in2" ~source:l2_r10_x01b ~datum:d_in2 ~head:int6 ~base3:`Compiled ~baseL40:`Compiled;
         "l2_r10_x01c_d_in1"
         >:: check_value "l2_r10_x01c_d_in1" ~source:l2_r10_x01c ~datum:d_in1 ~head:int1 ~base3:`Compiled ~baseL40:`Compiled;
         "l2_r10_x01c_d_in2"
         >:: check_value "l2_r10_x01c_d_in2" ~source:l2_r10_x01c ~datum:d_in2 ~head:int77 ~base3:`Compiled ~baseL40:`Compiled;
         "l2_r10_x01d_d_in1"
         >:: check_value "l2_r10_x01d_d_in1" ~source:l2_r10_x01d ~datum:d_in1 ~head:int5 ~base3:`Compiled ~baseL40:`Compiled;
         "l2_r10_x01d_d_in2"
         >:: check_value "l2_r10_x01d_d_in2" ~source:l2_r10_x01d ~datum:d_in2 ~head:int6 ~base3:`Compiled ~baseL40:`Compiled;
         "l2_r10_x01e_d_in1"
         >:: check_value "l2_r10_x01e_d_in1" ~source:l2_r10_x01e ~datum:d_in1 ~head:unitv ~base3:`Compiled ~baseL40:`Compiled;
         "l2_r10_x01f_d_in1"
         >:: check_value "l2_r10_x01f_d_in1" ~source:l2_r10_x01f ~datum:d_in1 ~head:int11 ~base3:`Compiled ~baseL40:`Compiled;
         "l2_r10_x01f_d_in2"
         >:: check_value "l2_r10_x01f_d_in2" ~source:l2_r10_x01f ~datum:d_in2 ~head:int6 ~base3:`Compiled ~baseL40:`Compiled;
         "l2_r10_x01g_d_in1"
         >:: check_value "l2_r10_x01g_d_in1" ~source:l2_r10_x01g ~datum:d_in1 ~head:int11 ~base3:`Compiled ~baseL40:`Compiled;
         "l2_r10_x01g_d_in2"
         >:: check_value "l2_r10_x01g_d_in2" ~source:l2_r10_x01g ~datum:d_in2 ~head:int22 ~base3:`Compiled ~baseL40:`Compiled;
         "l2_r10_x01h_d_in1"
         >:: check_value "l2_r10_x01h_d_in1" ~source:l2_r10_x01h ~datum:d_in1 ~head:int5 ~base3:`Compiled ~baseL40:`Compiled;
         "l2_r10_x01h_d_in2"
         >:: check_value "l2_r10_x01h_d_in2" ~source:l2_r10_x01h ~datum:d_in2 ~head:int6 ~base3:`Compiled ~baseL40:`Compiled;
         "l2_r10_x01i_d_in1"
         >:: check_value "l2_r10_x01i_d_in1" ~source:l2_r10_x01i ~datum:d_in1 ~head:int1 ~base3:`Compiled ~baseL40:`Compiled;
         "l2_r10_x01i_d_in2"
         >:: check_value "l2_r10_x01i_d_in2" ~source:l2_r10_x01i ~datum:d_in2 ~head:int6 ~base3:`Compiled ~baseL40:`Compiled;
         "l2_r10_x01j_d_in1"
         >:: check_value "l2_r10_x01j_d_in1" ~source:l2_r10_x01j ~datum:d_in1 ~head:unitv ~base3:`Compiled ~baseL40:`Compiled;
         "l2_r10_x05b_goback_d_in1"
         >:: check_value "l2_r10_x05b_goback_d_in1" ~source:l2_r10_x05b_goback ~datum:d_in1 ~head:int7 ~base3:`Compiled ~baseL40:`Compiled;
         "l2_r10_x05b_goback_d_in2"
         >:: check_value "l2_r10_x05b_goback_d_in2" ~source:l2_r10_x05b_goback ~datum:d_in2 ~head:int7 ~base3:`Compiled ~baseL40:`Compiled;
         "l2_r10_x05b_accept_d_in1"
         >:: check_value "l2_r10_x05b_accept_d_in1" ~source:l2_r10_x05b_accept ~datum:d_in1 ~head:unitv ~base3:`Compiled ~baseL40:`Compiled;
         "l2_r10_x05b_accept_d_in2"
         >:: check_value "l2_r10_x05b_accept_d_in2" ~source:l2_r10_x05b_accept ~datum:d_in2 ~head:unitv ~base3:`Compiled ~baseL40:`Compiled;
         "l2_r10_x07f_d_in1"
         >:: check_value "l2_r10_x07f_d_in1" ~source:l2_r10_x07f ~datum:d_in1 ~head:int11 ~base3:`Compiled ~baseL40:`Compiled;
         "l2_r10_x07f_d_in2"
         >:: check_value "l2_r10_x07f_d_in2" ~source:l2_r10_x07f ~datum:d_in2 ~head:int11 ~base3:`Compiled ~baseL40:`Compiled;
         "l2_r10_r07_d_in1"
         >:: check_value "l2_r10_r07_d_in1" ~source:l2_r10_r07 ~datum:d_in1 ~head:int1 ~base3:`Compiled ~baseL40:`Compiled;
         "l2_r10_r07_d_in2"
         >:: check_value "l2_r10_r07_d_in2" ~source:l2_r10_r07 ~datum:d_in2 ~head:int6 ~base3:`Compiled ~baseL40:`Compiled;
         "l2_r10_x02c_d_in1"
         >:: check_value "l2_r10_x02c_d_in1" ~source:l2_r10_x02c ~datum:d_in1 ~head:int22 ~base3:`Compiled ~baseL40:`Compiled;
         "l2_r10_x02c_d_in2"
         >:: check_value "l2_r10_x02c_d_in2" ~source:l2_r10_x02c ~datum:d_in2 ~head:int33 ~base3:`Compiled ~baseL40:`Compiled;
         "l2_r10_x07_d_in1"
         >:: check_value "l2_r10_x07_d_in1" ~source:l2_r10_x07 ~datum:d_in1 ~head:int11 ~base3:`Compiled ~baseL40:`Compiled;
         "l2_r10_x07_d_in2"
         >:: check_value "l2_r10_x07_d_in2" ~source:l2_r10_x07 ~datum:d_in2 ~head:int11 ~base3:`Compiled ~baseL40:`Compiled;
         "l2_r10_x07c_d_in1"
         >:: check_value "l2_r10_x07c_d_in1" ~source:l2_r10_x07c ~datum:d_in1 ~head:int11 ~base3:`Compiled ~baseL40:`Compiled;
         "l2_r10_x07c_d_in2"
         >:: check_value "l2_r10_x07c_d_in2" ~source:l2_r10_x07c ~datum:d_in2 ~head:int11 ~base3:`Compiled ~baseL40:`Compiled;
         "l2_r10_x07h_d_in1"
         >:: check_value "l2_r10_x07h_d_in1" ~source:l2_r10_x07h ~datum:d_in1 ~head:int11 ~base3:`Compiled ~baseL40:`Compiled;
         "l2_r10_x07h_d_in2"
         >:: check_value "l2_r10_x07h_d_in2" ~source:l2_r10_x07h ~datum:d_in2 ~head:int11 ~base3:`Compiled ~baseL40:`Compiled;
         "l2_r10_x07k_d_in1"
         >:: check_value "l2_r10_x07k_d_in1" ~source:l2_r10_x07k ~datum:d_in1 ~head:int11 ~base3:`Compiled ~baseL40:`Compiled;
         "l2_r10_x07n_d_in1"
         >:: check_value "l2_r10_x07n_d_in1" ~source:l2_r10_x07n ~datum:d_in1 ~head:int11 ~base3:`Compiled ~baseL40:`Compiled;
         "l2_r10_x07n_d_in2"
         >:: check_value "l2_r10_x07n_d_in2" ~source:l2_r10_x07n ~datum:d_in2 ~head:int12 ~base3:`Compiled ~baseL40:`Compiled;
         "l2_r10_x07e_d_in1"
         >:: check_value "l2_r10_x07e_d_in1" ~source:l2_r10_x07e ~datum:d_in1 ~head:int11 ~base3:`Compiled ~baseL40:`Compiled;
         "l2_r10_x07e_d_in2"
         >:: check_value "l2_r10_x07e_d_in2" ~source:l2_r10_x07e ~datum:d_in2 ~head:int11 ~base3:`Compiled ~baseL40:`Compiled;
         "l2_r10_x07i4_d_in1"
         >:: check_value "l2_r10_x07i4_d_in1" ~source:l2_r10_x07i4 ~datum:d_in1 ~head:int10 ~base3:`Compiled ~baseL40:`Compiled;
         "l2_r10_x07i4_d_in2"
         >:: check_value "l2_r10_x07i4_d_in2" ~source:l2_r10_x07i4 ~datum:d_in2 ~head:int11 ~base3:`Compiled ~baseL40:`Compiled;
         "l2_r10_x07i_d_in1"
         >:: check_value "l2_r10_x07i_d_in1" ~source:l2_r10_x07i ~datum:d_in1 ~head:int11 ~base3:`Compiled ~baseL40:`Compiled;
         "l2_r10_x07i_d_in2"
         >:: check_value "l2_r10_x07i_d_in2" ~source:l2_r10_x07i ~datum:d_in2 ~head:int11 ~base3:`Compiled ~baseL40:`Compiled;
         "l2_r10_x07i6_d_in1"
         >:: check_value "l2_r10_x07i6_d_in1" ~source:l2_r10_x07i6 ~datum:d_in1 ~head:int10 ~base3:`Compiled ~baseL40:`Compiled;
         "l2_r10_x07i6_d_in2"
         >:: check_value "l2_r10_x07i6_d_in2" ~source:l2_r10_x07i6 ~datum:d_in2 ~head:int10 ~base3:`Compiled ~baseL40:`Compiled;
         "l2_r10_x07i7_d_in1"
         >:: check_value "l2_r10_x07i7_d_in1" ~source:l2_r10_x07i7 ~datum:d_in1 ~head:int11 ~base3:`Compiled ~baseL40:`Compiled;
         "l2_r10_x07i7_d_in2"
         >:: check_value "l2_r10_x07i7_d_in2" ~source:l2_r10_x07i7 ~datum:d_in2 ~head:int11 ~base3:`Compiled ~baseL40:`Compiled;
       ]

let () = run_test_tt_main suite

