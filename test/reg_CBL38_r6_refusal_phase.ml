(* Lane 38 round 6 (R1/R2): refusal-phase cells.

   R1 (controller decision, replaces Z2/X4): lane-38 refusals are the
   final phase of the CPS lowering. During lowering CBL-74, CBL-75 and
   the CBL-67 extension only record; if the lowering raises any error,
   that error is reported exactly as BASE reports it and the record is
   discarded; if the lowering succeeds, the smallest-source-order
   record is raised before the backend runs. Backend-phase errors after
   lowering are out of scope. Consequence: a program with a lane-38
   mismatch and any other compile error reports the other error first.

   R2: the shared classifier answers per read site (Compare/Arith see
   the built-in binding for written CURRENT-POLICY-ID / minting
   payloads; Other sees the write); the hook prints the site-specific
   answer at every use site, so hook == check by construction.

   Cells r6-nested-from, r6-nested-pending, r6-rest-same-expr,
   r6-rest-handler, r6-rest-classic, r6-late-until and r6-fusion-74
   are the reviewer's r3 inputs (round3.py / fusion.py); r6-arith-hook
   is the extra.py arithmetic case. Each now reports BASE's error, or
   the lane-38 refusal when the program has no other error.
   r6-body-first and r6-fused-pair pin two lane-38 mismatches in
   different statements reporting the first in source order regardless
   of lowering order (a body mismatch lowering after a later
   statement's mismatch; a fused COMPUTE/IF pair).

   On frozen L38R5 the reviewer-input error-identity cells fail (L38R5
   reports the recorded refusal instead of the lowering error); the
   late-until, fusion and source-order pins pass there too (retained
   Z3 behavior). *)

open OUnit2

let head_exe =
  match Sys.getenv_opt "CABOL_REVIEW_CLI" with
  | Some exe -> exe
  | None -> failwith "reg_CBL38_r6_refusal_phase requires CABOL_REVIEW_CLI"

(** Base exe: the lane-36 final compiler at the pinned commit, via
    test/ref_exe.ml ($CABOL_L38_BASE override, else the `make
    reference-exes` cache); a missing BASE FAILS (never silently
    passes). Lane 86 r31: resolution only, assertions unchanged. *)
let base_exe = Ref_exe.resolve Ref_exe.L38_base

type outcome =
  | Compiled of string
  | Failed of int * string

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
  let cabol = Filename.temp_file ~temp_dir:dir "r6cell" ".cabol" in
  let uplc = Filename.temp_file ~temp_dir:dir "r6cell" ".uplc" in
  let oc = open_out cabol in
  output_string oc src;
  close_out oc;
  let hook = Sys.getenv_opt "CABOL_DEBUG_OPERAND_KIND" in
  let cmd =
    Printf.sprintf "CABOL_DEBUG_OPERAND_KIND=%s %s compile %s -o %s%s"
      (match hook with None -> "" | Some h -> shell_quote h)
      (shell_quote exe) (shell_quote cabol) (shell_quote uplc)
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
  if rc = 0 then Compiled uplc else Failed (rc, out)

let starts_with needle haystack =
  let n = String.length needle and h = String.length haystack in
  let rec aux i =
    if i + n > h then false
    else if String.sub haystack i n = needle then true
    else aux (i + 1)
  in
  aux 0

(* Past the temp filename: errors are "PATH:LINE:COL: msg" (or
   "CPS transformation error: PATH:LINE:COL: msg"). *)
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

(* R1: the lowering error is reported exactly as BASE reports it. *)
let assert_head_matches_base_error ~rule ~src ~opt ~message =
  (match (compile head_exe src opt, compile base_exe src opt) with
  | Failed (1, head_err), Failed (1, base_err) ->
      assert_equal
        ~msg:(rule ^ "@" ^ opt ^ ": HEAD reports BASE's error")
        (after_cabol base_err) (after_cabol head_err)
  | (Compiled _, _ | _, Compiled _) ->
      assert_failure (rule ^ "@" ^ opt ^ ": both exes must refuse")
  | (Failed _, Failed _) ->
      assert_failure (rule ^ "@" ^ opt ^ ": rc must be 1 on both exes"));
  match compile head_exe src opt with
  | Compiled _ -> assert_failure (rule ^ "@" ^ opt ^ ": HEAD compiled")
  | Failed (_, err) ->
      List.iter
        (fun part ->
          assert_bool
            (rule ^ "@" ^ opt ^ ": want " ^ part ^ ", got: " ^ err)
            (starts_with part err))
        (String.split_on_char '\n' message)

let assert_head_refuses ~rule ~src ~opt ~code ~message =
  match compile head_exe src opt with
  | Compiled _ -> assert_failure (rule ^ ": HEAD compiled, want " ^ code)
  | Failed (rc, err) ->
      assert_equal ~msg:(rule ^ ": HEAD rc") 1 rc;
      let first =
        match String.split_on_char '\n' err with
        | first :: _ -> first
        | [] -> ""
      in
      let parts = String.split_on_char '\n' message in
      assert_bool
        (rule ^ ": HEAD " ^ code ^ ", got: " ^ first)
        (starts_with code first
        && List.for_all (fun part -> starts_with part err) parts)

let assert_base_compiles ~rule ~src ~opt =
  (match compile base_exe src opt with
  | Compiled uplc -> (try Sys.remove uplc with _ -> ())
  | Failed (rc, err) ->
      assert_failure
        (rule ^ "@" ^ opt ^ ": BASE failed rc=" ^ string_of_int rc ^ ": "
       ^ err))

(* R2: the hook prints the site-specific answer as its own line, so it
   agrees with the check by construction. *)
let assert_hook_line ~rule ~name ~src ~needle =
  let cabol = Filename.temp_file "r6hook" ".cabol" in
  let uplc = Filename.temp_file "r6hook" ".uplc" in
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
  assert_bool
    (rule ^ ": hook " ^ name ^ " shows line " ^ needle ^ ", got: " ^ out)
    (List.mem needle (String.split_on_char '\n' out))

(* Builders mirror reg_CBL38_r5_blockers (same header line counts, so
   statement lines start at 17 and 11-space body indent keeps the
   probed columns). *)

let cardano_spending ~ws ~stmts =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       SCRIPT-PURPOSE. SPENDING.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n"
  ^ ws ^ "       LINKAGE SECTION.\n       01 SCRIPT-CONTEXT.\n          05 FILLER PIC X(1).\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n"
  ^ stmts ^ "       END CONTRACT PROBE.\n"

let cardano_minting ~ws ~stmts =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       SCRIPT-PURPOSE. MINTING.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n"
  ^ ws ^ "       LINKAGE SECTION.\n       01 SCRIPT-CONTEXT.\n          05 FILLER PIC X(1).\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n"
  ^ stmts ^ "       END CONTRACT PROBE.\n"

let ws_items =
  "       01 WS-N PIC 9(4) VALUE 0.\n       01 WS-X PIC X(4) VALUE \"abcd\".\n       01 WS-M PIC 9(4) VALUE 0.\n"

(* R1: nested PERFORM. The recorded CBL-74 is discarded; the lowering's
   purpose-gate error is reported exactly as BASE reports it. *)
let r6_nested_from =
  "r6-nested-from" >:: fun _ ->
  let src =
    cardano_spending ~ws:ws_items
      ~stmts:
        "           IF WS-N = 0\n             PERFORM VARYING WS-M FROM FUNCTION LENGTH-BYTESTRING(WS-N) BY 1 UNTIL WS-M > 2 CONTINUE END-PERFORM\n             COMPUTE WS-M = FUNCTION LENGTH-BYTESTRING(CURRENT-POLICY-ID)\n           END-IF.\n"
  in
  List.iter
    (fun opt ->
      assert_head_matches_base_error ~rule:"r6-nested-from" ~src ~opt
        ~message:
          "CPS transformation error\n\
           19:14: CURRENT-POLICY-ID requires SCRIPT-PURPOSE. MINTING")
    [ "1"; "default" ]

(* R1: pending refusal in the same top-level IF. The recorded CBL-74 is
   discarded; the lowering's purpose-gate error wins. *)
let r6_nested_pending =
  "r6-nested-pending" >:: fun _ ->
  let src =
    cardano_spending ~ws:ws_items
      ~stmts:
        "           IF WS-N = 0\n             COMPUTE WS-M = FUNCTION LENGTH-BYTESTRING(WS-N)\n             PERFORM UNTIL TRUE CONTINUE END-PERFORM\n             COMPUTE WS-M = FUNCTION LENGTH-BYTESTRING(CURRENT-POLICY-ID)\n           END-IF.\n"
  in
  List.iter
    (fun opt ->
      assert_head_matches_base_error ~rule:"r6-nested-pending" ~src ~opt
        ~message:
          "CPS transformation error\n\
           20:14: CURRENT-POLICY-ID requires SCRIPT-PURPOSE. MINTING")
    [ "1"; "default" ]

(* R1: one COMPUTE holds both a recorded CBL-74 and the purpose gate.
   The lowering error wins. *)
let r6_rest_same_expr =
  "r6-rest-same-expr" >:: fun _ ->
  let src =
    cardano_spending ~ws:ws_items
      ~stmts:
        "           PERFORM UNTIL TRUE CONTINUE END-PERFORM.\n           COMPUTE WS-M = FUNCTION ADD-INTEGER(FUNCTION LENGTH-BYTESTRING(WS-N), CURRENT-POLICY-ID).\n"
  in
  List.iter
    (fun opt ->
      assert_head_matches_base_error ~rule:"r6-rest-same-expr" ~src ~opt
        ~message:
          "CPS transformation error\n\
           18:12: CURRENT-POLICY-ID requires SCRIPT-PURPOSE. MINTING")
    [ "1"; "default" ]

(* R1: recorded CBL-75 in the ADD handler's statement; the handler's
   purpose-gate error wins. *)
let r6_rest_handler =
  "r6-rest-handler" >:: fun _ ->
  let src =
    cardano_spending ~ws:ws_items
      ~stmts:
        "           PERFORM UNTIL TRUE CONTINUE END-PERFORM.\n           ADD TRUE TO WS-N NOT ON SIZE ERROR COMPUTE WS-M = FUNCTION LENGTH-BYTESTRING(CURRENT-POLICY-ID) END-ADD.\n"
  in
  List.iter
    (fun opt ->
      assert_head_matches_base_error ~rule:"r6-rest-handler" ~src ~opt
        ~message:
          "CPS transformation error\n\
           18:47: CURRENT-POLICY-ID requires SCRIPT-PURPOSE. MINTING")
    [ "1"; "default" ]

(* R1: recorded CBL-74 with a classic CBL-67 in the same IF. The
   classic check raises during lowering, so it wins. *)
let r6_rest_classic =
  "r6-rest-classic" >:: fun _ ->
  let src =
    cardano_spending ~ws:ws_items
      ~stmts:
        "           PERFORM UNTIL TRUE CONTINUE END-PERFORM.\n           IF WS-N = 0\n             COMPUTE WS-M = FUNCTION LENGTH-BYTESTRING(WS-N)\n             IF WS-X = WS-N ACCEPT ELSE REJECT END-IF\n           END-IF.\n"
  in
  List.iter
    (fun opt ->
      assert_head_matches_base_error ~rule:"r6-rest-classic" ~src ~opt
        ~message:
          "20:17: error: [CBL-67] cannot compare alphanumeric WS-X (PIC \
           X(4)) with numeric WS-N (PIC 9(4))")
    [ "1"; "default" ]

(* R1: the UNTIL case. The UNTIL condition lowers after the rest; the
   rest's purpose-gate error is a lowering error, so it wins and the
   (never-recorded) UNTIL refusal never appears. *)
let r6_late_until =
  "r6-late-until" >:: fun _ ->
  let src =
    cardano_spending ~ws:ws_items
      ~stmts:
        "           PERFORM UNTIL FUNCTION EQUALS-BYTES(WS-N, WS-N) CONTINUE END-PERFORM.\n           COMPUTE WS-M = FUNCTION LENGTH-BYTESTRING(CURRENT-POLICY-ID).\n"
  in
  List.iter
    (fun opt ->
      assert_head_matches_base_error ~rule:"r6-late-until" ~src ~opt
        ~message:
          "CPS transformation error\n\
           18:12: CURRENT-POLICY-ID requires SCRIPT-PURPOSE. MINTING")
    [ "1"; "default" ]

(* R1: the fusion case. The fused head records nothing raisable
   (CBL-74 records, then the classic CBL-67 raises during the same
   lowering), so BASE's classic error is reported. *)
let r6_fusion_74_classic =
  "r6-fusion-74-classic" >:: fun _ ->
  let src =
    cardano_spending ~ws:ws_items
      ~stmts:
        "           COMPUTE WS-M = FUNCTION LENGTH-BYTESTRING(WS-N).\n           IF WS-M = WS-X REJECT END-IF.\n"
  in
  List.iter
    (fun opt ->
      assert_head_matches_base_error ~rule:"r6-fusion-74-classic" ~src ~opt
        ~message:
          "18:22: error: [CBL-67] cannot compare numeric result of \
           FUNCTION LENGTH-BYTESTRING(WS-N) with alphanumeric WS-X (PIC \
           X(4))")
    [ "1"; "default" ]

(* R2: the extra.py arithmetic case (MINTING). The arithmetic read
   ignores the MOVE (value level: BASE compiles, pluc exits 6
   `Expected data constant`), so the shared classifier answers Bytes
   at the Arith site and CBL-75 refuses; the hook prints the
   site-specific Bytes line (hook == check). *)
let r6_arith_hook =
  "r6-arith-hook" >:: fun _ ->
  let src =
    cardano_minting ~ws:ws_items
      ~stmts:
        "           MOVE 1 TO CURRENT-POLICY-ID.\n           COMPUTE WS-M = CURRENT-POLICY-ID + 1.\n"
  in
  assert_hook_line ~rule:"r6-arith-hook" ~name:"CURRENT-POLICY-ID" ~src
    ~needle:"CURRENT-POLICY-ID: Bytes";
  List.iter
    (fun opt ->
      assert_head_refuses ~rule:"r6-arith-hook" ~src ~opt ~code:"[CBL-75]"
        ~message:
          "18:27: error: [CBL-75] arithmetic operand is a bytestring \
           (CURRENT-POLICY-ID); COMPUTE needs numbers")
    [ "1"; "default" ]

(* R1 source order: two lane-38 mismatches, no other error. The body
   lowers after the rest, but its CBL-74 is earlier in source, so it
   wins over the later CBL-75. BASE compiles (no lane-38 checks). *)
let r6_body_first =
  "r6-body-first" >:: fun _ ->
  let src =
    cardano_spending ~ws:ws_items
      ~stmts:
        "           PERFORM UNTIL TRUE COMPUTE WS-M = FUNCTION LENGTH-BYTESTRING(WS-N) END-PERFORM.\n           COMPUTE WS-M = TRUE + 1.\n"
  in
  List.iter
    (fun opt ->
      assert_base_compiles ~rule:"r6-body-first" ~src ~opt;
      assert_head_refuses ~rule:"r6-body-first" ~src ~opt ~code:"[CBL-74]"
        ~message:
          "17:73: error: [CBL-74] LENGTH-BYTESTRING expects a bytestring; \
           WS-N is numeric (PIC 9(4))")
    [ "1"; "default" ]

(* R1 source order across fusion: the fused COMPUTE/IF lowering records
   the COMPUTE's CBL-74 (line 17) and the fused extension CBL-67 (line
   18); the first in source order wins. BASE compiles (no lane-38
   checks). The extension message names the fused FUNCTION shape,
   proving the fusion fired. *)
let r6_fused_pair =
  "r6-fused-pair" >:: fun _ ->
  let src =
    cardano_spending ~ws:ws_items
      ~stmts:
        "           COMPUTE WS-M = FUNCTION LENGTH-BYTESTRING(WS-N).\n           IF WS-M = CURRENT-SPENDING-UTXO REJECT END-IF.\n"
  in
  List.iter
    (fun opt ->
      assert_base_compiles ~rule:"r6-fused-pair" ~src ~opt;
      assert_head_refuses ~rule:"r6-fused-pair" ~src ~opt ~code:"[CBL-74]"
        ~message:
          "17:54: error: [CBL-74] LENGTH-BYTESTRING expects a bytestring; \
           WS-N is numeric (PIC 9(4))")
    [ "1"; "default" ]

let suite =
  "reg_CBL38_r6_refusal_phase"
  >::: [
         r6_nested_from;
         r6_nested_pending;
         r6_rest_same_expr;
         r6_rest_handler;
         r6_rest_classic;
         r6_late_until;
         r6_fusion_74_classic;
         r6_arith_hook;
         r6_body_first;
         r6_fused_pair;
       ]

let _ = run_test_tt_main suite
