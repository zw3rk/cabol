(* Lane 38 round 7 (review R4 blocker 1): read-site cells.

   The read site must be the site of the READ THE LOWERING PERFORMS,
   per path. ADD/SUBTRACT (and any other statement) read an operand
   through [transform_operand], which sees the written value, so their
   CBL-75 check classifies at [`Other]; COMPUTE binary sides read
   through [transform_arith_expr], whose name-based Data unwrap ignores
   the write (BASE faults `Expected data constant'), so they keep
   [`Arith]. A bare dropped Minting built-in under COMPUTE reads
   through the COMPUTE-arm unwrap, which likewise ignores the write
   (BASE faults), so it is checked at [`Arith]; any other bare
   COMPUTE source reads through [transform_operand] and is unchecked
   (a value copy BASE runs).

   Value-level evidence (BASE + pluc, MINTING, -O0/-O1/default;
   scratch probe_forms.py): after `MOVE 1 TO CURRENT-POLICY-ID',
   ADD/SUBTRACT (bare and ON SIZE ERROR) compile on BASE and evaluate
   to 1/-1; COMPUTE bare and COMPUTE binary (+,-,*,/, scoped or not)
   compile on BASE and fault `Type mismatch: Expected data constant';
   COMPUTE bare with no preceding write compiles on BASE and evaluates
   to the policy bytes. ADD/SUBTRACT GIVING and MULTIPLY/DIVIDE
   statements do not exist in the grammar (parser.mly has only
   AddStmt/SubtractStmt/ComputeStmt; the lexer has no GIVING keyword):
   every spelling is a parse error identical on BASE and HEAD.

   On frozen L38R6 the read-site detectors fail (add-direct,
   sub-direct, add-ose, sub-ose refuse; compute-bare compiles;
   hook-add prints a Bytes line; hook-compute-bare prints no Bytes
   line). compute-add/sub/mul/div, compute-bare-nowrite and the four
   parse-identity cells pass there too (retained pins). *)

open OUnit2

let head_exe =
  match Sys.getenv_opt "CABOL_REVIEW_CLI" with
  | Some exe -> exe
  | None -> failwith "reg_CBL38_r7_read_site requires CABOL_REVIEW_CLI"

let base_exe =
  match Sys.getenv_opt "CABOL_L38_BASE" with
  | Some exe -> exe
  | None -> failwith "reg_CBL38_r7_read_site requires CABOL_L38_BASE"

let shell_quote s =
  let buf = Buffer.create (String.length s + 2) in
  Buffer.add_char buf '\'';
  String.iter
    (fun c ->
      if c = '\'' then Buffer.add_string buf "'\\''" else Buffer.add_char buf c)
    s;
  Buffer.add_char buf '\'';
  Buffer.contents buf

let compile exe src opt =
  let dir = Filename.get_temp_dir_name () in
  let cabol = Filename.temp_file ~temp_dir:dir "r7cell" ".cabol" in
  let uplc = Filename.temp_file ~temp_dir:dir "r7cell" ".uplc" in
  let oc = open_out cabol in
  output_string oc src;
  close_out oc;
  let cmd =
    Printf.sprintf "%s compile %s -o %s%s" (shell_quote exe)
      (shell_quote cabol) (shell_quote uplc)
      (if opt = "1" then " -O 1" else "")
  in
  let ic = Unix.open_process_in (cmd ^ " 2>&1") in
  let buf = Buffer.create 256 in
  (try
     while true do
       Buffer.add_string buf (input_line ic ^ "\n")
     done
   with End_of_file -> ());
  let rc =
    match Unix.close_process_in ic with
    | Unix.WEXITED n -> n
    | _ -> 999
  in
  let out = Buffer.contents buf in
  (try Sys.remove cabol with _ -> ());
  let bytes =
    try
      let ic2 = open_in_bin uplc in
      let n = in_channel_length ic2 in
      let s = Bytes.create n in
      really_input ic2 s 0 n;
      close_in ic2;
      Some (Bytes.to_string s)
    with Sys_error _ -> None
  in
  (try Sys.remove uplc with _ -> ());
  (rc, out, bytes)

let starts_with needle haystack =
  let n = String.length needle and h = String.length haystack in
  let rec aux i =
    if i + n > h then false
    else if String.sub haystack i n = needle then true
    else aux (i + 1)
  in
  aux 0

(* Past the temp filename: errors are "PATH:LINE:COL: msg". *)
let after_cabol err =
  let first =
    match String.split_on_char '\n' err with
    | first :: _ -> first
    | [] -> ""
  in
  let marker = ".cabol:" in
  let m = String.length marker and h = String.length first in
  let rec find i =
    if i + m > h then first
    else if String.sub first i m = marker then
      String.sub first (i + m) (h - i - m)
    else find (i + 1)
  in
  find 0

(* HEAD refuses with the CBL-75 diagnostic at the operand span. *)
let assert_head_refuses ~rule ~src ~opt ~message =
  match compile head_exe src opt with
  | 0, _, _ -> assert_failure (rule ^ "@" ^ opt ^ ": HEAD compiled")
  | rc, err, _ ->
      assert_equal ~msg:(rule ^ "@" ^ opt ^ ": HEAD rc") 1 rc;
      List.iter
        (fun part ->
          assert_bool
            (rule ^ "@" ^ opt ^ ": want " ^ part ^ ", got: " ^ err)
            (starts_with part err))
        (String.split_on_char '\n' message)

(* HEAD and BASE both compile with byte-identical UPLC (BASE's value
   is probe-verified: 1/-1 for ADD/SUBTRACT, policy bytes for the
   no-write bare COMPUTE). *)
let assert_same_outcome ~rule ~src ~opt =
  match (compile head_exe src opt, compile base_exe src opt) with
  | (0, _, Some h), (0, _, Some b) ->
      assert_equal h b
        ~printer:(fun s -> string_of_int (String.length s))
        ~msg:(rule ^ "@" ^ opt ^ ": HEAD bytes == BASE bytes")
  | (rc_h, out_h, _), (rc_b, out_b, _) ->
      assert_failure
        (rule ^ "@" ^ opt ^ ": both must compile; HEAD rc="
       ^ string_of_int rc_h ^ " " ^ out_h ^ " BASE rc=" ^ string_of_int rc_b
       ^ " " ^ out_b)

(* BASE compiles (its pluc outcome is probe-verified separately). *)
let assert_base_compiles ~rule ~src ~opt =
  (match compile base_exe src opt with
  | 0, _, Some _ -> ()
  | rc, err, _ ->
      assert_failure
        (rule ^ "@" ^ opt ^ ": BASE rc=" ^ string_of_int rc ^ ": " ^ err))

(* HEAD reports BASE's (parse) error byte-identically. *)
let assert_head_matches_base_error ~rule ~src ~opt ~message =
  (match (compile head_exe src opt, compile base_exe src opt) with
  | (1, head_err, _), (1, base_err, _) ->
      assert_equal
        ~msg:(rule ^ "@" ^ opt ^ ": HEAD reports BASE's error")
        (after_cabol base_err) (after_cabol head_err)
  | (rc_h, head_err, _), (rc_b, base_err, _) ->
      assert_failure
        (rule ^ "@" ^ opt ^ ": both must refuse rc=1; HEAD rc="
       ^ string_of_int rc_h ^ " " ^ head_err ^ " BASE rc="
       ^ string_of_int rc_b ^ " " ^ base_err));
  match compile head_exe src opt with
  | 0, _, _ -> assert_failure (rule ^ "@" ^ opt ^ ": HEAD compiled")
  | _, err, _ ->
      List.iter
        (fun part ->
          assert_bool
            (rule ^ "@" ^ opt ^ ": want " ^ part ^ ", got: " ^ err)
            (starts_with part err))
        (String.split_on_char '\n' message)

(* The hook prints [needle] (or never prints [absent]) at -O 1. *)
let assert_hook ~rule ~name ~src ~needle ~absent =
  let cabol = Filename.temp_file "r7hook" ".cabol" in
  let uplc = Filename.temp_file "r7hook" ".uplc" in
  let oc = open_out cabol in
  output_string oc src;
  close_out oc;
  let cmd =
    Printf.sprintf "CABOL_DEBUG_OPERAND_KIND=%s %s compile %s -o %s -O 1"
      (shell_quote name) (shell_quote head_exe) (shell_quote cabol)
      (shell_quote uplc)
  in
  let ic = Unix.open_process_in (cmd ^ " 2>&1") in
  let buf = Buffer.create 256 in
  (try
     while true do
       Buffer.add_string buf (input_line ic ^ "\n")
     done
   with End_of_file -> ());
  let _ = Unix.close_process_in ic in
  let out = Buffer.contents buf in
  (try Sys.remove cabol with _ -> ());
  (try Sys.remove uplc with _ -> ());
  (match needle with
  | None -> ()
  | Some n ->
      assert_bool
        (rule ^ ": hook " ^ name ^ " shows line " ^ n ^ ", got: " ^ out)
        (List.mem n (String.split_on_char '\n' out)));
  (match absent with
  | None -> ()
  | Some n ->
      assert_bool
        (rule ^ ": hook " ^ name ^ " must not show " ^ n ^ ", got: " ^ out)
        (not (List.mem n (String.split_on_char '\n' out))))

(* Builders mirror reg_CBL38_r6_refusal_phase (same header line counts,
   so arithmetic statements land on line 18 with 11-space indent). *)

let cardano_minting ~ws ~stmts =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       SCRIPT-PURPOSE. MINTING.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n"
  ^ ws ^ "       LINKAGE SECTION.\n       01 SCRIPT-CONTEXT.\n          05 FILLER PIC X(1).\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n"
  ^ stmts ^ "       END CONTRACT PROBE.\n"

let ws_items =
  "       01 WS-N PIC 9(4) VALUE 0.\n       01 WS-X PIC X(4) VALUE \"abcd\".\n       01 WS-M PIC 9(4) VALUE 0.\n"

let move1 = "           MOVE 1 TO CURRENT-POLICY-ID.\n"
let tail = "           GOBACK RETURNING WS-M.\n"
let ose =
  "\n             ON SIZE ERROR\n               MOVE 0 TO WS-M\n           END-ADD.\n"
let ose_sub =
  "\n             ON SIZE ERROR\n               MOVE 0 TO WS-M\n           END-SUBTRACT.\n"

(* R7: ADD reads through transform_operand, which sees the write
   (Other): HEAD compiles like BASE (pluc 1). Fails on L38R6. *)
let r7_add_direct =
  "r7-add-direct" >:: fun _ ->
  let src =
    cardano_minting ~ws:ws_items
      ~stmts:(move1 ^ "           ADD CURRENT-POLICY-ID TO WS-M.\n" ^ tail)
  in
  List.iter
    (fun opt -> assert_same_outcome ~rule:"r7-add-direct" ~src ~opt)
    [ "1"; "default" ]

(* R7: SUBTRACT reads through transform_operand (Other): HEAD compiles
   like BASE (pluc -1). Fails on L38R6. *)
let r7_sub_direct =
  "r7-sub-direct" >:: fun _ ->
  let src =
    cardano_minting ~ws:ws_items
      ~stmts:
        (move1 ^ "           SUBTRACT CURRENT-POLICY-ID FROM WS-M.\n" ^ tail)
  in
  List.iter
    (fun opt -> assert_same_outcome ~rule:"r7-sub-direct" ~src ~opt)
    [ "1"; "default" ]

(* R7: scoped ADD (ON SIZE ERROR) takes the same direct-operand path:
   HEAD compiles like BASE (pluc 1). Fails on L38R6. *)
let r7_add_ose =
  "r7-add-ose" >:: fun _ ->
  let src =
    cardano_minting ~ws:ws_items
      ~stmts:(move1 ^ "           ADD CURRENT-POLICY-ID TO WS-M" ^ ose ^ tail)
  in
  List.iter
    (fun opt -> assert_same_outcome ~rule:"r7-add-ose" ~src ~opt)
    [ "1"; "default" ]

(* R7: scoped SUBTRACT takes the same direct-operand path: HEAD
   compiles like BASE (pluc -1). Fails on L38R6. *)
let r7_sub_ose =
  "r7-sub-ose" >:: fun _ ->
  let src =
    cardano_minting ~ws:ws_items
      ~stmts:
        (move1 ^ "           SUBTRACT CURRENT-POLICY-ID FROM WS-M" ^ ose_sub
       ^ tail)
  in
  List.iter
    (fun opt -> assert_same_outcome ~rule:"r7-sub-ose" ~src ~opt)
    [ "1"; "default" ]

(* R7: bare COMPUTE of a dropped built-in reads through the
   COMPUTE-arm unwrap, which ignores the write (Arith): HEAD refuses
   CBL-75 at the operand span; BASE compiles but pluc faults
   `Expected data constant'. Fails on L38R6 (which compiles). *)
let r7_compute_bare =
  "r7-compute-bare" >:: fun _ ->
  let src =
    cardano_minting ~ws:ws_items
      ~stmts:(move1 ^ "           COMPUTE WS-M = CURRENT-POLICY-ID.\n" ^ tail)
  in
  List.iter
    (fun opt ->
      assert_base_compiles ~rule:"r7-compute-bare" ~src ~opt;
      assert_head_refuses ~rule:"r7-compute-bare" ~src ~opt
        ~message:
          "18:27: error: [CBL-75] arithmetic operand is a bytestring \
           (CURRENT-POLICY-ID); COMPUTE needs numbers")
    [ "1"; "default" ]

(* R7: bare COMPUTE with no preceding write still reads the built-in
   binding (BASE evaluates to the policy bytes): no check fires, HEAD
   compiles like BASE. Passes on L38R6 too (retained pin). *)
let r7_compute_bare_nowrite =
  "r7-compute-bare-nowrite" >:: fun _ ->
  let src =
    cardano_minting ~ws:ws_items
      ~stmts:("           COMPUTE WS-M = CURRENT-POLICY-ID.\n" ^ tail)
  in
  List.iter
    (fun opt -> assert_same_outcome ~rule:"r7-compute-bare-nowrite" ~src ~opt)
    [ "1"; "default" ]

(* R7: COMPUTE binary sides read through transform_arith_expr, which
   ignores the write (Arith, kept): HEAD refuses; BASE compiles but
   pluc faults. Passes on L38R6 too (retained pins). *)
let arith_binary_msg =
  "18:27: error: [CBL-75] arithmetic operand is a bytestring \
   (CURRENT-POLICY-ID); COMPUTE needs numbers"

let r7_compute_add =
  "r7-compute-add" >:: fun _ ->
  let src =
    cardano_minting ~ws:ws_items
      ~stmts:(move1 ^ "           COMPUTE WS-M = CURRENT-POLICY-ID + 1.\n" ^ tail)
  in
  List.iter
    (fun opt ->
      assert_base_compiles ~rule:"r7-compute-add" ~src ~opt;
      assert_head_refuses ~rule:"r7-compute-add" ~src ~opt
        ~message:arith_binary_msg)
    [ "1"; "default" ]

let r7_compute_sub =
  "r7-compute-sub" >:: fun _ ->
  let src =
    cardano_minting ~ws:ws_items
      ~stmts:(move1 ^ "           COMPUTE WS-M = CURRENT-POLICY-ID - 1.\n" ^ tail)
  in
  List.iter
    (fun opt ->
      assert_base_compiles ~rule:"r7-compute-sub" ~src ~opt;
      assert_head_refuses ~rule:"r7-compute-sub" ~src ~opt
        ~message:arith_binary_msg)
    [ "1"; "default" ]

let r7_compute_mul =
  "r7-compute-mul" >:: fun _ ->
  let src =
    cardano_minting ~ws:ws_items
      ~stmts:(move1 ^ "           COMPUTE WS-M = CURRENT-POLICY-ID * 2.\n" ^ tail)
  in
  List.iter
    (fun opt ->
      assert_base_compiles ~rule:"r7-compute-mul" ~src ~opt;
      assert_head_refuses ~rule:"r7-compute-mul" ~src ~opt
        ~message:arith_binary_msg)
    [ "1"; "default" ]

let r7_compute_div =
  "r7-compute-div" >:: fun _ ->
  let src =
    cardano_minting ~ws:ws_items
      ~stmts:(move1 ^ "           COMPUTE WS-M = CURRENT-POLICY-ID / 2.\n" ^ tail)
  in
  List.iter
    (fun opt ->
      assert_base_compiles ~rule:"r7-compute-div" ~src ~opt;
      assert_head_refuses ~rule:"r7-compute-div" ~src ~opt
        ~message:arith_binary_msg)
    [ "1"; "default" ]

(* R7: the grammar has no GIVING / MULTIPLY / DIVIDE statements, so
   every spelling is a parse error identical on BASE and HEAD.
   Passes on L38R6 too (retained pins). *)
let r7_add_giving_parse =
  "r7-add-giving-parse" >:: fun _ ->
  let src =
    cardano_minting ~ws:ws_items
      ~stmts:(move1 ^ "           ADD 1 TO WS-M GIVING WS-N.\n" ^ tail)
  in
  List.iter
    (fun opt ->
      assert_head_matches_base_error ~rule:"r7-add-giving-parse" ~src ~opt
        ~message:"18:32: Syntax error")
    [ "1"; "default" ]

let r7_sub_giving_parse =
  "r7-sub-giving-parse" >:: fun _ ->
  let src =
    cardano_minting ~ws:ws_items
      ~stmts:(move1 ^ "           SUBTRACT 1 FROM WS-M GIVING WS-N.\n" ^ tail)
  in
  List.iter
    (fun opt ->
      assert_head_matches_base_error ~rule:"r7-sub-giving-parse" ~src ~opt
        ~message:"18:39: Syntax error")
    [ "1"; "default" ]

let r7_multiply_stmt_parse =
  "r7-multiply-stmt-parse" >:: fun _ ->
  let src =
    cardano_minting ~ws:ws_items ~stmts:(move1 ^ "           MULTIPLY 2 BY WS-M.\n" ^ tail)
  in
  List.iter
    (fun opt ->
      assert_head_matches_base_error ~rule:"r7-multiply-stmt-parse" ~src ~opt
        ~message:"Syntax error")
    [ "1"; "default" ]

let r7_divide_stmt_parse =
  "r7-divide-stmt-parse" >:: fun _ ->
  let src =
    cardano_minting ~ws:ws_items ~stmts:(move1 ^ "           DIVIDE 2 INTO WS-M.\n" ^ tail)
  in
  List.iter
    (fun opt ->
      assert_head_matches_base_error ~rule:"r7-divide-stmt-parse" ~src ~opt
        ~message:"Syntax error")
    [ "1"; "default" ]

(* R7: hook == check at the new sites. The ADD direct read classifies
   Other (Unknown, never Bytes). Fails on L38R6 (Bytes line). *)
let r7_hook_add_unknown =
  "r7-hook-add-unknown" >:: fun _ ->
  let src =
    cardano_minting ~ws:ws_items
      ~stmts:(move1 ^ "           ADD CURRENT-POLICY-ID TO WS-M.\n" ^ tail)
  in
  assert_hook ~rule:"r7-hook-add-unknown" ~name:"CURRENT-POLICY-ID" ~src
    ~needle:(Some "CURRENT-POLICY-ID: Unknown")
    ~absent:(Some "CURRENT-POLICY-ID: Bytes")

(* R7: the COMPUTE bare-operand dropped-builtin read classifies Arith
   (Bytes). Fails on L38R6 (no Bytes line). *)
let r7_hook_compute_bare_bytes =
  "r7-hook-compute-bare-bytes" >:: fun _ ->
  let src =
    cardano_minting ~ws:ws_items
      ~stmts:(move1 ^ "           COMPUTE WS-M = CURRENT-POLICY-ID.\n" ^ tail)
  in
  assert_hook ~rule:"r7-hook-compute-bare-bytes" ~name:"CURRENT-POLICY-ID"
    ~src ~needle:(Some "CURRENT-POLICY-ID: Bytes") ~absent:None

let suite =
  "reg_CBL38_r7_read_site"
  >::: [
         r7_add_direct;
         r7_sub_direct;
         r7_add_ose;
         r7_sub_ose;
         r7_compute_bare;
         r7_compute_bare_nowrite;
         r7_compute_add;
         r7_compute_sub;
         r7_compute_mul;
         r7_compute_div;
         r7_add_giving_parse;
         r7_sub_giving_parse;
         r7_multiply_stmt_parse;
         r7_divide_stmt_parse;
         r7_hook_add_unknown;
         r7_hook_compute_bare_bytes;
       ]

let _ = run_test_tt_main suite
