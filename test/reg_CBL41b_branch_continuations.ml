(** Lane 41 r5 regression suite: branch continuations (review N12).

    An IF/EVALUATE/SEARCH arm whose only statement is [PERFORM p] (or
    [PERFORM p THRU q]) used to drop every statement after the branch
    when taken: the arm is a bare paragraph marker with no terminal
    VUnit, so the rest sequencer left it bare, and marker substitution
    inlined the paragraph body without the rest. A SPENDING validator
    then returned unit instead of reaching its REJECT. The same
    applied to THRU arms, EVALUATE WHEN arms, nested IFs, loops as
    arms, arms inside loops and inside PERFORMed paragraphs, SEARCH
    WHEN/AT END arms, and EVALUATE MATCHING arms. A branch that halts
    (GOBACK/REJECT/ACCEPT) keeps no continuation; a pasted paragraph
    body (or a bare mid-list statement) that halts drops the rest
    instead of TLet-wrapping it, which codegen would otherwise still
    run ([THalt] in value position is erased).

    Each cell pins HEAD (CABOL_REVIEW_CLI) at -O 1 and default and
    records BASE3 (CABOL_CBL41B_BASE3, lane-39 base) and R4
    (CABOL_CBL41B_R4, the lane-41 round-4 exe) outcomes. Run with
    CABOL_REVIEW_CLI (HEAD exe), CABOL_CBL41B_BASE3, CABOL_CBL41B_R4
    and pluc on PATH; without a base exe its assertions SKIP, never
    pass. *)

open OUnit2

let head_exe = Sys.getenv_opt "CABOL_REVIEW_CLI"

let base3_exe = Sys.getenv_opt "CABOL_CBL41B_BASE3"

let baseR4_exe = Sys.getenv_opt "CABOL_CBL41B_R4"

let require_pluc () =
  if Sys.command "command -v pluc >/dev/null 2>&1" <> 0 then
    failwith
      "reg_CBL41b_branch_continuations requires pluc on PATH; refusing to pass \
       without the real evaluator"

let require_head () =
  match head_exe with
  | None ->
      failwith
        "reg_CBL41b_branch_continuations requires CABOL_REVIEW_CLI (HEAD exe)"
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

let d_match = datum_arg "Constr 0 [Constr 0 [I 42]]"

let int0 = "(program 1.1.0 (con integer 0))"

let int2 = "(program 1.1.0 (con integer 2))"

let int4 = "(program 1.1.0 (con integer 4))"

let int9 = "(program 1.1.0 (con integer 9))"

let int100 = "(program 1.1.0 (con integer 100))"

let int30 = "(program 1.1.0 (con integer 30))"

let int34 = "(program 1.1.0 (con integer 34))"

let int47 = "(program 1.1.0 (con integer 47))"

let int102 = "(program 1.1.0 (con integer 102))"

let int103 = "(program 1.1.0 (con integer 103))"

let int432 = "(program 1.1.0 (con integer 432))"

let unitv = "(program 1.1.0 (con unit ())"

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
  let uplc_path = Filename.temp_file "cbl41b_eval_" ".uplc" in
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
  let path = Filename.temp_file ("cbl41b_" ^ label) ".cabol" in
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
    (substring of the normalised first line), [`EvalErr sub] pins a
    runtime evaluator error (substring of the eval first line),
    [`Compiled] pins compile success. *)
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
      | `EvalErr sub, `Eval line ->
          assert_bool
            (Printf.sprintf "%s: base eval %S lacks error %S" tag line sub)
            (contains line ~sub)
      | `EvalErr sub, `Refuse line ->
          assert_failure
            (Printf.sprintf "%s: base refused (%s), want runtime error with %S"
               tag line sub)
      | `Compiled, `Eval _ -> ()
      | `Compiled, `Refuse line ->
          assert_failure
            (Printf.sprintf "%s: base refused (%s), want COMPILED" tag line))

(** Value cell: HEAD evaluates to [head] (prefix) at both levels;
    BASE3/R4 outcomes are recorded, never gating HEAD. *)
let check_value name ~source ~datum ~head ~base3 ~baseR4 _ =
  require_pluc ();
  let _head = require_head () in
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
      (match base3_exe with
      | None -> skip_if true (tag ^ ": BASE3 not provided")
      | Some exe ->
          check_base tag level base3_exe base3
            (run_exe exe ~label:(name ^ "-b3") source level datum));
      match baseR4_exe with
      | None -> skip_if true (tag ^ ": R4 not provided")
      | Some exe ->
          check_base tag level baseR4_exe baseR4
            (run_exe exe ~label:(name ^ "-bR") source level datum))
    levels

(** Reject cell: HEAD fails evaluation (the eval line carries the
    pluc error); BASE3/R4 outcomes are recorded, never gating HEAD. *)
let check_reject name ~source ~datum ~base3 ~baseR4 _ =
  require_pluc ();
  let _head = require_head () in
  List.iter
    (fun (level, lname) ->
      let tag = name ^ "-" ^ lname in
      let h = run_exe _head ~label:(name ^ "-h") source level datum in
      (match h with
      | `Eval line ->
          assert_bool
            (Printf.sprintf "%s: HEAD evaluated (%s), want evaluator error" tag
               line)
            (contains line ~sub:"rror")
      | `Refuse line ->
          assert_failure
            (Printf.sprintf "%s: HEAD refused at compile (%s), want runtime error"
               tag line));
      (match base3_exe with
      | None -> skip_if true (tag ^ ": BASE3 not provided")
      | Some exe ->
          check_base tag level base3_exe base3
            (run_exe exe ~label:(name ^ "-b3") source level datum));
      match baseR4_exe with
      | None -> skip_if true (tag ^ ": R4 not provided")
      | Some exe ->
          check_base tag level baseR4_exe baseR4
            (run_exe exe ~label:(name ^ "-bR") source level datum))
    levels

(** Shared WORKING-STORAGE / LINKAGE prelude for the branch cells. *)
let std_prelude =
  {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 N PIC 9(3) VALUE 0.
01 I PIC 9(3) VALUE 0.
01 J PIC 9(3) VALUE 0.
01 R PIC 9(3) VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 INPUT-DATA.
15 UNUSED PIC 9.
PROCEDURE DIVISION.
|}

(** Prelude with an OCCURS table for the SEARCH cells. *)
let search_prelude =
  {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 N PIC 9(3) VALUE 0.
01 TBL.
05 NUMS PIC 9(3) OCCURS 3 TIMES VALUE ZERO.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 INPUT-DATA.
15 UNUSED PIC 9.
PROCEDURE DIVISION.
|}

(** Prelude with a DATA scrutinee for the MATCHING cell. *)
let matching_prelude =
  {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 N PIC 9(3) VALUE 0.
01 I PIC 9(3) VALUE 0.
01 M PIC 9(3).
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 TX.
10 FILLER PIC X.
05 RDM.
10 FILLER PIC X.
05 SCRIPT-INFO.
10 DATUM.
15 D USAGE DATA.
PROCEDURE DIVISION.
|}

(** Prelude with a REDEFINES numeric over non-numeric bytes, for the
    dead-step cell: BY K faults if the step ever runs. *)
let redefines_prelude =
  {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 RAW PIC X(3) VALUE "A,B".
01 K REDEFINES RAW PIC 9(3).
01 N PIC 9(3) VALUE 42.
01 J PIC 9(3) VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 INPUT-DATA.
15 UNUSED PIC 9.
PROCEDURE DIVISION.
|}

(** Reviewer probe s1x_01: IF arm is a single PERFORM; the GOBACK
    after it must run (2; BASE3/R4 return unit). *)
let b_if_para =
  prog ~id:"CBL41B-IF-PARA"
    (std_prelude
   ^ {|MAIN-LOGIC.
       IF I = 0 PERFORM PA END-IF.
       GOBACK RETURNING N.
PA.
       ADD 2 TO N.
|})

(** Reviewer probe s1x_03: IF arm is PERFORM THRU; the MOVE after it
    must run (9; BASE3/R4 return unit). *)
let b_if_thru_move =
  prog ~id:"CBL41B-IF-THRU-MOVE"
    (std_prelude
   ^ {|MAIN-LOGIC.
       IF I = 0 PERFORM PA THRU PB END-IF.
       MOVE 9 TO R.
       GOBACK RETURNING R.
PA.
       CONTINUE.
PB.
       ADD 2 TO N.
|})

(** Reviewer probe s1x_04: IF/ELSE with a THRU arm (2; BASE3/R4 return
    unit). *)
let b_if_thru_else =
  prog ~id:"CBL41B-IF-THRU-ELSE"
    (std_prelude
   ^ {|MAIN-LOGIC.
       IF I = 0 PERFORM PA THRU PB ELSE CONTINUE END-IF.
       GOBACK RETURNING N.
PA.
       CONTINUE.
PB.
       ADD 2 TO N.
|})

(** ELSE arm is a single PERFORM, taken (2; BASE3/R4 return unit). *)
let b_else_para =
  prog ~id:"CBL41B-ELSE-PARA"
    (std_prelude
   ^ {|MAIN-LOGIC.
       IF I = 1 ADD 2 TO N ELSE PERFORM PA END-IF.
       GOBACK RETURNING N.
PA.
       ADD 2 TO N.
|})

(** Control: ELSE arm PERFORM, not taken (2 everywhere). *)
let b_else_notaken =
  prog ~id:"CBL41B-ELSE-NOTAKEN"
    (std_prelude
   ^ {|MAIN-LOGIC.
       IF I = 0 ADD 2 TO N ELSE PERFORM PA END-IF.
       GOBACK RETURNING N.
PA.
       ADD 30 TO N.
|})

(** Both arms PERFORM, taken (2 everywhere; O1 UPLC moves with the
    fix, default is byte-identical). *)
let b_both_taken =
  prog ~id:"CBL41B-BOTH-TAKEN"
    (std_prelude
   ^ {|MAIN-LOGIC.
       IF I = 0 PERFORM PA ELSE PERFORM PB END-IF.
       GOBACK RETURNING N.
PA.
       ADD 2 TO N.
PB.
       ADD 30 TO N.
|})

(** Both arms PERFORM, else taken (30 everywhere). *)
let b_both_else =
  prog ~id:"CBL41B-BOTH-ELSE"
    (std_prelude
   ^ {|MAIN-LOGIC.
       IF I = 1 PERFORM PA ELSE PERFORM PB END-IF.
       GOBACK RETURNING N.
PA.
       ADD 2 TO N.
PB.
       ADD 30 TO N.
|})

(** Reviewer probe s1x_06: EVALUATE WHEN arm is a single PERFORM (2;
    BASE3/R4 return unit). *)
let b_eval_para =
  prog ~id:"CBL41B-EVAL-PARA"
    (std_prelude
   ^ {|MAIN-LOGIC.
       EVALUATE I WHEN 0 PERFORM PA WHEN OTHER CONTINUE END-EVALUATE.
       GOBACK RETURNING N.
PA.
       ADD 2 TO N.
|})

(** EVALUATE WHEN OTHER PERFORM, other taken (30 everywhere). *)
let b_eval_other_para =
  prog ~id:"CBL41B-EVAL-OTHER-PARA"
    (std_prelude
   ^ {|MAIN-LOGIC.
       EVALUATE I WHEN 1 PERFORM PA WHEN OTHER PERFORM PB END-EVALUATE.
       GOBACK RETURNING N.
PA.
       ADD 2 TO N.
PB.
       ADD 30 TO N.
|})

(** EVALUATE WHEN PERFORM with a value-form WHEN OTHER (2; BASE3/R4
    return unit). *)
let b_eval_when_other_add =
  prog ~id:"CBL41B-EVAL-WHEN-OTHER-ADD"
    (std_prelude
   ^ {|MAIN-LOGIC.
       EVALUATE I WHEN 0 PERFORM PA WHEN OTHER ADD 5 TO N END-EVALUATE.
       GOBACK RETURNING N.
PA.
       ADD 2 TO N.
|})

(** EVALUATE TRUE WHEN arm is a single PERFORM (2; BASE3/R4 return
    unit). *)
let b_eval_true_para =
  prog ~id:"CBL41B-EVAL-TRUE-PARA"
    (std_prelude
   ^ {|MAIN-LOGIC.
       EVALUATE TRUE WHEN I = 0 PERFORM PA WHEN OTHER ADD 5 TO N END-EVALUATE.
       GOBACK RETURNING N.
PA.
       ADD 2 TO N.
|})

(** Nested IF whose inner arm is a single PERFORM (2; BASE3/R4 return
    unit). *)
let b_nested_if =
  prog ~id:"CBL41B-NESTED-IF"
    (std_prelude
   ^ {|MAIN-LOGIC.
       IF I = 0 IF J = 0 PERFORM PA END-IF ELSE ADD 9 TO N END-IF.
       GOBACK RETURNING N.
PA.
       ADD 2 TO N.
|})

(** Nested IF whose inner ELSE arm is a single PERFORM (30; BASE3/R4
    return unit). *)
let b_nested_inner_else =
  prog ~id:"CBL41B-NESTED-INNER-ELSE"
    (std_prelude
   ^ {|MAIN-LOGIC.
       IF I = 0 IF J = 1 PERFORM PA ELSE PERFORM PB END-IF END-IF.
       GOBACK RETURNING N.
PA.
       ADD 2 TO N.
PB.
       ADD 30 TO N.
|})

(** Reviewer probe s1x_09: IF arm PERFORM inside a loop (4; BASE3/R4
    return unit). *)
let b_loop_if_para =
  prog ~id:"CBL41B-LOOP-IF-PARA"
    (std_prelude
   ^ {|MAIN-LOGIC.
       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 3 IF I < 3 PERFORM PA END-IF END-PERFORM.
       GOBACK RETURNING N.
PA.
       ADD 2 TO N.
|})

(** IF arm is a whole loop writing only its counter; the GOBACK after
    the IF must still run (0; BASE3/R4 return unit). *)
let b_loop_arm_loop =
  prog ~id:"CBL41B-LOOP-ARM-LOOP"
    (std_prelude
   ^ {|MAIN-LOGIC.
       IF I = 0 PERFORM VARYING J FROM 1 BY 1 UNTIL J > 2 CONTINUE END-PERFORM END-IF.
       GOBACK RETURNING N.
|})

(** Reviewer probe s1_07: loop body IF/ELSE with a THRU arm (47;
    BASE3/R4 return unit). *)
let b_loopbody_if_thru =
  prog ~id:"CBL41B-LOOPBODY-IF-THRU"
    (std_prelude
   ^ {|MAIN-LOGIC.
       PERFORM UNTIL I > 2 IF I < 2 PERFORM PA THRU PB ELSE ADD 5 TO I END-IF END-PERFORM.
       COMPUTE R = N * 10 + I.
       GOBACK RETURNING R.
PA.
       ADD 1 TO I.
PB.
       ADD 2 TO N.
|})

(** Reviewer probe s1_08: loop body IF with a THRU arm, no ELSE (4;
    BASE3/R4 return unit). *)
let b_loopbody_if_thru_noelse =
  prog ~id:"CBL41B-LOOPBODY-IF-THRU-NOELSE"
    (std_prelude
   ^ {|MAIN-LOGIC.
       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 3 IF I < 3 PERFORM PA THRU PB END-IF END-PERFORM.
       GOBACK RETURNING N.
PA.
       CONTINUE.
PB.
       ADD 2 TO N.
|})

(** Reviewer probe s1_09: loop body EVALUATE with THRU arms (432;
    BASE3/R4 return unit). *)
let b_loopbody_eval_thru =
  prog ~id:"CBL41B-LOOPBODY-EVAL-THRU"
    (std_prelude
   ^ {|MAIN-LOGIC.
       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 3 EVALUATE I WHEN 1 PERFORM PA THRU PB WHEN 2 PERFORM PC THRU PD WHEN OTHER ADD 400 TO N END-EVALUATE END-PERFORM.
       GOBACK RETURNING N.
PA.
       CONTINUE.
PB.
       ADD 2 TO N.
PC.
       CONTINUE.
PD.
       ADD 30 TO N.
|})

(** Reviewer probe s1x_11: loop body IF/ELSE with THRU arms on both
    sides (34; BASE3/R4 return 0). *)
let b_loopbody_ifelse_thru =
  prog ~id:"CBL41B-LOOPBODY-IFELSE-THRU"
    (std_prelude
   ^ {|MAIN-LOGIC.
       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 3 IF I < 3 PERFORM PA THRU PB ELSE PERFORM PC THRU PD END-IF END-PERFORM.
       GOBACK RETURNING N.
PA.
       CONTINUE.
PB.
       ADD 2 TO N.
PC.
       CONTINUE.
PD.
       ADD 30 TO N.
|})

(** Reviewer probe s1x_08: IF arm PERFORM THRU inside a PERFORMed
    paragraph, tail must run (102; BASE3/R4 return 2). *)
let b_in_para_thru =
  prog ~id:"CBL41B-IN-PARA-THRU"
    (std_prelude
   ^ {|MAIN-LOGIC.
       PERFORM P.
       GOBACK RETURNING N.
P.
       IF I = 0 PERFORM PA THRU PB END-IF.
       ADD 100 TO N.
PA.
       CONTINUE.
PB.
       ADD 2 TO N.
|})

(** IF arm single PERFORM inside a PERFORMed paragraph (102; BASE3/R4
    return 2). *)
let b_in_para_single =
  prog ~id:"CBL41B-IN-PARA-SINGLE"
    (std_prelude
   ^ {|MAIN-LOGIC.
       PERFORM P.
       GOBACK RETURNING N.
P.
       IF I = 0 PERFORM PA END-IF.
       ADD 100 TO N.
PA.
       ADD 2 TO N.
|})

(** Reviewer probe s1x_12: IF arm PERFORM with a MOVE after the IF
    (9; BASE3/R4 return unit). *)
let b_if_para_move =
  prog ~id:"CBL41B-IF-PARA-MOVE"
    (std_prelude
   ^ {|MAIN-LOGIC.
       IF I = 0 PERFORM PA END-IF.
       MOVE 9 TO R.
       GOBACK RETURNING R.
PA.
       ADD 2 TO N.
|})

(** SEARCH WHEN arm is a single PERFORM; the ADD after the SEARCH
    must run (102; BASE3/R4 return unit). *)
let b_search_when =
  prog ~id:"CBL41B-SEARCH-WHEN"
    (search_prelude
   ^ {|MAIN-LOGIC.
       MOVE 5 TO NUMS(1).
       MOVE 6 TO NUMS(2).
       MOVE 7 TO NUMS(3).
       SEARCH NUMS WHEN NUMS(NUMS_IDX) = 6 PERFORM PA END-SEARCH.
       ADD 100 TO N.
       GOBACK RETURNING N.
PA.
       ADD 2 TO N.
|})

(** SEARCH AT END arm is a single PERFORM (no match); the ADD after
    the SEARCH must run (102; BASE3/R4 return unit). *)
let b_search_atend =
  prog ~id:"CBL41B-SEARCH-ATEND"
    (search_prelude
   ^ {|MAIN-LOGIC.
       MOVE 5 TO NUMS(1).
       MOVE 6 TO NUMS(2).
       MOVE 7 TO NUMS(3).
       SEARCH NUMS AT END PERFORM PA WHEN NUMS(NUMS_IDX) = 9 ADD 2 TO N END-SEARCH.
       ADD 100 TO N.
       GOBACK RETURNING N.
PA.
       ADD 2 TO N.
|})

(** EVALUATE MATCHING arm is a single PERFORM; the ADD after it must
    run (102 with the Constr datum; BASE3/R4 return unit). *)
let b_matching_para =
  prog ~id:"CBL41B-MATCHING-PARA"
    (matching_prelude
   ^ {|MAIN-LOGIC.
       EVALUATE MATCHING D WHEN CONSTR 0 (M) PERFORM PA WHEN OTHER ADD 5 TO N END-EVALUATE.
       ADD 100 TO N.
       GOBACK RETURNING N.
PA.
       ADD 2 TO N.
|})

(** Control: ADD with a NOT ON SIZE ERROR PERFORM handler (103
    everywhere; byte-identical UPLC on every exe). *)
let b_sizeerror_not =
  prog ~id:"CBL41B-SIZEERROR-NOT"
    (std_prelude
   ^ {|MAIN-LOGIC.
       ADD 1 TO N NOT ON SIZE ERROR PERFORM PA END-ADD.
       ADD 100 TO N.
       GOBACK RETURNING N.
PA.
       ADD 2 TO N.
|})

(** Control: IF/ELSE both THRU (2 everywhere). *)
let b_eval_thru_other =
  prog ~id:"CBL41B-EVAL-THRU-OTHER"
    (std_prelude
   ^ {|MAIN-LOGIC.
       EVALUATE I WHEN 0 PERFORM PA THRU PB WHEN OTHER PERFORM PC THRU PD END-EVALUATE.
       GOBACK RETURNING N.
PA.
       CONTINUE.
PB.
       ADD 2 TO N.
PC.
       CONTINUE.
PD.
       ADD 30 TO N.
|})

(** Control: IF/ELSE both PERFORM, no loop (2 everywhere). *)
let b_ifelse_both_para =
  prog ~id:"CBL41B-IFELSE-BOTH-PARA"
    (std_prelude
   ^ {|MAIN-LOGIC.
       IF I = 0 PERFORM PA ELSE PERFORM PB END-IF.
       GOBACK RETURNING N.
PA.
       ADD 2 TO N.
PB.
       ADD 2 TO N.
|})

(** Control: condition-false THRU arm (0 everywhere). *)
let b_false_thru =
  prog ~id:"CBL41B-FALSE-THRU"
    (std_prelude
   ^ {|MAIN-LOGIC.
       IF I = 1 PERFORM PA THRU PB END-IF.
       GOBACK RETURNING N.
PA.
       CONTINUE.
PB.
       ADD 2 TO N.
|})

(** Reviewer controller s1x_13: REJECT after an IF with a PERFORM arm
    must reject (BASE3/R4 return unit). *)
let b_reject_if_para =
  prog ~id:"CBL41B-REJECT-IF-PARA"
    (std_prelude
   ^ {|MAIN-LOGIC.
       IF I = 0 PERFORM PA END-IF.
       REJECT BECAUSE "must-reject".
       GOBACK RETURNING N.
PA.
       ADD 2 TO N.
|})

(** Reviewer probe s1x_14: REJECT after an IF with a THRU arm must
    reject (BASE3/R4 return unit). *)
let b_reject_if_thru =
  prog ~id:"CBL41B-REJECT-IF-THRU"
    (std_prelude
   ^ {|MAIN-LOGIC.
       IF I = 0 PERFORM PA THRU PB END-IF.
       REJECT BECAUSE "must-reject".
       GOBACK RETURNING N.
PA.
       CONTINUE.
PB.
       ADD 2 TO N.
|})

(** Reviewer probe s1x_16: REJECT after a loop whose body IF has a
    PERFORM arm must reject (BASE3/R4 return unit). *)
let b_reject_loop_if =
  prog ~id:"CBL41B-REJECT-LOOP-IF"
    (std_prelude
   ^ {|MAIN-LOGIC.
       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 2 IF I < 2 PERFORM PA END-IF END-PERFORM.
       REJECT BECAUSE "must-reject".
       GOBACK RETURNING N.
PA.
       ADD 2 TO N.
|})

(** REJECT after an IF with an ELSE PERFORM arm must reject (BASE3/R4
    return unit). *)
let b_reject_else_para =
  prog ~id:"CBL41B-REJECT-ELSE-PARA"
    (std_prelude
   ^ {|MAIN-LOGIC.
       IF I = 1 ADD 9 TO N ELSE PERFORM PA END-IF.
       REJECT BECAUSE "must-reject".
       GOBACK RETURNING N.
PA.
       ADD 2 TO N.
|})

(** PERFORM of a paragraph that ends with GOBACK: the rest must not
    run (0; BASE3/R4 also return 0 — the bare marker arm inlines the
    halt in branch position, so this shape held by accident). *)
let b_goback_para =
  prog ~id:"CBL41B-GOBACK-PARA"
    (std_prelude
   ^ {|MAIN-LOGIC.
       IF I = 0 PERFORM PA END-IF.
       ADD 100 TO N.
       GOBACK RETURNING N.
PA.
       GOBACK RETURNING N.
|})

(** Control: PERFORM of a GOBACK-ending paragraph as a direct
    statement (0; BASE3/R4 run the tail and return 100). *)
let b_goback_direct =
  prog ~id:"CBL41B-GOBACK-DIRECT"
    (std_prelude
   ^ {|MAIN-LOGIC.
       PERFORM PA.
       ADD 100 TO N.
       GOBACK RETURNING N.
PA.
       GOBACK RETURNING N.
|})

(** Control: inline GOBACK arm; the tail runs only off-path (0
    everywhere). *)
let b_goback_seq =
  prog ~id:"CBL41B-GOBACK-SEQ"
    (std_prelude
   ^ {|MAIN-LOGIC.
       IF I = 0 GOBACK RETURNING N END-IF.
       ADD 100 TO N.
       GOBACK RETURNING N.
|})

(** Control: bare mid-list GOBACK; the tail must not run (0; BASE3/R4
    run the tail and return 100). *)
let b_goback_seq2 =
  prog ~id:"CBL41B-GOBACK-SEQ2"
    (std_prelude
   ^ {|MAIN-LOGIC.
       GOBACK RETURNING N.
       ADD 100 TO N.
       GOBACK RETURNING N.
|})

(** IF with an ACCEPT arm: the ADD tail is rest after a halt and must
    not run (unit; BASE3/R4 thread the tail past the halt and return
    100). Locks the Y1 halt-drop for branch position. *)
let b_halt_tail_dropped =
  prog ~id:"CBL41B-HALT-TAIL-DROPPED"
    (std_prelude
   ^ {|MAIN-LOGIC.
       IF I = 0 ACCEPT ELSE REJECT END-IF.
       ADD 100 TO N.
       GOBACK RETURNING N.
|})

(** VARYING body GOBACKs on the first iteration, so the BY step is
    dead: K is non-numeric and faults if the step ever runs (1;
    BASE3/R4 evaluate the dead step and fault with Type mismatch).
    Locks the Y1 halt-drop for loop bodies. *)
let b_varying_goback_dead_step =
  prog ~id:"CBL41B-VARYING-GOBACK-DEAD-STEP"
    (redefines_prelude
   ^ {|MAIN-LOGIC.
       PERFORM VARYING J FROM 1 BY K UNTIL 1 = 0
           MOVE J TO N
           GOBACK RETURNING N
       END-PERFORM.
       GOBACK RETURNING N.
|})

let d_in3 = datum_arg "Constr 0 [I 3]"

let d_in2 = datum_arg "Constr 0 [I 2]"

(** Lane 41 r7 (review B2): halts after or inside a loop in a
    PERFORMed paragraph stand when the caller has a rest. N/M/I/J/K
    working storage; INPUT-N selects the datum-driven arms. *)
let r7_halt_prelude =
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
|}

(** A16h: ACCEPT after a loop in a PERFORMed paragraph (accept on
    HEAD; MAIN/BASE3/R4 reject — the caller REJECT ran past the
    halt). *)
let b_r7_loop_accept =
  prog ~id:"CBL41B-R7-LOOP-ACCEPT"
    (r7_halt_prelude
   ^ {|MAIN-LOGIC.
       PERFORM PA.
       REJECT.
PA.
       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 3 ADD 1 TO N END-PERFORM.
       ACCEPT.
|})

(** A16i: conditional ACCEPT after a loop, datum 3 (accept on HEAD;
    MAIN/BASE3/R4 reject). *)
let b_r7_loop_if_accept =
  prog ~id:"CBL41B-R7-LOOP-IF-ACCEPT"
    (r7_halt_prelude
   ^ {|MAIN-LOGIC.
       PERFORM PA.
       REJECT.
PA.
       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 3 ADD 1 TO N END-PERFORM.
       IF N = INPUT-N ACCEPT END-IF.
|})

(** A16n: REJECT/ACCEPT choice after a loop, datum 2 (accept on
    HEAD; MAIN/BASE3/R4 reject). *)
let b_r7_loop_reject_accept =
  prog ~id:"CBL41B-R7-LOOP-REJECT-ACCEPT"
    (r7_halt_prelude
   ^ {|MAIN-LOGIC.
       PERFORM PA.
       REJECT.
PA.
       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 3 ADD 1 TO N END-PERFORM.
       IF N < INPUT-N REJECT ELSE ACCEPT END-IF.
|})

(** A16g control: REJECT after a loop in a PERFORMed paragraph
    (reject everywhere). *)
let b_r7_loop_reject_ctrl =
  prog ~id:"CBL41B-R7-LOOP-REJECT-CTRL"
    (r7_halt_prelude
   ^ {|MAIN-LOGIC.
       PERFORM PA.
       REJECT.
PA.
       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 3 ADD 1 TO N END-PERFORM.
       REJECT.
|})

(******************************************************************************)
(* Lane 41 r9 (REVIEW-R2 B4/B5/B6): halt erasure is impossible by construction. *)
(******************************************************************************)

let d_in9 = datum_arg "Constr 0 [I 9]"
let d_map19_25 = datum_arg "Constr 0 [Map [(I 1, I 9), (I 2, I 5)]]"
let d_map39_26 = datum_arg "Constr 0 [Map [(I 3, I 9), (I 2, I 6)]]"

(** Lane 41 r9 (B5b: mixed exits; the halting exit ACCEPTs, completion would reject). *)
let b_r9_mixed_exit_accept =
  prog ~id:"CBL41B-R9-MIXED-EXIT-ACCEPT"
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
       REJECT.
PA.
       PERFORM UNTIL I > 3
         ADD 1 TO I
         IF I = INPUT-N ACCEPT END-IF
       END-PERFORM.
       PERFORM VARYING J FROM 1 BY 1 UNTIL J > 2 ADD 1 TO K END-PERFORM.
|}

(** Lane 41 r9 (control: join loop then ACCEPT, caller rejects). *)
let b_r9_join_para_accept =
  prog ~id:"CBL41B-R9-JOIN-PARA-ACCEPT"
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
       REJECT.
PA.
       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 3
         IF I = 2 ADD 1 TO N ELSE ADD 2 TO N END-IF
       END-PERFORM.
       IF N = 5 ACCEPT END-IF.
|}

(** Lane 41 r9 (control: THRU with ACCEPT in Q, caller rejects). *)
let b_r9_thru_accept =
  prog ~id:"CBL41B-R9-THRU-ACCEPT"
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
       REJECT.
PA.
       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 3 ADD 1 TO N END-PERFORM.
PB.
       IF N = 3 ACCEPT END-IF.
|}

(** Lane 41 r9 (control: ACCEPT inside a VARYING-IN-MAP body). *)
let b_r9_map_accept =
  prog ~id:"CBL41B-R9-MAP-ACCEPT"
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
       REJECT.
PA.
       PERFORM VARYING KK, VV IN MP
         IF VV = 5 ACCEPT END-IF
       END-PERFORM.
|}
(* Lane 41 r10 (REVIEW-R3 B7/B8): reject datums for accept/reject rows. *)

let b_r10_x01e =
  prog ~id:"CBL41B-R10-X01E" {|DATA DIVISION.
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

let b_r10_x01j =
  prog ~id:"CBL41B-R10-X01J" {|DATA DIVISION.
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

let b_r10_x07k =
  prog ~id:"CBL41B-R10-X07K" {|DATA DIVISION.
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

let suite =
  "cbl41b-branch-continuations"
  >::: [
         "b_if_para"
         >:: check_value "b_if_para" ~source:b_if_para ~datum:d0 ~head:int2
                ~base3:(`Value unitv) ~baseR4:(`Value unitv);
         "b_if_thru_move"
         >:: check_value "b_if_thru_move" ~source:b_if_thru_move ~datum:d0
                ~head:int9 ~base3:(`Value unitv) ~baseR4:(`Value unitv);
         "b_if_thru_else"
         >:: check_value "b_if_thru_else" ~source:b_if_thru_else ~datum:d0
                ~head:int2 ~base3:(`Value unitv) ~baseR4:(`Value unitv);
         "b_else_para"
         >:: check_value "b_else_para" ~source:b_else_para ~datum:d0
                ~head:int2 ~base3:(`Value unitv) ~baseR4:(`Value unitv);
         "b_else_notaken"
         >:: check_value "b_else_notaken" ~source:b_else_notaken ~datum:d0
                ~head:int2 ~base3:(`Value int2) ~baseR4:(`Value int2);
         "b_both_taken"
         >:: check_value "b_both_taken" ~source:b_both_taken ~datum:d0
                ~head:int2 ~base3:(`Value int2) ~baseR4:(`Value int2);
         "b_both_else"
         >:: check_value "b_both_else" ~source:b_both_else ~datum:d0
                ~head:int30 ~base3:(`Value int30) ~baseR4:(`Value int30);
         "b_eval_para"
         >:: check_value "b_eval_para" ~source:b_eval_para ~datum:d0
                ~head:int2 ~base3:(`Value unitv) ~baseR4:(`Value unitv);
         "b_eval_other_para"
         >:: check_value "b_eval_other_para" ~source:b_eval_other_para
                ~datum:d0 ~head:int30 ~base3:(`Value int30)
                ~baseR4:(`Value int30);
         "b_eval_when_other_add"
         >:: check_value "b_eval_when_other_add"
                ~source:b_eval_when_other_add ~datum:d0 ~head:int2
                ~base3:(`Value unitv) ~baseR4:(`Value unitv);
         "b_eval_true_para"
         >:: check_value "b_eval_true_para" ~source:b_eval_true_para
                ~datum:d0 ~head:int2 ~base3:(`Value unitv)
                ~baseR4:(`Value unitv);
         "b_nested_if"
         >:: check_value "b_nested_if" ~source:b_nested_if ~datum:d0
                ~head:int2 ~base3:(`Value unitv) ~baseR4:(`Value unitv);
         "b_nested_inner_else"
         >:: check_value "b_nested_inner_else" ~source:b_nested_inner_else
                ~datum:d0 ~head:int30 ~base3:(`Value unitv)
                ~baseR4:(`Value unitv);
         "b_loop_if_para"
         >:: check_value "b_loop_if_para" ~source:b_loop_if_para ~datum:d0
                ~head:int4 ~base3:(`Value unitv) ~baseR4:(`Value unitv);
         "b_loop_arm_loop"
         >:: check_value "b_loop_arm_loop" ~source:b_loop_arm_loop ~datum:d0
                ~head:int0 ~base3:(`Value unitv) ~baseR4:(`Value unitv);
         "b_loopbody_if_thru"
         >:: check_value "b_loopbody_if_thru" ~source:b_loopbody_if_thru
                ~datum:d0 ~head:int47 ~base3:(`Value unitv)
                ~baseR4:(`Value unitv);
         "b_loopbody_if_thru_noelse"
         >:: check_value "b_loopbody_if_thru_noelse"
                ~source:b_loopbody_if_thru_noelse ~datum:d0 ~head:int4
                ~base3:(`Value unitv) ~baseR4:(`Value unitv);
         "b_loopbody_eval_thru"
         >:: check_value "b_loopbody_eval_thru" ~source:b_loopbody_eval_thru
                ~datum:d0 ~head:int432 ~base3:(`Value unitv)
                ~baseR4:(`Value unitv);
         "b_loopbody_ifelse_thru"
         >:: check_value "b_loopbody_ifelse_thru"
                ~source:b_loopbody_ifelse_thru ~datum:d0 ~head:int34
                ~base3:(`Value int0) ~baseR4:(`Value int0);
         "b_in_para_thru"
         >:: check_value "b_in_para_thru" ~source:b_in_para_thru ~datum:d0
                ~head:int102 ~base3:(`Value int2) ~baseR4:(`Value int2);
         "b_in_para_single"
         >:: check_value "b_in_para_single" ~source:b_in_para_single
                ~datum:d0 ~head:int102 ~base3:(`Value int2)
                ~baseR4:(`Value int2);
         "b_if_para_move"
         >:: check_value "b_if_para_move" ~source:b_if_para_move ~datum:d0
                ~head:int9 ~base3:(`Value unitv) ~baseR4:(`Value unitv);
         "b_search_when"
         >:: check_value "b_search_when" ~source:b_search_when ~datum:d0
                ~head:int102 ~base3:(`Value unitv) ~baseR4:(`Value unitv);
         "b_search_atend"
         >:: check_value "b_search_atend" ~source:b_search_atend ~datum:d0
                ~head:int102 ~base3:(`Value unitv) ~baseR4:(`Value unitv);
         "b_matching_para"
         >:: check_value "b_matching_para" ~source:b_matching_para
                ~datum:d_match ~head:int102 ~base3:(`Value unitv)
                ~baseR4:(`Value unitv);
         "b_sizeerror_not"
         >:: check_value "b_sizeerror_not" ~source:b_sizeerror_not ~datum:d0
                ~head:int103 ~base3:(`Value int103) ~baseR4:(`Value int103);
         "b_eval_thru_other"
         >:: check_value "b_eval_thru_other" ~source:b_eval_thru_other
                ~datum:d0 ~head:int2 ~base3:(`Value int2)
                ~baseR4:(`Value int2);
         "b_ifelse_both_para"
         >:: check_value "b_ifelse_both_para" ~source:b_ifelse_both_para
                ~datum:d0 ~head:int2 ~base3:(`Value int2)
                ~baseR4:(`Value int2);
         "b_false_thru"
         >:: check_value "b_false_thru" ~source:b_false_thru ~datum:d0
                ~head:int0 ~base3:(`Value int0) ~baseR4:(`Value int0);
         "b_reject_if_para"
         >:: check_reject "b_reject_if_para" ~source:b_reject_if_para
                ~datum:d0 ~base3:(`Value unitv) ~baseR4:(`Value unitv);
         "b_reject_if_thru"
         >:: check_reject "b_reject_if_thru" ~source:b_reject_if_thru
                ~datum:d0 ~base3:(`Value unitv) ~baseR4:(`Value unitv);
         "b_reject_loop_if"
         >:: check_reject "b_reject_loop_if" ~source:b_reject_loop_if
                ~datum:d0 ~base3:(`Value unitv) ~baseR4:(`Value unitv);
         "b_reject_else_para"
         >:: check_reject "b_reject_else_para" ~source:b_reject_else_para
                ~datum:d0 ~base3:(`Value unitv) ~baseR4:(`Value unitv);
         "b_goback_para"
         >:: check_value "b_goback_para" ~source:b_goback_para ~datum:d0
                ~head:int0 ~base3:(`Value int0) ~baseR4:(`Value int0);
         "b_goback_direct"
         >:: check_value "b_goback_direct" ~source:b_goback_direct ~datum:d0
                ~head:int0 ~base3:(`Value int100)
                ~baseR4:(`Value int100);
         "b_goback_seq"
         >:: check_value "b_goback_seq" ~source:b_goback_seq ~datum:d0
                ~head:int0 ~base3:(`Value int0) ~baseR4:(`Value int0);
         "b_goback_seq2"
         >:: check_value "b_goback_seq2" ~source:b_goback_seq2 ~datum:d0
                ~head:int0 ~base3:(`Value int100)
                ~baseR4:(`Value int100);
         "b_halt_tail_dropped"
         >:: check_value "b_halt_tail_dropped" ~source:b_halt_tail_dropped
                ~datum:d0 ~head:unitv
                ~base3:(`Value "(program 1.1.0 (con integer 100)")
                ~baseR4:(`Value "(program 1.1.0 (con integer 100)");
         "b_varying_goback_dead_step"
         >:: check_value "b_varying_goback_dead_step"
                ~source:b_varying_goback_dead_step ~datum:d0
                ~head:"(program 1.1.0 (con integer 1)"
                ~base3:(`EvalErr "Type mismatch")
                ~baseR4:(`EvalErr "Type mismatch");
         (* Lane 41 r7 (review B2): halts after or inside a loop in a
            PERFORMed paragraph stand; the caller rest is dead. *)
         "b_r7_loop_accept"
         >:: check_value "b_r7_loop_accept" ~source:b_r7_loop_accept
                ~datum:d0 ~head:unitv
                ~base3:(`EvalErr "Evaluation error")
                ~baseR4:(`EvalErr "Evaluation error");
         "b_r7_loop_if_accept"
         >:: check_value "b_r7_loop_if_accept" ~source:b_r7_loop_if_accept
                ~datum:d_in3 ~head:unitv
                ~base3:(`EvalErr "Evaluation error")
                ~baseR4:(`EvalErr "Evaluation error");
         "b_r7_loop_reject_accept"
         >:: check_value "b_r7_loop_reject_accept"
                ~source:b_r7_loop_reject_accept ~datum:d_in2 ~head:unitv
                ~base3:(`EvalErr "Evaluation error")
                ~baseR4:(`EvalErr "Evaluation error");
         "b_r7_loop_reject_ctrl"
         >:: check_reject "b_r7_loop_reject_ctrl"
                ~source:b_r7_loop_reject_ctrl ~datum:d0
                ~base3:(`EvalErr "Evaluation error")
                ~baseR4:(`EvalErr "Evaluation error");
         (* Lane 41 r9 (REVIEW-R2 B4/B5/B6): each row pins HEAD (-O 1
            and default) against the BASE3 (l39) and R4 pins measured for
            this round; every H2 row fails on L41R7 (reject). *)
         "b_r9_mixed_exit_accept"
         >:: check_value "b_r9_mixed_exit_accept"
                ~source:b_r9_mixed_exit_accept ~datum:d_in2 ~head:unitv
                ~base3:(`EvalErr "Evaluation error")
                ~baseR4:(`EvalErr "Evaluation error");
         "b_r9_mixed_exit_reject_ctrl"
         >:: check_reject "b_r9_mixed_exit_reject_ctrl"
                ~source:b_r9_mixed_exit_accept ~datum:d_in9
                ~base3:(`EvalErr "Evaluation error")
                ~baseR4:(`EvalErr "Evaluation error");
         "b_r9_join_para_accept"
         >:: check_value "b_r9_join_para_accept" ~source:b_r9_join_para_accept
                ~datum:d0 ~head:unitv
                ~base3:(`EvalErr "Evaluation error")
                ~baseR4:(`EvalErr "Evaluation error");
         "b_r9_thru_accept"
         >:: check_value "b_r9_thru_accept" ~source:b_r9_thru_accept
                ~datum:d0 ~head:unitv
                ~base3:(`EvalErr "Evaluation error")
                ~baseR4:(`EvalErr "Evaluation error");
         "b_r9_map_accept"
         >:: check_value "b_r9_map_accept" ~source:b_r9_map_accept
                ~datum:d_map19_25 ~head:unitv
                ~base3:(`EvalErr "Evaluation error")
                ~baseR4:(`EvalErr "Evaluation error");
         "b_r9_map_reject_ctrl"
         >:: check_reject "b_r9_map_reject_ctrl" ~source:b_r9_map_accept
                ~datum:d_map39_26
                ~base3:(`EvalErr "Evaluation error")
                ~baseR4:(`EvalErr "Evaluation error");

         (* Lane 41 r10 B7/B8 rejects. *)
         "b_r10_x01e_d_in2"
         >:: check_reject "b_r10_x01e_d_in2" ~source:b_r10_x01e ~datum:d_in2 ~base3:`Compiled ~baseR4:`Compiled;
         "b_r10_x01j_d_in2"
         >:: check_reject "b_r10_x01j_d_in2" ~source:b_r10_x01j ~datum:d_in2 ~base3:`Compiled ~baseR4:`Compiled;
         "b_r10_x07k_d_in2"
         >:: check_reject "b_r10_x07k_d_in2" ~source:b_r10_x07k ~datum:d_in2 ~base3:`Compiled ~baseR4:`Compiled;
       ]

let () = run_test_tt_main suite
