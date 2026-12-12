(** reg_CBL66_67_68_homonyms — lane 36 round 6 (F3): homonym cells.

    A same-named item in another group, a REDEFINES alias, a
    group-REDEFINES leaf and a MAP/loop binder shadow the operand, with
    crossed kinds (Int vs Bytes) and crossed widths (PIC X(1) vs X(3)),
    for CBL-66, CBL-67 and CBL-68, bare and qualified (OF each group).

    Method (controller decision ONE resolution): every cell compiles the
    same source with the HEAD exe ([CABOL_REVIEW_CLI]) and the MAIN exe
    ([CABOL_MATRIX_BASE]) at -O 1 and default. HEAD refuses with the
    decided code only where the item the lowering reads/writes triggers
    it; everywhere else HEAD == MAIN (same rc, byte-identical UPLC when
    both compile, same refusal text when both refuse). Refusal messages
    are pinned exactly, including the decided D4 column and the PIC the
    lowering's own record reports.

    Round-5-exe note: four CBL-68 cells fail on the round-5 exe, which
    judges the last-match WS homonym instead of the lowering's record:
    h68-alias-mid-short, h68-grpLeaf-bare-X1 and h68-grpLeaf-bare-X3
    (round-5 compiles where HEAD refuses) and h68-alias-mid-exact
    (round-5 refuses "PIC X(1)" where HEAD and MAIN compile). Every
    other cell passes there. CBL-66/67 never differ on the round-5 exe:
    their kind comes from the shared classifier on both, and a
    bare-alias read hooks Unknown (so no refusal and no PIC to name)
    while qualified reads resolve to a WS chain both agree on.

    Round-6 re-pins (user decision 2026-10-30b): the sixteen cells
    whose WS block duplicates N through a REDEFINES alias or a
    group-REDEFINES leaf are refused by the G1 declaration pre-pass,
    so they pin the exact G1 message instead of the round-5
    reference/kind/width outcome. The plain cross-record homonym
    cells (w_GH, w_HG, w_X13) are unaffected: G1 allows them.
*)

open OUnit2

let head_exe =
  match Sys.getenv_opt "CABOL_REVIEW_CLI" with
  | Some e -> e
  | None ->
      failwith
        "reg_CBL66_67_68_homonyms requires CABOL_REVIEW_CLI (the HEAD exe)"

(** Base exe: the pre-lane-34 MAIN compiler at the pinned commit, via
    test/ref_exe.ml ($CABOL_MATRIX_BASE override, else the `make
    reference-exes` cache). *)
let main_exe = Ref_exe.resolve Ref_exe.Homonyms_main

let raw_tmp = Filename.get_temp_dir_name ()

(** Byte-identity switch set (controller decision, lane 60 round 3):
    the CBL62 set, as in reg_CBL62_operand_matrix.ml and
    reg_CBL66_67_68_r7.ml: the totprec switch
    ([CABOL_DEBUG_UPLC_DISABLE=totprec], lane 34),
    [--unchecked=payload-shape] (lane 48 payload-shape gate, passed
    as an argument), [CABOL_DEBUG_D2_DISABLE=1] (lane 57 D2 kind-probe
    drops), [CABOL_DEBUG_P4_ROUNDTRIP_KEEP=1] (lane 57 P4
    roundtrip removals), [CABOL_DEBUG_DATUMNONE_DISABLE=1] (lane 95
    r2 datum-none ignorer dispatch) and
    [CABOL_DEBUG_CONT_MOVE_DISABLE=1] (lane 86 single-use continuation
    move). Only the byte-identity leg of an
    [Identical] comparison compiles the HEAD side with the set; the
    MAIN side, every refusal pin and every other assertion stay
    unswitched, and the evaluated HEAD artifact stays on the gate-on
    dispatch (the datum-none switch would fault Nothing contexts).
    The env assignments are threaded per child process ([~extra_env]);
    the test process environment is never mutated (OUnit2 fails tests
    that change it). *)

let head_sw_args = [ "--unchecked=payload-shape" ]

let compile_with ?(totprec = false) ?(no_d2 = false) ?(keep_p4 = false)
    ?(no_datumnone = false) ?(no_cont_move = false) ?(extra_args = [])
    exe ~source ~opt =
  let path = Filename.temp_file ~temp_dir:raw_tmp "h68" ".cabol" in
  let out = path ^ ".uplc" in
  let oc = open_out path in
  output_string oc source;
  close_out oc;
  let env_names =
    (if totprec then [ "CABOL_DEBUG_UPLC_DISABLE=totprec" ] else [])
    @ (if no_d2 then [ "CABOL_DEBUG_D2_DISABLE=1" ] else [])
    @ (if keep_p4 then [ "CABOL_DEBUG_P4_ROUNDTRIP_KEEP=1" ] else [])
    @ (if no_datumnone then [ "CABOL_DEBUG_DATUMNONE_DISABLE=1" ] else [])
    @ (if no_cont_move then [ "CABOL_DEBUG_CONT_MOVE_DISABLE=1" ] else [])
  in
  let cmd =
    Printf.sprintf "%s%s compile %s -o %s%s%s"
      (if env_names = [] then ""
       else
         "env "
         ^ String.concat " " (List.map Filename.quote env_names)
         ^ " ")
      (Filename.quote exe)
      (Filename.quote path) (Filename.quote out)
      (if opt = "o1" then " -O 1" else "")
      (if extra_args = [] then ""
       else " " ^ String.concat " " (List.map Filename.quote extra_args))
  in
  let ic = Unix.open_process_in (cmd ^ " 2>&1") in
  let buf = Buffer.create 1024 in
  (try
     while true do
       Buffer.add_channel buf ic 1
     done
   with End_of_file -> ());
  let output = Buffer.contents buf in
  let rc =
    match Unix.close_process_in ic with
    | Unix.WEXITED n -> n
    | _ -> 127
  in
  (try Sys.remove path with Sys_error _ -> ());
  (rc, output, out)

let unlink_quiet path = try Sys.remove path with Sys_error _ -> ()

(** The refusal line with any temporary file path normalized away (HEAD
    and MAIN compile different temp files): the first line containing
    "error:", cut to after ".cabol:" when present. *)
let refusal_text output =
  let lines = String.split_on_char '\n' output in
  let cut_after needle line =
    let nn = String.length needle and hn = String.length line in
    let rec go i =
      if i + nn > hn then None
      else if String.sub line i nn = needle then
        Some (String.trim (String.sub line (i + nn) (hn - i - nn)))
      else go (i + 1)
    in
    go 0
  in
  let contains needle hay =
    let nn = String.length needle and hn = String.length hay in
    let rec go i =
      if i + nn > hn then false
      else if String.sub hay i nn = needle then true
      else go (i + 1)
    in
    go 0
  in
  let rec find = function
    | [] -> String.trim output
    | line :: rest ->
        if contains "error:" line then (
          match cut_after ".cabol:" (String.trim line) with
          | Some rest -> rest
          | None -> String.trim line)
        else find rest
  in
  find lines

(** Diagnostic code of a refusal line: the bracketed [CBL-nn] token. *)
let diag_code line =
  match (try Some (String.index line '[') with Not_found -> None) with
  | None -> String.trim line
  | Some i -> (
      match (try Some (String.index_from line i ']') with Not_found -> None) with
      | None -> String.trim line
      | Some j -> String.sub line i (j - i + 1))

let uplc_equal p q =
  try
    let hic = open_in_bin p in
    let mic = open_in_bin q in
    let hn = in_channel_length hic in
    let mn = in_channel_length mic in
    let hs = really_input_string hic hn in
    let ms = really_input_string mic mn in
    close_in hic;
    close_in mic;
    hs = ms
  with Sys_error _ -> false

(** Lane 34 round 7 (controller decision Y2): differential pluc verdict
    for the rules-on assertion. Both compilers see the same source, so
    any well-formed spending arg proves the verdict equal; the absolute
    outcome is irrelevant. A pluc setup failure (exit 2, parse error)
    is harness breakage, never evidence: fail loudly. *)
let eval_txinfo =
  "Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], \
   Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 \
   [], Constr 1 []]], List [], Map [], Map [], Constr 0 [B #00], Map \
   [], List [], Constr 1 [], I 0]"

let eval_arg =
  Printf.sprintf
    "(con data (Constr 0 [%s, Constr 0 [], Constr 1 [Constr 0 [B #00, \
     I 0], Constr 0 [Constr 0 [I 0]]]]))"
    eval_txinfo

(** A pluc fault line carries the evaluated temp file and its own
    layout line ("/tmp/...uplc:LINE:COL: ..."), both of which differ
    between the HEAD and MAIN runs of the same source without any
    semantic difference. The verdict compares the fault kind (or the
    result value on success), never the temp path or layout lines. *)
let verdict_first line =
  let is_digits s =
    String.length s > 0
    && String.for_all (fun ch -> ch >= '0' && ch <= '9') s
  in
  let cut_file s =
    let needle = ".uplc:" in
    let nn = String.length needle and hn = String.length s in
    let rec go i =
      if i + nn > hn then s
      else if String.sub s i nn = needle then
        String.trim (String.sub s (i + nn) (hn - i - nn))
      else go (i + 1)
    in
    go 0
  in
  match String.split_on_char ':' (cut_file (String.trim line)) with
  | a :: b :: rest when is_digits a && is_digits (String.trim b) ->
      String.trim (String.concat ":" rest)
  | _ -> String.trim line

let eval_verdict uplc_path =
  let cmd =
    Printf.sprintf "pluc --timeout 60 %s --arg %s 2>&1"
      (Filename.quote uplc_path) (Filename.quote eval_arg)
  in
  let ic = Unix.open_process_in cmd in
  let buf = Buffer.create 256 in
  (try
     while true do
       Buffer.add_channel buf ic 1
     done
   with End_of_file -> ());
  let output = Buffer.contents buf in
  let rc =
    match Unix.close_process_in ic with
    | Unix.WEXITED n -> n
    | _ -> 127
  in
  let first =
    match String.split_on_char '\n' output with
    | l :: _ -> verdict_first l
    | [] -> ""
  in
  if rc = 2 then
    assert_failure
      (Printf.sprintf "pluc setup failure, not run-time evidence: %s"
         (String.sub output 0 (min 300 (String.length output))));
  (rc, first)

type expectation =
  | HeadRefuses of { code : string; message : string }
  | HeadRefuseMainUnsupported of { code : string; message : string }
  | Identical
  | BothUnsupported
  | HeadCBL77MainCompiles of { message : string }
  (** Lane 39 (CBL-77, user decision 2026-10-30): the cell's bare
      reference is CBL-77 on HEAD while MAIN compiles as before. *)
  | HeadDeclRefusesMainUnsupported of { code : string; message : string }
  (** Round 6 G1 (user decision 2026-10-30b): HEAD refuses the WS
      block at the duplicated declaration (CBL-77 declaration
      pre-pass) while MAIN keeps the old unimplemented write. *)

type cell = {
  cname : string;
  ws : string;
  linkage : string;
  body : string;
  expect : expectation;
  rule : string;
}

let out1 = "       01 OUT PIC X(1) VALUE \" \".\n"

let w_GH =
  "       01 G.\n\
  \          05 N PIC S9(3) VALUE -5.\n\
  \       01 H.\n\
  \          05 N PIC X(3) VALUE \"ABC\".\n" ^ out1

let w_HG =
  "       01 H.\n\
  \          05 N PIC X(3) VALUE \"ABC\".\n\
  \       01 G.\n\
  \          05 N PIC S9(3) VALUE -5.\n" ^ out1

let w_ALIAS =
  "       01 G.\n\
  \          05 BASE PIC 9(3) VALUE 42.\n\
  \          05 N REDEFINES BASE PIC S9(3).\n\
  \       01 H.\n\
  \          05 N PIC X(3) VALUE \"ABC\".\n" ^ out1

let w_ATOP =
  "       01 BASE PIC X(3) VALUE \"ABC\".\n\
  \       01 G.\n\
  \          05 N REDEFINES BASE PIC S9(3).\n\
  \       01 N REDEFINES BASE PIC X(3).\n" ^ out1

let w_AMID =
  "       01 BASE PIC X(3) VALUE \"ABC\".\n\
  \       01 N REDEFINES BASE PIC X(3).\n\
  \       01 H.\n\
  \          05 N PIC X(1) VALUE \"A\".\n" ^ out1

let w_X13 =
  "       01 G.\n\
  \          05 N PIC X(1) VALUE \"A\".\n\
  \       01 H.\n\
  \          05 N PIC X(3) VALUE \"ABC\".\n" ^ out1

let w_GRP9 =
  "       01 N PIC S9(3) VALUE -5.\n\
  \       01 RAW PIC 9(5) VALUE 12345.\n\
  \       01 GRP REDEFINES RAW.\n\
  \          05 N PIC 9(2).\n\
  \       01 H.\n\
  \          05 N PIC X(3) VALUE \"ABC\".\n" ^ out1

let w_GRPA =
  "       01 H.\n\
  \          05 N PIC X(1) VALUE \"A\".\n\
  \       01 RAW PIC X(3) VALUE \"ABC\".\n\
  \       01 GRP REDEFINES RAW.\n\
  \          05 N PIC X(1).\n" ^ out1

let w_GLATE =
  "       01 RAW PIC X(3) VALUE \"ABC\".\n\
  \       01 GRP REDEFINES RAW.\n\
  \          05 N PIC X(1).\n\
  \       01 H.\n\
  \          05 N PIC X(3) VALUE \"XYZ\".\n" ^ out1

let w_GLATE2 =
  "       01 RAW PIC X(1) VALUE \"A\".\n\
  \       01 GRP REDEFINES RAW.\n\
  \          05 N PIC X(3).\n\
  \       01 H.\n\
  \          05 N PIC X(1) VALUE \"A\".\n" ^ out1

let w_MAPK =
  "       01 K PIC S9(3) VALUE -5.\n\
  \       01 V PIC X(3) VALUE \"XYZ\".\n" ^ out1

let w_LOOPK =
  "       01 T PIC 9(3) OCCURS 2 TIMES VALUE 7.\n\
  \       01 K PIC S9(3) VALUE -5.\n" ^ out1

let w_LOOPKX1 =
  "       01 T PIC 9(3) OCCURS 2 TIMES VALUE 7.\n\
  \       01 K PIC X(1) VALUE \"A\".\n" ^ out1

let w_ALIAS_X1 =
  "       01 H.\n\
  \          05 N PIC X(1) VALUE \"A\".\n\
  \       01 BASE PIC X(3) VALUE \"ABC\".\n\
  \       01 N REDEFINES BASE PIC X(3).\n" ^ out1

let lk_mapM =
  "       LINKAGE SECTION.\n\
  \       01 SCRIPT-CONTEXT.\n\
  \       05 TX.\n\
  \          10 FILLER PIC X.\n\
  \       05 RDM.\n\
  \          10 FILLER PIC X.\n\
  \       05 SCRIPT-INFO.\n\
  \          10 DATUM.\n\
  \             15 M MAP-OF BYTESTRING TO BYTESTRING.\n"

let ind lines =
  String.concat "\n" (List.map (fun s -> "           " ^ s) lines)

let if67 op lit =
  ind
    [
      Printf.sprintf "IF %s = %s" op lit;
      "ACCEPT";
      "ELSE";
      "ACCEPT";
      "END-IF.";
      "GOBACK RETURNING OUT.";
    ]

let if66 op =
  ind
    [ Printf.sprintf "IF %s = TRUE" op; "ACCEPT"; "ELSE"; "ACCEPT"; "END-IF.";
      "GOBACK RETURNING OUT." ]

let mv lit dest =
  ind [ Printf.sprintf "MOVE \"%s\" TO %s." lit dest; "GOBACK RETURNING OUT." ]

let mapif cond =
  ind
    [
      "PERFORM VARYING K, V IN M";
      Printf.sprintf "IF %s CONTINUE ELSE CONTINUE END-IF" cond;
      "END-PERFORM.";
      "GOBACK RETURNING OUT.";
    ]

let searchwhen cond stmt =
  ind
    [
      "SEARCH T VARYING K";
      "AT END CONTINUE";
      Printf.sprintf "WHEN %s %s END-SEARCH." cond stmt;
      "GOBACK RETURNING OUT.";
    ]

let searchmv =
  ind
    [
      "SEARCH T VARYING K";
      "AT END CONTINUE";
      "WHEN 1 = 1 MOVE \"ABC\" TO K END-SEARCH.";
      "GOBACK RETURNING OUT.";
    ]

let prog ~ws ~linkage ~body =
  "       IDENTIFICATION DIVISION.\n\
  \       CONTRACT-ID. P.\n\
  \       SCRIPT-PURPOSE. SPENDING.\n\
  \       ENVIRONMENT DIVISION.\n\
  \       CONFIGURATION SECTION.\n\
  \       COMPILER-TARGET. CARDANO-UPLC-V3.\n\
  \       DATA DIVISION.\n\
  \       WORKING-STORAGE SECTION.\n" ^ ws ^ linkage
  ^ "       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n" ^ body
  ^ "\n       END CONTRACT P.\n"

(** Refusal-message pins (HEAD text, D4 column baked in). *)
let m67_NofH_num =
  "16:15: error: [CBL-67] cannot compare alphanumeric N (PIC X(3)) with \
   numeric literal 5"

let m67_NofG_alpha =
  "16:26: error: [CBL-67] cannot compare numeric N (PIC S9(3)) with \
   alphanumeric literal \"A\""

let m66_NofH =
  "16:15: error: [CBL-66] IF condition must be a condition (comparison, \
   condition name, Bool function); got an alphanumeric expression"

let m66_NofG =
  "16:15: error: [CBL-66] IF condition must be a condition (comparison, \
   condition name, Bool function); got an integer expression"

(** Lane 34 round 6 (controller decision 2026-10-29): the MAP key
    binder proves Bytes, so `K = TRUE` is CBL-66. *)
let m66_mapK =
  "24:15: error: [CBL-66] IF condition must be a condition (comparison, \
   condition name, Bool function); got an alphanumeric expression"

let m68_NofH_short =
  "16:19: error: [CBL-68] literal is 1 bytes but N is PIC X(3); use a \
   3-byte literal or PIC X(1)"

let m68_X1_NofG =
  "16:21: error: [CBL-68] literal is 3 bytes but N is PIC X(1); use a \
   1-byte literal or PIC X(3)"


(* Lane-39 CBL-77 pins (user decision 2026-10-30): bare references
   refuse with the approved shape; candidates render in declaration
   order with the shortest unique OF-suffix. *)
let m77_GH_bareN = "16:15: error: [CBL-77] N is ambiguous (N OF G, N OF H); qualify it"
let m77_HG_bareN = "16:15: error: [CBL-77] N is ambiguous (N OF H, N OF G); qualify it"
let m77_h68_grp_bareN = "16:24: error: [CBL-77] N is ambiguous (N OF G, N OF H); qualify it"
let m77_h68_grp_bareN_exact = "16:26: error: [CBL-77] N is ambiguous (N OF G, N OF H); qualify it"
(* Round-6 G1 declaration-refusal pins (user decision 2026-10-30b):
   the WS blocks above that duplicate N through a REDEFINES alias or
   a group-REDEFINES leaf are refused at the second declaration. *)
let m77g1_alias = "13:14: error: [CBL-77] N is also declared as a REDEFINES item (N OF G); rename one"
let m77g1_atop = "12:11: error: [CBL-77] N is a REDEFINES item and is also declared as N OF G; rename one"
let m77g1_amid = "12:14: error: [CBL-77] N is also declared as a REDEFINES item (N); rename one"
let m77g1_aliasx1 = "12:11: error: [CBL-77] N is a REDEFINES item and is also declared as N OF H; rename one"
let m77g1_grp9 = "12:14: error: [CBL-77] N is a group-REDEFINES item and is also declared as (N, N OF H); rename one"
let m77g1_grpa = "13:14: error: [CBL-77] N is a group-REDEFINES item and is also declared as N OF H; rename one"
let m77g1_glate = "13:14: error: [CBL-77] N is also declared as a group-REDEFINES item (N OF GRP); rename one"

let cells =
  [
    (* CBL-67: same-named items in two groups, crossed kinds. *)
    {
      cname = "h67-grp-NofH-num";
      ws = w_GH;
      linkage = "";
      body = if67 "N OF H" "5";
      expect = HeadRefuses { code = "CBL-67"; message = m67_NofH_num };
      rule = "lowering reads H.N (Bytes X(3)); decided CBL-67";
    };
    {
      cname = "h67-grp-NofG-alpha";
      ws = w_GH;
      linkage = "";
      body = if67 "N OF G" "\"A\"";
      expect = HeadRefuses { code = "CBL-67"; message = m67_NofG_alpha };
      rule = "lowering reads G.N (S9); decided CBL-67";
    };
    {
      cname = "h67-grp-bareN-num";
      ws = w_GH;
      linkage = "";
      body = if67 "N" "5";
      expect = HeadCBL77MainCompiles { message = m77_GH_bareN };
      rule =
        "lane 39: bare N is CBL-77 (G.N, H.N); MAIN compiles (no lane-36 checks)";
    };
    {
      cname = "h67-grp-HG-bareN-alpha";
      ws = w_HG;
      linkage = "";
      body = if67 "N" "\"A\"";
      expect = HeadCBL77MainCompiles { message = m77_HG_bareN };
      rule =
        "lane 39: bare N is CBL-77 (H.N, G.N); MAIN compiles (no lane-36 checks)";
    };
    {
      cname = "h67-grp-HG-bareN-num";
      ws = w_HG;
      linkage = "";
      body = if67 "N" "5";
      expect = HeadCBL77MainCompiles { message = m77_HG_bareN };
      rule =
        "lane 39: bare N is CBL-77 (H.N, G.N); MAIN compiles (no lane-36 checks)";
    };
    {
      cname = "h67-grp-bareN-samekind";
      ws = w_GH;
      linkage = "";
      body = if67 "N" "\"A\"";
      expect = HeadCBL77MainCompiles { message = m77_GH_bareN };
      rule =
        "lane 39: bare N is CBL-77 (G.N, H.N); MAIN compiles (no lane-36 checks)";
    };
    (* CBL-67: REDEFINES alias shadowing. *)
    {
      cname = "h67-alias-NofH-num";
      ws = w_ALIAS;
      linkage = "";
      body = if67 "N OF H" "5";
      expect = HeadCBL77MainCompiles { message = m77g1_alias };
      rule =
        "round 6 G1(b) (user decision 2026-10-30b): N is duplicated via \
         a REDEFINES alias; HEAD refuses at the second declaration, \
         MAIN compiles as before";
    };
    {
      cname = "h67-alias-NofG-alpha";
      ws = w_ALIAS;
      linkage = "";
      body = if67 "N OF G" "\"A\"";
      expect = HeadCBL77MainCompiles { message = m77g1_alias };
      rule =
        "round 6 G1(b) (user decision 2026-10-30b): N is duplicated via \
         a REDEFINES alias; HEAD refuses at the second declaration, \
         MAIN compiles as before";
    };
    {
      cname = "h67-alias-bareN";
      ws = w_ALIAS;
      linkage = "";
      body = if67 "N" "\"A\"";
      expect = HeadCBL77MainCompiles { message = m77g1_alias };
      rule =
        "round 6 G1(b) (user decision 2026-10-30b): N is duplicated via \
         a REDEFINES alias; HEAD refuses at the second declaration, \
         MAIN compiles as before";
    };
    {
      cname = "h67-aliasTop-NofG";
      ws = w_ATOP;
      linkage = "";
      body = if67 "N OF G" "\"A\"";
      expect = HeadCBL77MainCompiles { message = m77g1_atop };
      rule =
        "round 6 G1(b) (user decision 2026-10-30b): top-level N \
         duplicates the G REDEFINES alias; HEAD refuses at the second \
         declaration, MAIN compiles as before";
    };
    {
      cname = "h67-aliasTop-bareN";
      ws = w_ATOP;
      linkage = "";
      body = if67 "N" "\"A\"";
      expect = HeadCBL77MainCompiles { message = m77g1_atop };
      rule =
        "round 6 G1(b) (user decision 2026-10-30b): top-level N \
         duplicates the G REDEFINES alias; HEAD refuses at the second \
         declaration, MAIN compiles as before";
    };
    (* CBL-67: group-REDEFINES leaf and binders. *)
    {
      cname = "h67-grpLeaf-NofGRP";
      ws = w_GRP9;
      linkage = "";
      body = if67 "N OF GRP" "\"A\"";
      expect = HeadCBL77MainCompiles { message = m77g1_grp9 };
      rule =
        "round 6 G1(b) (user decision 2026-10-30b): N is duplicated via \
         a group-REDEFINES leaf; HEAD refuses at the second \
         declaration, MAIN compiles as before";
    };
    {
      cname = "h67-grpLeaf-NofH";
      ws = w_GRP9;
      linkage = "";
      body = if67 "N OF H" "5";
      expect = HeadCBL77MainCompiles { message = m77g1_grp9 };
      rule =
        "round 6 G1(b) (user decision 2026-10-30b): N is duplicated via \
         a group-REDEFINES leaf; HEAD refuses at the second \
         declaration, MAIN compiles as before";
    };
    {
      cname = "h67-grpLeaf-bareN";
      ws = w_GRP9;
      linkage = "";
      body = if67 "N" "\"A\"";
      expect = HeadCBL77MainCompiles { message = m77g1_grp9 };
      rule =
        "round 6 G1(b) (user decision 2026-10-30b): N is duplicated via \
         a group-REDEFINES leaf; HEAD refuses at the second \
         declaration, MAIN compiles as before";
    };
    {
      cname = "h67-mapK";
      ws = w_MAPK;
      linkage = lk_mapM;
      body = mapif "K = \"A\"";
      expect = Identical;
      rule = "use-site hook Unknown (MAP binder); WS S9 homonym not judged";
    };
    {
      cname = "h67-loopK";
      ws = w_LOOPK;
      linkage = "";
      body = searchwhen "K = \"A\"" "MOVE \"T\" TO OUT";
      expect =
        HeadRefuses
          {
            code = "CBL-67";
            message =
              "16:23: error: [CBL-67] cannot compare K (numeric) with \
               alphanumeric literal \"A\"";
          };
      rule =
        "lane 34 round 9 (N4): SEARCH VARYING K binds the integer index \
         TLet the lowering reads, so the WHEN comparison is decided on \
         Int and refuses; MAIN assumes Unknown and compiles";
    };
    (* CBL-66: = TRUE on definite non-Bool vs Unknown/binder reads. *)
    {
      cname = "h66-grp-NofH";
      ws = w_GH;
      linkage = "";
      body = if66 "N OF H";
      expect = HeadRefuses { code = "CBL-66"; message = m66_NofH };
      rule = "lowering reads H.N (Bytes); decided CBL-66";
    };
    {
      cname = "h66-grp-NofG";
      ws = w_GH;
      linkage = "";
      body = if66 "N OF G";
      expect = HeadRefuses { code = "CBL-66"; message = m66_NofG };
      rule = "lowering reads G.N (S9); decided CBL-66";
    };
    {
      cname = "h66-grp-bareN";
      ws = w_GH;
      linkage = "";
      body = if66 "N";
      expect = HeadCBL77MainCompiles { message = m77_GH_bareN };
      rule =
        "lane 39: bare N is CBL-77 (G.N, H.N); MAIN compiles (no lane-36 checks)";
    };
    {
      cname = "h66-aliasTop-bareN";
      ws = w_ATOP;
      linkage = "";
      body = if66 "N";
      expect = HeadCBL77MainCompiles { message = m77g1_atop };
      rule =
        "round 6 G1(b) (user decision 2026-10-30b): top-level N \
         duplicates the G REDEFINES alias; HEAD refuses at the second \
         declaration, MAIN compiles as before";
    };
    {
      cname = "h66-grpLeaf-NofGRP";
      ws = w_GRP9;
      linkage = "";
      body = if66 "N OF GRP";
      expect = HeadCBL77MainCompiles { message = m77g1_grp9 };
      rule =
        "round 6 G1(b) (user decision 2026-10-30b): N is duplicated via \
         a group-REDEFINES leaf; HEAD refuses at the second \
         declaration, MAIN compiles as before";
    };
    {
      cname = "h66-mapK";
      ws = w_MAPK;
      linkage = lk_mapM;
      body = mapif "K = TRUE";
      expect = HeadRefuses { code = "CBL-66"; message = m66_mapK };
      rule = "lane 34 round 6: use-site hook Bytes (MAP binder proves \
              its MAP-OF kind); WS S9 homonym not judged";
    };
    {
      cname = "h66-loopK";
      ws = w_LOOPK;
      linkage = "";
      body = searchwhen "K = TRUE" "MOVE \"T\" TO OUT";
      expect =
        HeadRefuses
          {
            code = "CBL-66";
            message =
              "16:17: error: [CBL-66] SEARCH WHEN condition must be a \
               condition (comparison, condition name, Bool function); got \
               an integer expression";
          };
      rule =
        "lane 34 round 9 (N4): SEARCH VARYING K binds the integer index \
         TLet the lowering reads, so WHEN K = TRUE is an integer \
         expression and refuses; MAIN assumes Unknown and compiles";
    };
    (* CBL-68: crossed widths, bare and qualified. *)
    {
      cname = "h68-grp-NofH-short";
      ws = w_GH;
      linkage = "";
      body = mv "A" "N OF H";
      expect =
        HeadRefuseMainUnsupported
          { code = "CBL-68"; message = m68_NofH_short };
      rule = "lowering would write H.N (X(3)); decided CBL-68";
    };
    {
      cname = "h68-grp-NofH-exact";
      ws = w_GH;
      linkage = "";
      body = mv "ABC" "N OF H";
      expect = BothUnsupported;
      rule = "exact width: both reach the unimplemented qualified MOVE";
    };
    {
      cname = "h68-grp-X1-NofG";
      ws = w_X13;
      linkage = "";
      body = mv "ABC" "N OF G";
      expect =
        HeadRefuseMainUnsupported
          { code = "CBL-68"; message = m68_X1_NofG };
      rule = "lowering would write G.N (X(1)); decided CBL-68";
    };
    {
      cname = "h68-grp-bareN-short";
      ws = w_X13;
      linkage = "";
      body = mv "A" "N";
      expect = HeadCBL77MainCompiles { message = m77_h68_grp_bareN };
      rule =
        "lane 39: bare N is CBL-77 (G.N, H.N); MAIN compiles (no lane-36 checks)";
    };
    {
      cname = "h68-grp-bareN-exact";
      ws = w_X13;
      linkage = "";
      body = mv "ABC" "N";
      expect = HeadCBL77MainCompiles { message = m77_h68_grp_bareN_exact };
      rule =
        "lane 39: bare N is CBL-77 (G.N, H.N); MAIN compiles (no lane-36 checks)";
    };
    {
      cname = "h68-alias-mid-short";
      ws = w_AMID;
      linkage = "";
      body = mv "A" "N";
      expect = HeadCBL77MainCompiles { message = m77g1_amid };
      rule =
        "round 6 G1(b) (user decision 2026-10-30b): 01-level N \
         duplicates the H.N plain item via a REDEFINES alias; HEAD \
         refuses at the second declaration, MAIN compiles as before";
    };
    {
      cname = "h68-alias-mid-exact";
      ws = w_AMID;
      linkage = "";
      body = mv "ABC" "N";
      expect = HeadCBL77MainCompiles { message = m77g1_amid };
      rule =
        "round 6 G1(b) (user decision 2026-10-30b): 01-level N \
         duplicates the H.N plain item via a REDEFINES alias; HEAD \
         refuses at the second declaration, MAIN compiles as before";
    };
    {
      cname = "h68-grpLeaf-bare-X1";
      ws = w_GLATE;
      linkage = "";
      body = mv "ABC" "N";
      expect = HeadCBL77MainCompiles { message = m77g1_glate };
      rule =
        "round 6 G1(b) (user decision 2026-10-30b): N is duplicated via \
         a group-REDEFINES leaf; HEAD refuses at the second \
         declaration, MAIN compiles as before";
    };
    {
      cname = "h68-grpLeaf-bare-X3";
      ws = w_GLATE2;
      linkage = "";
      body = mv "A" "N";
      expect = HeadCBL77MainCompiles { message = m77g1_glate };
      rule =
        "round 6 G1(b) (user decision 2026-10-30b): N is duplicated via \
         a group-REDEFINES leaf; HEAD refuses at the second \
         declaration, MAIN compiles as before";
    };
    {
      cname = "h68-grpLeaf-NofGRP";
      ws = w_GRPA;
      linkage = "";
      body = mv "ABC" "N OF GRP";
      expect =
        HeadDeclRefusesMainUnsupported
          { code = "CBL-77"; message = m77g1_grpa };
      rule =
        "round 6 G1(b) (user decision 2026-10-30b): N is duplicated via \
         a group-REDEFINES leaf; HEAD refuses at the second \
         declaration, MAIN keeps the unimplemented qualified write";
    };
    {
      cname = "h68-loopK";
      ws = w_LOOPKX1;
      linkage = "";
      body = searchmv;
      expect = Identical;
      rule = "MOVE writes the SEARCH binder, not WS K (X(1)); silent both";
    };
    {
      cname = "h68-aliasTop-exact";
      ws = w_ALIAS_X1;
      linkage = "";
      body = mv "ABC" "N";
      expect = HeadCBL77MainCompiles { message = m77g1_aliasx1 };
      rule =
        "round 6 G1(b) (user decision 2026-10-30b): top-level N is a \
         REDEFINES alias duplicating H.N; HEAD refuses at the second \
         declaration, MAIN compiles as before";
    };
  ]

let contains needle hay =
  let nn = String.length needle and hn = String.length hay in
  let rec go i =
    if i + nn > hn then false
    else if String.sub hay i nn = needle then true
    else go (i + 1)
  in
  go 0

let run_cell (c : cell) _ =
  let source = prog ~ws:c.ws ~linkage:c.linkage ~body:c.body in
  List.iter
    (fun opt ->
      let h_rc, h_out, h_uplc = compile_with head_exe ~source ~opt in
      let m_rc, m_out, m_uplc = compile_with main_exe ~source ~opt in
      let tag = Printf.sprintf "%s@%s" c.cname opt in
      (match c.expect with
      | HeadRefuses { code; message } ->
          assert_bool
            (Printf.sprintf "%s: HEAD compiles, want %s" tag code)
            (h_rc <> 0);
          assert_equal ~msg:(tag ^ ": code") ("[" ^ code ^ "]")
            (diag_code (refusal_text h_out));
          assert_equal ~msg:(tag ^ ": message") message
            (refusal_text h_out);
          assert_equal ~msg:(tag ^ ": MAIN refuses") 0 m_rc;
          unlink_quiet h_uplc;
          unlink_quiet m_uplc
      | HeadRefuseMainUnsupported { code; message } ->
          assert_bool
            (Printf.sprintf "%s: HEAD compiles, want %s" tag code)
            (h_rc <> 0);
          assert_equal ~msg:(tag ^ ": code") ("[" ^ code ^ "]")
            (diag_code (refusal_text h_out));
          assert_equal ~msg:(tag ^ ": message") message
            (refusal_text h_out);
          assert_bool (tag ^ ": MAIN compiles, want unsupported") (m_rc <> 0);
          assert_bool (tag ^ ": MAIN text")
            (contains "not yet implemented" m_out);
          unlink_quiet h_uplc;
          unlink_quiet m_uplc
      | HeadDeclRefusesMainUnsupported { code; message } ->
          assert_bool
            (Printf.sprintf "%s: HEAD compiles, want %s" tag code)
            (h_rc <> 0);
          assert_equal ~msg:(tag ^ ": code") ("[" ^ code ^ "]")
            (diag_code (refusal_text h_out));
          assert_equal ~msg:(tag ^ ": message") message
            (refusal_text h_out);
          assert_bool (tag ^ ": MAIN compiles, want unsupported") (m_rc <> 0);
          assert_bool (tag ^ ": MAIN text")
            (contains "not yet implemented" m_out);
          unlink_quiet h_uplc;
          unlink_quiet m_uplc
      | Identical ->
          assert_equal ~msg:(tag ^ " compile rc") m_rc h_rc;
          assert_equal ~msg:(tag ^ ": MAIN refuses") 0 h_rc;
          (* Lane 34 round 7 (controller decision Y2): the rules-on
             assertion — HEAD with the precision rules on has the same
             rc (above) and the same pluc verdict as MAIN. *)
          let h_verdict = eval_verdict h_uplc in
          let m_verdict = eval_verdict m_uplc in
          (* Byte identity with the switch set: HEAD must reproduce
             the pre-lane-34 MAIN bytes exactly (the payload-shape
             gate, the D2/P4 drops and the datum-none dispatch are the
             post-base codegen deltas reachable by these cells' shapes;
             other certifying/proposing programs differ even with the
             set, review r1 N2). The switched artifact is compare-only;
             evaluation stays on the gate-on h_uplc above. *)
          let _, _, s_uplc =
            compile_with head_exe ~source ~opt ~totprec:true ~no_d2:true
              ~keep_p4:true ~no_datumnone:true ~no_cont_move:true
              ~extra_args:head_sw_args
          in
          let eq = uplc_equal s_uplc m_uplc in
          unlink_quiet h_uplc;
          unlink_quiet m_uplc;
          unlink_quiet s_uplc;
          assert_equal ~msg:(tag ^ ": pluc verdict differs") m_verdict
            h_verdict;
          assert_bool (tag ^ ": UPLC bytes differ") eq
      | BothUnsupported ->
          assert_bool (tag ^ ": HEAD compiles, want unsupported") (h_rc <> 0);
          assert_bool (tag ^ ": MAIN compiles, want unsupported") (m_rc <> 0);
          unlink_quiet h_uplc;
          unlink_quiet m_uplc;
          assert_equal ~msg:(tag ^ ": refusal") (refusal_text m_out)
            (refusal_text h_out)
      | HeadCBL77MainCompiles { message } ->
          assert_bool (tag ^ ": HEAD compiles, want CBL-77") (h_rc <> 0);
          assert_equal ~msg:(tag ^ ": code") "[CBL-77]"
            (diag_code (refusal_text h_out));
          assert_equal ~msg:(tag ^ ": message") message
            (refusal_text h_out);
          assert_equal ~msg:(tag ^ ": MAIN refuses") 0 m_rc;
          unlink_quiet h_uplc;
          unlink_quiet m_uplc))
    [ "o1"; "default" ]

let test_counts _ =
  let n = List.length cells in
  Printf.printf "cells=%d\n" n;
  assert_equal ~msg:"cell count" 35 n

let suite =
  "reg_CBL66_67_68_homonyms"
  >::: ("counts" >:: test_counts)
       :: List.map (fun c -> ("cell " ^ c.cname) >:: run_cell c) cells

let () = run_test_tt_main suite
