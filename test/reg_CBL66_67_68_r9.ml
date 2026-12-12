(** reg_CBL66_67_68_r9 — lane 36 round 9 (P1) cells.

    P1 (reviewer r4 blocker, controller decision fecheck-r9): the
    round-8 N1 pre-check mirrored only some of the checks the index
    lowering makes. The fix deletes the mirror and calls
    [check_move_literal_width] after the destination's own lowering
    has actually lowered the array and subscript terms (in the [idx]
    branch, after [transform_identifier ctx arr] and
    [transform_operand ctx idx], before building the ListUpdate
    term), so every error the lowering raises for that destination
    comes first by construction. The multi-dimensional branch keeps
    L37F's UnsupportedPattern with no CBL-68 before it. The check
    stays check-only: accepted programs lower to byte-identical UPLC.

    Cells: the reviewer's three inputs (L37F outcome, D4 +1 where
    L37F printed a column), a nested index with a table argument, an
    exact-width control of each (compiles, UPLC identical to L37F).
    The round-8 table and arithmetic index cells still pass (reg
    suite, run alongside).

    Method: every cell compiles the same source with the HEAD exe
    ([CABOL_REVIEW_CLI]) and the lane-37 final exe ([CABOL_LANE37_F])
    at -O1 and default. HEAD refuses with the decided code only where
    the lowering raises first; everywhere else HEAD == L37F (same rc,
    byte-identical UPLC when both compile, same refusal up to the
    decided D4 column). Refusal messages are pinned exactly,
    including the decided D4 column.

    Round-8-exe note: the three reviewer refuse cells fail on the
    round-8 exe (CBL-68 instead of the lowering's error); the three
    exact-width controls pass there too (they compile on every
    exe). The nested-table cell already refused CBL-62 on R8.
*)

open OUnit2

let head_exe =
  match Sys.getenv_opt "CABOL_REVIEW_CLI" with
  | Some e -> e
  | None ->
      failwith "reg_CBL66_67_68_r9 requires CABOL_REVIEW_CLI (the HEAD exe)"

(** Base exe: the lane-37 final compiler at the pinned commit, via
    test/ref_exe.ml ($CABOL_LANE37_F override, else the `make
    reference-exes` cache). *)
let base_exe = Ref_exe.resolve Ref_exe.Lane37_f

let raw_tmp = Filename.get_temp_dir_name ()

(** The hook names the hook assertions observe, passed explicitly on
    every child compile command (the reg_CBL37_unknown_is_main idiom):
    a test-stanza setenv does not reach grandchildren under
    `dune exec`, so ambient inheritance alone is not reliable. *)
let hook_env = "CABOL_DEBUG_OPERAND_KIND=CURRENT-POLICY-ID,DATUM"

(** Byte-identity switch set (controller decision, lane 60 round 3):
    the CBL62 set, as in reg_CBL62_operand_matrix.ml and
    reg_CBL66_67_68_r7.ml: the totprec switch
    ([CABOL_DEBUG_UPLC_DISABLE=totprec]), [CABOL_DEBUG_D2_DISABLE=1]
    (lane 57 D2 kind-probe drops),
    [CABOL_DEBUG_P4_ROUNDTRIP_KEEP=1] (lane 57 P4 roundtrip removals)
    [CABOL_DEBUG_DATUMNONE_DISABLE=1] (lane 95 r2 datum-none
    ignorer dispatch) and [CABOL_DEBUG_CONT_MOVE_DISABLE=1] (lane 86
    single-use continuation move), plus
    [--unchecked=payload-shape] (lane 48
    payload-shape gate, passed as an argument). Only the HEAD side of
    an [Identical] comparison compiles with the set; every refusal pin
    and every other assertion stay unswitched. The switched artifacts
    are compare-only. Threaded per child process
    ([~extra_env]/[~extra_args]); the test process environment is never
    mutated. *)
let head_sw_env =
  [
    "CABOL_DEBUG_UPLC_DISABLE=totprec";
    "CABOL_DEBUG_D2_DISABLE=1";
    "CABOL_DEBUG_P4_ROUNDTRIP_KEEP=1";
    "CABOL_DEBUG_DATUMNONE_DISABLE=1";
    "CABOL_DEBUG_CONT_MOVE_DISABLE=1";
  ]

let head_sw_args = [ "--unchecked=payload-shape" ]

let compile_with ?(extra_env = []) ?(extra_args = []) exe ~source ~opt =
  let path = Filename.temp_file ~temp_dir:raw_tmp "r9" ".cabol" in
  let out = path ^ ".uplc" in
  let oc = open_out path in
  output_string oc source;
  close_out oc;
  let cmd =
    Printf.sprintf "env %s %s %s compile %s -o %s%s%s"
      (Filename.quote hook_env)
      (String.concat " " (List.map Filename.quote extra_env))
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

type expectation =
  | BothRefuse of { head_message : string; base_message : string }
  | Identical

type cell = {
  cname : string;
  purpose : string;
  ws : string;
  linkage : string;
  body : string;
  expect : expectation;
  rule : string;
}

let prog ~purpose ~ws ~linkage ~body =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       SCRIPT-PURPOSE. "
  ^ purpose
  ^ ".\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n"
  ^ ws ^ linkage
  ^ "       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n" ^ body
  ^ "       END CONTRACT PROBE.\n"

(** P1 refusal-message pins (HEAD text, decided D4 column). *)

let p1_fun_head =
  "15:41: error: [CBL-62] IDX is a table field (IDX OCCURS 2); use IDX(n)"

let p1_fun_base =
  "15:40: error: [CBL-62] IDX is a table field (IDX OCCURS 2); use IDX(n)"

let p1_zero =
  "CPS transformation error: Unsupported pattern: Array index 0 is not \
   1-based"

let p1_purpose_head =
  "12:12: CURRENT-POLICY-ID requires SCRIPT-PURPOSE. MINTING. (the policy \
   id exists only in Minting ScriptInfo); SPENDING ScriptInfo carries no \
   policy id"

let p1_purpose_base =
  "12:11: CURRENT-POLICY-ID requires SCRIPT-PURPOSE. MINTING. (the policy \
   id exists only in Minting ScriptInfo); SPENDING ScriptInfo carries no \
   policy id"

let p1_nested_head =
  "13:30: error: [CBL-62] IDX is a table field (IDX OCCURS 2); use IDX(n)"

let p1_nested_base =
  "13:29: error: [CBL-62] IDX is a table field (IDX OCCURS 2); use IDX(n)"

let ws_tab_idx =
  "       01 N PIC X(3) OCCURS 2 TIMES VALUE \"ABC\".\n       01 IDX PIC 9 \
   OCCURS 2 TIMES VALUE 1.\n"

let ws_tab_scalar =
  "       01 N PIC X(3) OCCURS 2 TIMES VALUE \"ABC\".\n       01 J PIC 9 \
   VALUE 1.\n"

let ws_tab_only =
  "       01 N PIC X(3) OCCURS 2 TIMES VALUE \"ABC\".\n"

let cells =
  [
    (* P1: the reviewer's three inputs refuse with the lowering's own
       error, never CBL-68. *)
    {
      cname = "r9-n1-function-cont";
      purpose = "SPENDING";
      ws = ws_tab_idx;
      linkage = "";
      body =
        "           MOVE \"A\" TO N(FUNCTION LENGTH-BYTESTRING(\n               FUNCTION SERIALISE-DATA(\n                   FUNCTION ADD-INTEGER(IDX, 1)))).\n           GOBACK RETURNING 7.\n";
      expect =
        BothRefuse { head_message = p1_fun_head; base_message = p1_fun_base };
      rule =
        "nested FUNCTION index with a table argument: the inner call's \
         CBL-62 wins (HEAD +1 per D4)";
    };
    {
      cname = "r9-n1-nested-zero";
      purpose = "SPENDING";
      ws = ws_tab_idx;
      linkage = "";
      body =
        "           MOVE \"A\" TO N(IDX(0)).\n           GOBACK RETURNING 7.\n";
      expect = BothRefuse { head_message = p1_zero; base_message = p1_zero };
      rule = "literal 0 index: L37F's 1-based refusal wins (no column)";
    };
    {
      cname = "r9-n1-purpose";
      purpose = "SPENDING";
      ws = ws_tab_only;
      linkage = "";
      body =
        "           MOVE \"A\" TO N(CURRENT-POLICY-ID).\n           GOBACK RETURNING 7.\n";
      expect =
        BothRefuse
          { head_message = p1_purpose_head; base_message = p1_purpose_base };
      rule = "SPENDING index is the minting-bound name: the purpose gate \
              wins (HEAD +1 per D4)";
    };
    (* P1: a nested index with a table argument. *)
    {
      cname = "r9-n1-nested-table";
      purpose = "SPENDING";
      ws = ws_tab_idx;
      linkage = "";
      body =
        "           MOVE \"A\" TO N(IDX(IDX)).\n           GOBACK RETURNING 7.\n";
      expect =
        BothRefuse
          { head_message = p1_nested_head; base_message = p1_nested_base };
      rule = "nested index holding a table name: CBL-62 wins (HEAD +1)";
    };
    (* P1: exact-width controls compile; UPLC identical to L37F. *)
    {
      cname = "r9-n1-exact-func";
      purpose = "SPENDING";
      ws = ws_tab_scalar;
      linkage = "";
      body =
        "           MOVE \"ABC\" TO N(FUNCTION ADD-INTEGER(J, 1)).\n           GOBACK RETURNING N(1).\n";
      expect = Identical;
      rule = "exact-width MOVE through a scalar FUNCTION index compiles \
              byte-identical";
    };
    {
      cname = "r9-n1-exact-lit";
      purpose = "SPENDING";
      ws = ws_tab_only;
      linkage = "";
      body =
        "           MOVE \"ABC\" TO N(1).\n           GOBACK RETURNING N(1).\n";
      expect = Identical;
      rule = "exact-width MOVE to a literal index compiles byte-identical";
    };
    {
      cname = "r9-n1-exact-scalar";
      purpose = "SPENDING";
      ws =
        "       01 N PIC X(3) OCCURS 2 TIMES VALUE \"ABC\".\n       01 J PIC 9 \
         VALUE 2.\n";
      linkage = "";
      body =
        "           MOVE \"ABC\" TO N(J).\n           GOBACK RETURNING N(1).\n";
      expect = Identical;
      rule = "exact-width MOVE to a scalar index compiles byte-identical";
    };
  ]

let run_cell (c : cell) _ =
  let source = prog ~purpose:c.purpose ~ws:c.ws ~linkage:c.linkage ~body:c.body in
  List.iter
    (fun opt ->
      (* Only the byte-identity comparison uses the switch set, on the
         HEAD side only; refusal cells and every other assertion keep
         the plain command so their pins still exercise gate-on
         behavior. *)
      let h_rc, h_out, h_uplc =
        match c.expect with
        | Identical ->
            compile_with head_exe ~source ~opt ~extra_env:head_sw_env
              ~extra_args:head_sw_args
        | _ -> compile_with head_exe ~source ~opt
      in
      let b_rc, b_out, b_uplc = compile_with base_exe ~source ~opt in
      let tag = Printf.sprintf "%s@%s" c.cname opt in
      (match c.expect with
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
  assert_equal ~msg:"cell count" 7 n

let suite =
  "reg_CBL66_67_68_r9"
  >::: ("counts" >:: test_counts)
       :: List.map (fun c -> ("cell " ^ c.cname) >:: run_cell c) cells

let () = run_test_tt_main suite
