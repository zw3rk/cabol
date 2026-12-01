(* Lane 38 round 7 (review R4 blocker 1): read-site cells.

   The read site must be the site of the READ THE LOWERING PERFORMS,
   per path. ADD/SUBTRACT (and any other statement) read an operand
   through [transform_operand], which sees the written value, so their
   CBL-75 check classifies at [`Other]; COMPUTE binary sides read
   through [transform_arith_expr], whose name-based Data unwrap ignores
   the write (BASE faults `Expected data constant'), so they keep
   [`Arith]. A bare COMPUTE operand is never refused (U1, lane 38 R8,
   review R5 blocker): a program-wide "written somewhere" flag cannot
   justify a refusal, so the bare operand keeps BASE's outcome in
   every case (proven-only rule: the read's kind depends on flow, so
   it is not proven).

   Value-level evidence (BASE + pluc, MINTING, -O0/-O1/default;
   scratch probe_forms.py): after `MOVE 1 TO CURRENT-POLICY-ID',
   ADD/SUBTRACT (bare and ON SIZE ERROR) compile on BASE and evaluate
   to 1/-1; COMPUTE binary (+,-,*,/, scoped or not) compiles on BASE
   and faults `Type mismatch: Expected data constant'; every bare
   COMPUTE of CURRENT-POLICY-ID compiles on BASE and HEAD to identical
   UPLC. With no write, a write after the read, a false conditional
   write or an unused-paragraph write it evaluates to the policy
   bytes; with a write before the read (`MOVE 1' then the COMPUTE) it
   faults `Type mismatch: Expected data constant' on both (review r6;
   HEAD keeps BASE's fault, no refusal).
   ADD/SUBTRACT GIVING is a parse error with HEAD's own decided
   diagnostic (lane 86 r25 ROUNDED grammar, ADDENDUM 14(1)) while
   BASE keeps the generic one; MULTIPLY/DIVIDE statements do not
   exist in the grammar (parser.mly has only
   AddStmt/SubtractStmt/ComputeStmt; the lexer has no GIVING
   keyword): those spellings stay parse errors identical on BASE
   and HEAD.

   On frozen L38R6 the read-site detectors fail (add-direct,
   sub-direct, add-ose, sub-ose refuse; hook-add prints a Bytes
   line). compute-add/sub/mul/div, compute-bare-nowrite and the four
   parse-identity cells pass there too (retained pins). On frozen
   L38R7 (round-7 HEAD) the U1 detectors fail: compute-bare,
   compute-write-after-read, compute-false-conditional and
   compute-unused-paragraph refuse, and hook-compute-bare prints a
   Bytes line. *)

open OUnit2

let head_exe =
  match Sys.getenv_opt "CABOL_REVIEW_CLI" with
  | Some exe -> exe
  | None -> failwith "reg_CBL38_r7_read_site requires CABOL_REVIEW_CLI"

(** Base exe: the lane-36 final compiler at the pinned commit, via
    test/ref_exe.ml ($CABOL_L38_BASE override, else the `make
    reference-exes` cache). *)
let base_exe = Ref_exe.resolve Ref_exe.L38_base

let shell_quote s =
  let buf = Buffer.create (String.length s + 2) in
  Buffer.add_char buf '\'';
  String.iter
    (fun c ->
      if c = '\'' then Buffer.add_string buf "'\\''" else Buffer.add_char buf c)
    s;
  Buffer.add_char buf '\'';
  Buffer.contents buf

(** Byte-identity switch set (controller decision, lane 60 round 3):
    the CBL62 set, as in reg_CBL62_operand_matrix.ml and
    reg_CBL66_67_68_r7.ml: the totprec switch
    ([CABOL_DEBUG_UPLC_DISABLE=totprec]), [CABOL_DEBUG_D2_DISABLE=1]
    (lane 57 D2 kind-probe drops) and
    [CABOL_DEBUG_P4_ROUNDTRIP_KEEP=1] (lane 57 P4 roundtrip removals),
    plus [--unchecked=payload-shape] (lane 48 payload-shape gate,
    passed as an argument). Only the HEAD side of
    [assert_head_pinned_bytes] compiles with the set; the BASE side,
    every refusal pin and every other assertion stay unswitched.
    Threaded per child process
    ([~extra_env]/[~extra_args]); the test process environment is never
    mutated. *)
let head_sw_env =
  [
    "CABOL_DEBUG_UPLC_DISABLE=totprec";
    "CABOL_DEBUG_D2_DISABLE=1";
    "CABOL_DEBUG_P4_ROUNDTRIP_KEEP=1";
  ]

let head_sw_args = [ "--unchecked=payload-shape" ]

let compile ?(extra_env = []) ?(extra_args = []) exe src opt =
  let dir = Filename.get_temp_dir_name () in
  let cabol = Filename.temp_file ~temp_dir:dir "r7cell" ".cabol" in
  let uplc = Filename.temp_file ~temp_dir:dir "r7cell" ".uplc" in
  let oc = open_out cabol in
  output_string oc src;
  close_out oc;
  let env_prefix =
    match extra_env with
    | [] -> ""
    | assigns ->
        "env " ^ String.concat " " (List.map shell_quote assigns) ^ " "
  in
  let arg_suffix =
    match extra_args with
    | [] -> ""
    | args -> " " ^ String.concat " " (List.map shell_quote args)
  in
  let cmd =
    Printf.sprintf "%s%s compile %s -o %s%s%s" env_prefix
      (shell_quote exe) (shell_quote cabol) (shell_quote uplc)
      (if opt = "1" then " -O 1" else if opt = "0" then " -O 0" else "")
      arg_suffix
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

(* Alpha-normalization for the HEAD-vs-BASE differential pin (review
   §4a): the d83f4c6e3 B4 linearization renumbered fresh-name counters,
   which print as [_<digits>] suffixes, and rewrapped some terms, so raw
   byte identity with the frozen lane-36 BASE no longer holds. Both
   sides are normalized identically: every [_] immediately followed by
   one or more ASCII digits becomes [_#], and every run of whitespace
   (space, tab, newline, CR) becomes a single space (leading/trailing
   runs are dropped). The [_N] rewrite fires ONLY on an underscore
   followed by digits -- bare numeric tokens (1, -1, 42) and lone
   underscores never match, so a same-size content change (swapped
   builtin, flipped comparison, changed constant such as the
   ADD/SUBTRACT 1/-1 value cells) still fails. *)
let normalize_uplc s =
  let n = String.length s in
  let buf = Buffer.create n in
  let is_digit c = c >= '0' && c <= '9' in
  let is_ws c = c = ' ' || c = '\t' || c = '\n' || c = '\r' in
  let i = ref 0 in
  let pending_space = ref false in
  while !i < n do
    let c = s.[!i] in
    if is_ws c then (
      pending_space := true;
      incr i)
    else (
      if !pending_space then (
        if Buffer.length buf > 0 then Buffer.add_char buf ' ';
        pending_space := false);
      if c = '_' then (
        let j = ref (!i + 1) in
        while !j < n && is_digit s.[!j] do
          incr j
        done;
        if !j > !i + 1 then (
          Buffer.add_string buf "_#";
          i := !j)
        else (
          Buffer.add_char buf '_';
          incr i))
      else (
        Buffer.add_char buf c;
        incr i))
  done;
  Buffer.contents buf

(* HEAD and BASE both compile (BASE's value is probe-verified: 1/-1
   for ADD/SUBTRACT, policy bytes for the no-write bare COMPUTE); the
   HEAD UPLC byte size under the switch set above is pinned as an exact
   integer ([~bytes]). The HEAD side compiles with the switch set; the
   BASE side stays unswitched. Post-Batch-2 the d83f4c6e3 B4
   linearization renumbered fresh names, so HEAD UPLC is uniformly
   smaller than the frozen lane-36 BASE (shorter names); raw byte
   identity no longer holds. Beyond the size, the leg checks
   [normalize_uplc h = normalize_uplc b] against the live BASE
   emission, so any same-size content change still fails. This states
   only alpha-normalized equivalence with BASE, not raw byte identity. *)
let assert_head_pinned_bytes ~rule ~src ~opt ~bytes =
  match
    ( compile head_exe src opt ~extra_env:head_sw_env
        ~extra_args:head_sw_args,
      compile base_exe src opt )
  with
  | (0, _, Some h), (0, _, Some b) ->
      assert_equal ~printer:string_of_int bytes (String.length h)
        ~msg:(rule ^ "@" ^ opt ^ ": HEAD UPLC bytes (pinned)");
      assert_equal ~printer:(fun s -> s)
        (normalize_uplc b) (normalize_uplc h)
        ~msg:(rule ^ "@" ^ opt ^ ": HEAD UPLC == BASE UPLC (normalized)")
  | (rc_h, out_h, _), (rc_b, out_b, _) ->
      assert_failure
        (rule ^ "@" ^ opt ^ ": both must compile; HEAD rc="
       ^ string_of_int rc_h ^ " " ^ out_h ^ " BASE rc=" ^ string_of_int rc_b
       ^ " " ^ out_b)

(* HEAD compiles (its pluc outcome is probe-verified separately; see
   the lane-86 note on the ose cells: with-clause programs carry check
   code, so byte identity with BASE no longer holds). *)
let assert_head_compiles ~rule ~src ~opt =
  (match
     compile head_exe src opt ~extra_env:head_sw_env
       ~extra_args:head_sw_args
   with
  | 0, _, Some _ -> ()
  | rc, err, _ ->
      assert_failure
        (rule ^ "@" ^ opt ^ ": HEAD rc=" ^ string_of_int rc ^ ": " ^ err))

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

(* Lane 86 r31: HEAD refuses with its own decided diagnostic while
   BASE refuses with the older generic one. HEAD and BASE must both
   refuse rc=1; HEAD full output contains every [head_message] part
   (the exact new code/span/text); BASE full output contains every
   [base_message] part (the old wording, pinned as the pre-change
   record). Used only where the branch diagnostic deliberately
   supersedes the BASE wording (ADD/SUBTRACT GIVING after the lane
   86 r25 ROUNDED grammar change, ADDENDUM 14(1)): the byte-identity
   leg of [assert_head_matches_base_error] cannot hold there. *)
let assert_head_new_parse_error ~rule ~src ~opt ~head_message
    ~base_message =
  (match (compile head_exe src opt, compile base_exe src opt) with
  | (1, head_err, _), (1, base_err, _) ->
      List.iter
        (fun part ->
          assert_bool
            (rule ^ "@" ^ opt ^ ": HEAD want " ^ part ^ ", got: "
           ^ head_err)
            (starts_with part head_err))
        (String.split_on_char '\n' head_message);
      List.iter
        (fun part ->
          assert_bool
            (rule ^ "@" ^ opt ^ ": BASE want " ^ part ^ ", got: "
           ^ base_err)
            (starts_with part base_err))
        (String.split_on_char '\n' base_message)
  | (rc_h, head_err, _), (rc_b, base_err, _) ->
      assert_failure
        (rule ^ "@" ^ opt ^ ": both must refuse rc=1; HEAD rc="
       ^ string_of_int rc_h ^ " " ^ head_err ^ " BASE rc="
       ^ string_of_int rc_b ^ " " ^ base_err))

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
    (fun (opt, bytes) ->
      assert_head_pinned_bytes ~rule:"r7-add-direct" ~src ~opt ~bytes)
    [ ("1", 42361); ("default", 12564) ]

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
    (fun (opt, bytes) ->
      assert_head_pinned_bytes ~rule:"r7-sub-direct" ~src ~opt ~bytes)
    [ ("1", 42366); ("default", 12565) ]

(* R7: scoped ADD (ON SIZE ERROR) takes the same direct-operand path.
   Lane 86: with-clause programs carry check code, so HEAD bytes differ
   from BASE by design; the rule pins compilation (not bytes). Probe
   value (pluc, MINTING): HEAD 1 = BASE 1 (result fits, ON skipped). *)
let r7_add_ose =
  "r7-add-ose" >:: fun _ ->
  let src =
    cardano_minting ~ws:ws_items
      ~stmts:(move1 ^ "           ADD CURRENT-POLICY-ID TO WS-M" ^ ose ^ tail)
  in
  List.iter
    (fun opt ->
      assert_head_compiles ~rule:"r7-add-ose" ~src ~opt;
      assert_base_compiles ~rule:"r7-add-ose" ~src ~opt)
    [ "1"; "default" ]

(* R7: scoped SUBTRACT takes the same direct-operand path.
   Lane 86: SUBTRACT 1 FROM WS-M with WS-M PIC 9(4) VALUE 0 is a size
   error (unsigned receiver rejects the negative result), so WS-M keeps
   0 and the ON body (MOVE 0) is a no-op: probe value (pluc, MINTING)
   HEAD 0 vs BASE -1 (unbounded store). The rule pins compilation
   (not bytes, which carry the check code by design). *)
let r7_sub_ose =
  "r7-sub-ose" >:: fun _ ->
  let src =
    cardano_minting ~ws:ws_items
      ~stmts:
        (move1 ^ "           SUBTRACT CURRENT-POLICY-ID FROM WS-M" ^ ose_sub
       ^ tail)
  in
  List.iter
    (fun opt ->
      assert_head_compiles ~rule:"r7-sub-ose" ~src ~opt;
      assert_base_compiles ~rule:"r7-sub-ose" ~src ~opt)
    [ "1"; "default" ]

(* U1 (lane 38, R8): re-pinned from the R7 refusal. A program-wide
   write flag cannot justify a refusal, so the bare COMPUTE operand
   keeps BASE's outcome: HEAD compiles like BASE (rc 0 both, exact
   HEAD sizes pinned; pluc: the policy bytes). Fails on L38R7
   (which refuses CBL-75). *)
let r7_compute_bare =
  "r7-compute-bare" >:: fun _ ->
  let src =
    cardano_minting ~ws:ws_items
      ~stmts:(move1 ^ "           COMPUTE WS-M = CURRENT-POLICY-ID.\n" ^ tail)
  in
  List.iter
    (fun (opt, bytes) ->
      assert_head_pinned_bytes ~rule:"r7-compute-bare" ~src ~opt ~bytes)
    [ ("1", 42274); ("default", 12656) ]

(* U1 (lane 38, R8): the reviewer's write-after-read shape. The write
   comes after the read, so no flow reaches it; BASE compiles and
   evaluates the policy bytes, and HEAD must do the same. Fails on
   L38R7 (which refuses CBL-75). *)
let r7_compute_write_after_read =
  "r7-compute-write-after-read" >:: fun _ ->
  let src =
    cardano_minting ~ws:ws_items
      ~stmts:
        ("           COMPUTE WS-M = CURRENT-POLICY-ID.\n" ^ move1 ^ tail)
  in
  List.iter
    (fun (opt, bytes) ->
      assert_head_pinned_bytes ~rule:"r7-compute-write-after-read" ~src ~opt
        ~bytes)
    [ ("0", 44496); ("1", 42288); ("default", 12948) ]

(* U1 (lane 38, R8): the reviewer's false-conditional-write shape. The
   write cannot execute (WS-N is 0), so the read keeps the built-in
   binding; BASE compiles and evaluates the policy bytes. Fails on
   L38R7 (which refuses CBL-75). *)
let r7_compute_false_conditional =
  "r7-compute-false-conditional" >:: fun _ ->
  let src =
    cardano_minting ~ws:ws_items
      ~stmts:
        ("           IF WS-N = 1 MOVE 1 TO CURRENT-POLICY-ID END-IF.\n"
       ^ "           COMPUTE WS-M = CURRENT-POLICY-ID.\n" ^ tail)
  in
  List.iter
    (fun (opt, bytes) ->
      assert_head_pinned_bytes ~rule:"r7-compute-false-conditional" ~src ~opt
        ~bytes)
    [ ("0", 46349); ("1", 43125); ("default", 12954) ]

(* U1 (lane 38, R8): the reviewer's unused-paragraph-write shape. The
   write sits in a paragraph nothing performs; BASE compiles and
   evaluates the policy bytes. Fails on L38R7 (which refuses CBL-75). *)
let r7_compute_unused_paragraph =
  "r7-compute-unused-paragraph" >:: fun _ ->
  let src =
    "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       SCRIPT-PURPOSE. MINTING.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n"
    ^ ws_items ^ "       LINKAGE SECTION.\n       01 SCRIPT-CONTEXT.\n          05 FILLER PIC X(1).\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n"
    ^ "           COMPUTE WS-M = CURRENT-POLICY-ID.\n" ^ tail
    ^ "       UNUSED-PARA.\n" ^ move1 ^ "       END CONTRACT PROBE.\n"
  in
  List.iter
    (fun (opt, bytes) ->
      assert_head_pinned_bytes ~rule:"r7-compute-unused-paragraph" ~src ~opt
        ~bytes)
    [ ("0", 44314); ("1", 42288); ("default", 12948) ]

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
    (fun (opt, bytes) ->
      assert_head_pinned_bytes ~rule:"r7-compute-bare-nowrite" ~src ~opt ~bytes)
    [ ("1", 42288); ("default", 12948) ]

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

(* Lane 86 r32 (review r30 B7; ex r31 parse-identity): ADD/SUBTRACT
   GIVING is a parse error on both exes, but HEAD reports its own
   decided diagnostic. GIVING is unsupported in CABOL (the lexer has
   no GIVING keyword), so HEAD names it as unsupported with the
   COMPUTE rewrite instead of the r25/r31 ROUNDED-expectation wording
   (ROUNDED is optional, so that wording misled): HEAD [PARSE-001]
   18:26 (ADD) / 18:33 (SUBTRACT), pointing at GIVING with (GIVING is
   not supported; write COMPUTE <receiver> = ... instead). The
   receiver cannot interpolate (the marker action runs before the
   statement reduces, and Menhir rule parameters take symbols, not
   values), so the order's e.g. text ships verbatim. BASE
   (pre-ROUNDED grammar) keeps the generic (18:32 / 18:39 Syntax
   error) plus Unknown keyword (WS-N). HEAD reports PARSE-001 at
   default and -O 1. MULTIPLY/DIVIDE statements still do not exist in
   the grammar: those two cells stay byte-identical
   (assert_head_matches_base_error).
   Passes on L38R6 too (retained pins, old wording both sides). *)
let r7_add_giving_parse =
  "r7-add-giving-parse" >:: fun _ ->
  let src =
    cardano_minting ~ws:ws_items
      ~stmts:(move1 ^ "           ADD 1 TO WS-M GIVING WS-N.\n" ^ tail)
  in
  List.iter
    (fun opt ->
      assert_head_new_parse_error ~rule:"r7-add-giving-parse" ~src ~opt
        ~head_message:
          "[PARSE-001]\n18:26: GIVING is not supported; write \
           COMPUTE <receiver> = ... instead"
        ~base_message:"18:32: Syntax error\nUnknown keyword")
    [ "1"; "default" ]

let r7_sub_giving_parse =
  "r7-sub-giving-parse" >:: fun _ ->
  let src =
    cardano_minting ~ws:ws_items
      ~stmts:(move1 ^ "           SUBTRACT 1 FROM WS-M GIVING WS-N.\n" ^ tail)
  in
  List.iter
    (fun opt ->
      assert_head_new_parse_error ~rule:"r7-sub-giving-parse" ~src ~opt
        ~head_message:
          "[PARSE-001]\n18:33: GIVING is not supported; write \
           COMPUTE <receiver> = ... instead"
        ~base_message:"18:39: Syntax error\nUnknown keyword")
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

(* U1 (lane 38, R8): re-pinned from the R7 Bytes pin. With no
   bare-COMPUTE refusal there is no Arith read of the operand left to
   pin: the lowering's reads see the write (Other), so the hook
   prints Unknown and never Bytes. Fails on L38R7 (Bytes line). *)
let r7_hook_compute_bare_unknown =
  "r7-hook-compute-bare-unknown" >:: fun _ ->
  let src =
    cardano_minting ~ws:ws_items
      ~stmts:(move1 ^ "           COMPUTE WS-M = CURRENT-POLICY-ID.\n" ^ tail)
  in
  assert_hook ~rule:"r7-hook-compute-bare-unknown" ~name:"CURRENT-POLICY-ID"
    ~src
    ~needle:(Some "CURRENT-POLICY-ID: Unknown")
    ~absent:(Some "CURRENT-POLICY-ID: Bytes")

let suite =
  "reg_CBL38_r7_read_site"
  >::: [
         r7_add_direct;
         r7_sub_direct;
         r7_add_ose;
         r7_sub_ose;
         r7_compute_bare;
         r7_compute_write_after_read;
         r7_compute_false_conditional;
         r7_compute_unused_paragraph;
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
         r7_hook_compute_bare_unknown;
       ]

let _ = run_test_tt_main suite
