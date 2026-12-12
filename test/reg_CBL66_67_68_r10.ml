(** reg_CBL66_67_68_r10 — lane 36 round 10 (Q1) cells.

    Q1 (reviewer r5 blocker, controller decision fecheck-r10): in the
    MOVE OpIdentifier arm, [check_move_literal_width] ran before
    [bind_src], whose [bind_scalar] -> [redefines_splice_write] lowers
    the REDEFINES base through [transform_identifier] and can raise.
    A MOVE's lowering builds only that statement's term (sequenced by
    [transform_stmts_with_tail] via terminal-unit replacement), so
    CBL-68 is now the LAST step of the MOVE's lowering: in the
    OpIdentifier arm the check runs after [bind_src] builds the
    complete term; in the OpArrayAccess [[idx]] arm after the
    ListUpdate term is built. The qualified arms keep the round-7
    order (the check still precedes their UnsupportedPattern raise,
    which lowers no subscript). The check stays check-only: accepted
    programs lower to byte-identical UPLC (it allocates no fresh
    variables).

    Cells: the reviewer's alias input plus the alias-chain and
    group-REDEFINES-leaf shapes (L37F purpose error, D4 +1 on HEAD), a
    group-item source into a scalar alias (L37F gives the destination
    purpose error, not the group complaint — pinned), and a plain
    own-alias width mismatch that L37F lowers (decided CBL-68 still
    fires on HEAD); each destination shape with an exact-width
    MINTING control (compiles, UPLC identical to L37F).

    Method: every cell compiles the same source with the HEAD exe
    ([CABOL_REVIEW_CLI]) and the lane-37 final exe ([CABOL_LANE37_F])
    at -O1 and default. Refusal messages are pinned exactly,
    including the decided D4 column.

    Round-9-exe note: the alias/chain/group-leaf refuse cells fail on
    the round-9 exe (CBL-68 instead of the lowering's error); the
    group-source cell already matched there (non-literal source, the
    check is silent); the exact-width controls pass there too. *)

open OUnit2

let head_exe =
  match Sys.getenv_opt "CABOL_REVIEW_CLI" with
  | Some e -> e
  | None ->
      failwith "reg_CBL66_67_68_r10 requires CABOL_REVIEW_CLI (the HEAD exe)"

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
    (lane 57 D2 kind-probe drops) and
    [CABOL_DEBUG_P4_ROUNDTRIP_KEEP=1] (lane 57 P4 roundtrip removals)
    and [CABOL_DEBUG_CONT_MOVE_DISABLE=1] (lane 86 single-use
    continuation move),
    plus [--unchecked=payload-shape] (lane 48 payload-shape gate,
    passed as an argument). Only the HEAD side of an [Identical]
    comparison compiles with the set; every refusal pin and every
    other assertion stay unswitched. Threaded per child process
    ([~extra_env]/[~extra_args]); the test process environment is never
    mutated. *)
let head_sw_env =
  [
    "CABOL_DEBUG_UPLC_DISABLE=totprec";
    "CABOL_DEBUG_D2_DISABLE=1";
    "CABOL_DEBUG_P4_ROUNDTRIP_KEEP=1";
    "CABOL_DEBUG_CONT_MOVE_DISABLE=1";
  ]

let head_sw_args = [ "--unchecked=payload-shape" ]

let compile_with ?(extra_env = []) ?(extra_args = []) exe ~source ~opt =
  let path = Filename.temp_file ~temp_dir:raw_tmp "r10" ".cabol" in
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
  | HeadRefuses of { head_message : string }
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

(** Q1 refusal-message pins (HEAD text, decided D4 column). *)

let purpose_tail =
  "CURRENT-POLICY-ID requires SCRIPT-PURPOSE. MINTING. (the policy id \
   exists only in Minting ScriptInfo); SPENDING ScriptInfo carries no \
   policy id"

let q1_alias_head = "13:12: " ^ purpose_tail
let q1_alias_base = "13:11: " ^ purpose_tail
let q1_chain_head = "14:12: " ^ purpose_tail
let q1_chain_base = "14:11: " ^ purpose_tail
let q1_grp_head = "16:12: " ^ purpose_tail
let q1_grp_base = "16:11: " ^ purpose_tail

let q1_own_mismatch =
  "13:19: error: [CBL-68] literal is 1 bytes but N is PIC X(3); use a \
   3-byte literal or PIC X(1)"

let ws_alias =
  "       01 CURRENT-POLICY-ID PIC X(6) VALUE \"ABCDEF\".\n       01 N \
   REDEFINES CURRENT-POLICY-ID PIC X(3).\n"

let ws_chain =
  "       01 CURRENT-POLICY-ID PIC X(6) VALUE \"ABCDEF\".\n       01 Y \
   REDEFINES CURRENT-POLICY-ID PIC X(4).\n       01 N REDEFINES Y PIC \
   X(3).\n"

let ws_gleaf =
  "       01 CURRENT-POLICY-ID PIC X(6) VALUE \"ABCDEF\".\n       01 G \
   REDEFINES CURRENT-POLICY-ID.\n       05 N PIC X(3).\n"

let ws_grp =
  "       01 CURRENT-POLICY-ID PIC X(6) VALUE \"ABCDEF\".\n       01 N \
   REDEFINES CURRENT-POLICY-ID PIC X(3).\n       01 G.\n       05 A PIC \
   X(2).\n       05 B PIC X(2).\n"

let ws_own =
  "       01 P PIC X(6) VALUE \"ABCDEF\".\n       01 N REDEFINES P PIC \
   X(3).\n"

let cells =
  [
    (* Q1: the reviewer's alias input and its chain / group-leaf
       shapes refuse with the destination lowering's own error, never
       CBL-68. *)
    {
      cname = "r10-q1-alias-purpose";
      purpose = "SPENDING";
      ws = ws_alias;
      linkage = "";
      body =
        "           MOVE \"A\" TO N.\n           GOBACK RETURNING 7.\n";
      expect =
        BothRefuse
          { head_message = q1_alias_head; base_message = q1_alias_base };
      rule = "scalar alias of the minting-bound name: the purpose gate \
              wins (HEAD +1 per D4)";
    };
    {
      cname = "r10-q1-chain-purpose";
      purpose = "SPENDING";
      ws = ws_chain;
      linkage = "";
      body =
        "           MOVE \"A\" TO N.\n           GOBACK RETURNING 7.\n";
      expect =
        BothRefuse
          { head_message = q1_chain_head; base_message = q1_chain_base };
      rule = "alias chain through Y: the base purpose gate wins (HEAD \
              +1 per D4)";
    };
    {
      cname = "r10-q1-group-leaf-purpose";
      purpose = "SPENDING";
      ws = ws_gleaf;
      linkage = "";
      body =
        "           MOVE \"A\" TO N.\n           GOBACK RETURNING 7.\n";
      expect =
        BothRefuse
          { head_message = q1_chain_head; base_message = q1_chain_base };
      rule = "group-REDEFINES leaf over the minting-bound name: the \
              base purpose gate wins (HEAD +1 per D4)";
    };
    (* Q1: a group-item source into a scalar alias. L37F gives the
       destination's purpose error, not the group complaint, so HEAD
       matches it (the destination lowering runs before any
       width check, which is silent for a non-literal source). *)
    {
      cname = "r10-q1-group-src-purpose";
      purpose = "SPENDING";
      ws = ws_grp;
      linkage = "";
      body =
        "           MOVE G TO N.\n           GOBACK RETURNING 7.\n";
      expect =
        BothRefuse { head_message = q1_grp_head; base_message = q1_grp_base };
      rule = "group-item source into a scalar alias: the destination \
              purpose gate wins on both (HEAD +1 per D4)";
    };
    (* Q1: a plain own-alias width mismatch that L37F lowers keeps the
       decided CBL-68 on HEAD. *)
    {
      cname = "r10-q1-own-alias-mismatch";
      purpose = "SPENDING";
      ws = ws_own;
      linkage = "";
      body =
        "           MOVE \"A\" TO N.\n           GOBACK RETURNING 7.\n";
      expect = HeadRefuses { head_message = q1_own_mismatch };
      rule = "own-alias 1-byte literal into PIC X(3): decided CBL-68 \
              still fires while L37F lowers it";
    };
    (* Q1: exact-width controls compile; UPLC identical to L37F. *)
    {
      cname = "r10-q1-alias-exact";
      purpose = "MINTING";
      ws = ws_alias;
      linkage = "";
      body =
        "           MOVE \"ABC\" TO N.\n           GOBACK RETURNING N.\n";
      expect = Identical;
      rule = "exact-width MOVE into a scalar alias compiles \
              byte-identical";
    };
    {
      cname = "r10-q1-chain-exact";
      purpose = "MINTING";
      ws = ws_chain;
      linkage = "";
      body =
        "           MOVE \"ABC\" TO N.\n           GOBACK RETURNING N.\n";
      expect = Identical;
      rule = "exact-width MOVE into an alias chain compiles \
              byte-identical";
    };
    {
      cname = "r10-q1-group-leaf-exact";
      purpose = "MINTING";
      ws = ws_gleaf;
      linkage = "";
      body =
        "           MOVE \"ABC\" TO N.\n           GOBACK RETURNING N.\n";
      expect = Identical;
      rule = "exact-width MOVE into a group-REDEFINES leaf compiles \
              byte-identical";
    };
    {
      cname = "r10-q1-group-src-mint";
      purpose = "MINTING";
      ws = ws_grp;
      linkage = "";
      body =
        "           MOVE G TO N.\n           GOBACK RETURNING 7.\n";
      expect = Identical;
      rule = "group-item source into a scalar alias compiles \
              byte-identical where no purpose gate fires";
    };
    {
      cname = "r10-q1-own-alias-exact";
      purpose = "MINTING";
      ws = ws_own;
      linkage = "";
      body =
        "           MOVE \"ABC\" TO N.\n           GOBACK RETURNING N.\n";
      expect = Identical;
      rule = "exact-width MOVE into an own alias compiles byte-identical";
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
      | HeadRefuses { head_message } ->
          assert_bool
            (Printf.sprintf "%s: HEAD compiles, want refusal" tag)
            (h_rc <> 0);
          assert_equal ~msg:(tag ^ ": HEAD message") head_message
            (refusal_text h_out);
          assert_equal ~msg:(tag ^ ": L37F refuses") 0 b_rc;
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
  assert_equal ~msg:"cell count" 10 n

let suite =
  "reg_CBL66_67_68_r10"
  >::: ("counts" >:: test_counts)
       :: List.map (fun c -> ("cell " ^ c.cname) >:: run_cell c) cells

let () = run_test_tt_main suite
