(** reg_CBL38_homonyms_precedence_unknown — lane 38 round 2 (S4) cells.

    Homonym, precedence, Unknown-leniency and hook-agreement cells for
    CBL-74, CBL-75 and the CBL-67 Bool/UTXO extension, run exe-based:
    every cell compiles the same source with the HEAD exe
    ([CABOL_REVIEW_CLI]) and the BASE exe ([CABOL_L38_BASE], lane 36
    final l36-88ab611f4) at -O 1 and default.

    - Homonyms: a same-named item in another group (crossed kinds),
      a REDEFINES alias, a group-REDEFINES leaf, a MAP/loop binder and
      qualified reads OF each group. HEAD refuses with the decided
      code only where the item the lowering reads triggers it (the
      shared resolution, never a name scan); everywhere else HEAD keeps
      BASE's outcome (rc 0 both, exact HEAD sizes pinned plus
      alpha-normalized UPLC equality with BASE). Refusal
      cells fail on BASE (BASE has no lane-38 checks);
      near-miss cells pass on both. The bare crossed read
      (h74-bare-last-match) is re-pinned to the CBL-77 resolution
      refusal (lane 39, user decision 2026-10-30); its qualified twin
      keeps the CBL-74.
    - Precedence: purpose gates, arity/TYPE007, CBL-62, CBL-66/67 and
      CBL-76 fire before lane-38 checks on the same operand, and
      CBL-74 fires before CBL-75 and the extension when the same
      statement carries both (lowering order: argument terms, then
      side terms, then the outer check).
    - Unknown: LINKAGE leaves, table elements, SELECT names, script
      parameters and non-item binders keep BASE's outcome (rc 0 both,
      exact HEAD sizes pinned plus alpha-normalized UPLC equality with
      BASE); the hook reports Unknown on each.
    - Hook agreement: every NAMED-operand refusal agrees with the
      hook ([CABOL_DEBUG_OPERAND_KIND]); FUNCTION-result, literal,
      arithmetic and LENGTH OF kinds are syntactic by decision
      (S2 bullet 2) and carry no hook assertion.

    The P1 self-write shape (an equal-kind write keeping the
    argument's proof under W1) is covered by the round-1 refusal
    cells and the W1 write-precision suite
    (reg_CBL38_write_precision), not re-pinned here. *)

open OUnit2

let head_exe =
  match Sys.getenv_opt "CABOL_REVIEW_CLI" with
  | Some e -> e
  | None -> failwith "reg_CBL38 cells require CABOL_REVIEW_CLI (the HEAD exe)"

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
  let path = Filename.temp_file ~temp_dir:raw_tmp "cbl38" ".cabol" in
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

(** The refusal line with any temporary file path normalized away. *)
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

let linkage_data_n pic =
  Printf.sprintf
    "       01 SCRIPT-CONTEXT.\n          05 FILLER PIC X(1).\n          05 LINK-N \
     PIC %s.\n"
    pic

let linkage_nopic =
  "       01 SCRIPT-CONTEXT.\n          05 FILLER PIC X(1).\n          05 LINK-U.\n"

let linkage_ok =
  "       01 SCRIPT-CONTEXT.\n          05 FILLER PIC X(1).\n"

let cardano_program ~purpose ~linkage ~contract ~ws ~stmts =
  Printf.sprintf
    "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. %s.\n       \
     SCRIPT-PURPOSE. %s.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION \
     SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       \
     WORKING-STORAGE SECTION.\n%s       LINKAGE SECTION.\n%s       PROCEDURE \
     DIVISION.\n       MAIN-LOGIC.\n%s           ACCEPT.\n       END CONTRACT \
     %s.\n"
    contract purpose ws linkage stmts contract

let cardano_select ~contract ~ws ~select ~stmts =
  Printf.sprintf
    "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. %s.\n       \
     SCRIPT-PURPOSE. SPENDING.\n       ENVIRONMENT DIVISION.\n       \
     CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       \
     %s       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n%s       \
     PROCEDURE DIVISION.\n       MAIN-LOGIC.\n%s           ACCEPT.\n       END \
     CONTRACT %s.\n"
    contract select ws stmts contract

let cardano_scriptparam ~contract ~ws ~sp ~stmts =
  Printf.sprintf
    "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. %s.\n       \
     SCRIPT-PURPOSE. SPENDING.\n       ENVIRONMENT DIVISION.\n       \
     CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       \
     DATA DIVISION.\n       SCRIPT-PARAMETERS SECTION.\n%s       \
     WORKING-STORAGE SECTION.\n%s       PROCEDURE DIVISION.\n       \
     MAIN-LOGIC.\n%s           ACCEPT.\n       END CONTRACT %s.\n"
    contract sp ws stmts contract

let if_wrap cond =
  Printf.sprintf
    "           IF %s\n               ACCEPT\n           END-IF.\n" cond

let ws_proven = "       01 WS-N PIC 9(4) VALUE 0.\n       01 WS-X PIC X(4) VALUE \"abcd\".\n"

let cardano_spending ~contract ~ws ~stmts =
  cardano_program ~purpose:"SPENDING" ~linkage:linkage_ok ~contract ~ws ~stmts

(* ------------------------------------------------------------------ *)
(* Assertion helpers.                                                  *)
(* ------------------------------------------------------------------ *)

(** HEAD refuses with [code] and [message] at both levels. The
    message is searched in the full output: hints continue on the
    next line. *)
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

(** Both refuse with the same text (precedence cells where the earlier
    error fires on both exes). *)
let assert_same_refusal ~label source =
  List.iter
    (fun opt ->
      let rc_h, out_h, _ = compile_with head_exe ~source ~opt ~hook:None in
      let rc_b, out_b, _ = compile_with base_exe ~source ~opt ~hook:None in
      assert_bool (label ^ "@" ^ opt ^ ": HEAD must refuse") (rc_h <> 0);
      assert_bool (label ^ "@" ^ opt ^ ": BASE must refuse") (rc_b <> 0);
      assert_equal (refusal_text out_b) (refusal_text out_h)
        ~msg:(label ^ "@" ^ opt ^ ": same refusal"))
    [ "o1"; "o0" ]

(** The hook reports [kind] for [name]; the program is expected to
    compile on both exes with identical bytes (Unknown leniency) or to
    be refused on HEAD with [refusal] (proven kind). *)
let assert_hook ~label ~name ~kind source =
  let _, output, _ =
    compile_with head_exe ~source ~opt:"o0" ~hook:(Some name)
  in
  assert_bool
    (Printf.sprintf "%s: hook %s: %s in %S" label name kind output)
    (contains (name ^ ": " ^ kind) output)

(* ------------------------------------------------------------------ *)
(* Homonym cells: CBL-74.                                              *)
(* ------------------------------------------------------------------ *)

let ws_crossed =
  "       01 G1.\n          05 N PIC 9(4) VALUE 0.\n       01 G2.\n          05 N \
   PIC X(4) VALUE \"abcd\".\n"

(* Qualified read of each group gets that group's answer. *)
let t_h74_qual_bytes_group _ =
  let source =
    cardano_spending ~contract:"C38-H74QG" ~ws:ws_crossed
      ~stmts:"           DISPLAY FUNCTION LENGTH-BYTESTRING(N OF G1).\n"
  in
  assert_head_refuses ~label:"h74-qual-bytes-group" ~code:"[CBL-74]"
    ~message:"LENGTH-BYTESTRING expects a bytestring; N is numeric (PIC 9(4))"
    source

let t_h74_qual_ok_group _ =
  let source =
    cardano_spending ~contract:"C38-H74QO" ~ws:ws_crossed
      ~stmts:"           DISPLAY FUNCTION LENGTH-BYTESTRING(N OF G2).\n"
  in
  assert_head_pinned_bytes ~label:"h74-qual-ok-group" ~o1:46780 ~o0:14254
    source

(* A bare read of a doubly-declared name is a resolution error:
   CBL-77 fires before the lowering (and its CBL-74 record) ever runs —
   not the last-match CBL-74 the lane-38 compiler reported. *)
let t_h74_bare_last_match _ =
  let source =
    cardano_spending ~contract:"C38-H74BL" ~ws:ws_crossed
      ~stmts:"           DISPLAY FUNCTION ADD-INTEGER(N, 1).\n"
  in
  assert_head_refuses ~label:"h74-bare-last-match" ~code:"[CBL-77]"
    ~message:"N is ambiguous (N OF G1, N OF G2); qualify it"
    source

(* Qualified twin: N OF G2 reads the G2 declaration, keeping the
   lane-38 CBL-74 refusal. *)
let t_h74_bare_last_match_qual _ =
  let source =
    cardano_spending ~contract:"C38-H74BLQ" ~ws:ws_crossed
      ~stmts:"           DISPLAY FUNCTION ADD-INTEGER(N OF G2, 1).\n"
  in
  assert_head_refuses ~label:"h74-bare-last-match-qual" ~code:"[CBL-74]"
    ~message:"ADD-INTEGER expects an integer; N is alphanumeric (PIC X(4))"
    source

(* A REDEFINES alias over a proven base is judged by the lowering's
   alias record (the alias's own picture). *)
let t_h74_alias_proven _ =
  let source =
    cardano_spending ~contract:"C38-H74AL"
      ~ws:
        "       01 G PIC X(4) VALUE \"abcd\".\n       01 N REDEFINES G PIC \
         X(4).\n"
      ~stmts:"           DISPLAY FUNCTION ADD-INTEGER(N, 1).\n"
  in
  assert_head_refuses ~label:"h74-alias-proven" ~code:"[CBL-74]"
    ~message:"ADD-INTEGER expects an integer; N is alphanumeric (PIC X(4))"
    source

(* W1: the bytes FUNCTION write into the Bytes base keeps the proof
   (equal kinds), so the alias reads proven Bytes and the decided
   CBL-74 refusal fires (P1: ADD-INTEGER with an alphanumeric named
   item — the same shape as h74-alias-proven). The hook agrees on
   every line. L37F/BASE outputs evaluate rc 0 under the cell datum
   (DISPLAY discards the faulting call; the COMPUTE/GOBACK twin
   faults "Type mismatch: Expected integer constant", and GOBACK
   RETURNING N shows the bytestring #6162) — the refusal rests on
   the user-decision prong (P1), which defines it for this proven
   operand. The alias-over-truly-unproven-base shape lives in
   reg_CBL38_write_precision (w1-drop-alias-unproven). *)
let t_h74_alias_w1_proven _ =
  let source =
    cardano_spending ~contract:"C38-H74AU"
      ~ws:
        "       01 G PIC X(4) VALUE \"abcd\".\n       01 N REDEFINES G PIC \
         X(4).\n"
      ~stmts:
        "           MOVE FUNCTION APPEND-BYTESTRING(\"a\", \"b\") TO G.\n           \
         DISPLAY FUNCTION ADD-INTEGER(N, 1).\n"
  in
  assert_hook ~label:"h74-alias-w1-proven" ~name:"N" ~kind:"Bytes" source;
  assert_head_refuses ~label:"h74-alias-w1-proven" ~code:"[CBL-74]"
    ~message:"ADD-INTEGER expects an integer; N is alphanumeric (PIC X(4))"
    source

(* A MAP/loop binder in call-argument position is Unknown: the hook
   reports Unknown for the argument read, so CBL-74 stays lenient and
   HEAD keeps BASE's outcome. Loop-body statements carry no periods;
   the linkage mirrors the binder-scope harness shape. *)
let t_h74_binder _ =
  let source =
    cardano_program ~purpose:"SPENDING" ~contract:"C38-H74BI"
      ~ws:
        "       01 k PIC 9(3) VALUE 0.\n       01 v PIC 9(3) VALUE 0.\n       \
         01 N PIC 9(3) VALUE 42.\n"
      ~linkage:
        "       01 SCRIPT-CONTEXT.\n       05 TX.\n          10 FILLER PIC X.\n       \
         05 RDM.\n          10 FILLER PIC X.\n       05 SCRIPT-INFO.\n          10 \
         DATUM.\n             15 M MAP-OF BYTESTRING TO BYTESTRING.\n"
      ~stmts:
        "           PERFORM VARYING k, v IN M\n               MOVE FUNCTION \
         LENGTH-BYTESTRING(k) TO N\n           END-PERFORM.\n"
  in
  assert_hook ~label:"h74-binder" ~name:"k" ~kind:"Unknown" source;
  assert_head_pinned_bytes ~label:"h74-binder" ~o1:55172 ~o0:18835 source

(* ------------------------------------------------------------------ *)
(* Homonym cells: CBL-75 and the CBL-67 extension.                      *)
(* ------------------------------------------------------------------ *)

(* Embedded arithmetic (a position the validator does not walk) with a
   proven alphanumeric homonym refuses; the binder twin stays lenient. *)
let t_h75_embedded_homonym _ =
  let source =
    cardano_spending ~contract:"C38-H75EH" ~ws:ws_proven
      ~stmts:(if_wrap "WS-X + 1 = 2")
  in
  assert_hook ~label:"h75-embedded-homonym" ~name:"WS-X" ~kind:"Bytes" source;
  assert_head_refuses ~label:"h75-embedded-homonym" ~code:"[CBL-75]"
    ~message:"arithmetic operand is a bytestring (WS-X (PIC X(4))); arithmetic needs numbers"
    source

let t_h75_embedded_binder _ =
  let source =
    cardano_program ~purpose:"SPENDING" ~contract:"C38-H75EB"
      ~ws:
        "       01 k PIC 9(3) VALUE 0.\n       01 v PIC 9(3) VALUE 0.\n       \
         01 N PIC 9(3) VALUE 42.\n"
      ~linkage:
        "       01 SCRIPT-CONTEXT.\n       05 TX.\n          10 FILLER PIC X.\n       \
         05 RDM.\n          10 FILLER PIC X.\n       05 SCRIPT-INFO.\n          10 \
         DATUM.\n             15 M MAP-OF BYTESTRING TO BYTESTRING.\n"
      ~stmts:
        "           PERFORM VARYING k, v IN M\n               IF k + 1 = 2\n                   \
         ACCEPT\n               END-IF\n           END-PERFORM.\n"
  in
  assert_hook ~label:"h75-embedded-binder" ~name:"k" ~kind:"Unknown" source;
  assert_head_pinned_bytes ~label:"h75-embedded-binder" ~o1:55758 ~o0:19253
    source

(* A WS homonym of CURRENT-SPENDING-UTXO gets the homonym's answer:
   the hook reports the WS kind (not Utxo) and neither exe refuses.
   (BASE takes its name-based PEqualsData path, so the bytes may
   differ; only non-refusal is asserted.) *)
let t_h67_utxo_homonym _ =
  let source =
    cardano_spending ~contract:"C38-H67UH"
      ~ws:"       01 CURRENT-SPENDING-UTXO PIC 9(4) VALUE 0.\n"
      ~stmts:(if_wrap "CURRENT-SPENDING-UTXO = 1")
  in
  assert_hook ~label:"h67-utxo-homonym" ~name:"CURRENT-SPENDING-UTXO"
    ~kind:"Int" source;
  List.iter
    (fun opt ->
      let rc_h, _, _ = compile_with head_exe ~source ~opt ~hook:None in
      let rc_b, _, _ = compile_with base_exe ~source ~opt ~hook:None in
      assert_equal ~printer:string_of_int 0 rc_h
        ~msg:("h67-utxo-homonym@" ^ opt ^ ": HEAD rc");
      assert_equal ~printer:string_of_int 0 rc_b
        ~msg:("h67-utxo-homonym@" ^ opt ^ ": BASE rc"))
    [ "o1"; "o0" ]

(* Qualified UTXO comparison refuses against the qualified kind. *)
let t_h67_utxo_qualified _ =
  let source =
    cardano_spending ~contract:"C38-H67UQ" ~ws:ws_crossed
      ~stmts:(if_wrap "N OF G1 = CURRENT-SPENDING-UTXO")
  in
  assert_head_refuses ~label:"h67-utxo-qualified" ~code:"[CBL-67]"
    ~message:
      "cannot compare numeric N (PIC 9(4)) with a UTXO reference \
       CURRENT-SPENDING-UTXO\nhint: compare two UTXO references or two non-UTXO values"
    source

(* An unproven WS item against TRUE is Unknown: BASE outcome. *)
let t_h67_bool_unproven _ =
  let source =
    cardano_spending ~contract:"C38-H67BU" ~ws:ws_proven
      ~stmts:
        ("           MOVE FUNCTION APPEND-BYTESTRING(\"a\", \"b\") TO WS-N.\n"
       ^ if_wrap "WS-N > TRUE")
  in
  assert_hook ~label:"h67-bool-unproven" ~name:"WS-N" ~kind:"Unknown" source;
  assert_head_pinned_bytes ~label:"h67-bool-unproven" ~o1:47877 ~o0:14682
    source

(* ------------------------------------------------------------------ *)
(* Precedence cells.                                                   *)
(* ------------------------------------------------------------------ *)

(* A purpose-gated name in a FUNCTION argument: the purpose error
   fires during argument lowering, before CBL-74. *)
let t_p74_purpose _ =
  let source =
    cardano_spending ~contract:"C38-P74PU" ~ws:""
      ~stmts:"           DISPLAY FUNCTION LENGTH-BYTESTRING(CURRENT-POLICY-ID).\n"
  in
  assert_same_refusal ~label:"p74-purpose" source

(* Arity is checked (validator TYPE007) before any argument-kind check. *)
let t_p74_arity _ =
  let source =
    cardano_spending ~contract:"C38-P74AR" ~ws:""
      ~stmts:"           DISPLAY FUNCTION LENGTH-BYTESTRING().\n"
  in
  assert_same_refusal ~label:"p74-arity" source

(* One statement, both checks: the outer arithmetic check's refusal
   (CBL-75 at 17:27, the AEBinary side span) has the smallest source
   position, so the R5 Z3 source-order flush reports it — not the
   inner argument refusal (CBL-74 for WS-N, first lowered while the
   side term is built). Both are decided refusals; only which is
   reported changed (was: first lowered). *)
let t_p75_c74 _ =
  let source =
    cardano_spending ~contract:"C38-P75C74"
      ~ws:(ws_proven ^ "       01 WS-M PIC 9(4) VALUE 0.\n")
      ~stmts:
        "           COMPUTE WS-M = FUNCTION APPEND-BYTESTRING(WS-X, WS-N) + 1.\n"
  in
  assert_head_refuses ~label:"p75-c74" ~code:"[CBL-75]"
    ~message:
      "17:27: error: [CBL-75] arithmetic operand is a bytestring \
       (FUNCTION APPEND-BYTESTRING result); COMPUTE needs numbers"
    source

(* The classic CBL-67 runs before side lowering, so it wins over a
   CBL-74 hiding in the side's FUNCTION argument. *)
let t_p67ext_classic_first _ =
  let source =
    cardano_spending ~contract:"C38-P67CF" ~ws:ws_proven
      ~stmts:(if_wrap "FUNCTION APPEND-BYTESTRING(WS-N, WS-X) = 1")
  in
  assert_head_refuses ~label:"p67ext-classic-first" ~code:"[CBL-67]"
    ~message:
      "cannot compare alphanumeric result of FUNCTION APPEND-BYTESTRING(WS-N, \
       WS-X) with numeric literal 1\nhint: compare two numerics or two \
       alphanumerics"
    source

(* CBL-74 inside a side fires before the extension judges the pair:
   an integer-returning call with a bad argument against TRUE. *)
let t_p67ext_c74 _ =
  let source =
    cardano_spending ~contract:"C38-P67C74" ~ws:ws_proven
      ~stmts:(if_wrap "FUNCTION ADD-INTEGER(WS-X, 1) > TRUE")
  in
  assert_head_refuses ~label:"p67ext-c74" ~code:"[CBL-74]"
    ~message:"ADD-INTEGER expects an integer; WS-X is alphanumeric (PIC X(4))"
    source

(* Ordering comparisons on UTXO references are refused by the
   lowering's own ordering gate before the extension. *)
let t_p67ext_ordering _ =
  let source =
    cardano_spending ~contract:"C38-P67OR" ~ws:""
      ~stmts:(if_wrap "CURRENT-SPENDING-UTXO > 1")
  in
  assert_same_refusal ~label:"p67ext-ordering" source

(* A table operand is refused by CBL-62 (refuse_earlier_lane_operand)
   before the extension judges the pair. *)
let t_p67ext_c62 _ =
  let source =
    cardano_spending ~contract:"C38-P67C62"
      ~ws:"       01 T PIC X(3) OCCURS 2 TIMES.\n"
      ~stmts:(if_wrap "T = 1")
  in
  assert_same_refusal ~label:"p67ext-c62" source

(* A numeric parent with a non-numeric 88 value is CBL-76 (declaration
   check, before lowering), not the extension. *)
let t_p67ext_c76 _ =
  let source =
    cardano_spending ~contract:"C38-P67C76"
      ~ws:"       01 N PIC 9 VALUE 1.\n          88 C VALUE \"a\".\n"
      ~stmts:(if_wrap "C")
  in
  assert_same_refusal ~label:"p67ext-c76" source

(* ------------------------------------------------------------------ *)
(* Unknown cells: HEAD keeps BASE's outcome (rc 0 both, exact HEAD sizes
   pinned). *)
(* ------------------------------------------------------------------ *)

let t_u74_linkage _ =
  let source =
    cardano_program ~purpose:"SPENDING" ~contract:"C38-U74LK" ~ws:ws_proven
      ~linkage:(linkage_data_n "9(4)")
      ~stmts:"           DISPLAY FUNCTION LENGTH-BYTESTRING(LINK-N).\n"
  in
  (* The classifier proves the linkage leaf Int; the lane-38 leniency
     for linkage reads (the decided C74-LINKOK near-miss) stays silent
     anyway — the hook reports the proven kind, not Unknown. *)
  assert_hook ~label:"u74-linkage" ~name:"LINK-N" ~kind:"Int" source;
  assert_head_pinned_bytes ~label:"u74-linkage" ~o1:47470 ~o0:14493 source

let t_u74_element _ =
  let source =
    cardano_spending ~contract:"C38-U74EL"
      ~ws:"       01 N PIC 9(4) OCCURS 3 TIMES.\n"
      ~stmts:"           DISPLAY FUNCTION LENGTH-BYTESTRING(N(1)).\n"
  in
  (* The classifier proves the element Int; the lane-38 leniency for
     element reads (run-time Data) stays silent anyway. *)
  assert_hook ~label:"u74-element" ~name:"N(1)" ~kind:"Int" source;
  assert_head_pinned_bytes ~label:"u74-element" ~o1:48369 ~o0:16026 source

let t_u74_select _ =
  let source =
    cardano_select ~contract:"C38-U74SL" ~ws:ws_proven
      ~select:
        "       ON-CHAIN-IO SECTION.\n       REFERENCE-INPUT-CONTROL.\n       \
         SELECT SLX ASSIGN TO UTXO-REFERENCE \"0000000000000000000000000000000000000000000000000000000000000000#2\".\n"
      ~stmts:"           DISPLAY FUNCTION LENGTH-BYTESTRING(SLX).\n"
  in
  assert_hook ~label:"u74-select" ~name:"SLX" ~kind:"Unknown" source;
  assert_head_pinned_bytes ~label:"u74-select" ~o1:46803 ~o0:14254 source

let t_u74_scriptparam _ =
  let source =
    cardano_scriptparam ~contract:"C38-U74SP" ~ws:ws_proven
      ~sp:"       05 K USAGE DATA.\n"
      ~stmts:"           DISPLAY FUNCTION LENGTH-BYTESTRING(K).\n"
  in
  assert_hook ~label:"u74-scriptparam" ~name:"K" ~kind:"Unknown" source;
  assert_head_pinned_bytes ~label:"u74-scriptparam" ~o1:46964 ~o0:14389
    source

let t_u75_linkage _ =
  let source =
    cardano_program ~purpose:"SPENDING" ~contract:"C38-U75LK" ~ws:ws_proven
      ~linkage:(linkage_data_n "9(4)")
      ~stmts:"           COMPUTE WS-N = LINK-N + 1.\n"
  in
  assert_hook ~label:"u75-linkage" ~name:"LINK-N" ~kind:"Int" source;
  assert_head_pinned_bytes ~label:"u75-linkage" ~o1:47372 ~o0:14397 source

let t_u75_element _ =
  let source =
    cardano_spending ~contract:"C38-U75EL"
      ~ws:"       01 N PIC 9(4) OCCURS 3 TIMES.\n"
      ~stmts:"           COMPUTE WS-N = N(1) + 1.\n"
  in
  assert_hook ~label:"u75-element" ~name:"N(1)" ~kind:"Int" source;
  assert_head_pinned_bytes ~label:"u75-element" ~o1:48433 ~o0:15929 source

let t_u67ext_utxo_linkage _ =
  let source =
    cardano_program ~purpose:"SPENDING" ~contract:"C38-U67UL" ~linkage:linkage_nopic
      ~ws:ws_proven
      ~stmts:(if_wrap "CURRENT-SPENDING-UTXO = LINK-U")
  in
  assert_hook ~label:"u67ext-utxo-linkage" ~name:"LINK-U" ~kind:"Unknown"
    source;
  assert_head_pinned_bytes ~label:"u67ext-utxo-linkage" ~o1:47514 ~o0:14032
    source

let t_u67ext_utxo_select _ =
  let source =
    cardano_select ~contract:"C38-U67US" ~ws:ws_proven
      ~select:
        "       ON-CHAIN-IO SECTION.\n       REFERENCE-INPUT-CONTROL.\n       \
         SELECT SLX ASSIGN TO UTXO-REFERENCE \"0000000000000000000000000000000000000000000000000000000000000000#2\".\n"
      ~stmts:(if_wrap "CURRENT-SPENDING-UTXO = SLX")
  in
  assert_hook ~label:"u67ext-utxo-select" ~name:"SLX" ~kind:"Unknown" source;
  assert_head_pinned_bytes ~label:"u67ext-utxo-select" ~o1:49733 ~o0:15316
    source

(* ------------------------------------------------------------------ *)
(* Hook-agreement cells: named-operand refusals agree with the hook.   *)
(* ------------------------------------------------------------------ *)

(* FUNCTION-result, literal, arithmetic and LENGTH OF kinds are
   syntactic by decision (S2 bullet 2) and carry no hook assertion. *)

let t_k74_proven _ =
  let source =
    cardano_spending ~contract:"C38-K74PV" ~ws:ws_proven
      ~stmts:"           DISPLAY FUNCTION LENGTH-BYTESTRING(WS-N).\n"
  in
  assert_hook ~label:"k74-proven" ~name:"WS-N" ~kind:"Int" source;
  assert_head_refuses ~label:"k74-proven" ~code:"[CBL-74]"
    ~message:"LENGTH-BYTESTRING expects a bytestring; WS-N is numeric (PIC 9(4))"
    source

let t_k74_utxo _ =
  let source =
    cardano_spending ~contract:"C38-K74UX" ~ws:""
      ~stmts:"           DISPLAY FUNCTION ADD-INTEGER(CURRENT-SPENDING-UTXO, 1).\n"
  in
  assert_hook ~label:"k74-utxo" ~name:"CURRENT-SPENDING-UTXO" ~kind:"Utxo"
    source;
  assert_head_refuses ~label:"k74-utxo" ~code:"[CBL-74]"
    ~message:"ADD-INTEGER expects an integer; CURRENT-SPENDING-UTXO" source

let t_k75_named _ =
  (* COMPUTE is validator-guarded (TYPE001 refuses a named alphanumeric
     source first); the embedded right-side shape below is one the
     validator does not walk, so the lowering check fires. *)
  let source =
    cardano_spending ~contract:"C38-K75NM" ~ws:ws_proven
      ~stmts:(if_wrap "1 + WS-X = 2")
  in
  assert_hook ~label:"k75-named" ~name:"WS-X" ~kind:"Bytes" source;
  assert_head_refuses ~label:"k75-named" ~code:"[CBL-75]"
    ~message:
      "arithmetic operand is a bytestring (WS-X (PIC X(4))); arithmetic needs numbers"
    source

let t_k67ext_utxo _ =
  let source =
    cardano_spending ~contract:"C38-K67UX" ~ws:""
      ~stmts:(if_wrap "CURRENT-SPENDING-UTXO = 1")
  in
  assert_hook ~label:"k67ext-utxo" ~name:"CURRENT-SPENDING-UTXO" ~kind:"Utxo"
    source;
  assert_head_refuses ~label:"k67ext-utxo" ~code:"[CBL-67]"
    ~message:
      "cannot compare a UTXO reference CURRENT-SPENDING-UTXO with numeric \
       1\nhint: compare two UTXO references or two non-UTXO values"
    source

let t_k67ext_bool _ =
  let source =
    cardano_spending ~contract:"C38-K67BL" ~ws:ws_proven
      ~stmts:(if_wrap "WS-N > TRUE")
  in
  assert_hook ~label:"k67ext-bool" ~name:"WS-N" ~kind:"Int" source;
  assert_head_refuses ~label:"k67ext-bool" ~code:"[CBL-67]"
    ~message:"cannot compare numeric WS-N (PIC 9(4)) with Bool TRUE"
    source

(* ------------------------------------------------------------------ *)
(* Suite.                                                              *)
(* ------------------------------------------------------------------ *)

let suite =
  "reg_CBL38_homonyms_precedence_unknown"
  >::: [
         "h74-qual-bytes-group" >:: t_h74_qual_bytes_group;
         "h74-qual-ok-group" >:: t_h74_qual_ok_group;
         "h74-bare-last-match" >:: t_h74_bare_last_match;
         "h74-bare-last-match-qual" >:: t_h74_bare_last_match_qual;
         "h74-alias-proven" >:: t_h74_alias_proven;
         "h74-alias-w1-proven" >:: t_h74_alias_w1_proven;
         "h74-binder" >:: t_h74_binder;
         "h75-embedded-homonym" >:: t_h75_embedded_homonym;
         "h75-embedded-binder" >:: t_h75_embedded_binder;
         "h67-utxo-homonym" >:: t_h67_utxo_homonym;
         "h67-utxo-qualified" >:: t_h67_utxo_qualified;
         "h67-bool-unproven" >:: t_h67_bool_unproven;
         "p74-purpose" >:: t_p74_purpose;
         "p74-arity" >:: t_p74_arity;
         "p75-c74" >:: t_p75_c74;
         "p67ext-classic-first" >:: t_p67ext_classic_first;
         "p67ext-c74" >:: t_p67ext_c74;
         "p67ext-ordering" >:: t_p67ext_ordering;
         "p67ext-c62" >:: t_p67ext_c62;
         "p67ext-c76" >:: t_p67ext_c76;
         "u74-linkage" >:: t_u74_linkage;
         "u74-element" >:: t_u74_element;
         "u74-select" >:: t_u74_select;
         "u74-scriptparam" >:: t_u74_scriptparam;
         "u75-linkage" >:: t_u75_linkage;
         "u75-element" >:: t_u75_element;
         "u67ext-utxo-linkage" >:: t_u67ext_utxo_linkage;
         "u67ext-utxo-select" >:: t_u67ext_utxo_select;
         "k74-proven" >:: t_k74_proven;
         "k74-utxo" >:: t_k74_utxo;
         "k75-named" >:: t_k75_named;
         "k67ext-utxo" >:: t_k67ext_utxo;
         "k67ext-bool" >:: t_k67ext_bool;
       ]

let () = run_test_tt_main suite
