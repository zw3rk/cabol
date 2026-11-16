(** Lane-42 continuation-sharing value regression suite.

    Lane 42 shares loop-exit continuations duplicated per exit by
    lane 41 (end-of-transform hash-cons sweep + codegen emit-once).
    Sharing must be value-identical: every cell below compiles a
    probe with HEAD and with the frozen lane-41 base (L41,
    [CABOL_CBL42_L41]) at -O 1 and default, evaluates both with the
    real [pluc] on PATH, and requires identical outcomes — full
    first-line equality of evaluated values, or identical refusal
    first lines — plus the pinned HEAD value. The L41 exe resolves
    via test/ref_exe.ml ($CABOL_CBL42_L41 override, else the `make
    reference-exes` cache), failing closed without either (same
    discipline as reg_CBL41_loop_boundaries).

    Cells: four lane-41 controller shapes (the [c42_gm_loop] cell is
    the at-push-time regression canary: the rejected W4 design
    yielded 2 here instead of 1), five multi-use-continuation
    probes (paragraph performed twice, sequential loops, multi-exit
    loop, nested loops with a shared tail, fat multi-exit tail), and
    one mechanism cell asserting the sweep fires (a shared group) on
    the multi-exit sweep probe ([c42_big_tail]: a two-exit loop plus
    one fat group MOVE, whose lowering duplicates field accessors on
    lane-44-joined as well as lane-41-spliced trees),
    two latency guards compiling the R4 e4 probe at -O 1 (60s) and
    default (120s), and two R7 artifact-gate pins ([c42_b14],
    [c42_b15]): the sweep fires at default, the value is pinned
    (234 / 4), HEAD matches L41 at both levels, and the default flat
    size does not exceed MAINX's bytes; plus R8 exact-size pins
    ([c42_b14_exact], [c42_b15_exact]: flat byte-equal to MAINX),
    two swept-path fallback cells ([c42_gate_fallback_refuse] with
    CABOL_DEBUG_SWEEP_FAIL=1 and [c42_gate_fallback_raise] with
    =raise: plain result kept with the per-path fallback decision),
    and a both-pipelines-fail cell ([c42_gate_both_fail]: forced
    swept failure changes nothing when the program is refused); plus
    an R9 direct-route text cell ([c42_b14_direct_text]: the kept
    [run]-route UPLC text equals the standalone plain text
    byte-for-byte at the pinned flat size). *)

open OUnit2

let head_exe = Sys.getenv_opt "CABOL_REVIEW_CLI"

(** L41 exe: the frozen lane-41 base compiler at the pinned commit,
    via test/ref_exe.ml ($CABOL_CBL42_L41 override, else the `make
    reference-exes` cache). *)
let l41_exe = Ref_exe.resolve Ref_exe.Cbl42_l41

let require_pluc () =
  if Sys.command "command -v pluc >/dev/null 2>&1" <> 0 then
    failwith
      "reg_CBL42_continuation_sharing requires pluc on PATH; refusing to pass \
       without value evidence"

let require_head () =
  match head_exe with
  | None ->
      failwith
        "reg_CBL42_continuation_sharing requires CABOL_REVIEW_CLI (HEAD exe)"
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

let int1 = "(program 1.1.0 (con integer 1))"
let int6 = "(program 1.1.0 (con integer 6))"
let int7 = "(program 1.1.0 (con integer 7))"
let int12 = "(program 1.1.0 (con integer 12))"
let int13 = "(program 1.1.0 (con integer 13))"
let int24 = "(program 1.1.0 (con integer 24))"
let int32 = "(program 1.1.0 (con integer 32))"
let int38 = "(program 1.1.0 (con integer 38))"
let int103 = "(program 1.1.0 (con integer 103))"
let int5 = "(program 1.1.0 (con integer 5))"
let int960 = "(program 1.1.0 (con integer 960))"
let int480 = "(program 1.1.0 (con integer 480))"
let int3360 = "(program 1.1.0 (con integer 3360))"
let int6000 = "(program 1.1.0 (con integer 6000))"
let int21000 = "(program 1.1.0 (con integer 21000))"
let int1680 = "(program 1.1.0 (con integer 1680))"
let int2520 = "(program 1.1.0 (con integer 2520))"
let int10500 = "(program 1.1.0 (con integer 10500))"
let int15750 = "(program 1.1.0 (con integer 15750))"
let int160500 = "(program 1.1.0 (con integer 160500))"
let int25680 = "(program 1.1.0 (con integer 25680))"
let int3000 = "(program 1.1.0 (con integer 3000))"
let int234 = "(program 1.1.0 (con integer 234))"
let int4 = "(program 1.1.0 (con integer 4))"
let divzero = "Evaluation error: Division by zero"

let dflag f = datum_arg (Printf.sprintf "Constr 0 [I %d]" f)
let dz f z = datum_arg (Printf.sprintf "Constr 0 [I %d, I %d]" f z)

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
    environment, so OUnit's environment check stays quiet). [timeout_s]
    optionally kills the child after that many seconds (the latency
    cell uses it so a regression fails instead of hanging the suite). *)
let compile_path ?(env_prefix = "") ?timeout_s exe path level =
  let out = path ^ ".uplc" in
  let cmd =
    Printf.sprintf "%s%s%s compile %s -o %s%s"
      (match timeout_s with
      | None -> ""
      | Some s -> Printf.sprintf "timeout -s KILL %d " s)
      env_prefix (Filename.quote exe)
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
  let uplc_path = Filename.temp_file "cbl42_eval_" ".uplc" in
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

(** Run one exe: write the source once per cell, compile at [level],
    evaluate on success. Returns [`Eval of line | `Refuse of
    normalised-line]. *)
let run_exe exe ~label source level datum =
  let path = Filename.temp_file ("cbl42_" ^ label) ".cabol" in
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

(** Lane-41 controller shapes (sources verbatim from
    reg_CBL41_loop_boundaries): the sharing must not move any read
    or write across an accumulator scope. *)
let c42_gm_loop =
  prog ~id:"C42-GM-LOOP"
    (group_prelude
   ^ {|MAIN-LOGIC.
       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 2 MOVE G TO H ADD 1 TO I END-PERFORM.
       GOBACK RETURNING M.
|})

let c42_nest_ij =
  prog ~id:"C42-NEST-IJ"
    (loop_prelude
   ^ {|MAIN-LOGIC.
       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 3 PERFORM VARYING J FROM 1 BY 1 UNTIL J > 4 ADD 1 TO N END-PERFORM END-PERFORM.
       GOBACK RETURNING N.
|})

let c42_para_loop =
  prog ~id:"C42-PARA-LOOP"
    (loop_prelude
   ^ {|MAIN-LOGIC.
       PERFORM DO-INC.
       GOBACK RETURNING N.
DO-INC.
       ADD 5 TO N.
       PERFORM VARYING J FROM 1 BY 1 UNTIL J > 2 ADD 1 TO N END-PERFORM.
|})

let c42_midpara =
  prog ~id:"C42-MIDPARA"
    (loop_prelude
   ^ {|MAIN-LOGIC.
       PERFORM P-MID.
       GOBACK RETURNING N.
P-MID.
       ADD 1 TO N.
       PERFORM VARYING J FROM 1 BY 1 UNTIL J > 2 ADD 1 TO N END-PERFORM.
       ADD 10 TO N.
|})

(** Multi-use-continuation probes: shapes whose loop-exit tails are
    shared by the lane-42 sweep. *)
let c42_twice_performed =
  prog ~id:"C42-TWICE"
    (loop_prelude
   ^ {|MAIN-LOGIC.
       PERFORM COUNT-UP.
       PERFORM COUNT-UP.
       GOBACK RETURNING N.
COUNT-UP.
       PERFORM VARYING J FROM 1 BY 1 UNTIL J > 3 ADD 1 TO N END-PERFORM.
|})

let c42_two_loops =
  prog ~id:"C42-TWOLOOPS"
    (loop_prelude
   ^ {|MAIN-LOGIC.
       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 2 ADD 1 TO N END-PERFORM.
       PERFORM VARYING J FROM 1 BY 1 UNTIL J > 3 ADD 10 TO N END-PERFORM.
       GOBACK RETURNING N.
|})

let c42_three_exits =
  prog ~id:"C42-THREEEXITS"
    (loop_prelude
   ^ {|MAIN-LOGIC.
       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 4 IF I = 2 ADD 100 TO N ELSE ADD 1 TO N END-IF END-PERFORM.
       GOBACK RETURNING N.
|})

let c42_nested_shared =
  prog ~id:"C42-NESTEDSHARED"
    (loop_prelude
   ^ {|MAIN-LOGIC.
       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 2 PERFORM VARYING J FROM 1 BY 1 UNTIL J > 2 ADD 1 TO N END-PERFORM ADD 10 TO N END-PERFORM.
       GOBACK RETURNING N.
|})

(** Fat-tail multi-exit probe (value cell): two EXIT PERFORMs plus
    the UNTIL exit share one ~50-node tail. Below the R2 floor the
    sweep leaves it alone (lane-41-identical bytes); the value is
    pinned. *)
let c42_fat_tail =
  prog ~id:"C42-FATTAIL"
    (loop_prelude
   ^ {|MAIN-LOGIC.
       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 10 IF I = 3 EXIT PERFORM ELSE IF I = 7 EXIT PERFORM ELSE ADD 1 TO N END-IF END-IF END-PERFORM.
       ADD 1 TO N.
       ADD 2 TO N.
       ADD 3 TO N.
       ADD 4 TO N.
       ADD 5 TO N.
       ADD 6 TO N.
       ADD 7 TO N.
       ADD 8 TO N.
       GOBACK RETURNING N.
|})

(** Value cell: HEAD evaluates to [head] (prefix) and its outcome
    is identical to L41's at both levels — full first-line equality,
    so any sharing perturbation (moved read/write, dropped exit,
    freshening drift) fails. *)
let check_equal name ~source ~datum ~head _ =
  require_pluc ();
  let head_exe = require_head () in
  List.iter
    (fun (level, lname) ->
      let tag = name ^ "-" ^ lname in
      let h = run_exe head_exe ~label:(name ^ "-h") source level datum in
      (match h with
      | `Eval line ->
          assert_bool
            (Printf.sprintf "%s: HEAD value %S lacks prefix %S" tag line head)
            (starts_with line ~prefix:head)
      | `Refuse line ->
          assert_failure
            (Printf.sprintf "%s: HEAD refused (%s), want value %S" tag line
               head));
      let b = run_exe l41_exe ~label:(name ^ "-bL") source level datum in
          let show = function
            | `Eval line -> "eval:" ^ line
            | `Refuse line -> "refuse:" ^ line
          in
          assert_equal ~msg:(Printf.sprintf "%s: HEAD %S <> L41 %S" tag (show h) (show b)) (show h) (show b))
    levels

(** Multi-exit sweep probe for the mechanism cell (lane-44 merge
    r10): multi-exit loop plus one fat group MOVE. The lane-42 R2
    600-ADD tail no longer duplicates on lane-44 trees — exit joins
    place the post-loop tail once (the merged artifact is smaller
    than main's swept one, values equal) — so the sweep has no group
    there. The group-MOVE lowering still duplicates field accessors
    on both trees, so the sweep fires (a shared group) on the merged
    tree and on main. Compile-only; the probe evaluates to 234 on
    both trees (checked by hand, not pinned here). *)
let c42_big_tail =
  prog ~id:"C42-BIGTAIL"
    {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 G1.
   05 A PIC 9(2) VALUE 7.
   05 B PIC 9(4) VALUE 1234.
01 G2.
   05 C PIC 9(3) VALUE 0.
   05 D PIC 9(3) VALUE 0.
01 I PIC 9(4) VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 INPUT-DATA.
15 UNUSED PIC 9.
PROCEDURE DIVISION.
MAIN-LOGIC.
       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 10 IF I = 3 EXIT PERFORM ELSE IF I = 7 EXIT PERFORM ELSE ADD 1 TO C END-IF END-IF END-PERFORM.
       MOVE G1 TO G2.
       GOBACK RETURNING D.
|}

(** EVALUATE-FLAG prelude (lane 42 R3, review B1/N1): mirrors the
    probe-A generator (WS I VALUE 7, FLAG in INPUT-DATA). *)
let flag_prelude =
  {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 N PIC 9(8) VALUE 0.
01 S PIC 9(8) VALUE 0.
01 I PIC 9(4) VALUE 7.
01 J PIC 9(4) VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 INPUT-DATA.
15 FLAG PIC 9.
PROCEDURE DIVISION.
|}

(** EVALUATE-FLAG prelude with a zero divisor field (lane 42 R3,
    review N1 / probe B): the shared body ends in a divide by Z. *)
let flagz_prelude =
  {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 N PIC 9(8) VALUE 0.
01 S PIC 9(8) VALUE 0.
01 I PIC 9(4) VALUE 7.
01 J PIC 9(4) VALUE 0.
01 Q PIC 9(8) VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 INPUT-DATA.
15 FLAG PIC 9.
15 Z PIC 9.
PROCEDURE DIVISION.
|}

let n_adds n stmt =
  let buf = Buffer.create (n * 24) in
  for _ = 1 to n do
    Buffer.add_string buf stmt
  done;
  Buffer.contents buf

(** Review-B1 three-loop EVALUATE shape (lane 42 R3): WHEN 1 / WHEN 2
    loop over J reading the free WS item I, WHEN OTHER loops over I
    itself. [n] ADDs per loop body (probe A: 80 at -O 1, 500 at
    default). *)
let c42_b1 n =
  let body = n_adds n "           ADD I TO N\n" in
  prog ~id:"C42-B1"
    (flag_prelude
   ^ {|MAIN-LOGIC.
       EVALUATE FLAG
           WHEN 1
       PERFORM VARYING J FROM 1 BY 1 UNTIL J > 3
|}
   ^ body
   ^ {|       END-PERFORM
           WHEN 2
       PERFORM VARYING J FROM 1 BY 1 UNTIL J > 3
|}
   ^ body
   ^ {|       END-PERFORM
           WHEN OTHER
       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 3
|}
   ^ body
   ^ {|       END-PERFORM
       END-EVALUATE.
       GOBACK RETURNING N.
|})

(** Two loops with textually identical bodies reading different WS
    versions (lane 42 R3): both bind J and read free I, but the WHEN
    1 branch bumps I to 100+7 before its loop, so the two loop
    subterms are alpha-equal with the same EVALUATE-join rest while
    reading I at different values — the shared continuation must
    carry I as a parameter. [n] ADDs per body (80 at -O 1, 500 above
    the default floor). Sequential loops cannot share (different
    rests), so both sit under one EVALUATE. *)
let c42_two_versions n =
  let body = n_adds n "           ADD I TO N\n" in
  prog ~id:"C42-TWOVERSIONS"
    (flag_prelude
   ^ {|MAIN-LOGIC.
       EVALUATE FLAG
           WHEN 1
       ADD 100 TO I
       PERFORM VARYING J FROM 1 BY 1 UNTIL J > 3
|}
   ^ body
   ^ {|       END-PERFORM
           WHEN 2
       PERFORM VARYING J FROM 1 BY 1 UNTIL J > 3
|}
   ^ body
   ^ {|       END-PERFORM
           WHEN OTHER
           ADD 5 TO N
       END-EVALUATE.
       GOBACK RETURNING N.
|})

(** Same rest after a loop in a paragraph PERFORMed twice (lane 42
    R3): COUNT-UP holds one EVALUATE statement with three loop
    branches (the B1 shape) and is PERFORMed twice sequentially.
    Each inlined copy keeps the B1 within-copy sharing (the two
    J loops are non-nested alternatives under the same join), so
    the sweep fires in both copies while the paragraph threading
    is exercised twice. (A single EVALUATE statement is never
    chunk-split, so the branches survive as one shareable unit;
    sequential copies would nest and not share, and a paragraph
    PERFORMed inside an EVALUATE branch returns unit on both
    compilers — pre-existing, out of scope.) [n] ADDs per loop
    body (80 at -O 1, 500 above the default floor). *)
let c42_para_tail n =
  let body = n_adds n "           ADD I TO N\n" in
  prog ~id:"C42-PARATAIL"
    (flag_prelude
   ^ {|MAIN-LOGIC.
       PERFORM COUNT-UP.
       PERFORM COUNT-UP.
       GOBACK RETURNING N.
COUNT-UP.
       EVALUATE FLAG
           WHEN 1
       PERFORM VARYING J FROM 1 BY 1 UNTIL J > 3
|}
   ^ body
   ^ {|       END-PERFORM
           WHEN 2
       PERFORM VARYING J FROM 1 BY 1 UNTIL J > 3
|}
   ^ body
   ^ {|       END-PERFORM
           WHEN OTHER
       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 3
|}
   ^ body
   ^ {|       END-PERFORM
       END-EVALUATE.
|})

(** Probe-B failing-builtin shape (lane 42 R3): two J loops whose
    bodies end in [COMPUTE Q = N / Z]; WHEN OTHER runs no loop.
    [n] ADDs per body (80 at -O 1, 500 above the default floor). *)
let c42_divz n =
  let body = n_adds n "           ADD I TO N\n" in
  prog ~id:"C42-DIVZ"
    (flagz_prelude
   ^ {|MAIN-LOGIC.
       EVALUATE FLAG
           WHEN 1
       PERFORM VARYING J FROM 1 BY 1 UNTIL J > 3
|}
   ^ body
   ^ {|           COMPUTE Q = N / Z
       END-PERFORM
           WHEN 2
       PERFORM VARYING J FROM 1 BY 1 UNTIL J > 3
|}
   ^ body
   ^ {|           COMPUTE Q = N / Z
       END-PERFORM
           WHEN OTHER
           ADD 5 TO N
       END-EVALUATE.
       ADD Q TO N.
       GOBACK RETURNING N.
|})

(** R4 latency probe shape (mirrors the review-R2 gen4 e4 probe): two
    nested loops whose bodies read I and S, placed alpha-equal under
    WHEN 1 / WHEN 2 with a swapped-binder WHEN OTHER near-miss. At
    -O 1 the tree sits far above the sub-O3 depth cap (depth 1136 vs
    cap 427 for n=250), so before R4 every trial ran with a zero
    budget (~58s wall); the R4 budget skip makes the sweep a no-op
    (~4s wall). [n] double-ADDs per loop body. *)
let c42_e4 n =
  let one =
    let buf = Buffer.create (n * 64) in
    for _ = 1 to n do
      Buffer.add_string buf
        "               ADD I TO N\n               ADD J TO S\n"
    done;
    Buffer.contents buf
  in
  let loop outer lo hi inner =
    Printf.sprintf "       PERFORM VARYING %s FROM %d BY 1 UNTIL %s > %d\n%s       END-PERFORM\n" outer lo outer hi inner
  in
  let a = loop "I" 1 2 (loop "J" 10 11 one) in
  let o = loop "J" 1 2 (loop "I" 10 11 one) in
  prog ~id:"C42-E4"
    (flag_prelude
   ^ {|MAIN-LOGIC.
       EVALUATE FLAG
           WHEN 1
|}
   ^ a
   ^ {|           WHEN 2
|}
   ^ a
   ^ {|           WHEN OTHER
|}
   ^ o
   ^ {|       END-EVALUATE.
       COMPUTE N = N * 1000000 + S.
       GOBACK RETURNING N.
|})

(** Compile-time latency guard (lane 42 R4): compiles [c42_e4 250] at
    -O 1 under a 60s kill bound and asserts the wall clock stays below
    it. A latency guard, not a value assertion (no pluc, no L41): it
    fails only if compilation stops being fast. *)
let c42_e4_latency_bound_s = 60

let check_e4_latency _ =
  let head_exe = require_head () in
  let path = Filename.temp_file "cbl42_e4_" ".cabol" in
  Fun.protect
    ~finally:(fun () -> (try Sys.remove path with Sys_error _ -> ()))
    (fun () ->
      let oc = open_out_bin path in
      Fun.protect
        ~finally:(fun () -> close_out_noerr oc)
        (fun () -> output_string oc (c42_e4 250));
      let t0 = Unix.gettimeofday () in
      let rc, out, _ =
        compile_path ~timeout_s:c42_e4_latency_bound_s head_exe path `O1
      in
      let dt = Unix.gettimeofday () -. t0 in
      assert_equal ~msg:("e4_250 -O 1 must compile; log: " ^ first_line out) 0
        rc;
      assert_bool
        (Printf.sprintf "e4_250 -O 1 took %.1fs, bound %ds" dt
           c42_e4_latency_bound_s)
        (dt < float_of_int c42_e4_latency_bound_s))

(** Compile-time latency guard, default level (lane 42 R5): compiles
    [c42_e4 250] at default level under a generous kill bound and
    asserts the wall clock stays below it. Uniform loop code at
    default is the lane-42 R5 regression class (repeated full-pattern
    alpha tests in the fused walk); the -O 1 cell above does not cover
    it. A latency guard, not a value assertion (no pluc, no L41): it
    fails only if compilation stops being fast. Bound: 120s
    (measured 5-8s for HEAD on a loaded host in R5 Q1/Q3, 11-14s for
    L42R3; same ~15x headroom philosophy as the -O 1 cell). *)
let c42_e4_latency_default_bound_s = 120

let check_e4_latency_default _ =
  let head_exe = require_head () in
  let path = Filename.temp_file "cbl42_e4d_" ".cabol" in
  Fun.protect
    ~finally:(fun () -> (try Sys.remove path with Sys_error _ -> ()))
    (fun () ->
      let oc = open_out_bin path in
      Fun.protect
        ~finally:(fun () -> close_out_noerr oc)
        (fun () -> output_string oc (c42_e4 250));
      let t0 = Unix.gettimeofday () in
      let rc, out, _ =
        compile_path ~timeout_s:c42_e4_latency_default_bound_s head_exe
          path `Default
      in
      let dt = Unix.gettimeofday () -. t0 in
      assert_equal ~msg:("e4_250 default must compile; log: " ^ first_line out)
        0 rc;
      assert_bool
        (Printf.sprintf "e4_250 default took %.1fs, bound %ds" dt
           c42_e4_latency_default_bound_s)
        (dt < float_of_int c42_e4_latency_default_bound_s))

let contains_sub s ~sub =
  let ls = String.length s and lsub = String.length sub in
  if lsub = 0 then true
  else (
    let rec go i =
      if i + lsub > ls then false
      else if String.sub s i lsub = sub then true
      else go (i + 1)
    in
    go 0)

(** R7 gate-pin probes (lane 42 R6 finding, loop-exit group MOVEs):
    the CPS sweep pre-empts the UPLC O3 factor pass on these shapes,
    so without the artifact gate the default artifact grows ~8.7x
    (b14) and ~6.8x (b15) versus lane 41 with identical values. b14
    truncates B=1234 into D PIC 9(3), yielding 234; b15 threads B
    through G2 and back with a leaf overwrite, yielding 4. Sources
    mirror the review probes
    (loops-probes/r4/r1battery/b/b14-numeric-big-value.cabol and
    r1battery/b2/b15-dest-leaf-then-read-group-src.cabol) with only
    the CONTRACT-ID changed (the name does not reach the artifact). *)
let c42_b14 =
  prog ~id:"C42-B14"
    {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 G1.
   05 A PIC 9(2) VALUE 7.
   05 B PIC 9(4) VALUE 1234.
01 G2.
   05 C PIC 9(3) VALUE 0.
   05 D PIC 9(3) VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 INPUT-DATA.
15 INPUT-N PIC 9(5).
PROCEDURE DIVISION.
MAIN-LOGIC.
       MOVE G1 TO G2.
       GOBACK RETURNING D.
|}

let c42_b15 =
  prog ~id:"C42-B15"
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
MAIN-LOGIC.
       MOVE G1 TO G2.
       MOVE 4 TO D.
       MOVE G2 TO G1.
       GOBACK RETURNING B.
|}

(** Flat size in bytes of an in-memory UPLC text via the real [pluc]
    flat encoding (the same measure the R7 survey pins). *)
let flat_size_of_uplc uplc_text =
  let path = Filename.temp_file "cbl42_flat_" ".uplc" in
  Fun.protect
    ~finally:(fun () -> (try Sys.remove path with Sys_error _ -> ()))
    (fun () ->
      let oc = open_out_bin path in
      Fun.protect
        ~finally:(fun () -> close_out_noerr oc)
        (fun () -> output_string oc uplc_text);
      let cmd =
        Printf.sprintf "pluc --echo --output-format flat %s 2>/dev/null | wc -c"
          (Filename.quote path)
      in
      let ic = Unix.open_process_in cmd in
      let buf = Buffer.create 16 in
      (try
         while true do
           Buffer.add_string buf (input_line ic);
         done
       with End_of_file -> ());
      let status = Unix.close_process_in ic in
      (match status with
      | Unix.WEXITED 0 -> ()
      | _ -> assert_failure "pluc flat encoding failed");
      int_of_string (String.trim (Buffer.contents buf)))

(** Gate-pin cell (lane 42 R7): the sweep must fire (a
    [cont-stats sweep occ=] line in the child compile (only at
    cases carrying [fires=true]), so the cell exercises the gate
    rather than a sweep-free shape. HEAD's evaluated value must have
    prefix [head] and match L41, and at levels carrying [max_flat]
    HEAD's flat size must not exceed it (MAINX's flat bytes for the
    same source). [cases] lists (level, level-name, datum,
    pinned-head, flat pin or None, assert-firing). *)
let check_gate_cell name ~source ~cases _ =
  require_pluc ();
  let head_exe = require_head () in
  List.iter
    (fun (level, lname, datum, head, max_flat, fires) ->
      let tag = name ^ "-" ^ lname in
      let path = Filename.temp_file ("cbl42_" ^ name) ".cabol" in
      Fun.protect
        ~finally:(fun () -> (try Sys.remove path with Sys_error _ -> ()))
        (fun () ->
          let oc = open_out_bin path in
          Fun.protect
            ~finally:(fun () -> close_out_noerr oc)
            (fun () -> output_string oc source);
          let rc, out, uplc =
            compile_path ~env_prefix:"CABOL_DEBUG_CONT_STATS=1 " head_exe
              path level
          in
          assert_equal ~msg:(tag ^ ": HEAD must compile") 0 rc;
          if fires then
            assert_bool
              (tag ^ ": sweep must fire (>= 1 share); log: " ^ first_line out)
              (contains_sub out ~sub:"cont-stats sweep occ=");
          let hline =
            match uplc with
            | Some u ->
                (match max_flat with
                | None -> ()
                | Some pin ->
                    let flat = flat_size_of_uplc u in
                    assert_bool
                      (Printf.sprintf "%s: HEAD flat %d exceeds pin %d" tag
                         flat pin)
                      (flat <= pin));
                let _, eout = eval_uplc u datum in
                `Eval (first_line eout)
            | None ->
                `Refuse (replace_all (first_line out) ~sub:path ~rep:"SRC")
          in
          let show = function
            | `Eval line -> "eval:" ^ line
            | `Refuse line -> "refuse:" ^ line
          in
          (match hline with
          | `Eval line ->
              assert_bool
                (Printf.sprintf "%s: HEAD value %S lacks prefix %S" tag line
                   head)
                (starts_with line ~prefix:head)
          | `Refuse line ->
              assert_failure
                (Printf.sprintf "%s: HEAD refused (%s), want value %S" tag line
                   head));
          (let b = run_exe l41_exe ~label:(name ^ "-bL") source level datum in
              let show_b = function
                | `Eval line -> "eval:" ^ line
                | `Refuse line -> "refuse:" ^ line
              in
              assert_equal
                ~msg:(Printf.sprintf "%s: HEAD %S <> L41 %S" tag (show hline)
                        (show_b b))
                (show hline) (show_b b))))
    cases

(** Exact-size cell (lane 42 R8): the kept default artifact must be
    byte-identical in flat size to the pinned MAINX size (not merely
    bounded by it): the gate keeps the swept variant only when its
    exact encoding is strictly smaller, else the plain variant, which
    is MAINX's bytes. Value and L41 equality as in [check_gate_cell].
    [cases] lists (level-name, datum, pinned-head, exact flat bytes,
    assert-firing). *)
let check_exact_cell name ~source ~cases _ =
  require_pluc ();
  let head_exe = require_head () in
  List.iter
    (fun (lname, datum, head, exact_flat, fires) ->
      let tag = name ^ "-" ^ lname in
      let path = Filename.temp_file ("cbl42_" ^ name) ".cabol" in
      Fun.protect
        ~finally:(fun () -> (try Sys.remove path with Sys_error _ -> ()))
        (fun () ->
          let oc = open_out_bin path in
          Fun.protect
            ~finally:(fun () -> close_out_noerr oc)
            (fun () -> output_string oc source);
          let level = `Default in
          let rc, out, uplc =
            compile_path ~env_prefix:"CABOL_DEBUG_CONT_STATS=1 " head_exe
              path level
          in
          assert_equal ~msg:(tag ^ ": HEAD must compile") 0 rc;
          if fires then
            assert_bool
              (tag ^ ": sweep must fire (>= 1 share); log: " ^ first_line out)
              (contains_sub out ~sub:"cont-stats sweep occ=");
          let u =
            match uplc with
            | Some u -> u
            | None ->
                assert_failure
                  (tag ^ ": HEAD refused ("
                  ^ replace_all (first_line out) ~sub:path ~rep:"SRC"
                  ^ "), want value " ^ head)
          in
          let flat = flat_size_of_uplc u in
          assert_equal
            ~msg:(Printf.sprintf "%s: HEAD flat %d <> exact pin %d" tag flat
                    exact_flat)
            exact_flat flat;
          (match contains_sub out ~sub:"cont-stats gate decision=" with
          | true -> ()
          | false ->
              assert_failure
                (tag ^ ": no gate decision logged; log: " ^ first_line out));
          let _, eout = eval_uplc u datum in
          let line = first_line eout in
          assert_bool
            (Printf.sprintf "%s: HEAD value %S lacks prefix %S" tag line head)
            (starts_with line ~prefix:head);
          (let b = run_exe l41_exe ~label:(name ^ "-bL") source level datum in
              let show_b = function
                | `Eval line -> "eval:" ^ line
                | `Refuse line -> "refuse:" ^ line
              in
              assert_equal
                ~msg:(Printf.sprintf "%s: HEAD eval <> L41 %S" tag (show_b b))
                (show_b b) ("eval:" ^ line))))
    cases

(** Fallback cell (lane 42 R8 S3): with the swept pipeline forced to
    fail ([CABOL_DEBUG_SWEEP_FAIL=1] refuses, [=raise] raises), the
    result must still be the plain pipeline's: rc 0, the pinned value,
    the exact plain flat size, and the per-path gate decision
    ([plain(swept-failed)] for a refusal, [plain(swept-raised)] for an
    exception). [mode] is the hook setting. *)
let check_fallback_cell name ~source ~mode ~head ~exact_flat _ =
  require_pluc ();
  let head_exe = require_head () in
  let path = Filename.temp_file ("cbl42_" ^ name) ".cabol" in
  Fun.protect
    ~finally:(fun () -> (try Sys.remove path with Sys_error _ -> ()))
    (fun () ->
      let oc = open_out_bin path in
      Fun.protect
        ~finally:(fun () -> close_out_noerr oc)
        (fun () -> output_string oc source);
      let env =
        Printf.sprintf "CABOL_DEBUG_SWEEP_FAIL=%s CABOL_DEBUG_CONT_STATS=1 "
          mode
      in
      let rc, out, uplc =
        compile_path ~env_prefix:env head_exe path `Default
      in
      assert_equal
        ~msg:(name ^ ": forced swept failure must still compile; log: " ^ out)
        0 rc;
      let want_decision =
        if mode = "raise" then "decision=plain(swept-raised)"
        else "decision=plain(swept-failed)"
      in
      assert_bool
        (name ^ ": gate must log " ^ want_decision ^ "; log: "
       ^ first_line out)
        (contains_sub out ~sub:want_decision);
      let u =
        match uplc with
        | Some u -> u
        | None ->
            assert_failure
              (name ^ ": fallback refused (" ^ first_line out ^ ")")
      in
      let flat = flat_size_of_uplc u in
      assert_equal
        ~msg:(Printf.sprintf "%s: fallback flat %d <> plain pin %d" name flat
                exact_flat)
        exact_flat flat;
      let _, eout = eval_uplc u d0 in
      let line = first_line eout in
      assert_bool
        (Printf.sprintf "%s: fallback value %S lacks prefix %S" name line head)
        (starts_with line ~prefix:head))

(** Both-fail cell (lane 42 R8 S3): on a program both pipelines refuse
    (garbage source: parse error before the backend), forcing the
    swept path to fail must not change the outcome: the SWEEP_FAIL run
    and the plain (NO_SWEEP) run must agree on rc (nonzero) and the
    normalised first line. *)
let check_both_fail_cell name ~source _ =
  let head_exe = require_head () in
  let path = Filename.temp_file ("cbl42_" ^ name) ".cabol" in
  Fun.protect
    ~finally:(fun () -> (try Sys.remove path with Sys_error _ -> ()))
    (fun () ->
      let oc = open_out_bin path in
      Fun.protect
        ~finally:(fun () -> close_out_noerr oc)
        (fun () -> output_string oc source);
      let rc_f, out_f, _ =
        compile_path ~env_prefix:"CABOL_DEBUG_SWEEP_FAIL=1 " head_exe path
          `Default
      in
      let rc_p, out_p, _ =
        compile_path ~env_prefix:"CABOL_DEBUG_NO_SWEEP=1 " head_exe path
          `Default
      in
      assert_bool (name ^ ": invalid program must fail") (rc_f <> 0);
      assert_equal
        ~msg:(name ^ ": forced-fail rc <> plain rc") rc_p rc_f;
      assert_equal
        ~msg:(name ^ ": forced-fail output <> plain output")
        (replace_all (first_line out_p) ~sub:path ~rep:"SRC")
        (replace_all (first_line out_f) ~sub:path ~rep:"SRC"))

(** Direct-route text cell (lane 42 R9 G2): on the [run] route the
    kept default artifact's UPLC text must equal a standalone plain
    compile's text ([CABOL_DEBUG_NO_SWEEP=1]) byte-for-byte, at the
    pinned flat size. Captures the UPLC handed to pluc through a PATH
    wrapper (the R3 review-probe technique); [pluc --echo] evaluates
    nothing, so no datum is needed. *)
let check_direct_text_cell name ~source ~exact_flat _ =
  require_pluc ();
  let head_exe = require_head () in
  let read_file path =
    let ic = open_in_bin path in
    Fun.protect
      ~finally:(fun () -> close_in_noerr ic)
      (fun () ->
        let n = in_channel_length ic in
        let b = Bytes.create n in
        really_input ic b 0 n;
        Bytes.to_string b)
  in
  let real_pluc =
    let ic = Unix.open_process_in "command -v pluc" in
    Fun.protect
      ~finally:(fun () -> ignore (Unix.close_process_in ic))
      (fun () -> String.trim (input_line ic))
  in
  let wrapdir_base = Filename.temp_file ("cbl42_" ^ name) "" in
  (try Sys.remove wrapdir_base with Sys_error _ -> ());
  Unix.mkdir wrapdir_base 0o700;
  let wrapper = Filename.concat wrapdir_base "pluc" in
  let oc = open_out_bin wrapper in
  Fun.protect
    ~finally:(fun () -> close_out_noerr oc)
    (fun () ->
      Printf.fprintf oc
        "#!/bin/sh\n\
         for a in \"$@\"; do\n\
         case \"$a\" in *.uplc) if [ -f \"$a\" ]; then cp \"$a\" \
         \"$CAPTURE_PATH\"; break; fi;; esac\ndone\nexec %s \"$@\"\n"
        real_pluc);
  Unix.chmod wrapper 0o700;
  let path = Filename.temp_file ("cbl42_" ^ name) ".cabol" in
  let cap_gated = Filename.temp_file ("cbl42_" ^ name) ".uplc" in
  let cap_plain = Filename.temp_file ("cbl42_" ^ name) ".uplc" in
  Fun.protect
    ~finally:(fun () ->
      List.iter
        (fun p -> (try Sys.remove p with Sys_error _ -> ()))
        [ path; cap_gated; cap_plain; wrapper ];
      (try Unix.rmdir wrapdir_base with Unix.Unix_error _ -> ()))
    (fun () ->
      let oc = open_out_bin path in
      Fun.protect
        ~finally:(fun () -> close_out_noerr oc)
        (fun () -> output_string oc source);
      let run_capture ~env_prefix cap =
        let cmd =
          Printf.sprintf "CAPTURE_PATH=%s PATH=%s:$PATH %s%s run %s -- --echo"
            (Filename.quote cap) (Filename.quote wrapdir_base) env_prefix
            (Filename.quote head_exe) (Filename.quote path)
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
        (rc, Buffer.contents buf)
      in
      let rc_g, out_g = run_capture ~env_prefix:"" cap_gated in
      assert_equal ~msg:(name ^ ": gated run must succeed; log: " ^ out_g) 0
        rc_g;
      let rc_p, out_p =
        run_capture ~env_prefix:"CABOL_DEBUG_NO_SWEEP=1 " cap_plain
      in
      assert_equal ~msg:(name ^ ": plain run must succeed; log: " ^ out_p) 0
        rc_p;
      let gated = read_file cap_gated in
      let plain = read_file cap_plain in
      assert_equal
        ~msg:
          (Printf.sprintf "%s: gated run text (%d bytes) <> standalone plain \
                           text (%d bytes)"
             name (String.length gated) (String.length plain))
        plain gated;
      let flat = flat_size_of_uplc gated in
      assert_equal
        ~msg:(Printf.sprintf "%s: gated flat %d <> pin %d" name flat exact_flat)
        exact_flat flat)

(** Firing value cell (lane 42 R3, review N1): the sweep must fire
    (>= 1 [cont-stats sweep occ=] line via the default-off stats
    hook in the child compile) AND HEAD/L41 outcomes must be
    identical with the pinned HEAD first line. [cases] lists
    (level, datum, pinned-head) so one shape covers its levels and
    every datum. *)
let check_firing_equal name ~source ~cases _ =
  require_pluc ();
  let head_exe = require_head () in
  List.iter
    (fun (level, lname, datum, head) ->
      let tag = name ^ "-" ^ lname in
      let path = Filename.temp_file ("cbl42_" ^ name) ".cabol" in
      Fun.protect
        ~finally:(fun () -> (try Sys.remove path with Sys_error _ -> ()))
        (fun () ->
          let oc = open_out_bin path in
          Fun.protect
            ~finally:(fun () -> close_out_noerr oc)
            (fun () -> output_string oc source);
          let rc, out, uplc =
            compile_path ~env_prefix:"CABOL_DEBUG_CONT_STATS=1 " head_exe
              path level
          in
          assert_equal ~msg:(tag ^ ": HEAD must compile") 0 rc;
          assert_bool
            (tag ^ ": sweep must fire (>= 1 share); log: " ^ first_line out)
            (contains_sub out ~sub:"cont-stats sweep occ=");
          let hline =
            match uplc with
            | Some u ->
                let _, eout = eval_uplc u datum in
                `Eval (first_line eout)
            | None -> `Refuse (replace_all (first_line out) ~sub:path ~rep:"SRC")
          in
          let show = function
            | `Eval line -> "eval:" ^ line
            | `Refuse line -> "refuse:" ^ line
          in
          (match hline with
          | `Eval line ->
              assert_bool
                (Printf.sprintf "%s: HEAD value %S lacks prefix %S" tag line head)
                (starts_with line ~prefix:head)
          | `Refuse line ->
              assert_failure
                (Printf.sprintf "%s: HEAD refused (%s), want value %S" tag line
                   head));
          (let b = run_exe l41_exe ~label:(name ^ "-bL") source level datum in
              let show_b = function
                | `Eval line -> "eval:" ^ line
                | `Refuse line -> "refuse:" ^ line
              in
              assert_equal
                ~msg:(Printf.sprintf "%s: HEAD %S <> L41 %S" tag (show hline)
                        (show_b b))
                (show hline) (show_b b))))
    cases

(** Mechanism cell: the sweep shares a repeated continuation on the
    multi-exit sweep probe (compile-only, default level, default-off
    stats flag in the child process only). *)
let check_sweep_fires _ =
  let head_exe = require_head () in
  let path = Filename.temp_file "cbl42_sweep_" ".cabol" in
  Fun.protect
    ~finally:(fun () -> (try Sys.remove path with Sys_error _ -> ()))
    (fun () ->
      let oc = open_out_bin path in
      Fun.protect
        ~finally:(fun () -> close_out_noerr oc)
        (fun () -> output_string oc c42_big_tail);
      let rc, out, _ =
        compile_path ~env_prefix:"CABOL_DEBUG_CONT_STATS=1 " head_exe path
          `Default
      in
      assert_equal ~msg:"sweep probe must compile" 0 rc;
      assert_bool
        "sweep shares no continuation on the multi-use probe"
        (let ls = String.length out and lsub = String.length "cont-stats sweep occ=" in
         let rec go i =
           if i + lsub > ls then false
           else if String.sub out i lsub = "cont-stats sweep occ=" then true
           else go (i + 1)
         in
         go 0))

let suite =
  "cbl42-continuation-sharing"
  >::: [
         "c42_gm_loop" >:: check_equal "c42_gm_loop" ~source:c42_gm_loop
           ~datum:d0 ~head:int1;
         "c42_nest_ij" >:: check_equal "c42_nest_ij" ~source:c42_nest_ij
           ~datum:d0 ~head:int12;
         "c42_para_loop" >:: check_equal "c42_para_loop" ~source:c42_para_loop
           ~datum:d0 ~head:int7;
         "c42_midpara" >:: check_equal "c42_midpara" ~source:c42_midpara
           ~datum:d0 ~head:int13;
         "c42_twice_performed"
         >:: check_equal "c42_twice_performed" ~source:c42_twice_performed
              ~datum:d0 ~head:int6;
         "c42_two_loops" >:: check_equal "c42_two_loops" ~source:c42_two_loops
           ~datum:d0 ~head:int32;
         "c42_three_exits"
         >:: check_equal "c42_three_exits" ~source:c42_three_exits ~datum:d0
              ~head:int103;
         "c42_nested_shared"
         >:: check_equal "c42_nested_shared" ~source:c42_nested_shared
              ~datum:d0 ~head:int24;
         "c42_fat_tail" >:: check_equal "c42_fat_tail" ~source:c42_fat_tail
           ~datum:d0 ~head:int38;
         "c42_sweep_fires" >:: check_sweep_fires;
         "c42_b1_o1"
         >:: check_firing_equal "c42_b1_o1" ~source:(c42_b1 80)
              ~cases:
                [
                  (`O1, "o1-f1", dflag 1, int1680);
                  (`O1, "o1-f2", dflag 2, int1680);
                  (`O1, "o1-f3", dflag 3, int480);
                ];
         "c42_b1_dflt"
         >:: check_firing_equal "c42_b1_dflt" ~source:(c42_b1 500)
              ~cases:
                [
                  (`Default, "dflt-f1", dflag 1, int10500);
                  (`Default, "dflt-f2", dflag 2, int10500);
                  (`Default, "dflt-f3", dflag 3, int3000);
                ];
         "c42_two_versions_o1"
         >:: check_firing_equal "c42_two_versions_o1"
              ~source:(c42_two_versions 80)
              ~cases:
                [
                  (`O1, "o1-f1", dflag 1, int25680);
                  (`O1, "o1-f2", dflag 2, int1680);
                  (`O1, "o1-f3", dflag 3, int5);
                ];
         "c42_two_versions_dflt"
         >:: check_firing_equal "c42_two_versions_dflt"
              ~source:(c42_two_versions 500)
              ~cases:
                [
                  (`Default, "dflt-f1", dflag 1, int160500);
                  (`Default, "dflt-f2", dflag 2, int10500);
                  (`Default, "dflt-f3", dflag 3, int5);
                ];
         "c42_para_tail_o1"
         >:: check_firing_equal "c42_para_tail_o1" ~source:(c42_para_tail 80)
              ~cases:
                [
                  (`O1, "o1-f1", dflag 1, int3360);
                  (`O1, "o1-f2", dflag 2, int3360);
                  (`O1, "o1-f3", dflag 3, int960);
                ];
         "c42_para_tail_dflt"
         >:: check_firing_equal "c42_para_tail_dflt"
              ~source:(c42_para_tail 500)
              ~cases:
                [
                  (`Default, "dflt-f1", dflag 1, int21000);
                  (`Default, "dflt-f2", dflag 2, int21000);
                  (`Default, "dflt-f3", dflag 3, int6000);
                ];
         "c42_divz_o1"
         >:: check_firing_equal "c42_divz_o1" ~source:(c42_divz 80)
              ~cases:
                [
                  (`O1, "o1-f1z0", dz 1 0, divzero);
                  (`O1, "o1-f1z2", dz 1 2, int2520);
                  (`O1, "o1-f3z0", dz 3 0, int5);
                ];
         "c42_divz_dflt"
         >:: check_firing_equal "c42_divz_dflt" ~source:(c42_divz 500)
              ~cases:
                [
                  (`Default, "dflt-f1z0", dz 1 0, divzero);
                  (`Default, "dflt-f1z2", dz 1 2, int15750);
                  (`Default, "dflt-f3z0", dz 3 0, int5);
                ];
         "c42_e4_latency" >:: check_e4_latency;
         "c42_e4_latency_default" >:: check_e4_latency_default;
         (* Lane 48 (purpose-shape parity): the Spending TxOutRef
            payload check adds gate terms (+60 flat bytes on b14,
            +60 on b15, measured). Plain and swept grow together;
            the gate decisions (kept plain; fallback plain on
            swept failure; gated text byte-equal to plain) are
            unchanged — only the sizes moved.
            Lane 57 (gate-cost): the dominated Constr-kind probe in
            the TxOutRef arm is removed (-5 flat bytes on b14, -5
            on b15, measured); decisions unchanged.
            Lane 95 r2 N2: the datum-ignoring Maybe dispatch is
            list-case-first (one fields projection, one fewer null
            test; +12 flat bytes on b14, +12 on b15, measured);
            decisions and values unchanged. *)
         "c42_b14_gate"
         >:: check_gate_cell "c42_b14_gate" ~source:c42_b14
              ~cases:
                [
                  (`Default, "dflt", d0, int234, Some 1201, true);
                  (`O1, "o1", d0, int234, None, false);
                ];
         "c42_b15_gate"
         >:: check_gate_cell "c42_b15_gate" ~source:c42_b15
              ~cases:
                [
                  (`Default, "dflt", d0, int4, Some 1163, true);
                  (`O1, "o1", d0, int4, None, false);
                ];
         "c42_b14_exact"
         >:: check_exact_cell "c42_b14_exact" ~source:c42_b14
              ~cases:[ ("dflt", d0, int234, 1160, true) ];
         "c42_b15_exact"
         >:: check_exact_cell "c42_b15_exact" ~source:c42_b15
              ~cases:[ ("dflt", d0, int4, 1122, true) ];
         "c42_gate_fallback_refuse"
         >:: check_fallback_cell "c42_gate_fallback_refuse" ~source:c42_b14
              ~mode:"1" ~head:int234 ~exact_flat:1160;
         "c42_gate_fallback_raise"
         >:: check_fallback_cell "c42_gate_fallback_raise" ~source:c42_b14
              ~mode:"raise" ~head:int234 ~exact_flat:1160;
         "c42_gate_both_fail"
         >:: check_both_fail_cell "c42_gate_both_fail"
              ~source:"THIS IS NOT CABOL\n";
         "c42_b14_direct_text"
         >:: check_direct_text_cell "c42_b14_direct_text" ~source:c42_b14
              ~exact_flat:1160;
       ]

let () = run_test_tt_main suite
