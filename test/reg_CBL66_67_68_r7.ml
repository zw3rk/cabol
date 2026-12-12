(** reg_CBL66_67_68_r7 — lane 36 round 7 (M1/M2/M3) cells.

    M1: a condition name is an implicit comparison of its parent with
    its VALUE — a proven kind mismatch is CBL-67 at the reference, in
    every condition position (IF, PERFORM UNTIL, EVALUATE WHEN,
    NOT/AND/OR share one lowering). M2: CBL-68 runs only after the
    destination's higher-precedence checks, so an unsubscripted table
    destination reports CBL-62 exactly as L37F (code, message, span +1
    per D4). M3: a subscripted destination is judged by the element
    declaration the write resolves — a width-mismatched literal on a
    PIC X element is CBL-68; shapes with no single element
    declaration stay silent.

    Method: every cell compiles the same source with the HEAD exe
    ([CABOL_REVIEW_CLI]) and the lane-37 final exe ([CABOL_LANE37_F])
    at -O 1 and default. HEAD refuses with the decided code only
    where the item the lowering reads/writes triggers it; everywhere
    else HEAD == L37F (same rc, byte-identical UPLC when both compile,
    same refusal up to the decided D4 column when both refuse).
    The byte-identity leg compiles the HEAD side with the lane-48/57
    bisection switches (see [head_sw_env]/[head_sw_args]); refusal pins
    use the plain gate-on command. Refusal messages are pinned exactly,
    including the decided D4 column. The M1 hint line is pinned as a
    substring.

    Round-6-exe note: every M1/M2-fixed/M3-new cell fails on the
    round-6 exe (verified once, manually): M1 cells compile there,
    M2 alias/group-leaf cells report CBL-68 there, M3 element cells
    compile there.
*)

open OUnit2

let head_exe =
  match Sys.getenv_opt "CABOL_REVIEW_CLI" with
  | Some e -> e
  | None ->
      failwith "reg_CBL66_67_68_r7 requires CABOL_REVIEW_CLI (the HEAD exe)"

(** Base exe: the lane-37 final compiler at the pinned commit, via
    test/ref_exe.ml ($CABOL_LANE37_F override, else the `make
    reference-exes` cache). *)
let base_exe = Ref_exe.resolve Ref_exe.Lane37_f

let raw_tmp = Filename.get_temp_dir_name ()

(** Lane 60 round 2 (controller decision on the round-1 blocker): [~extra_env]
    prefixes the child command with [env] assignments, so the switches below
    affect only that compiler run. The test process environment is never
    mutated (OUnit2 fails tests that change it). Same shape as
    reg_CBL62_operand_matrix.ml [run_cli]. *)
let compile_with ?(extra_env = []) ?(extra_args = []) exe ~source ~opt =
  let path = Filename.temp_file ~temp_dir:raw_tmp "r7" ".cabol" in
  let out = path ^ ".uplc" in
  let oc = open_out path in
  output_string oc source;
  close_out oc;
  let cmd =
    String.concat " "
      ((if extra_env = [] then []
        else [ "env" ] @ List.map Filename.quote extra_env)
      @ [
          Filename.quote exe;
          "compile";
          Filename.quote path;
          "-o";
          Filename.quote out;
        ]
      @ (if opt = "o1" then [ "-O"; "1" ] else [])
      @ List.map Filename.quote extra_args)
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
    and L37F compile different temp files): the first line containing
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
    | line :: rest -> (
        if contains "error:" line then (
          match cut_after ".cabol:" (String.trim line) with
          | Some rest -> rest
          | None -> String.trim line)
        else find rest)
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

let contains needle hay =
  let nn = String.length needle and hn = String.length hay in
  let rec go i =
    if i + nn > hn then false
    else if String.sub hay i nn = needle then true
    else go (i + 1)
  in
  go 0

(** Byte-identity switch set (controller decision on the round-1 blocker;
    same situation as the CBL62 matrix byte-identity invariants, lanes 48
    and 57, plus lane 60 round 3 P4): the HEAD side of an [Identical]
    comparison compiles with the totprec switch
    ([CABOL_DEBUG_UPLC_DISABLE=totprec], lane 34),
    [--unchecked=payload-shape] (lane 48 payload-shape gate),
    [CABOL_DEBUG_D2_DISABLE=1] (lane 57 D2 kind-probe drops, user decision
    2026-11-05), [CABOL_DEBUG_P4_ROUNDTRIP_KEEP=1] (lane 57 P4
    roundtrip removals, controller decision lane 60 round 3) and
    [CABOL_DEBUG_DATUMNONE_DISABLE=1] (lane 95 r2 datum-none ignorer
    dispatch) and [CABOL_DEBUG_CONT_MOVE_DISABLE=1] (lane 86
    single-use continuation move), so the switched HEAD bytes
    reproduce the pre-delta L37F
    bytes. The L37F side stays unswitched, and every refusal-message pin
    and every other assertion is untouched. The switched artifacts are
    compare-only. The env assignments are threaded per child process
    ([~extra_env]); the test process environment is never mutated. *)
let head_sw_env =
  [
    "CABOL_DEBUG_UPLC_DISABLE=totprec";
    "CABOL_DEBUG_D2_DISABLE=1";
    "CABOL_DEBUG_P4_ROUNDTRIP_KEEP=1";
    "CABOL_DEBUG_DATUMNONE_DISABLE=1";
    "CABOL_DEBUG_CONT_MOVE_DISABLE=1";
  ]

let head_sw_args = [ "--unchecked=payload-shape" ]

type expectation =
  | HeadRefuses of { code : string; message : string; hint : string }
  | BothRefuse of { head_message : string; base_message : string }
  | Identical

type cell = {
  cname : string;
  ws : string;
  linkage : string;
  body : string;
  expect : expectation;
  rule : string;
}

let prog ~ws ~linkage ~body =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       SCRIPT-PURPOSE. SPENDING.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n"
  ^ ws ^ linkage
  ^ "       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n" ^ body
  ^ "       END CONTRACT PROBE.\n"

(** M1/M2/M3 refusal-message pins (HEAD text, decided D4 column). *)

let m1_tail =
  "error: [CBL-67] cannot compare alphanumeric N (PIC X) with numeric \
   condition value 1 (88 MATCHED)"

let m1_hint = "hint: use 88 MATCHED VALUE \"1\", or a PIC 9 parent"

let m1_if = "13:15: " ^ m1_tail
let m1_until = "13:26: " ^ m1_tail
let m1_eval = "14:21: " ^ m1_tail
let m1_not = "13:19: " ^ m1_tail

let m76_head =
  "10:25: error: [CBL-76] condition MATCHED of numeric item N (PIC 9) \
   cannot have the alphanumeric VALUE \"a\"; hint: use a numeric VALUE, \
   or declare N PIC X(n)"

let m76_base =
  "10:24: error: [CBL-76] condition MATCHED of numeric item N (PIC 9) \
   cannot have the alphanumeric VALUE \"a\"; hint: use a numeric VALUE, \
   or declare N PIC X(n)"

let m62_alias_head =
  "13:24: error: [CBL-62] N is a table field (N OCCURS 2); use N(n)"

let m62_alias_base =
  "13:23: error: [CBL-62] N is a table field (N OCCURS 2); use N(n)"

let m62_grpleaf_head =
  "14:24: error: [CBL-62] N is a table field (N OCCURS 2); use N(n)"

let m62_grpleaf_base =
  "14:23: error: [CBL-62] N is a table field (N OCCURS 2); use N(n)"

let m62_plain_head =
  "12:24: error: [CBL-62] N is a table field (N OCCURS 2); use N(n)"

let m62_plain_base =
  "12:23: error: [CBL-62] N is a table field (N OCCURS 2); use N(n)"

let m57_head n =
  Printf.sprintf
    "%s: error: [CBL-57] LK-X is a LINKAGE item (read-only transaction \
     input); MOVE it into a WORKING-STORAGE item and write that."
    n

let m68_elem_full =
  "12:19: error: [CBL-68] literal is 1 bytes but N is PIC X(3); use a \
   3-byte literal or PIC X(1)"

let m68_grpf_full =
  "13:19: error: [CBL-68] literal is 1 bytes but F is PIC X(3); use a \
   3-byte literal or PIC X(1)"

let lk_rec =
  "       LINKAGE SECTION.\n       01 SCRIPT-CONTEXT.\n       05 FILLER \
   PIC X(1).\n       05 FILLER PIC X(1).\n       05 SCRIPT-INFO.\n       10 \
   INPUT-DATA.\n"

let ws_m1 = "       01 N PIC X VALUE \"a\".\n       88 MATCHED VALUE 1.\n"
let ws_m1_int = "       01 N PIC 9 VALUE 0.\n       88 MATCHED VALUE \"a\".\n"
let ws_m1_unk = "       01 N VALUE 1.\n       88 MATCHED VALUE \"a\".\n"

let if_matched =
  "           IF MATCHED\n               GOBACK RETURNING 7\n           ELSE\n               GOBACK RETURNING 8\n           END-IF.\n"

let until_matched =
  "           PERFORM UNTIL MATCHED\n               GOBACK RETURNING 7\n           END-PERFORM.\n"

let eval_matched =
  "           EVALUATE TRUE\n               WHEN MATCHED\n                   GOBACK RETURNING 7\n               WHEN OTHER\n                   GOBACK RETURNING 8\n           END-EVALUATE.\n"

let not_matched =
  "           IF NOT MATCHED\n               GOBACK RETURNING 7\n           ELSE\n               GOBACK RETURNING 8\n           END-IF.\n"

let cells =
  [
    (* M1: Bytes parent + numeric 88 VALUE, every condition position. *)
    {
      cname = "r7-m1-if";
      ws = ws_m1;
      linkage = "";
      body = if_matched;
      expect = HeadRefuses { code = "CBL-67"; message = m1_if; hint = m1_hint };
      rule = "IF MATCHED is the parent/VALUE comparison; decided CBL-67";
    };
    {
      cname = "r7-m1-until";
      ws = ws_m1;
      linkage = "";
      body = until_matched;
      expect =
        HeadRefuses { code = "CBL-67"; message = m1_until; hint = m1_hint };
      rule = "PERFORM UNTIL MATCHED shares the lowering; decided CBL-67";
    };
    {
      cname = "r7-m1-eval";
      ws = ws_m1;
      linkage = "";
      body = eval_matched;
      expect =
        HeadRefuses { code = "CBL-67"; message = m1_eval; hint = m1_hint };
      rule = "EVALUATE WHEN MATCHED shares the lowering; decided CBL-67";
    };
    {
      cname = "r7-m1-not";
      ws = ws_m1;
      linkage = "";
      body = not_matched;
      expect =
        HeadRefuses { code = "CBL-67"; message = m1_not; hint = m1_hint };
      rule = "IF NOT MATCHED shares the lowering; decided CBL-67";
    };
    (* M1: numeric parent + non-numeric 88 VALUE stays CBL-76. *)
    {
      cname = "r7-m1-int-alpha";
      ws = ws_m1_int;
      linkage = "";
      body = if_matched;
      expect = BothRefuse { head_message = m76_head; base_message = m76_base };
      rule = "numeric parent + alpha 88: CBL-76 runs first, on both";
    };
    (* M1: Unknown parent stays lenient, L37F bytes. *)
    {
      cname = "r7-m1-unknown";
      ws = ws_m1_unk;
      linkage = "";
      body = if_matched;
      expect = Identical;
      rule = "PIC-less numeric parent is Unknown; lenient, same bytes";
    };
    (* M2: unsubscripted table destinations report CBL-62 as L37F. *)
    {
      cname = "r7-m2-alias";
      ws =
        "       01 X PIC X(6) VALUE \"ABCDEF\".\n       01 N REDEFINES X PIC \
         X(3) OCCURS 2 TIMES.\n";
      linkage = "";
      body = "           MOVE \"A\" TO N.\n           GOBACK RETURNING 7.\n";
      expect =
        BothRefuse
          { head_message = m62_alias_head; base_message = m62_alias_base };
      rule = "own OCCURS alias dest: CBL-68 after CBL-62; CBL-62 wins";
    };
    {
      cname = "r7-m2-grpleaf";
      ws =
        "       01 X PIC X(6) VALUE \"ABCDEF\".\n       01 GRP REDEFINES \
         X.\n       05 N PIC X(3) OCCURS 2 TIMES.\n";
      linkage = "";
      body = "           MOVE \"A\" TO N.\n           GOBACK RETURNING 7.\n";
      expect =
        BothRefuse
          { head_message = m62_grpleaf_head; base_message = m62_grpleaf_base };
      rule = "group-leaf OCCURS dest: CBL-68 after CBL-62; CBL-62 wins";
    };
    {
      cname = "r7-m2-plain";
      ws = "       01 N PIC X(3) OCCURS 2 TIMES VALUE \"ABC\".\n";
      linkage = "";
      body = "           MOVE \"A\" TO N.\n           GOBACK RETURNING 7.\n";
      expect =
        BothRefuse
          { head_message = m62_plain_head; base_message = m62_plain_base };
      rule = "plain OCCURS dest still CBL-62 on both (reorder guard)";
    };
    {
      cname = "r7-m2-linkage";
      ws = "       01 N PIC X(3) VALUE \"ABC\".\n";
      linkage = lk_rec ^ "       15 LK-X PIC X(3) OCCURS 2 TIMES.\n";
      body = "           MOVE \"A\" TO LK-X.\n           GOBACK RETURNING 7.\n";
      expect =
        BothRefuse
          {
            head_message = m57_head "19:24";
            base_message = m57_head "19:23";
          };
      rule = "LINKAGE table dest: CBL-57 first, as before";
    };
    (* M3: subscripted destinations judge the written element. *)
    {
      cname = "r7-m3-elem";
      ws = "       01 N PIC X(3) OCCURS 2 TIMES VALUE \"ABC\".\n";
      linkage = "";
      body =
        "           MOVE \"A\" TO N(1).\n           GOBACK RETURNING N(1).\n";
      expect =
        HeadRefuses { code = "CBL-68"; message = m68_elem_full; hint = "" };
      rule = "1-byte MOVE onto a PIC X(3) element; decided CBL-68";
    };
    {
      cname = "r7-m3-grpfield";
      ws = "       01 T OCCURS 2 TIMES.\n       05 F PIC X(3).\n";
      linkage = "";
      body =
        "           MOVE \"A\" TO F(1).\n           GOBACK RETURNING F(1).\n";
      expect =
        HeadRefuses { code = "CBL-68"; message = m68_grpf_full; hint = "" };
      rule = "1-byte MOVE onto F(1) of an OCCURS group; decided CBL-68";
    };
    {
      cname = "r7-m3-exact";
      ws = "       01 N PIC X(3) OCCURS 2 TIMES VALUE \"ABC\".\n";
      linkage = "";
      body =
        "           MOVE \"ABC\" TO N(1).\n           GOBACK RETURNING N(1).\n";
      expect = Identical;
      rule = "exact-width MOVE onto the element; accepted, bytes unchanged";
    };
    {
      cname = "r7-m3-var";
      ws =
        "       01 N PIC X(3) OCCURS 2 TIMES VALUE \"ABC\".\n       01 M PIC \
         X(3) VALUE \"DEF\".\n";
      linkage = "";
      body = "           MOVE M TO N(1).\n           GOBACK RETURNING N(1).\n";
      expect = Identical;
      rule = "variable MOVE onto the element; unchanged";
    };
    {
      cname = "r7-m3-qualsub";
      ws = "       01 T.\n       05 F PIC X(3) VALUE \"ABC\".\n";
      linkage = "";
      body = "           MOVE \"A\" TO F OF T(1).\n           GOBACK RETURNING 7.\n";
      expect =
        BothRefuse
          {
            head_message =
              "CPS transformation error: Unsupported pattern: Qualified \
               array field assignment in MOVE not yet implemented";
            base_message =
              "CPS transformation error: Unsupported pattern: Qualified \
               array field assignment in MOVE not yet implemented";
          };
      rule = "qualified subscripted write stays unimplemented on both";
    };
    {
      cname = "r7-m3-linkage-elem";
      ws = "       01 N PIC X(3) VALUE \"ABC\".\n";
      linkage = lk_rec ^ "       15 LK-X PIC X(3) OCCURS 2 TIMES.\n";
      body = "           MOVE \"A\" TO LK-X(1).\n           GOBACK RETURNING 7.\n";
      expect =
        BothRefuse
          {
            head_message = m57_head "19:24";
            base_message = m57_head "19:23";
          };
      rule = "LINKAGE element dest: CBL-57 first, as before";
    };
    {
      cname = "r7-m3-alias-sub";
      ws =
        "       01 X PIC X(6) VALUE \"ABCDEF\".\n       01 N REDEFINES X PIC \
         X(3) OCCURS 2 TIMES.\n";
      linkage = "";
      body = "           MOVE \"A\" TO N(1).\n           GOBACK RETURNING 7.\n";
      expect = Identical;
      rule = "subscripted REDEFINES/OCCURS alias: no single declaration";
    };
    {
      cname = "r7-m3-grp-whole";
      ws = "       01 T OCCURS 2 TIMES.\n       05 F PIC X(3).\n";
      linkage = "";
      body = "           MOVE \"A\" TO T(1).\n           GOBACK RETURNING 7.\n";
      expect = Identical;
      rule = "whole group-element write: no PIC, silent like VALUE";
    };
  ]

let run_cell (c : cell) _ =
  let source = prog ~ws:c.ws ~linkage:c.linkage ~body:c.body in
  List.iter
    (fun opt ->
      (* Only the byte-identity comparison uses the switch set, on the
         HEAD side only; refusal cells keep the plain command so their
         pins still exercise gate-on behavior. *)
      let h_rc, h_out, h_uplc =
        match c.expect with
        | Identical ->
            compile_with head_exe ~source ~opt ~extra_env:head_sw_env
              ~extra_args:head_sw_args
        | HeadRefuses _ | BothRefuse _ -> compile_with head_exe ~source ~opt
      in
      let b_rc, b_out, b_uplc = compile_with base_exe ~source ~opt in
      let tag = Printf.sprintf "%s@%s" c.cname opt in
      (match c.expect with
      | HeadRefuses { code; message; hint } ->
          assert_bool
            (Printf.sprintf "%s: HEAD compiles, want %s" tag code)
            (h_rc <> 0);
          assert_equal ~msg:(tag ^ ": code") ("[" ^ code ^ "]")
            (diag_code (refusal_text h_out));
          assert_equal ~msg:(tag ^ ": message") message
            (refusal_text h_out);
          (if hint <> "" then
             assert_bool (tag ^ ": hint") (contains hint h_out));
          assert_equal ~msg:(tag ^ ": L37F refuses") 0 b_rc;
          unlink_quiet h_uplc;
          unlink_quiet b_uplc
      | BothRefuse { head_message; base_message } ->
          assert_bool
            (Printf.sprintf "%s: HEAD compiles, want refusal" tag)
            (h_rc <> 0);
          assert_bool
            (Printf.sprintf "%s: L37F compiles, want refusal" tag)
            (b_rc <> 0);
          assert_equal ~msg:(tag ^ ": HEAD message") head_message
            (refusal_text h_out);
          assert_equal ~msg:(tag ^ ": L37F message") base_message
            (refusal_text b_out);
          unlink_quiet h_uplc;
          unlink_quiet b_uplc
      | Identical ->
          assert_equal ~msg:(tag ^ " compile rc") b_rc h_rc;
          assert_equal ~msg:(tag ^ ": HEAD refuses") 0 h_rc;
          let eq = uplc_equal h_uplc b_uplc in
          unlink_quiet h_uplc;
          unlink_quiet b_uplc;
          assert_bool (tag ^ ": UPLC bytes differ") eq);
      Gc.full_major ())
    [ "o1"; "default" ]

let test_counts _ =
  let n = List.length cells in
  Printf.printf "cells=%d\n" n;
  assert_equal ~msg:"cell count" 18 n

let suite =
  "reg_CBL66_67_68_r7"
  >::: ("counts" >:: test_counts)
       :: List.map (fun c -> ("cell " ^ c.cname) >:: run_cell c) cells

let () = run_test_tt_main suite
