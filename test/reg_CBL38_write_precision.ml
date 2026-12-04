(** reg_CBL38_write_precision — lane 38 round 3 (W1) cells.

    Write-precision cells for the shared classifier: a write whose
    source kind is proven and equal to the destination's proven kind
    keeps the proof ([lane38_copy_keeps_proof]: literals, FUNCTION
    results via the Type_checker result table, arithmetic results,
    proven named operands); a write of a different or unproven kind
    still drops it (Unknown). Run exe-based: every cell compiles the
    same source with the HEAD exe ([CABOL_REVIEW_CLI]) and the BASE
    exe ([CABOL_L38_BASE], lane 36 final l36-88ab611f4) at -O 1 and
    default.

    - Keeping: an equal-kind write (Int into PIC 9 via literal,
      FUNCTION result, arithmetic; Bytes into PIC X via literal and
      bytes FUNCTION; plus COMPUTE-bare, SET-index and STRING-INTO
      forms), then a later read of the item in a refused position.
      HEAD refuses with the decided code (the kept proof is proven);
      BASE compiles each (BASE has no lane-38 checks). The
      W1-sensitive cells (FUNCTION-result sources) fail on the
      pre-W1 exe L38R2, which compiles them; literal/arithmetic
      keeps were already precise there.
    - Dropping: a disagreeing or unproven write (bytes FUNCTION
      result MOVEd into the PIC 9 item, a LINKAGE/Data source),
      then a later read of the item. The hook reports Unknown and
      HEAD keeps BASE's outcome (rc 0 both, exact HEAD sizes pinned plus
      alpha-normalized UPLC equality with BASE).
    - Hook agreement: every cell pins the hook answer for the
      written item ([CABOL_DEBUG_OPERAND_KIND]). *)

open OUnit2

let head_exe =
  match Sys.getenv_opt "CABOL_REVIEW_CLI" with
  | Some e -> e
  | None -> failwith "reg_CBL38_write_precision requires CABOL_REVIEW_CLI"

(** Base exe: the lane-36 final compiler at the pinned commit, via
    test/ref_exe.ml ($CABOL_L38_BASE override, else the `make
    reference-exes` cache); a missing BASE FAILS (never silently
    passes). *)
let base_exe = Ref_exe.resolve Ref_exe.L38_base

let raw_tmp = Filename.get_temp_dir_name ()

(** Byte-identity switch set (controller decision, lane 60 round 3,
    as in reg_CBL38_r7_read_site and reg_CBL62_operand_matrix): the
    totprec switch ([CABOL_DEBUG_UPLC_DISABLE=totprec]),
    [CABOL_DEBUG_D2_DISABLE=1] (lane 57 D2 kind-probe drops),
    [CABOL_DEBUG_P4_ROUNDTRIP_KEEP=1] (lane 57 P4 roundtrip
    removals), the datum-none leg ([CABOL_DEBUG_DATUMNONE_DISABLE=1],
    lane 95 r2 CBL62/CBL66-68 precedent: the TLet-unit dispatch for
    spending ignorers), plus [--unchecked=payload-shape] (lane 48
    payload-shape gate, passed as an argument). Every leg post-dates
    the lane-36 BASE; the byte-identity leg pins guarded behavior,
    not the preamble, so only the HEAD side of [assert_head_pinned_bytes]
    compiles with the set. Refusal/hook legs always run on the
    gate-on dispatch. Post-Batch-2 the d83f4c6e3 B4 linearization
    renumbered fresh names, shrinking HEAD UPLC uniformly, so raw byte
    identity with the frozen BASE no longer holds; the cells below pin
    exact HEAD UPLC sizes (verified per cell and opt) and check
    alpha-normalized UPLC equality with the live BASE emission
    ([normalize_uplc h = normalize_uplc b]); the
    HEAD rc is additionally pinned with all checks on
    (no switches can mask a HEAD-only refusal). *)
let head_sw_env =
  [
    "CABOL_DEBUG_UPLC_DISABLE=totprec";
    "CABOL_DEBUG_D2_DISABLE=1";
    "CABOL_DEBUG_P4_ROUNDTRIP_KEEP=1";
    "CABOL_DEBUG_DATUMNONE_DISABLE=1";
  ]

let head_sw_args = [ "--unchecked=payload-shape" ]
(* Single-quote a shell word (for the [extra_env]/[extra_args] switch
   set below). *)
let shell_quote s =
  let buf = Buffer.create (String.length s + 2) in
  Buffer.add_char buf '\'';
  String.iter
    (fun c ->
      if c = '\'' then Buffer.add_string buf "'\\''" else Buffer.add_char buf c)
    s;
  Buffer.add_char buf '\'';
  Buffer.contents buf

let compile_with ?(extra_env = []) ?(extra_args = []) exe ~source ~opt ~hook =
  let path = Filename.temp_file ~temp_dir:raw_tmp "cbl38w" ".cabol" in
  let out = path ^ ".uplc" in
  let oc = open_out path in
  output_string oc source;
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
  let hook_assign =
    match hook with
    | None -> ""
    | Some h -> Printf.sprintf "CABOL_DEBUG_OPERAND_KIND=%s " (Filename.quote h)
  in
  let cmd =
    Printf.sprintf "%s%s%s compile %s -o %s%s%s" env_prefix hook_assign
      (Filename.quote exe) (Filename.quote path) (Filename.quote out)
      (if opt = "o1" then " -O 1" else "")
      arg_suffix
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
  let bytes =
    try
      let ic2 = open_in_bin out in
      let n = in_channel_length ic2 in
      let s = Bytes.create n in
      really_input ic2 s 0 n;
      close_in ic2;
      Some (Bytes.to_string s)
    with Sys_error _ -> None
  in
  (try Sys.remove out with Sys_error _ -> ());
  (rc, output, bytes)

let contains needle hay =
  let nn = String.length needle and hn = String.length hay in
  let rec go i =
    if i + nn > hn then false
    else if String.sub hay i nn = needle then true
    else go (i + 1)
  in
  go 0

(* ------------------------------------------------------------------ *)
(* Program builders.                                                   *)
(* ------------------------------------------------------------------ *)

let linkage_ok =
  "       01 SCRIPT-CONTEXT.\n          05 FILLER PIC X(1).\n"

let linkage_num =
  "       01 SCRIPT-CONTEXT.\n          05 FILLER PIC X(1).\n          05 LINK-N \
   PIC 9(4).\n"

let cardano_program ~linkage ~contract ~ws ~stmts =
  Printf.sprintf
    "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. %s.\n       \
     SCRIPT-PURPOSE. SPENDING.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION \
     SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       \
     WORKING-STORAGE SECTION.\n%s       LINKAGE SECTION.\n%s       PROCEDURE \
     DIVISION.\n       MAIN-LOGIC.\n%s           ACCEPT.\n       END CONTRACT \
     %s.\n"
    contract ws linkage stmts contract

let cardano_spending ~contract ~ws ~stmts =
  cardano_program ~linkage:linkage_ok ~contract ~ws ~stmts

let ws_items =
  "       01 WS-N PIC 9(4) VALUE 0.\n       01 WS-X PIC X(4) VALUE \"abcd\".\n       \
   01 WS-M PIC 9(4) VALUE 0.\n       01 WS-D USAGE DATA.\n"

(** HEAD refuses with [code] and [message] at both levels. *)
let assert_head_refuses ~label ~code ~message source =
  List.iter
    (fun opt ->
      let rc, output, _ = compile_with head_exe ~source ~opt ~hook:None in
      assert_bool
        (Printf.sprintf "%s@%s: HEAD must refuse" label opt)
        (rc <> 0);
      assert_bool
        (Printf.sprintf "%s@%s: code %s in %S" label opt code output)
        (contains code output);
      assert_bool
        (Printf.sprintf "%s@%s: message %S in %S" label opt message output)
        (contains message output))
    [ "o1"; "o0" ]

(** Alpha-normalization for the HEAD-vs-BASE differential pin (review
    §4a): the d83f4c6e3 B4 linearization renumbered fresh-name counters,
    which print as [_<digits>] suffixes, and rewrapped some terms, so raw
    byte identity with the frozen lane-36 BASE no longer holds. Both
    sides are normalized identically: every [_] immediately followed by
    one or more ASCII digits becomes [_#], and every run of whitespace
    (space, tab, newline, CR) becomes a single space (leading/trailing
    runs are dropped). The [_N] rewrite fires ONLY on an underscore
    followed by digits -- bare numeric tokens (1, -1, 42) and lone
    underscores never match, so a same-size content change (swapped
    builtin, flipped comparison, changed constant) still fails. *)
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

(** HEAD outcome pins under the strict CBL38 byte policy: HEAD compiles
    with all checks on (rc pinned 0, so no switch can mask a HEAD-only
    refusal) and BASE compiles too (rc pinned 0: the outcome agreement);
    the HEAD UPLC byte sizes under the switch set above are pinned as
    exact integers ([~o1] at -O 1, [~o0] at default). Post-Batch-2 the
    d83f4c6e3 B4 linearization renumbered fresh names, so HEAD UPLC is
    uniformly smaller than the frozen lane-36 BASE (shorter names, fewer
    wraps); raw byte identity no longer holds. Beyond the sizes, the leg
    checks [normalize_uplc h = normalize_uplc b] against the live BASE
    emission, so any same-size content change still fails. This states
    only alpha-normalized equivalence with BASE, not raw byte identity. *)
let assert_head_pinned_bytes ~label ~o1 ~o0 source =
  List.iter
    (fun (opt, want) ->
      (match compile_with head_exe ~source ~opt ~hook:None with
      | 0, _, _ -> ()
      | rc, out, _ ->
          assert_failure
            (label ^ "@" ^ opt ^ ": HEAD rc (all checks on) must be 0, got "
           ^ string_of_int rc ^ ": " ^ out));
      let rc_h, out_h, bytes_h =
        compile_with head_exe ~source ~opt ~hook:None
          ~extra_env:head_sw_env ~extra_args:head_sw_args
      in
      let rc_b, out_b, bytes_b =
        compile_with base_exe ~source ~opt ~hook:None
      in
      assert_equal
        ~printer:string_of_int 0 rc_h ~msg:(label ^ "@" ^ opt ^ ": HEAD rc");
      assert_equal
        ~printer:string_of_int 0 rc_b ~msg:(label ^ "@" ^ opt ^ ": BASE rc");
      match (bytes_h, bytes_b) with
      | Some h, Some b ->
          assert_equal ~printer:string_of_int want (String.length h)
            ~msg:(label ^ "@" ^ opt ^ ": HEAD UPLC bytes (pinned)");
          assert_equal ~printer:(fun s -> s)
            (normalize_uplc b) (normalize_uplc h)
            ~msg:(label ^ "@" ^ opt ^ ": HEAD UPLC == BASE UPLC (normalized)")
      | _ ->
          assert_failure
            (label ^ "@" ^ opt ^ ": HEAD must compile; HEAD=" ^ out_h
           ^ " BASE=" ^ out_b))
    [ ("o1", o1); ("o0", o0) ]

(** The hook reports [kind] for [name] on the HEAD exe. *)
let assert_hook ~label ~name ~kind source =
  let _, output, _ =
    compile_with head_exe ~source ~opt:"o0" ~hook:(Some name)
  in
  assert_bool
    (Printf.sprintf "%s: hook %s: %s in %S" label name kind output)
    (contains (name ^ ": " ^ kind) output)

(* ------------------------------------------------------------------ *)
(* Keeping cells: equal-kind writes keep the proof.                    *)
(* ------------------------------------------------------------------ *)

(* The P1 example: the LENGTH-BYTESTRING (Int) self-write into PIC 9
   WS-N keeps Int, so the argument is refused. W1-sensitive: the
   pre-W1 exe compiles this. *)
let t_w1_p1 _ =
  let source =
    cardano_spending ~contract:"C38-W1P1" ~ws:ws_items
      ~stmts:"           MOVE FUNCTION LENGTH-BYTESTRING(WS-N) TO WS-N.\n"
  in
  assert_hook ~label:"w1-p1" ~name:"WS-N" ~kind:"Int" source;
  assert_head_refuses ~label:"w1-p1" ~code:"[CBL-74]"
    ~message:
      "LENGTH-BYTESTRING expects a bytestring; WS-N is numeric (PIC 9(4))"
    source

(* Int into PIC 9 via a literal MOVE keeps Int. *)
let t_w1_keep_literal _ =
  let source =
    cardano_spending ~contract:"C38-W1KL" ~ws:ws_items
      ~stmts:
        "           MOVE 5 TO WS-N.\n           DISPLAY FUNCTION \
         LENGTH-BYTESTRING(WS-N).\n"
  in
  assert_hook ~label:"w1-keep-literal" ~name:"WS-N" ~kind:"Int" source;
  assert_head_refuses ~label:"w1-keep-literal" ~code:"[CBL-74]"
    ~message:
      "LENGTH-BYTESTRING expects a bytestring; WS-N is numeric (PIC 9(4))"
    source

(* Int into PIC 9 via an Int FUNCTION result keeps Int. W1-sensitive:
   the pre-W1 exe drops the proof (the FUNCTION source carries no
   fixpoint proof) and compiles. *)
let t_w1_keep_function _ =
  let source =
    cardano_spending ~contract:"C38-W1KF" ~ws:ws_items
      ~stmts:
        "           MOVE FUNCTION LENGTH-BYTESTRING(WS-X) TO WS-N.\n           \
         DISPLAY FUNCTION LENGTH-BYTESTRING(WS-N).\n"
  in
  assert_hook ~label:"w1-keep-function" ~name:"WS-N" ~kind:"Int" source;
  assert_head_refuses ~label:"w1-keep-function" ~code:"[CBL-74]"
    ~message:
      "LENGTH-BYTESTRING expects a bytestring; WS-N is numeric (PIC 9(4))"
    source

(* Int into PIC 9 via arithmetic (COMPUTE of AEBinary: W_always Int). *)
let t_w1_keep_arith _ =
  let source =
    cardano_spending ~contract:"C38-W1KA" ~ws:ws_items
      ~stmts:
        "           COMPUTE WS-N = 1 + 2.\n           DISPLAY FUNCTION \
         LENGTH-BYTESTRING(WS-N).\n"
  in
  assert_hook ~label:"w1-keep-arith" ~name:"WS-N" ~kind:"Int" source;
  assert_head_refuses ~label:"w1-keep-arith" ~code:"[CBL-74]"
    ~message:
      "LENGTH-BYTESTRING expects a bytestring; WS-N is numeric (PIC 9(4))"
    source

(* Int into PIC 9 via a bare-FUNCTION COMPUTE (W_copy + W1). *)
let t_w1_keep_compute_bare _ =
  let source =
    cardano_spending ~contract:"C38-W1KC" ~ws:ws_items
      ~stmts:
        "           COMPUTE WS-N = FUNCTION LENGTH-BYTESTRING(WS-X).\n           \
         DISPLAY FUNCTION LENGTH-BYTESTRING(WS-N).\n"
  in
  assert_hook ~label:"w1-keep-compute-bare" ~name:"WS-N" ~kind:"Int" source;
  assert_head_refuses ~label:"w1-keep-compute-bare" ~code:"[CBL-74]"
    ~message:
      "LENGTH-BYTESTRING expects a bytestring; WS-N is numeric (PIC 9(4))"
    source

(* Int into PIC 9 via SET-index of a FUNCTION result (W_copy + W1). *)
let t_w1_keep_set _ =
  let source =
    cardano_spending ~contract:"C38-W1KS" ~ws:ws_items
      ~stmts:
        "           SET WS-N TO FUNCTION LENGTH-BYTESTRING(WS-X).\n           \
         DISPLAY FUNCTION LENGTH-BYTESTRING(WS-N).\n"
  in
  assert_hook ~label:"w1-keep-set" ~name:"WS-N" ~kind:"Int" source;
  assert_head_refuses ~label:"w1-keep-set" ~code:"[CBL-74]"
    ~message:
      "LENGTH-BYTESTRING expects a bytestring; WS-N is numeric (PIC 9(4))"
    source

(* Bytes into PIC X via a literal MOVE keeps Bytes. *)
let t_w1_keep_bytes_literal _ =
  let source =
    cardano_spending ~contract:"C38-W1KBL" ~ws:ws_items
      ~stmts:
        "           MOVE \"abcd\" TO WS-X.\n           DISPLAY FUNCTION \
         ADD-INTEGER(WS-X, 1).\n"
  in
  assert_hook ~label:"w1-keep-bytes-literal" ~name:"WS-X" ~kind:"Bytes" source;
  assert_head_refuses ~label:"w1-keep-bytes-literal" ~code:"[CBL-74]"
    ~message:"ADD-INTEGER expects an integer; WS-X is alphanumeric (PIC X(4))"
    source

(* Bytes into PIC X via a bytes FUNCTION result keeps Bytes.
   W1-sensitive: the pre-W1 exe drops the proof and compiles. *)
let t_w1_keep_bytes_function _ =
  let source =
    cardano_spending ~contract:"C38-W1KBF" ~ws:ws_items
      ~stmts:
        "           MOVE FUNCTION APPEND-BYTESTRING(\"a\", \"b\") TO WS-X.\n           \
         DISPLAY FUNCTION ADD-INTEGER(WS-X, 1).\n"
  in
  assert_hook ~label:"w1-keep-bytes-function" ~name:"WS-X" ~kind:"Bytes" source;
  assert_head_refuses ~label:"w1-keep-bytes-function" ~code:"[CBL-74]"
    ~message:"ADD-INTEGER expects an integer; WS-X is alphanumeric (PIC X(4))"
    source

(* Bytes into PIC X via STRING INTO (W_always Bytes). *)
let t_w1_keep_string _ =
  let source =
    cardano_spending ~contract:"C38-W1KSTR" ~ws:ws_items
      ~stmts:
        "           STRING \"ab\" DELIMITED BY SIZE INTO WS-X END-STRING.\n           \
         DISPLAY FUNCTION ADD-INTEGER(WS-X, 1).\n"
  in
  assert_hook ~label:"w1-keep-string" ~name:"WS-X" ~kind:"Bytes" source;
  assert_head_refuses ~label:"w1-keep-string" ~code:"[CBL-74]"
    ~message:"ADD-INTEGER expects an integer; WS-X is alphanumeric (PIC X(4))"
    source

(* ------------------------------------------------------------------ *)
(* Dropping cells: disagreeing or unproven writes drop to Unknown.     *)
(* ------------------------------------------------------------------ *)

(* A bytes FUNCTION result MOVEd into the PIC 9 item drops the proof:
   the later read is Unknown, so HEAD keeps BASE's outcome. *)
let t_w1_drop_disagree_move _ =
  let source =
    cardano_spending ~contract:"C38-W1DM" ~ws:ws_items
      ~stmts:
        "           MOVE FUNCTION APPEND-BYTESTRING(\"a\", \"b\") TO WS-N.\n           \
         DISPLAY FUNCTION LENGTH-BYTESTRING(WS-N).\n"
  in
  assert_hook ~label:"w1-drop-disagree-move" ~name:"WS-N" ~kind:"Unknown"
    source;
  assert_head_pinned_bytes ~label:"w1-drop-disagree-move" ~o1:46786 ~o0:14254
    source

(* A disagreeing COMPUTE write (bytes FUNCTION result into PIC 9
   WS-M) drops the proof: the later read is Unknown. This is the
   mutation-(b) catcher: keeping the proof on a disagreeing write
   would refuse this program with CBL-74, although BASE compiles it
   and runs it (pluc: LENGTH returns 2, ACCEPT returns unit). *)
let t_w1_drop_compute_disagree _ =
  let source =
    cardano_spending ~contract:"C38-W1DC" ~ws:ws_items
      ~stmts:
        "           COMPUTE WS-M = FUNCTION APPEND-BYTESTRING(\"a\", \"b\").\n           \
         DISPLAY FUNCTION LENGTH-BYTESTRING(WS-M).\n"
  in
  assert_hook ~label:"w1-drop-compute-disagree" ~name:"WS-M" ~kind:"Unknown"
    source;
  assert_head_pinned_bytes ~label:"w1-drop-compute-disagree" ~o1:46786
    ~o0:14254 source

(* A proven named Bytes value stored into the PIC 9 item drops the
   proof: the later read is Unknown. Through SET-index: disagreeing
   named MOVEs never reach the classifier (the validator's
   TYPE003/TYPE004 fires first), while SET-index values are not
   validator-checked and flow through W_copy. *)
let t_w1_drop_named_disagree _ =
  let source =
    cardano_spending ~contract:"C38-W1DN" ~ws:ws_items
      ~stmts:
        "           SET WS-N TO WS-X.\n           DISPLAY FUNCTION \
         LENGTH-BYTESTRING(WS-N).\n"
  in
  assert_hook ~label:"w1-drop-named-disagree" ~name:"WS-N" ~kind:"Unknown"
    source;
  assert_head_pinned_bytes ~label:"w1-drop-named-disagree" ~o1:46780 ~o0:14254
    source

(* A LINKAGE source drops the proof: LINKAGE leaves decode at run
   time, so the later read is Unknown and HEAD keeps BASE's outcome. *)
let t_w1_drop_linkage _ =
  let source =
    cardano_program ~linkage:linkage_num ~contract:"C38-W1DL" ~ws:ws_items
      ~stmts:
        "           MOVE LINK-N TO WS-N.\n           DISPLAY FUNCTION \
         LENGTH-BYTESTRING(WS-N).\n"
  in
  assert_hook ~label:"w1-drop-linkage" ~name:"WS-N" ~kind:"Unknown" source;
  assert_head_pinned_bytes ~label:"w1-drop-linkage" ~o1:47032 ~o0:14227 source

(* A USAGE DATA source drops the proof: the later read is Unknown and
   HEAD keeps BASE's outcome. *)
let t_w1_drop_data _ =
  let source =
    cardano_spending ~contract:"C38-W1DD" ~ws:ws_items
      ~stmts:
        "           MOVE WS-D TO WS-N.\n           DISPLAY FUNCTION \
         LENGTH-BYTESTRING(WS-N).\n"
  in
  assert_hook ~label:"w1-drop-data" ~name:"WS-N" ~kind:"Unknown" source;
  assert_head_pinned_bytes ~label:"w1-drop-data" ~o1:46780 ~o0:14254 source

(* An alias over a base with a disagreeing write is Unknown: the Bool
   FUNCTION write into the Bytes base drops the base proof, so the
   alias read is Unknown and HEAD keeps BASE's outcome. *)
let t_w1_drop_alias_unproven _ =
  let source =
    cardano_spending ~contract:"C38-W1DA"
      ~ws:
        "       01 G PIC X(4) VALUE \"abcd\".\n       01 N REDEFINES G PIC \
         X(4).\n"
      ~stmts:
        "           MOVE FUNCTION EQUALS-BYTES(\"a\", \"a\") TO G.\n           \
         DISPLAY FUNCTION ADD-INTEGER(N, 1).\n"
  in
  assert_hook ~label:"w1-drop-alias-unproven" ~name:"N" ~kind:"Unknown" source;
  assert_head_pinned_bytes ~label:"w1-drop-alias-unproven" ~o1:46788 ~o0:14254
    source

let suite =
  "cbl38_write_precision" >::: [
    "P1 example refused" >:: t_w1_p1;
    "literal Int into PIC 9 keeps" >:: t_w1_keep_literal;
    "FUNCTION Int into PIC 9 keeps" >:: t_w1_keep_function;
    "arithmetic into PIC 9 keeps" >:: t_w1_keep_arith;
    "bare-FUNCTION COMPUTE into PIC 9 keeps" >:: t_w1_keep_compute_bare;
    "SET-index FUNCTION into PIC 9 keeps" >:: t_w1_keep_set;
    "literal Bytes into PIC X keeps" >:: t_w1_keep_bytes_literal;
    "FUNCTION Bytes into PIC X keeps" >:: t_w1_keep_bytes_function;
    "STRING INTO PIC X keeps" >:: t_w1_keep_string;
    "disagreeing MOVE drops" >:: t_w1_drop_disagree_move;
    "disagreeing COMPUTE drops" >:: t_w1_drop_compute_disagree;
    "disagreeing named MOVE drops" >:: t_w1_drop_named_disagree;
    "LINKAGE source drops" >:: t_w1_drop_linkage;
    "DATA source drops" >:: t_w1_drop_data;
    "alias over disagreeing-written base drops" >:: t_w1_drop_alias_unproven;
  ]

let () = run_test_tt_main suite
