(* Lane 38 round 5 (Z1-Z4): reviewer-R2 blocker cells.

   Z1 (blocker 1): the SEARCH ... VARYING index is written by the
   lowering (VInt at each unrolled position) and the binding survives
   the statement through sequencing, so the write collector models it
   with the kind the lowering stores (Int). Cells: the reviewer's
   WS-X and CURRENT-SPENDING-UTXO inputs (return + ADD-INTEGER twins,
   value level with pluc for each in decisive.jsonl under
   codex/eq/typecheck2-probes/r2-author5/), the synthesized
   [<table>_IDX] form, and the zero-position gate.

   Z2 (blocker 2, replaced by R1 in round 6): the PERFORM/rest
   deferral boundary. R1 keeps the until/map/last outcomes (smallest
   source-order record wins) and changes the varying cell: a later
   statement's lowering error is now reported exactly as BASE reports
   it, discarding the record.

   Z3 (blocker 3): source order. The smallest-source-position recorded
   refusal wins: left/right in arithmetic, nested calls, a condition
   with two mismatches, two mismatches across a size-error handler
   and the main statement.

   Z4: built-in write/read behavior. Typed reads of CURRENT-POLICY-ID
   (and the minting payload symbols) that unwrap by name ignore
   statement writes, so comparisons and arithmetic keep the built-in
   Bytes view (BASE's CBL-67 restored); observing reads (function
   arguments, RETURN, MOVE sources) keep the shared write-aware
   answer. CURRENT-SPENDING-UTXO reads observe TLets, so every
   targeting write drops, as before.

   Failing on L38R4 (frozen round-4 exe
   scratchpad/takeover/cost-run/l38-94636adf5/cabol.exe): every Z1 add
   cell, every Z2 boundary cell, every Z3 ordering cell except the
   handler pin, every Z4 compare cell. Verified per cell with the
   r2-author5 probes; see the R5 report. *)

open OUnit2

let head_exe =
  match Sys.getenv_opt "CABOL_REVIEW_CLI" with
  | Some exe -> exe
  | None -> failwith "reg_CBL38_r5_blockers requires CABOL_REVIEW_CLI"

(** Base exe: the lane-36 final compiler at the pinned commit, via
    test/ref_exe.ml ($CABOL_L38_BASE override, else the `make
    reference-exes` cache); a missing BASE FAILS (never silently
    passes). *)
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

(** Byte-identity switch set (controller decision, lane 60 round 3,
    as in reg_CBL38_r7_read_site and reg_CBL62_operand_matrix): the
    totprec switch ([CABOL_DEBUG_UPLC_DISABLE=totprec]),
    [CABOL_DEBUG_D2_DISABLE=1] (lane 57 D2 kind-probe drops),
    [CABOL_DEBUG_P4_ROUNDTRIP_KEEP=1] (lane 57 P4 roundtrip
    removals), the datum-none leg ([CABOL_DEBUG_DATUMNONE_DISABLE=1],
    lane 95 r2 CBL62/CBL66-68 precedent: the TLet-unit dispatch for
    spending ignorers), plus [--unchecked=payload-shape] (lane 48
    payload-shape gate, passed as an argument). Every leg post-dates
    the lane-36 BASE; the byte-identity leg pins blocker behavior,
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

let compile ?(extra_env = []) ?(extra_args = []) exe src opt =
  let dir = Filename.get_temp_dir_name () in
  let cabol = Filename.temp_file ~temp_dir:dir "r5cell" ".cabol" in
  let uplc = Filename.temp_file ~temp_dir:dir "r5cell" ".uplc" in
  let oc = open_out cabol in
  output_string oc src;
  close_out oc;
  let hook = Sys.getenv_opt "CABOL_DEBUG_OPERAND_KIND" in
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
    Printf.sprintf "%sCABOL_DEBUG_OPERAND_KIND=%s %s compile %s -o %s%s%s"
      env_prefix
      (match hook with None -> "" | Some h -> shell_quote h)
      (shell_quote exe) (shell_quote cabol) (shell_quote uplc)
      (if opt = "1" then " -O 1" else "")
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
  if rc = 0 then Compiled uplc else Failed (rc, out)

let starts_with needle haystack =
  let n = String.length needle and h = String.length haystack in
  let rec aux i =
    if i + n > h then false
    else if String.sub haystack i n = needle then true
    else aux (i + 1)
  in
  aux 0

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
    with all checks on (rc pinned, so no switch can mask a HEAD-only
    refusal) and BASE compiles too (the outcome agreement); the HEAD
    UPLC byte size under the switch set above is pinned as an exact
    integer ([~bytes]). Post-Batch-2 the d83f4c6e3 B4 linearization
    renumbered fresh names, so HEAD UPLC is uniformly smaller than the
    frozen lane-36 BASE (shorter names, fewer wraps); raw byte identity
    no longer holds. Beyond the size, the leg checks
    [normalize_uplc h = normalize_uplc b] against the live BASE
    emission, so any same-size content change still fails. This states
    only alpha-normalized equivalence with BASE, not raw byte identity. *)
let assert_head_pinned_bytes ~rule ~src ~opt ~bytes =
  (match compile head_exe src opt with
  | Compiled _ -> ()
  | Failed (rc, err) ->
      assert_failure
        (rule ^ ": HEAD rc (all checks on) must be 0, got "
       ^ string_of_int rc ^ ": " ^ err));
  match
    ( compile head_exe src opt ~extra_env:head_sw_env
        ~extra_args:head_sw_args,
      compile base_exe src opt )
  with
  | Compiled head_uplc, Compiled base_uplc ->
      let read_all path =
        let ic = open_in_bin path in
        let n = in_channel_length ic in
        let s = Bytes.create n in
        really_input ic s 0 n;
        close_in ic;
        Bytes.to_string s
      in
      let head_s = read_all head_uplc in
      let base_s = read_all base_uplc in
      (try Sys.remove head_uplc with _ -> ());
      (try Sys.remove base_uplc with _ -> ());
      assert_equal ~printer:string_of_int
        ~msg:(rule ^ ": HEAD UPLC bytes (pinned)")
        bytes (String.length head_s);
      assert_equal ~printer:(fun s -> s)
        ~msg:(rule ^ ": HEAD UPLC == BASE UPLC (normalized)")
        (normalize_uplc base_s) (normalize_uplc head_s)
  | Failed (rc, err), _ ->
      assert_failure
        (rule ^ ": HEAD failed rc=" ^ string_of_int rc ^ ": " ^ err)
  | _, Failed (rc, err) ->
      assert_failure
        (rule ^ ": BASE failed rc=" ^ string_of_int rc ^ ": " ^ err)

(* Lane 34 round 9 (N3): HEAD names a proven-Bytes PIC-less operand
   with its kind while the base keeps the old wording, so these cells
   pin each side's own message. *)
let assert_both_refuse ~rule ~src ~opt ~code ~message ~base_message =
  (match compile base_exe src opt with
  | Compiled _ -> assert_failure (rule ^ ": BASE compiled, want " ^ code)
  | Failed (rc, err) ->
      assert_equal ~msg:(rule ^ ": BASE rc") 1 rc;
      let first =
        match String.split_on_char '\n' err with
        | first :: _ -> first
        | [] -> ""
      in
      let parts = String.split_on_char '\n' base_message in
      assert_bool
        (rule ^ ": BASE " ^ code ^ ", got: " ^ first)
        (starts_with code first
        && List.for_all (fun part -> starts_with part err) parts));
  assert_head_refuses ~rule ~src ~opt ~code ~message

let assert_hook ~rule ~name ~src ~needle =
  let cabol = Filename.temp_file "r5hook" ".cabol" in
  let uplc = Filename.temp_file "r5hook" ".uplc" in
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
    (rule ^ ": hook " ^ name ^ " shows " ^ needle ^ ", got: " ^ out)
    (starts_with needle out)

(* Builders mirror reg_CBL38_r4_blockers (same header line counts, so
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

let cardano_minting_payload ~ws ~stmts =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       SCRIPT-PURPOSE. MINTING.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n"
  ^ ws
  ^ "       LINKAGE SECTION.\n       01 SCRIPT-CONTEXT.\n          05 TX.\n            10 FILLER PIC X.\n          05 RDM.\n            10 FILLER PIC X.\n          05 SCRIPT-INFO.\n            10 DATUM PIC X(28).\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n"
  ^ stmts ^ "       END CONTRACT PROBE.\n"

let cardano_spending_map ~ws ~stmts =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       SCRIPT-PURPOSE. SPENDING.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n"
  ^ ws
  ^ "       LINKAGE SECTION.\n       01 SCRIPT-CONTEXT.\n       05 TX.\n          10 FILLER PIC X.\n       05 RDM.\n          10 FILLER PIC X.\n       05 SCRIPT-INFO.\n          10 DATUM.\n             15 M MAP-OF BYTESTRING TO BYTESTRING.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n"
  ^ stmts ^ "       END CONTRACT PROBE.\n"

let ws_items =
  "       01 WS-N PIC 9(4) VALUE 0.\n       01 WS-X PIC X(4) VALUE \"abcd\".\n       01 WS-M PIC 9(4) VALUE 0.\n"

let ws_table =
  ws_items ^ "       01 T PIC 9(4) OCCURS 2 TIMES VALUE 1.\n"

let ws_table_idx =
  "       01 WS-N PIC 9(4) VALUE 0.\n       01 T PIC 9(4) OCCURS 2 TIMES VALUE 1.\n       01 T_IDX PIC X(4) VALUE \"abcd\".\n"

(* Z1: the SEARCH ... VARYING index write. Reviewer inputs first
   (pluc: HEAD and BASE both evaluate the return twins to integer 1
   and the ADD-INTEGER twins to integer 2, at -O1 and default). *)

let z1_search_ws_return =
  "z1-search-ws-return" >:: fun _ ->
  let src =
    cardano_spending ~ws:ws_table
      ~stmts:
        "           MOVE FUNCTION APPEND-BYTESTRING(\"a\", \"b\") TO WS-X.\n           SEARCH T VARYING WS-X AT END CONTINUE WHEN TRUE CONTINUE END-SEARCH.\n           GOBACK RETURNING WS-X.\n"
  in
  assert_hook ~rule:"z1-search-ws-return" ~name:"WS-X" ~src
    ~needle:"WS-X: Unknown";
  assert_head_pinned_bytes ~rule:"z1-search-ws-return" ~src ~opt:"1" ~bytes:47934;
  assert_head_pinned_bytes ~rule:"z1-search-ws-return" ~src ~opt:"default"
    ~bytes:14256

let z1_search_ws_add =
  "z1-search-ws-add" >:: fun _ ->
  let src =
    cardano_spending ~ws:ws_table
      ~stmts:
        "           MOVE FUNCTION APPEND-BYTESTRING(\"a\", \"b\") TO WS-X.\n           SEARCH T VARYING WS-X AT END CONTINUE WHEN TRUE CONTINUE END-SEARCH.\n           GOBACK RETURNING FUNCTION ADD-INTEGER(WS-X, 1).\n"
  in
  assert_hook ~rule:"z1-search-ws-add" ~name:"WS-X" ~src
    ~needle:"WS-X: Unknown";
  assert_head_pinned_bytes ~rule:"z1-search-ws-add" ~src ~opt:"1" ~bytes:48462;
  assert_head_pinned_bytes ~rule:"z1-search-ws-add" ~src ~opt:"default"
    ~bytes:14256

let z1_search_utxo_return =
  "z1-search-utxo-return" >:: fun _ ->
  let src =
    cardano_spending ~ws:ws_table
      ~stmts:
        "           MOVE FUNCTION APPEND-BYTESTRING(\"a\", \"b\") TO WS-X.\n           SEARCH T VARYING CURRENT-SPENDING-UTXO AT END CONTINUE WHEN TRUE CONTINUE END-SEARCH.\n           GOBACK RETURNING CURRENT-SPENDING-UTXO.\n"
  in
  assert_hook ~rule:"z1-search-utxo-return" ~name:"CURRENT-SPENDING-UTXO"
    ~src ~needle:"CURRENT-SPENDING-UTXO: Unknown";
  assert_head_pinned_bytes ~rule:"z1-search-utxo-return" ~src ~opt:"1"
    ~bytes:47934;
  assert_head_pinned_bytes ~rule:"z1-search-utxo-return" ~src ~opt:"default"
    ~bytes:14256

let z1_search_utxo_add =
  "z1-search-utxo-add" >:: fun _ ->
  let src =
    cardano_spending ~ws:ws_table
      ~stmts:
        "           MOVE FUNCTION APPEND-BYTESTRING(\"a\", \"b\") TO WS-X.\n           SEARCH T VARYING CURRENT-SPENDING-UTXO AT END CONTINUE WHEN TRUE CONTINUE END-SEARCH.\n           GOBACK RETURNING FUNCTION ADD-INTEGER(CURRENT-SPENDING-UTXO, 1).\n"
  in
  assert_hook ~rule:"z1-search-utxo-add" ~name:"CURRENT-SPENDING-UTXO" ~src
    ~needle:"CURRENT-SPENDING-UTXO: Unknown";
  assert_head_pinned_bytes ~rule:"z1-search-utxo-add" ~src ~opt:"1" ~bytes:48462;
  assert_head_pinned_bytes ~rule:"z1-search-utxo-add" ~src ~opt:"default"
    ~bytes:14256

(* Z1: the synthesized [<table>_IDX] form with a same-named Bytes
   homonym and a conflicting write. Without the modeled index write
   the MOVE voids the scope entry and the storage Bytes proof refuses;
   with it the proof drops to Unknown and the program compiles like
   BASE (L38R4 refuses). *)

let z1_search_synth_idx =
  "z1-search-synth-idx" >:: fun _ ->
  let src =
    cardano_spending ~ws:ws_table_idx
      ~stmts:
        "           MOVE \"abcd\" TO T_IDX.\n           SEARCH T AT END CONTINUE WHEN TRUE CONTINUE END-SEARCH.\n           GOBACK RETURNING FUNCTION ADD-INTEGER(T_IDX, 1).\n"
  in
  assert_hook ~rule:"z1-search-synth-idx" ~name:"T_IDX" ~src
    ~needle:"T_IDX: Unknown";
  assert_head_pinned_bytes ~rule:"z1-search-synth-idx" ~src ~opt:"1" ~bytes:48460;
  assert_head_pinned_bytes ~rule:"z1-search-synth-idx" ~src ~opt:"default"
    ~bytes:14256

(* Z1: the zero-position gate. A table with no unrolled position
   emits no index TLet, so no write is modeled and reads observe the
   homonym: HEAD refuses exactly like L38R4 while BASE compiles (and
   faults at run time: the ADD observes bytes). Characterization of
   the gate, not a BASE-parity cell. *)

let z1_search_no_positions =
  "z1-search-no-positions" >:: fun _ ->
  let src =
    cardano_spending ~ws:ws_items
      ~stmts:
        "           MOVE FUNCTION APPEND-BYTESTRING(\"a\", \"b\") TO WS-X.\n           SEARCH WS-N VARYING WS-X AT END CONTINUE WHEN TRUE CONTINUE END-SEARCH.\n           GOBACK RETURNING FUNCTION ADD-INTEGER(WS-X, 1).\n"
  in
  assert_head_refuses ~rule:"z1-search-no-positions" ~src ~opt:"1"
    ~code:"[CBL-74]"
    ~message:
      "19:50: error: [CBL-74] ADD-INTEGER expects an integer; WS-X is \
       alphanumeric (PIC X(4))";
  (* BASE compiles the same program (and faults at run time). *)
  (match compile base_exe src "1" with
  | Compiled uplc -> (try Sys.remove uplc with _ -> ())
  | Failed (rc, err) ->
      assert_failure
        ("z1-search-no-positions: BASE failed rc=" ^ string_of_int rc ^ ": "
       ^ err))

(* R1 replaces Z2/X4: no per-statement boundary. The PERFORM's CBL-74
   is recorded, but the later statement's purpose-gate error is a
   lowering error, so it is reported exactly as BASE reports it and the
   record is discarded. Before: CBL-74 at 17:65 with no later purpose
   error. After: BASE's purpose error. *)

let z2_perform_varying_rest =
  "z2-perform-varying-rest" >:: fun _ ->
  let src =
    cardano_spending ~ws:ws_items
      ~stmts:
        "           PERFORM VARYING WS-M FROM FUNCTION LENGTH-BYTESTRING(WS-N)\n             BY 1 UNTIL WS-M > 2 CONTINUE END-PERFORM.\n           COMPUTE WS-M = FUNCTION LENGTH-BYTESTRING(CURRENT-POLICY-ID).\n"
  in
  (match (compile head_exe src "1", compile base_exe src "1") with
  | Failed (1, head_err), Failed (1, base_err) ->
      (* Compare past the temp filename: "PATH:LINE:COL: msg". *)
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
      in
      assert_equal
        ~msg:"z2-perform-varying-rest: HEAD reports BASE's error"
        (after_cabol base_err) (after_cabol head_err);
      assert_bool
        ("z2-perform-varying-rest: purpose error wins, got: " ^ head_err)
        (starts_with "CPS transformation error" head_err
        && starts_with "19:12: CURRENT-POLICY-ID requires SCRIPT-PURPOSE. \
                        MINTING" (after_cabol head_err))
  | (Compiled _, _ | _, Compiled _) ->
      assert_failure
        "z2-perform-varying-rest: both exes must refuse (R1 replaces Z2)"
  | (Failed _, Failed _) ->
      assert_failure "z2-perform-varying-rest: rc must be 1 on both exes")

(* R1 (kept from Z2/Z3): the final phase raises the smallest
   source-order refusal regardless of lowering order. The UNTIL
   condition lowers after the rest, but its refusal is earlier in
   source, so it wins over the rest's CBL-75. *)

let z2_perform_until_rest =
  "z2-perform-until-rest" >:: fun _ ->
  let src =
    cardano_spending ~ws:ws_items
      ~stmts:
        "           PERFORM UNTIL FUNCTION EQUALS-BYTES(WS-N, WS-N)\n               CONTINUE\n           END-PERFORM.\n           COMPUTE WS-M = TRUE + 1.\n"
  in
  assert_head_refuses ~rule:"z2-perform-until-rest" ~src ~opt:"1"
    ~code:"[CBL-74]"
    ~message:
      "17:48: error: [CBL-74] EQUALS-BYTES expects a bytestring; WS-N \
       is numeric (PIC 9(4))"

(* R1 (kept from Z2/Z3): the final phase raises the smallest
   source-order refusal regardless of lowering order. The map body
   lowers after the rest, but its refusal is earlier in source, so it
   wins over the rest's. *)

let z2_perform_map_rest =
  "z2-perform-map-rest" >:: fun _ ->
  let src =
    cardano_spending_map ~ws:ws_items
      ~stmts:
        "           PERFORM VARYING K, V IN M\n               COMPUTE WS-M = FUNCTION LENGTH-BYTESTRING(WS-N)\n           END-PERFORM.\n           COMPUTE WS-N = FUNCTION LENGTH-BYTESTRING(WS-M).\n"
  in
  assert_head_refuses ~rule:"z2-perform-map-rest" ~src ~opt:"1"
    ~code:"[CBL-74]"
    ~message:
      "24:58: error: [CBL-74] LENGTH-BYTESTRING expects a bytestring; \
       WS-N is numeric (PIC 9(4))"

(* R1: a PERFORM in tail (last-statement) position still reports its
   own refusal (the only record, raised by the final phase). *)

let z2_perform_last =
  "z2-perform-last" >:: fun _ ->
  let src =
    cardano_spending ~ws:ws_items
      ~stmts:
        "           PERFORM VARYING WS-M FROM FUNCTION LENGTH-BYTESTRING(WS-N) BY 1 UNTIL WS-M > 2 CONTINUE END-PERFORM.\n"
  in
  assert_head_refuses ~rule:"z2-perform-last" ~src ~opt:"1" ~code:"[CBL-74]"
    ~message:
      "17:65: error: [CBL-74] LENGTH-BYTESTRING expects a bytestring; \
       WS-N is numeric (PIC 9(4))"

(* Z3: the recorded refusal with the smallest source position wins,
   not the first lowered one. The binary arithmetic constructor lowers
   the right side first (L38R4 reports WS-M at 17:89). *)

let z3_binary_source_order =
  "z3-binary-source-order" >:: fun _ ->
  let src =
    cardano_spending ~ws:ws_items
      ~stmts:
        "           COMPUTE WS-M = FUNCTION LENGTH-BYTESTRING(WS-N) + FUNCTION LENGTH-BYTESTRING(WS-M).\n"
  in
  assert_head_refuses ~rule:"z3-binary-source-order" ~src ~opt:"1"
    ~code:"[CBL-74]"
    ~message:
      "17:54: error: [CBL-74] LENGTH-BYTESTRING expects a bytestring; \
       WS-N is numeric (PIC 9(4))"

(* Z3: nested calls. The outer binary lowers its right subtree first,
   so L38R4 reports the later WS-N at 17:95; source order reports the
   earlier WS-M at 17:59. *)

let z3_nested_source_order =
  "z3-nested-source-order" >:: fun _ ->
  let src =
    cardano_spending ~ws:ws_items
      ~stmts:
        "           COMPUTE WS-M = (1 + FUNCTION LENGTH-BYTESTRING(WS-M)) + FUNCTION LENGTH-BYTESTRING(WS-N).\n"
  in
  assert_head_refuses ~rule:"z3-nested-source-order" ~src ~opt:"1"
    ~code:"[CBL-74]"
    ~message:
      "17:59: error: [CBL-74] LENGTH-BYTESTRING expects a bytestring; \
       WS-M is numeric (PIC 9(4))"

(* Z3: a condition with two mismatches. The comparison lowers the
   right side first, so L38R4 reports WS-M at 17:77; source order
   reports WS-N at 17:42. *)

let z3_condition_two_mismatches =
  "z3-condition-two-mismatches" >:: fun _ ->
  let src =
    cardano_spending ~ws:ws_items
      ~stmts:
        "           IF FUNCTION LENGTH-BYTESTRING(WS-N) = FUNCTION LENGTH-BYTESTRING(WS-M) ACCEPT ELSE REJECT END-IF.\n"
  in
  assert_head_refuses ~rule:"z3-condition-two-mismatches" ~src ~opt:"1"
    ~code:"[CBL-74]"
    ~message:
      "17:42: error: [CBL-74] LENGTH-BYTESTRING expects a bytestring; \
       WS-N is numeric (PIC 9(4))"

(* Z3: two mismatches across a size-error handler and the main
   statement share one record. Handlers lower after the main body, so
   lowering order already agrees with source order here (a pin, not a
   discriminator: L38R4 also reports the main mismatch at 17:54). *)

let z3_handler_main_order =
  "z3-handler-main-order" >:: fun _ ->
  let src =
    cardano_spending ~ws:ws_items
      ~stmts:
        "           COMPUTE WS-M = FUNCTION LENGTH-BYTESTRING(WS-N)\n               ON SIZE ERROR\n                   COMPUTE WS-N = FUNCTION LENGTH-BYTESTRING(WS-M)\n           END-COMPUTE.\n"
  in
  assert_head_refuses ~rule:"z3-handler-main-order" ~src ~opt:"1"
    ~code:"[CBL-74]"
    ~message:
      "17:54: error: [CBL-74] LENGTH-BYTESTRING expects a bytestring; \
       WS-N is numeric (PIC 9(4))"

(* Z4: the observing reads follow the write. After MOVE 1 the
   function-argument and RETURN reads see the integer: ADD-INTEGER
   runs (pluc: integer 2 on every compiler) and RETURNING yields
   integer 1, so no refusal fires and the hook stays Unknown. *)

let z4_pol_move_addint_runs =
  "z4-pol-move-addint-runs" >:: fun _ ->
  let src =
    cardano_minting ~ws:ws_items
      ~stmts:
        "           MOVE 1 TO CURRENT-POLICY-ID.\n           GOBACK RETURNING FUNCTION ADD-INTEGER(CURRENT-POLICY-ID, 1).\n"
  in
  assert_hook ~rule:"z4-pol-move-addint-runs" ~name:"CURRENT-POLICY-ID"
    ~src ~needle:"CURRENT-POLICY-ID: Unknown";
  assert_head_pinned_bytes ~rule:"z4-pol-move-addint-runs" ~src ~opt:"1"
    ~bytes:42361;
  assert_head_pinned_bytes ~rule:"z4-pol-move-addint-runs" ~src ~opt:"default"
    ~bytes:12564

let z4_pol_move_value_runs =
  "z4-pol-move-value-runs" >:: fun _ ->
  let src =
    cardano_minting ~ws:ws_items
      ~stmts:
        "           MOVE 1 TO CURRENT-POLICY-ID.\n           GOBACK RETURNING CURRENT-POLICY-ID.\n"
  in
  assert_head_pinned_bytes ~rule:"z4-pol-move-value-runs" ~src ~opt:"1"
    ~bytes:42180;
  assert_head_pinned_bytes ~rule:"z4-pol-move-value-runs" ~src ~opt:"default"
    ~bytes:12564

(* Z4: the ignoring reads keep the built-in kind. Comparisons unwrap
   by name, so after MOVE/SET/COMPUTE the comparison still sees the
   built-in binding: BASE's CBL-67 is restored on HEAD (L38R4
   compiles). The hook still shows the shared write-aware answer. *)

let z4_pol_move_compare_refuses =
  "z4-pol-move-compare-refuses" >:: fun _ ->
  let src =
    cardano_minting ~ws:ws_items
      ~stmts:
        "           MOVE 1 TO CURRENT-POLICY-ID.\n           IF CURRENT-POLICY-ID = 1 ACCEPT ELSE REJECT END-IF.\n"
  in
  assert_hook ~rule:"z4-pol-move-compare-refuses"
    ~name:"CURRENT-POLICY-ID" ~src ~needle:"CURRENT-POLICY-ID: Unknown";
  assert_both_refuse ~rule:"z4-pol-move-compare-refuses" ~src ~opt:"1"
    ~code:"[CBL-67]"
    ~message:
      "18:15: error: [CBL-67] cannot compare CURRENT-POLICY-ID \
       (alphanumeric) with numeric literal 1\nhint: compare two \
       numerics or two alphanumerics"
    ~base_message:
      "18:15: error: [CBL-67] cannot compare CURRENT-POLICY-ID with \
       numeric literal 1\nhint: compare two numerics or two \
       alphanumerics"

let z4_pol_set_compare_refuses =
  "z4-pol-set-compare-refuses" >:: fun _ ->
  let src =
    cardano_minting ~ws:ws_items
      ~stmts:
        "           SET CURRENT-POLICY-ID TO 1.\n           IF CURRENT-POLICY-ID = 1 ACCEPT ELSE REJECT END-IF.\n"
  in
  assert_both_refuse ~rule:"z4-pol-set-compare-refuses" ~src ~opt:"1"
    ~code:"[CBL-67]"
    ~message:
      "18:15: error: [CBL-67] cannot compare CURRENT-POLICY-ID \
       (alphanumeric) with numeric literal 1\nhint: compare two \
       numerics or two alphanumerics"
    ~base_message:
      "18:15: error: [CBL-67] cannot compare CURRENT-POLICY-ID with \
       numeric literal 1\nhint: compare two numerics or two \
       alphanumerics"

let z4_pol_compute_compare_refuses =
  "z4-pol-compute-compare-refuses" >:: fun _ ->
  let src =
    cardano_minting ~ws:ws_items
      ~stmts:
        "           COMPUTE CURRENT-POLICY-ID = 1.\n           IF CURRENT-POLICY-ID = 1 ACCEPT ELSE REJECT END-IF.\n"
  in
  assert_both_refuse ~rule:"z4-pol-compute-compare-refuses" ~src ~opt:"1"
    ~code:"[CBL-67]"
    ~message:
      "18:15: error: [CBL-67] cannot compare CURRENT-POLICY-ID \
       (alphanumeric) with numeric literal 1\nhint: compare two \
       numerics or two alphanumerics"
    ~base_message:
      "18:15: error: [CBL-67] cannot compare CURRENT-POLICY-ID with \
       numeric literal 1\nhint: compare two numerics or two \
       alphanumerics"

(* Z4: the SEARCH-VARYING write is observed by ADD-INTEGER (runs on
   both, integer 2) and ignored by the comparison (both refuse). *)

let z4_pol_search_addint_runs =
  "z4-pol-search-addint-runs" >:: fun _ ->
  let src =
    cardano_minting ~ws:ws_table
      ~stmts:
        "           SEARCH T VARYING CURRENT-POLICY-ID\n             AT END CONTINUE\n             WHEN TRUE CONTINUE\n           END-SEARCH.\n           GOBACK RETURNING FUNCTION ADD-INTEGER(CURRENT-POLICY-ID, 1).\n"
  in
  assert_head_pinned_bytes ~rule:"z4-pol-search-addint-runs" ~src ~opt:"1"
    ~bytes:43865;
  assert_head_pinned_bytes ~rule:"z4-pol-search-addint-runs" ~src ~opt:"default"
    ~bytes:12574

let z4_pol_search_compare_refuses =
  "z4-pol-search-compare-refuses" >:: fun _ ->
  let src =
    cardano_minting ~ws:ws_table
      ~stmts:
        "           SEARCH T VARYING CURRENT-POLICY-ID\n             AT END CONTINUE\n             WHEN TRUE CONTINUE\n           END-SEARCH.\n           IF CURRENT-POLICY-ID = 1 ACCEPT ELSE REJECT END-IF.\n"
  in
  assert_both_refuse ~rule:"z4-pol-search-compare-refuses" ~src ~opt:"1"
    ~code:"[CBL-67]"
    ~message:
      "22:15: error: [CBL-67] cannot compare CURRENT-POLICY-ID \
       (alphanumeric) with numeric literal 1\nhint: compare two \
       numerics or two alphanumerics"
    ~base_message:
      "22:15: error: [CBL-67] cannot compare CURRENT-POLICY-ID with \
       numeric literal 1\nhint: compare two numerics or two \
       alphanumerics"

(* Z4: arithmetic unwraps by name, so it ignores the write too: HEAD
   refuses CBL-75 where BASE compiles and faults at run time (same
   W2 justification as the SH-ARITH pins: refuse where the lane-37
   compiler faults). *)

let z4_pol_move_arith_refuses =
  "z4-pol-move-arith-refuses" >:: fun _ ->
  let src =
    cardano_minting ~ws:ws_items
      ~stmts:
        "           MOVE 1 TO CURRENT-POLICY-ID.\n           COMPUTE WS-M = CURRENT-POLICY-ID + 1.\n           GOBACK RETURNING WS-M.\n"
  in
  assert_head_refuses ~rule:"z4-pol-move-arith-refuses" ~src ~opt:"1"
    ~code:"[CBL-75]"
    ~message:
      "18:27: error: [CBL-75] arithmetic operand is a bytestring \
       (CURRENT-POLICY-ID); COMPUTE needs numbers";
  (* BASE compiles the same program (and faults at run time: the
     arithmetic unwraps the TLet as Data). *)
  (match compile base_exe src "1" with
  | Compiled uplc -> (try Sys.remove uplc with _ -> ())
  | Failed (rc, err) ->
      assert_failure
        ("z4-pol-move-arith-base: BASE failed rc=" ^ string_of_int rc ^ ": "
       ^ err))

(* Z4: the minting payload symbol. Plain writes are CBL-57 (LINKAGE
   is read-only) on every compiler, so the classifier question only
   arises for the SEARCH-VARYING binder: the comparison still refuses
   on both (L38R4 agrees here — a pin). *)

let z4_payload_search_compare_refuses =
  "z4-payload-search-compare-refuses" >:: fun _ ->
  let src =
    cardano_minting_payload ~ws:ws_table
      ~stmts:
        "           SEARCH T VARYING DATUM\n             AT END CONTINUE\n             WHEN TRUE CONTINUE\n           END-SEARCH.\n           IF DATUM = 1 ACCEPT ELSE REJECT END-IF.\n"
  in
  assert_both_refuse ~rule:"z4-payload-search-compare-refuses" ~src
    ~opt:"1" ~code:"[CBL-67]"
    ~message:
      "27:15: error: [CBL-67] cannot compare DATUM (alphanumeric) with \
       numeric literal 1\nhint: compare two numerics or two \
       alphanumerics"
    ~base_message:
      "27:15: error: [CBL-67] cannot compare DATUM with numeric literal \
       1\nhint: compare two numerics or two alphanumerics"

(* Z4: CURRENT-SPENDING-UTXO reads observe TLets, so SET/COMPUTE
   writes behave exactly like the MOVE write: ADD-INTEGER runs on
   both compilers. *)

let z4_utxo_set_addint_runs =
  "z4-utxo-set-addint-runs" >:: fun _ ->
  let src =
    cardano_spending ~ws:ws_items
      ~stmts:
        "           SET CURRENT-SPENDING-UTXO TO 1.\n           GOBACK RETURNING FUNCTION ADD-INTEGER(CURRENT-SPENDING-UTXO, 1).\n"
  in
  assert_head_pinned_bytes ~rule:"z4-utxo-set-addint-runs" ~src ~opt:"1"
    ~bytes:46956;
  assert_head_pinned_bytes ~rule:"z4-utxo-set-addint-runs" ~src ~opt:"default"
    ~bytes:14256

let z4_utxo_compute_addint_runs =
  "z4-utxo-compute-addint-runs" >:: fun _ ->
  let src =
    cardano_spending ~ws:ws_items
      ~stmts:
        "           COMPUTE CURRENT-SPENDING-UTXO = 1.\n           GOBACK RETURNING FUNCTION ADD-INTEGER(CURRENT-SPENDING-UTXO, 1).\n"
  in
  assert_head_pinned_bytes ~rule:"z4-utxo-compute-addint-runs" ~src ~opt:"1"
    ~bytes:46956;
  assert_head_pinned_bytes ~rule:"z4-utxo-compute-addint-runs" ~src
    ~opt:"default" ~bytes:14256

let suite =
  "reg_CBL38_r5_blockers"
  >::: [
         z1_search_ws_return;
         z1_search_ws_add;
         z1_search_utxo_return;
         z1_search_utxo_add;
         z1_search_synth_idx;
         z1_search_no_positions;
         z2_perform_varying_rest;
         z2_perform_until_rest;
         z2_perform_map_rest;
         z2_perform_last;
         z3_binary_source_order;
         z3_nested_source_order;
         z3_condition_two_mismatches;
         z3_handler_main_order;
         z4_pol_move_addint_runs;
         z4_pol_move_value_runs;
         z4_pol_move_compare_refuses;
         z4_pol_set_compare_refuses;
         z4_pol_compute_compare_refuses;
         z4_pol_search_addint_runs;
         z4_pol_search_compare_refuses;
         z4_pol_move_arith_refuses;
         z4_payload_search_compare_refuses;
         z4_utxo_set_addint_runs;
         z4_utxo_compute_addint_runs;
       ]

let _ = run_test_tt_main suite
