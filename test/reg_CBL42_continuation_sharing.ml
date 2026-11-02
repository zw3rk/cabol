(** Lane-42 continuation-sharing value regression suite.

    Lane 42 shares loop-exit continuations duplicated per exit by
    lane 41 (end-of-transform hash-cons sweep + codegen emit-once).
    Sharing must be value-identical: every cell below compiles a
    probe with HEAD and with the frozen lane-41 base (L41,
    [CABOL_CBL42_L41]) at -O 1 and default, evaluates both with the
    real [pluc] on PATH, and requires identical outcomes — full
    first-line equality of evaluated values, or identical refusal
    first lines — plus the pinned HEAD value. Without the L41 exe
    the equality assertions SKIP, never pass (same discipline as
    reg_CBL41_loop_boundaries).

    Cells: four lane-41 controller shapes (the [c42_gm_loop] cell is
    the at-push-time regression canary: the rejected W4 design
    yielded 2 here instead of 1), five multi-use-continuation
    probes (paragraph performed twice, sequential loops, multi-exit
    loop, nested loops with a shared tail, fat multi-exit tail), and
    one mechanism cell asserting the sweep fires (a shared group) on
    the giant-tail probe ([c42_big_tail]: the R2 floor leaves the fat
    tail alone, so the mechanism probe carries a ~3600-node tail). *)

open OUnit2

let head_exe = Sys.getenv_opt "CABOL_REVIEW_CLI"

let l41_exe = Sys.getenv_opt "CABOL_CBL42_L41"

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
      match l41_exe with
      | None -> skip_if true (tag ^ ": L41 not provided")
      | Some exe ->
          let b = run_exe exe ~label:(name ^ "-bL") source level datum in
          let show = function
            | `Eval line -> "eval:" ^ line
            | `Refuse line -> "refuse:" ^ line
          in
          assert_equal ~msg:(Printf.sprintf "%s: HEAD %S <> L41 %S" tag (show h) (show b)) (show h) (show b))
    levels

(** Giant-tail multi-exit probe for the mechanism cell (lane 42 R2
    option B): the O3 sweep shares only groups above the floor
    ([min_share_nodes]), so the ~50-node fat tail no longer fires it.
    This probe repeats the fat-tail shape with a generated 600-ADD
    tail: the three loop exits share one ~3600-node group, which the
    sweep binds once. Compile-only; the value is irrelevant. *)
let c42_big_tail =
  let tail =
    let buf = Buffer.create 9000 in
    for _ = 1 to 600 do
      Buffer.add_string buf "       ADD 1 TO N.\n"
    done;
    Buffer.contents buf
  in
  prog ~id:"C42-BIGTAIL"
    (loop_prelude
   ^ {|MAIN-LOGIC.
       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 10 IF I = 3 EXIT PERFORM ELSE IF I = 7 EXIT PERFORM ELSE ADD 1 TO N END-IF END-IF END-PERFORM.
|}
   ^ tail
   ^ {|       GOBACK RETURNING N.
|})

(** Mechanism cell: the sweep shares a repeated continuation on the
    giant-tail multi-exit probe (compile-only, default level,
    default-off stats flag in the child process only). *)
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
       ]

let () = run_test_tt_main suite
