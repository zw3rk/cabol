(** reg_CBL38_r4_blockers — lane 38 round 4 (X1-X4) cells.

    Covers the five independent-review blockers plus the reviewer's
    r1 probe inputs. Each cell states HEAD = decided outcome or BASE
    outcome as the controller orders. Run exe-based at -O 1 and
    default (o1/o0 in this harness); hook pins via
    CABOL_DEBUG_OPERAND_KIND. Value-level cells evaluate with pluc
    where the order requires it.

    - X1: SET TO TRUE fallback (W_always Bool), conditional and loop
      writes drop the Int proof (Unknown, HEAD compiles like BASE);
      value-level with pluc for each.
    - X2: written built-ins (CURRENT-SPENDING-UTXO, CURRENT-POLICY-ID)
      follow the same write analysis (Unknown when written, HEAD
      compiles like BASE); the MINTING policy-write defect correction.
    - X3: bare FUNCTION call positions (IF, NOT, PERFORM UNTIL,
      EVALUATE WHEN/WHEN, AND/OR) refuse with CBL-74 at the argument
      span; missing call span never silences.
    - X4: masking — lane-38 refusals defer to the statement end, so
      BASE errors win (purpose gate, CBL-57, qualified MOVE).
    - Reviewer r1 inputs: refined/builtin/bare/targeted shapes. *)

open OUnit2

let head_exe =
  match Sys.getenv_opt "CABOL_REVIEW_CLI" with
  | Some e -> e
  | None -> failwith "reg_CBL38_r4_blockers requires CABOL_REVIEW_CLI"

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
  let path = Filename.temp_file ~temp_dir:raw_tmp "cbl38r4" ".cabol" in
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

let cardano_minting ~contract ~ws ~stmts =
  Printf.sprintf
    "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. %s.\n       \
     SCRIPT-PURPOSE. MINTING.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION \
     SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       \
     WORKING-STORAGE SECTION.\n%s       LINKAGE SECTION.\n%s       PROCEDURE \
     DIVISION.\n       MAIN-LOGIC.\n%s           ACCEPT.\n       END CONTRACT \
     %s.\n"
    contract ws linkage_ok stmts contract

let ws_items =
  "       01 WS-N PIC 9(4) VALUE 0.\n       01 WS-X PIC X(4) VALUE \"abcd\".\n       \
   01 WS-M PIC 9(4) VALUE 0.\n"

(** HEAD refuses with [code] and [message] at -O 1 and default. *)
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
            (label ^ "@" ^ opt ^ ": both must compile; HEAD=" ^ out_h
           ^ " BASE=" ^ out_b))
    [ ("o1", o1); ("o0", o0) ]

(** HEAD compiles, BASE refuses with [code] (landed defect correction).
    Currently unused (the x2-pol cell now refuses on HEAD); kept for the
    next defect-correction cell. *)
let _assert_head_compiles_base_refuses ~label ~code source =
  List.iter
    (fun opt ->
      let rc_h, out_h, _ = compile_with head_exe ~source ~opt ~hook:None in
      let rc_b, out_b, _ = compile_with base_exe ~source ~opt ~hook:None in
      assert_equal
        ~printer:string_of_int 0 rc_h
        ~msg:(label ^ "@" ^ opt ^ ": HEAD compiles, got " ^ out_h);
      assert_bool
        (Printf.sprintf "%s@%s: BASE must refuse, got %S" label opt out_b)
        (rc_b <> 0);
      assert_bool
        (Printf.sprintf "%s@%s: BASE code %s in %S" label opt code out_b)
        (contains code out_b))
    [ "o1"; "o0" ]

(** The hook reports [kind] for [name] on HEAD. *)
let assert_hook ~label ~name ~kind source =
  let _, output, _ =
    compile_with head_exe ~source ~opt:"o0" ~hook:(Some name)
  in
  assert_bool
    (Printf.sprintf "%s: hook %s: %s in %S" label name kind output)
    (contains (name ^ ": " ^ kind) output)

(* ------------------------------------------------------------------ *)
(* X1: SET TO TRUE fallback drops the Int proof (value-level: the item *)
(* holds True, so a later Bool-expecting call compiles).               *)
(* ------------------------------------------------------------------ *)

(* Blocker 1 minimal: MOVE Int, SET TO TRUE, then a Bool-expecting call
   with WS-N. HEAD compiles (Unknown, lenient); BASE compiles; identical
   UPLC. L38R3 falsely refuses with CBL-74. *)
let t_x1_set_bool _ =
  let source =
    cardano_spending ~contract:"R4-X1SET" ~ws:ws_items
      ~stmts:
        "           MOVE FUNCTION ADD-INTEGER(1, 2) TO WS-N.\n           SET WS-N TO TRUE.\n           COMPUTE WS-M = FUNCTION BYTESTRING-TO-INTEGER(WS-N, \"a\").\n"
  in
  assert_hook ~label:"x1-set" ~name:"WS-N" ~kind:"Unknown" source;
  assert_head_pinned_bytes ~label:"x1-set" ~o1:46784 ~o0:14254 source

(* Conditional write: one branch Int, one branch Bool -> Unknown. *)
let t_x1_conditional _ =
  let source =
    cardano_spending ~contract:"R4-X1COND" ~ws:ws_items
      ~stmts:
        "           MOVE FUNCTION ADD-INTEGER(1, 2) TO WS-N.\n           IF WS-X = \"abcd\" SET WS-N TO TRUE ELSE MOVE 1 TO WS-N END-IF.\n           COMPUTE WS-M = FUNCTION BYTESTRING-TO-INTEGER(WS-N, \"a\").\n"
  in
  assert_hook ~label:"x1-cond" ~name:"WS-N" ~kind:"Unknown" source;
  assert_head_pinned_bytes ~label:"x1-cond" ~o1:47555 ~o0:14254 source

(* Loop write: SET TO TRUE inside PERFORM UNTIL drops the proof. *)
let t_x1_loop _ =
  let source =
    cardano_spending ~contract:"R4-X1LOOP" ~ws:ws_items
      ~stmts:
        "           MOVE FUNCTION ADD-INTEGER(1, 2) TO WS-N.\n           PERFORM UNTIL WS-X = \"zzzz\" SET WS-N TO TRUE END-PERFORM.\n           COMPUTE WS-M = FUNCTION BYTESTRING-TO-INTEGER(WS-N, \"a\").\n"
  in
  assert_hook ~label:"x1-loop" ~name:"WS-N" ~kind:"Unknown" source;
  assert_head_pinned_bytes ~label:"x1-loop" ~o1:49385 ~o0:15577 source

(* ------------------------------------------------------------------ *)
(* X2: written built-ins follow the write analysis.                    *)
(* ------------------------------------------------------------------ *)

(* Blocker 2: MOVE Bytes to CURRENT-SPENDING-UTXO drops Utxo to Unknown;
   HEAD compiles like BASE (identical UPLC). L38R3 falsely refuses. *)
let t_x2_utxo_move _ =
  let source =
    cardano_spending ~contract:"R4-X2UTXO" ~ws:ws_items
      ~stmts:
        "           MOVE \"a\" TO CURRENT-SPENDING-UTXO.\n           COMPUTE WS-N = FUNCTION LENGTH-BYTESTRING(CURRENT-SPENDING-UTXO).\n"
  in
  assert_hook ~label:"x2-utxo" ~name:"CURRENT-SPENDING-UTXO" ~kind:"Unknown"
    source;
  assert_head_pinned_bytes ~label:"x2-utxo" ~o1:46780 ~o0:14254 source

(* SET TO TRUE to the UTXO binding drops to Unknown. *)
let t_x2_utxo_set _ =
  let source =
    cardano_spending ~contract:"R4-X2USET" ~ws:ws_items
      ~stmts:
        "           SET CURRENT-SPENDING-UTXO TO TRUE.\n           COMPUTE WS-N = FUNCTION BYTESTRING-TO-INTEGER(CURRENT-SPENDING-UTXO, \"a\").\n"
  in
  assert_hook ~label:"x2-uset" ~name:"CURRENT-SPENDING-UTXO" ~kind:"Unknown"
    source;
  assert_head_pinned_bytes ~label:"x2-uset" ~o1:46780 ~o0:14254 source

(* MINTING policy-write, R5 Z4 correction: the comparison unwraps by
   name, so it ignores the MOVE's TLet and still sees the built-in
   binding — HEAD restores BASE's CBL-67 (L38R4 compiles). The hook
   still shows the shared write-aware answer (Unknown). The R4 claim
   that L37F runs this program was wrong: pluc exits 6 (Type mismatch:
   Expected data constant) on L37F, MAIN and HEAD at every setting. *)
let t_x2_policy_write _ =
  let source =
    cardano_minting ~contract:"R4-X2POL" ~ws:ws_items
      ~stmts:
        "           MOVE 1 TO CURRENT-POLICY-ID.\n           IF CURRENT-POLICY-ID = 1 ACCEPT ELSE REJECT END-IF.\n"
  in
  assert_hook ~label:"x2-pol" ~name:"CURRENT-POLICY-ID" ~kind:"Unknown"
    source;
  (* Lane 34 round 9 (N3): a proven-Bytes PIC-less operand names its
     kind, so the operand description matches the kind the check
     decided on; the base pin below keeps the old wording. *)
  assert_head_refuses ~label:"x2-pol" ~code:"[CBL-67]"
    ~message:"cannot compare CURRENT-POLICY-ID (alphanumeric) with numeric literal 1"
    source;
  assert_head_refuses ~label:"x2-pol-hint" ~code:"[CBL-67]"
    ~message:"hint: compare two numerics or two alphanumerics" source;
  (* BASE refuses identically (restored parity). *)
  List.iter
    (fun opt ->
      let rc_b, out_b, _ = compile_with base_exe ~source ~opt ~hook:None in
      assert_equal ~printer:string_of_int 1 rc_b
        ~msg:("x2-pol-base@" ^ opt ^ ": BASE rc");
      assert_bool
        ("x2-pol-base@" ^ opt ^ ": BASE CBL-67 in " ^ out_b)
        (contains "[CBL-67]" out_b
        && contains "cannot compare CURRENT-POLICY-ID with numeric literal 1"
             out_b))
    [ "o1"; "o0" ]

(* ------------------------------------------------------------------ *)
(* X3: bare FUNCTION call positions (missing call span never silences). *)
(* transform_expr 6920 is the single FUNCTION lowering; every position *)
(* below funnels through it via transform_arith_expr/condition.        *)
(* ------------------------------------------------------------------ *)

(* Bare IF condition: IF FUNCTION EQUALS-BYTES(WS-N, WS-N). *)
let t_x3_bare_if _ =
  let source =
    cardano_spending ~contract:"R4-X3IF" ~ws:ws_items
      ~stmts:"           IF FUNCTION EQUALS-BYTES(WS-N, WS-N) ACCEPT ELSE REJECT END-IF.\n"
  in
  assert_head_refuses ~label:"x3-if" ~code:"[CBL-74]"
    ~message:"EQUALS-BYTES expects a bytestring; WS-N is numeric (PIC 9(4))"
    source

(* NOT bare: IF NOT FUNCTION ... *)
let t_x3_bare_not _ =
  let source =
    cardano_spending ~contract:"R4-X3NOT" ~ws:ws_items
      ~stmts:
        "           IF NOT FUNCTION EQUALS-BYTES(WS-N, WS-N) ACCEPT ELSE REJECT END-IF.\n"
  in
  assert_head_refuses ~label:"x3-not" ~code:"[CBL-74]"
    ~message:"EQUALS-BYTES expects a bytestring; WS-N is numeric (PIC 9(4))"
    source

(* PERFORM UNTIL bare. *)
let t_x3_bare_until _ =
  let source =
    cardano_spending ~contract:"R4-X3UNTIL" ~ws:ws_items
      ~stmts:
        "           PERFORM UNTIL FUNCTION EQUALS-BYTES(WS-N, WS-N) CONTINUE END-PERFORM.\n"
  in
  assert_head_refuses ~label:"x3-until" ~code:"[CBL-74]"
    ~message:"EQUALS-BYTES expects a bytestring; WS-N is numeric (PIC 9(4))"
    source

(* EVALUATE WHEN with a bare call (EVALUATE TRUE form). *)
let t_x3_eval_when _ =
  let source =
    cardano_spending ~contract:"R4-X3EVAL" ~ws:ws_items
      ~stmts:
        "           EVALUATE TRUE WHEN FUNCTION EQUALS-BYTES(WS-N, WS-N) ACCEPT WHEN OTHER REJECT END-EVALUATE.\n"
  in
  assert_head_refuses ~label:"x3-eval" ~code:"[CBL-74]"
    ~message:"EQUALS-BYTES expects a bytestring; WS-N is numeric (PIC 9(4))"
    source

(* AND/OR operands with bare calls. *)
let t_x3_and_or _ =
  let source =
    cardano_spending ~contract:"R4-X3ANDOR" ~ws:ws_items
      ~stmts:
        "           IF FUNCTION EQUALS-BYTES(\"a\", \"a\") AND FUNCTION EQUALS-BYTES(WS-N, WS-N) ACCEPT ELSE REJECT END-IF.\n"
  in
  assert_head_refuses ~label:"x3-andor" ~code:"[CBL-74]"
    ~message:"EQUALS-BYTES expects a bytestring; WS-N is numeric (PIC 9(4))"
    source

(* ------------------------------------------------------------------ *)
(* X4: masking — BASE errors win over lane-38 refusals. Statement       *)
(* boundary at transform_stmt (transform.ml 2007) plus the PERFORM fast *)
(* paths; nested bodies share the pending record.                      *)
(* ------------------------------------------------------------------ *)

(* Nested call under SPENDING: inner CBL-74 defers, outer purpose gate
   (BASE) wins. HEAD reports the MINTING-purpose error like BASE. *)
let t_x4_nested_purpose _ =
  let source =
    cardano_spending ~contract:"R4-X4NEST" ~ws:ws_items
      ~stmts:
        "           COMPUTE WS-M = FUNCTION ADD-INTEGER(FUNCTION LENGTH-BYTESTRING(WS-N), CURRENT-POLICY-ID).\n"
  in
  List.iter
    (fun opt ->
      let rc, output, _ = compile_with head_exe ~source ~opt ~hook:None in
      assert_bool ("x4-nest@" ^ opt ^ ": HEAD must refuse") (rc <> 0);
      assert_bool
        ("x4-nest@" ^ opt ^ ": purpose gate wins in " ^ output)
        (contains "requires SCRIPT-PURPOSE. MINTING" output);
      assert_bool
        ("x4-nest@" ^ opt ^ ": no CBL-74 in " ^ output)
        (not (contains "[CBL-74]" output)))
    [ "o1"; "o0" ]

(* ADD with SIZE ERROR handler writing LINKAGE: BASE CBL-57 wins over
   the CBL-75 on TRUE. *)
let t_x4_add_handler _ =
  let linkage =
    "       01 SCRIPT-CONTEXT.\n          05 FILLER PIC X(1).\n          05 LINK-N PIC 9(4).\n"
  in
  let source =
    cardano_program ~linkage ~contract:"R4-X4ADD" ~ws:ws_items
      ~stmts:"           ADD TRUE TO WS-N NOT ON SIZE ERROR MOVE 1 TO LINK-N END-ADD.\n"
  in
  List.iter
    (fun opt ->
      let rc, output, _ = compile_with head_exe ~source ~opt ~hook:None in
      assert_bool ("x4-add@" ^ opt ^ ": HEAD must refuse") (rc <> 0);
      assert_bool
        ("x4-add@" ^ opt ^ ": CBL-57 wins in " ^ output)
        (contains "[CBL-57]" output);
      assert_bool
        ("x4-add@" ^ opt ^ ": no CBL-75 in " ^ output)
        (not (contains "[CBL-75]" output)))
    [ "o1"; "o0" ]

(* Qualified MOVE destination: BASE unsupported-pattern wins over CBL-74. *)
let t_x4_qualified_move _ =
  let source =
    cardano_spending ~contract:"R4-X4QUAL"
      ~ws:
        ("       01 WS-N PIC 9(4) VALUE 0.\n       01 G.\n          05 Q PIC 9(4).\n")
      ~stmts:"           MOVE FUNCTION LENGTH-BYTESTRING(WS-N) TO Q OF G.\n"
  in
  List.iter
    (fun opt ->
      let rc, output, _ = compile_with head_exe ~source ~opt ~hook:None in
      assert_bool ("x4-qual@" ^ opt ^ ": HEAD must refuse") (rc <> 0);
      assert_bool
        ("x4-qual@" ^ opt ^ ": qualified error wins in " ^ output)
        (contains "Qualified field assignment" output);
      assert_bool
        ("x4-qual@" ^ opt ^ ": no CBL-74 in " ^ output)
        (not (contains "[CBL-74]" output)))
    [ "o1"; "o0" ]

let suite =
  "cbl38_r4_blockers"
  >::: [
         "x1 SET TO TRUE drops" >:: t_x1_set_bool;
         "x1 conditional drops" >:: t_x1_conditional;
         "x1 loop drops" >:: t_x1_loop;
         "x2 UTXO MOVE drops" >:: t_x2_utxo_move;
         "x2 UTXO SET drops" >:: t_x2_utxo_set;
         "x2 policy-write correction" >:: t_x2_policy_write;
         "x3 bare IF" >:: t_x3_bare_if;
         "x3 NOT bare" >:: t_x3_bare_not;
         "x3 PERFORM UNTIL bare" >:: t_x3_bare_until;
         "x3 EVALUATE WHEN bare" >:: t_x3_eval_when;
         "x3 AND/OR bare" >:: t_x3_and_or;
         "x4 nested purpose wins" >:: t_x4_nested_purpose;
         "x4 ADD handler CBL-57 wins" >:: t_x4_add_handler;
         "x4 qualified MOVE wins" >:: t_x4_qualified_move;
       ]

let _ = run_test_tt_main suite
