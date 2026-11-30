(** CBL-88: ADDENDUM 12(8) txid rule + ADDENDUM 12(1) fixed-width
    ledger fields (user decision 2026-11-23).

    A fixed-width ledger slot against compile-time-known bytes of
    another width can never match, so it is a located CBL-88 error:
    linkage leaves under FIELD-INDEX TX-ID (32 bytes) / SIGNATORIES
    (28 bytes) groups, SELECT hash/asset slots against SELECT
    counterparts, and every hash/policy/name operand position (ASSERT
    ... AT SCRIPT-HASH, VALIDATE SIGNATURES, COUNT/SUM helpers,
    reference-input filters, continuing-asset clauses, asset
    builtins). Valid widths, txid-typed constants/parameters and
    unknown-width ledger values lower exactly as before (pure check:
    no term changes).

    Precedence (pinned here, not redefined): CBL-88 records during
    lowering and the final phase raises the smallest source-order
    refusal, so any immediate compile error wins. In particular lane
    38's CBL-67 kind gate fires first wherever a kind mismatch and a
    width mismatch coincide — a SELECT hash (Data) against any
    literal or FUNCTION result, or an alphanumeric linkage leaf
    against a Data SELECT — and whole-TxOutRef slots stay kind-gated
    by lane 38's CBL-67 extension. A located compile error either
    way. Only Equal/NotEqual are gated: ordering on different widths
    is lexicographic, never dead. Midnight is unaffected. *)

open OUnit2

module Parse = Cabol_parser.Parse
module Validator = Cabol_validation.Validator
module Transform = Cabol_cps.Transform

(* 1-based line, 0-based column of [needle] at/after [start]. *)
let index_after source start needle =
  let n = String.length needle in
  let rec find i =
    if i + n > String.length source then invalid_arg ("not found: " ^ needle)
    else if String.sub source i n = needle then i
    else find (i + 1)
  in
  find start

let line_col_of source idx =
  let before = String.sub source 0 idx in
  let line = 1 + (List.length (String.split_on_char '\n' before) - 1) in
  let bol =
    match String.rindex_opt before '\n' with Some i -> i + 1 | None -> 0
  in
  (line, idx - bol)

let linkage_filler =
  "       01 SCRIPT-CONTEXT.\n          05 FILLER PIC X(1).\n"

let linkage_inputs =
  "       01 SCRIPT-CONTEXT.\n\
  \          05 SCR-INPUTS FIELD-INDEX INPUTS OCCURS 1 TIMES.\n\
  \          05 FILLER PIC X(1).\n"

let linkage_txid =
  "       01 SCRIPT-CONTEXT.\n\
  \          05 TXGRP FIELD-INDEX TX-ID.\n\
  \             10 TXID PIC X(32).\n\
  \          05 FILLER PIC X(1).\n"

let linkage_txid_inputs =
  "       01 SCRIPT-CONTEXT.\n\
  \          05 SCR-INPUTS FIELD-INDEX INPUTS OCCURS 1 TIMES.\n\
  \          05 TXGRP FIELD-INDEX TX-ID.\n\
  \             10 TXID PIC X(32).\n\
  \          05 FILLER PIC X(1).\n"

let linkage_signatories =
  "       01 SCRIPT-CONTEXT.\n\
  \          05 SIGS FIELD-INDEX SIGNATORIES OCCURS 5 TIMES.\n\
  \             10 SIG PIC X(28).\n\
  \          05 FILLER PIC X(1).\n"

let cardano_program ?(select = []) ?(purpose = "SPENDING") ?(linkage = linkage_filler)
    ~contract ~ws ~stmts () =
  let select_lines =
    match select with
    | [] -> ""
    | lines ->
        let is_utxo l =
          try
            ignore (Str.search_forward (Str.regexp_string "UTXO-REFERENCE") l 0);
            true
          with Not_found -> false
        in
        let utxos, scripts = List.partition is_utxo lines in
        let section header ls =
          match ls with
          | [] -> ""
          | _ -> "       " ^ header ^ ".\n" ^ String.concat "" ls
        in
        "       ON-CHAIN-IO SECTION.\n"
        ^ section "REFERENCE-SCRIPT-CONTROL" scripts
        ^ section "REFERENCE-INPUT-CONTROL" utxos
  in
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. " ^ contract
  ^ ".\n       SCRIPT-PURPOSE. " ^ purpose
  ^ ".\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n"
  ^ select_lines ^ "       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n"
  ^ ws ^ "       LINKAGE SECTION.\n" ^ linkage
  ^ "       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n" ^ stmts
  ^ "           ACCEPT.\n       END CONTRACT " ^ contract ^ ".\n"

let midnight_program ~contract ~ws ~stmts () =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. " ^ contract
  ^ ".\n       SCRIPT-PURPOSE. SPENDING.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n"
  ^ ws
  ^ "       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n" ^ stmts
  ^ "           ACCEPT.\n       END CONTRACT " ^ contract ^ ".\n"

let ws_working =
  "       01 WS-N PIC 9(4) VALUE 0.\n       01 WS-X PIC X(4) VALUE \"abcd\".\n       01 WS-C PIC 9(4) VALUE 0.\n"

let if_wrap cond =
  "           IF " ^ cond
  ^ "\n               ACCEPT\n           ELSE\n               ACCEPT\n           END-IF.\n"

let h28 = String.make 56 'a'
let h32 = String.make 64 'b'
let h28_b = String.make 56 'c'
let h32_b = String.make 64 'd'

let sel_sh_valid = "       SELECT SHV ASSIGN TO SCRIPT-HASH \"" ^ h28 ^ "\".\n"
let sel_sh_short = "       SELECT SHS ASSIGN TO SCRIPT-HASH \"abcd\".\n"
let sel_pid_valid = "       SELECT PIDV ASSIGN TO POLICY-ID \"" ^ h28_b ^ "\".\n"
let sel_pid_short = "       SELECT PIDS ASSIGN TO POLICY-ID \"abcd\".\n"
let sel_dh_valid = "       SELECT DHV ASSIGN TO DATUM-HASH \"" ^ h32 ^ "\".\n"
let sel_dh_valid2 = "       SELECT DHW ASSIGN TO DATUM-HASH \"" ^ h32_b ^ "\".\n"
let sel_pid_valid2 = "       SELECT PIDW ASSIGN TO POLICY-ID \"" ^ h28_b ^ "\".\n"
let sel_an_pool = "       SELECT ANP ASSIGN TO ASSET-NAME \"POOL\".\n"
let sel_an_pool2 = "       SELECT ANQ ASSIGN TO ASSET-NAME \"POOL2\".\n"
let sel_utxo_valid = "       SELECT UV ASSIGN TO UTXO-REFERENCE \"" ^ h32_b ^ "#2\".\n"
let sel_utxo_valid2 = "       SELECT UW ASSIGN TO UTXO-REFERENCE \"" ^ h32 ^ "#0\".\n"

let parse_source ~filename source =
  match Parse.parse_string ~filename source with
  | Ok program -> program
  | Error err ->
      assert_failure
        (Printf.sprintf "%s: test program must parse: %s" filename
           (Parse.format_error err))

let assert_valid ~label program =
  match Validator.validate_program program with
  | Validator.Valid -> ()
  | Validator.Invalid errors ->
      assert_failure
        (Printf.sprintf "%s: expected clean validation, got: %s" label
           (String.concat "; "
              (List.map Validator.format_validation_error errors)))

(* Lower [program] and return the single CBL-88 refusal. *)
let lower_cbl88_refusal ~label program =
  match
    (try
       let _ = Transform.transform_program program in
       None
     with Cabol_cps.Transform_error.Error err -> Some err)
  with
  | None -> assert_failure (label ^ ": expected CBL-88 refusal, the program lowered")
  | Some (Cabol_cps.Transform_error.StringRule (loc, code, msg)) ->
      assert_equal ~printer:(fun s -> s) ~msg:(label ^ ": diagnostic code") "CBL-88" code;
      (loc, msg)
  | Some err ->
      assert_failure
        (Printf.sprintf "%s: expected CBL-88 refusal, got: %s" label
           (Cabol_cps.Transform_error.to_string err))

(* Lower [program] and expect success (no refusal of any kind). *)
let assert_lowers ~label program =
  match
    (try
       let _ = Transform.transform_program program in
       None
     with Cabol_cps.Transform_error.Error err ->
       Some (Cabol_cps.Transform_error.to_string err))
  with
  | None -> ()
  | Some err ->
      assert_failure
        (Printf.sprintf "%s: expected no refusal, got: %s" label err)

(* Lower [program] and return some refusal code (for precedence pins). *)
let lower_any_refusal ~label program =
  match
    (try
       let _ = Transform.transform_program program in
       None
     with Cabol_cps.Transform_error.Error err -> Some err)
  with
  | None -> assert_failure (label ^ ": expected a refusal, the program lowered")
  | Some (Cabol_cps.Transform_error.StringRule (_, code, _)) -> code
  | Some err ->
      assert_failure
        (Printf.sprintf "%s: expected a StringRule refusal, got: %s" label
           (Cabol_cps.Transform_error.to_string err))

(* Lower [program] and return the single CBL-67 refusal (precedence
   pin: where a kind mismatch and a width mismatch coincide, lane 38
   raises CBL-67 immediately while CBL-88 only records — so CBL-67
   wins, exactly like the shipped CBL-67 SELECT tests). *)
let lower_cbl67_refusal ~label program =
  match
    (try
       let _ = Transform.transform_program program in
       None
     with Cabol_cps.Transform_error.Error err -> Some err)
  with
  | None -> assert_failure (label ^ ": expected CBL-67 refusal, the program lowered")
  | Some (Cabol_cps.Transform_error.StringRule (loc, code, msg)) ->
      assert_equal ~printer:(fun s -> s) ~msg:(label ^ ": diagnostic code") "CBL-67" code;
      (loc, msg)
  | Some err ->
      assert_failure
        (Printf.sprintf "%s: expected CBL-67 refusal, got: %s" label
           (Cabol_cps.Transform_error.to_string err))

(* The program must be refused with the exact CBL-67 [message]
   (including its hint), located at [needle]. *)
let assert_cbl67_refused_at ~label ~needle ?(needle_offset = 0) ~message source =
  let program = parse_source ~filename:(label ^ ".cabol") source in
  assert_valid ~label program;
  let expected_line, expected_col =
    line_col_of source (index_after source 0 needle + needle_offset)
  in
  let loc, actual_message = lower_cbl67_refusal ~label program in
  assert_equal ~printer:string_of_int expected_line
    loc.Cabol_common.Ast.line_start ~msg:(label ^ ": error line");
  assert_equal ~printer:string_of_int expected_col
    loc.Cabol_common.Ast.col_start ~msg:(label ^ ": error column");
  assert_equal ~printer:(fun s -> s) message actual_message
    ~msg:(label ^ ": error message")

(* The program must be refused with the exact CBL-88 [message] and
   [hint], located at [needle]. Condition-operand identifiers and
   FUNCTION calls carry their own spans; a literal-side refusal
   locates at the literal's closing quote (needle the literal with an
   offset of its length minus one); nested FUNCTION/CALL arguments
   carry no span and locate at the statement start. *)
let assert_cbl88_refused_at ~label ~needle ?(needle_offset = 0) ~message ~hint
    source =
  let program = parse_source ~filename:(label ^ ".cabol") source in
  assert_valid ~label program;
  let expected_line, expected_col =
    line_col_of source (index_after source 0 needle + needle_offset)
  in
  let loc, actual_message = lower_cbl88_refusal ~label program in
  assert_equal ~printer:string_of_int expected_line
    loc.Cabol_common.Ast.line_start ~msg:(label ^ ": error line");
  assert_equal ~printer:string_of_int expected_col
    loc.Cabol_common.Ast.col_start ~msg:(label ^ ": error column");
  assert_equal ~printer:(fun s -> s)
    (message ^ "\nhint: " ^ hint)
    actual_message ~msg:(label ^ ": error message")

let hint_txid =
  "a transaction id is 64 hexadecimal characters (32 bytes), a \
   64-character x\"...\" hex literal, a txid-typed constant or parameter, \
   or a value read from the ledger"

let hint_hash28 =
  "a 28-byte hash is 56 hexadecimal characters, a 56-character x\"...\" \
   hex literal, a hash-typed constant or parameter, or a value read from \
   the ledger"

(* TxOutRef-vs-bytes stays lane 38's CBL-67 (no CBL-88 involved). *)
let t_own_ref_vs_literal_is_cbl67 _ =
  let source =
    cardano_program ~contract:"C88-PRE67" ~ws:ws_working
      ~stmts:(if_wrap "CURRENT-SPENDING-UTXO = \"abcde\"") ()
  in
  let program = parse_source ~filename:"c88-pre67.cabol" source in
  assert_valid ~label:"c88-pre67" program;
  assert_equal ~msg:"c88-pre67: lane 38 keeps TxOutRef-vs-bytes" "CBL-67"
    (lower_any_refusal ~label:"c88-pre67" program)

(* The script's own TxOutRef equals a UTXO-REFERENCE constant. *)
let t_own_ref_vs_utxo_name _ =
  let source =
    cardano_program ~contract:"C88-OWNOK" ~ws:ws_working
      ~select:[ sel_utxo_valid ]
      ~stmts:(if_wrap "CURRENT-SPENDING-UTXO = UV") ()
  in
  assert_lowers ~label:"c88-ownok"
    (parse_source ~filename:"c88-ownok.cabol" source)

(* Two UTXO-REFERENCE constants compare. *)
let t_utxo_vs_utxo _ =
  let source =
    cardano_program ~contract:"C88-UU" ~ws:ws_working
      ~select:[ sel_utxo_valid; sel_utxo_valid2 ]
      ~stmts:(if_wrap "UV = UW") ()
  in
  assert_lowers ~label:"c88-uu" (parse_source ~filename:"c88-uu.cabol" source)

(* A UTXO-REFERENCE hash of the wrong width is dead at bind time. *)
let t_utxo_bind_short_hash _ =
  let source =
    cardano_program ~contract:"C88-UBIND" ~ws:ws_working
      ~select:[ "       SELECT U ASSIGN TO UTXO-REFERENCE \"abcd#0\".\n" ]
      ~stmts:"           ACCEPT.\n" ()
  in
  assert_cbl88_refused_at ~label:"c88-ubind" ~needle:"ENVIRONMENT DIVISION"
    ~message:
      "cannot use \"abcd\" for SELECT U ASSIGN TO UTXO-REFERENCE (32-byte \
       transaction id): it decodes to 2 bytes but SELECT U ASSIGN TO \
       UTXO-REFERENCE (32-byte transaction id) is 32 bytes, so this check \
       can never match"
    ~hint:hint_txid source

(* The malformed case must NOT report CBL-88 (odd length stays
   silent, the binder raises its own format error). *)
let t_utxo_bind_malformed_not_c88 _ =
  let source =
    cardano_program ~contract:"C88-UMAL2" ~ws:ws_working
      ~select:[ "       SELECT U ASSIGN TO UTXO-REFERENCE \"abc#0\".\n" ]
      ~stmts:"           ACCEPT.\n" ()
  in
  let program = parse_source ~filename:"c88-umal2.cabol" source in
  assert_valid ~label:"c88-umal2" program;
  (match
     (try
        let _ = Transform.transform_program program in
        None
      with Cabol_cps.Transform_error.Error err -> Some err)
   with
  | None -> assert_failure "c88-umal2: expected the binder format error"
  | Some err ->
      let text = Cabol_cps.Transform_error.to_string err in
      assert_bool
        ("c88-umal2: must not be CBL-88, got: " ^ text)
        (try
           ignore (Str.search_forward (Str.regexp_string "[CBL-88]") text 0);
           false
         with Not_found -> true))

(* A 32-byte hex literal matches a TX-ID linkage leaf. *)
let t_txid_linkage_valid _ =
  let source =
    cardano_program ~contract:"C88-TXOK" ~ws:ws_working
      ~linkage:linkage_txid
      ~stmts:(if_wrap ("TXID = x\"" ^ h32 ^ "\"")) ()
  in
  assert_lowers ~label:"c88-txok" (parse_source ~filename:"c88-txok.cabol" source)

(* A short quoted literal against a TX-ID leaf is dead (located at
   the literal's closing quote). *)
let t_txid_linkage_short_literal _ =
  let source =
    cardano_program ~contract:"C88-TXSHORT" ~ws:ws_working
      ~linkage:linkage_txid ~stmts:(if_wrap "TXID = \"abcde\"") ()
  in
  assert_cbl88_refused_at ~label:"c88-txshort" ~needle:"\"abcde\"" ~needle_offset:6
    ~message:
      "cannot compare TXID (32-byte transaction id) with the \"abcde\" \
       literal (5 bytes): TXID (32-byte transaction id) is 32 bytes, so \
       this check can never match"
    ~hint:hint_txid source

(* A 28-byte key in a txid slot is dead — but the alphanumeric/Data
   kind mismatch reports CBL-67 first (CBL-88 only records, so the
   immediate kind refusal wins). A located compile error either way. *)
let t_txid_linkage_28key _ =
  let source =
    cardano_program ~contract:"C88-TX28" ~ws:ws_working
      ~select:[ sel_sh_valid ] ~linkage:linkage_txid
      ~stmts:(if_wrap "TXID = SHV") ()
  in
  assert_cbl67_refused_at ~label:"c88-tx28" ~needle:"= SHV" ~needle_offset:2
    ~message:
      ("cannot compare TXID (alphanumeric) with Data item SHV\n"
      ^ "hint: compare a PIC 9 or PIC X item, or use FUNCTION EQ-DATA")
    source

(* A short SELECT literal in a txid slot is dead — same CBL-67
   precedence: the alphanumeric/Data kind mismatch wins. *)
let t_txid_linkage_short_select _ =
  let source =
    cardano_program ~contract:"C88-TXSSEL" ~ws:ws_working
      ~select:[ sel_sh_short ] ~linkage:linkage_txid
      ~stmts:(if_wrap "TXID = SHS") ()
  in
  assert_cbl67_refused_at ~label:"c88-txssel" ~needle:"= SHS" ~needle_offset:2
    ~message:
      ("cannot compare TXID (alphanumeric) with Data item SHS\n"
      ^ "hint: compare a PIC 9 or PIC X item, or use FUNCTION EQ-DATA")
    source

(* Concat of known widths against a txid slot is dead. *)
let t_txid_append_concat _ =
  let source =
    cardano_program ~contract:"C88-TXAPP" ~ws:ws_working
      ~linkage:linkage_txid
      ~stmts:(if_wrap "TXID = FUNCTION APPEND-BYTESTRING(\"ab\", \"c\")") ()
  in
  assert_cbl88_refused_at ~label:"c88-txapp" ~needle:"FUNCTION APPEND-BYTESTRING"
    ~message:
      "cannot compare TXID (32-byte transaction id) with FUNCTION \
       APPEND-BYTESTRING(\"ab\", \"c\") (3 bytes): TXID (32-byte \
       transaction id) is 32 bytes, so this check can never match"
    ~hint:hint_txid source

(* CONS-BYTES adds one byte: 31 + 1 = 32 lives. *)
let t_txid_cons_valid _ =
  let prefix = String.make 62 'a' in
  let source =
    cardano_program ~contract:"C88-TXCONS" ~ws:ws_working
      ~linkage:linkage_txid
      ~stmts:(if_wrap ("TXID = FUNCTION CONS-BYTES(7, x\"" ^ prefix ^ "\")")) ()
  in
  assert_lowers ~label:"c88-txcons"
    (parse_source ~filename:"c88-txcons.cabol" source)

(* Digest widths through a 28-byte linkage slot (SIGNATORIES leaves
   are alphanumeric, so the kind gate stays silent and the width gate
   decides): a 28-byte digest lives, a 32-byte digest is dead. A
   SELECT hash against a digest still reports CBL-67 first. *)
let t_digest_widths _ =
  let digest_ok =
    cardano_program ~contract:"C88-DGOK" ~ws:ws_working
      ~linkage:linkage_signatories
      ~stmts:(if_wrap "SIG(1) = FUNCTION BLAKE2B-224(\"a\")") ()
  in
  assert_lowers ~label:"c88-dgok"
    (parse_source ~filename:"c88-dgok.cabol" digest_ok);
  let digest_bad =
    cardano_program ~contract:"C88-DGBAD" ~ws:ws_working
      ~linkage:linkage_signatories
      ~stmts:(if_wrap "SIG(1) = FUNCTION BLAKE2B-256(\"a\")") ()
  in
  assert_cbl88_refused_at ~label:"c88-dgbad" ~needle:"FUNCTION BLAKE2B-256"
    ~message:
      "cannot compare SIG (28-byte payment key hash) with FUNCTION \
       BLAKE2B-256(\"a\") (32 bytes): SIG (28-byte payment key hash) is \
       28 bytes, so this check can never match"
    ~hint:hint_hash28 digest_bad;
  let digest_select =
    cardano_program ~contract:"C88-DGSEL" ~ws:ws_working
      ~select:[ sel_sh_valid ]
      ~stmts:(if_wrap "SHV = FUNCTION BLAKE2B-224(\"a\")") ()
  in
  assert_cbl67_refused_at ~label:"c88-dgsel" ~needle:"SHV = FUNCTION"
    ~message:
      ("cannot compare Data item SHV with alphanumeric result of FUNCTION \
        BLAKE2B-224(\"a\")\n"
      ^ "hint: compare a PIC 9 or PIC X item, or use FUNCTION EQ-DATA")
    digest_select

(* SIGNATORIES leaves are 28-byte payment key hashes. *)
let t_signatories_group _ =
  let bad =
    cardano_program ~contract:"C88-SIGBAD" ~ws:ws_working
      ~linkage:linkage_signatories
      ~stmts:(if_wrap "SIG(1) = \"abcde\"") ()
  in
  assert_cbl88_refused_at ~label:"c88-sigbad" ~needle:"\"abcde\"" ~needle_offset:6
    ~message:
      "cannot compare SIG (28-byte payment key hash) with the \"abcde\" \
       literal (5 bytes): SIG (28-byte payment key hash) is 28 bytes, so \
       this check can never match"
    ~hint:hint_hash28 bad;
  let ok =
    cardano_program ~contract:"C88-SIGOK" ~ws:ws_working
      ~linkage:linkage_signatories
      ~stmts:(if_wrap ("SIG(1) = \"" ^ String.make 28 'p' ^ "\"")) ()
  in
  assert_lowers ~label:"c88-sigok" (parse_source ~filename:"c88-sigok.cabol" ok)

(* Spent-input membership for a UTXO-REFERENCE name lives. *)
let t_inspect_for_utxo _ =
  let source =
    cardano_program ~contract:"C88-INSPOK" ~ws:ws_working
      ~select:[ sel_utxo_valid ] ~linkage:linkage_inputs
      ~stmts:"           INSPECT SCR-INPUTS TALLYING WS-C FOR UV.\n" ()
  in
  assert_lowers ~label:"c88-inspok"
    (parse_source ~filename:"c88-inspok.cabol" source)

(* Spent-input membership for a width-certain bytes leaf is dead: a
   TX-ID linkage leaf (32 bytes of a 32+index TxOutRef row) can never
   match whole spent-input references. *)
let t_inspect_for_hash_select _ =
  let source =
    cardano_program ~contract:"C88-INSPBAD" ~ws:ws_working
      ~linkage:linkage_txid_inputs
      ~stmts:"           INSPECT SCR-INPUTS TALLYING WS-C FOR TXID.\n" ()
  in
  assert_cbl88_refused_at ~label:"c88-inspbad" ~needle:"FOR TXID"
    ~needle_offset:4
    ~message:
      "cannot count TXID (32-byte transaction id) in SCR-INPUTS: the rows \
       are whole spent-input references (TxOutRef: 32-byte transaction \
       id plus index) but TXID (32-byte transaction id) is bytes, so \
       this tally can never match"
    ~hint:
      "INSPECT ... TALLYING ... FOR a SELECT ... UTXO-REFERENCE name, or \
       a value read from the ledger (a txid slot takes a 64-hex literal \
       (32 bytes), a txid-typed constant or parameter, or a ledger value)"
    source;
  (* A SELECT hash is not even a scalar FOR item: the existing
     scalar gate reports that first (Unsupported pattern, not CBL-88). *)
  let scalar_source =
    cardano_program ~contract:"C88-INSPBAD2" ~ws:ws_working
      ~select:[ sel_sh_valid ] ~linkage:linkage_inputs
      ~stmts:"           INSPECT SCR-INPUTS TALLYING WS-C FOR SHV.\n" ()
  in
  let scalar_program = parse_source ~filename:"c88-inspbad2.cabol" scalar_source in
  (match
     (try
        let _ = Transform.transform_program scalar_program in
        None
      with Cabol_cps.Transform_error.Error err -> Some err)
   with
  | None -> assert_failure "c88-inspbad2: expected the scalar-gate refusal"
  | Some err ->
      let text = Cabol_cps.Transform_error.to_string err in
      assert_bool
        ("c88-inspbad2: expected the scalar-gate refusal, got: " ^ text)
        (try
           ignore (Str.search_forward (Str.regexp_string "is not a scalar value") text 0);
           true
         with Not_found -> false))

(* FOR ANY ASSET OF a short policy is dead; a valid one lives. *)
let t_inspect_for_any_asset _ =
  let bad =
    cardano_program ~contract:"C88-ANYBAD" ~ws:ws_working
      ~select:[ sel_pid_short ] ~linkage:linkage_inputs
      ~stmts:"           INSPECT SCR-INPUTS TALLYING WS-C FOR ANY ASSET OF PIDS.\n" ()
  in
  assert_cbl88_refused_at ~label:"c88-anybad" ~needle:"ASSET OF PIDS"
    ~needle_offset:9
    ~message:
      "cannot compare INSPECT ... FOR ANY ASSET OF PIDS (28-byte policy) \
       with SELECT PIDS (2 bytes): INSPECT ... FOR ANY ASSET OF PIDS \
       (28-byte policy) is 28 bytes, so this check can never match"
    ~hint:hint_hash28 bad;
  let ok =
    cardano_program ~contract:"C88-ANYOK" ~ws:ws_working
      ~select:[ sel_pid_valid ] ~linkage:linkage_inputs
      ~stmts:"           INSPECT SCR-INPUTS TALLYING WS-C FOR ANY ASSET OF PIDV.\n" ()
  in
  assert_lowers ~label:"c88-anyok" (parse_source ~filename:"c88-anyok.cabol" ok)

(* Mutable items stay unknown: a WS item against a txid leaf compiles. *)
let t_txid_ws_unknown _ =
  let source =
    cardano_program ~contract:"C88-TXWS" ~ws:ws_working
      ~linkage:linkage_txid ~stmts:(if_wrap "TXID = WS-X") ()
  in
  assert_lowers ~label:"c88-txws" (parse_source ~filename:"c88-txws.cabol" source)

(* A ledger DATA read against the script's own TxOutRef stays silent. *)
let t_own_ref_vs_data _ =
  let source =
    cardano_program ~contract:"C88-OWNDATA" ~ws:ws_working
      ~linkage:
        "       01 SCRIPT-CONTEXT.\n          05 LINK-UTXO USAGE DATA.\n"
      ~stmts:(if_wrap "CURRENT-SPENDING-UTXO = LINK-UTXO") ()
  in
  assert_lowers ~label:"c88-owndata"
    (parse_source ~filename:"c88-owndata.cabol" source)

(* A short literal against a 28-byte policy SELECT is dead — but the
   Data/alphanumeric kind mismatch reports CBL-67 first. *)
let t_policy_select_short_literal _ =
  let source =
    cardano_program ~contract:"C88-POLSHORT" ~ws:ws_working
      ~select:[ sel_pid_valid ]
      ~stmts:(if_wrap "PIDV = \"abc\"") ()
  in
  assert_cbl67_refused_at ~label:"c88-polshort" ~needle:"PIDV = \"abc\""
    ~message:
      ("cannot compare Data item PIDV with alphanumeric literal \"abc\"\n"
      ^ "hint: compare a PIC 9 or PIC X item, or use FUNCTION EQ-DATA")
    source

(* A 28-byte policy SELECT against another 28-byte policy SELECT lives. *)
let t_policy_select_valid _ =
  let source =
    cardano_program ~contract:"C88-POLOK" ~ws:ws_working
      ~select:[ sel_pid_valid; sel_pid_valid2 ]
      ~stmts:(if_wrap "PIDV = PIDW") ()
  in
  assert_lowers ~label:"c88-polok" (parse_source ~filename:"c88-polok.cabol" source)

(* A 56-char hex literal is 28 bytes and lives in a hash-operand
   position (FUNCTION arguments take no literal-vs-SELECT kind check). *)
let t_policy_hex_literal _ =
  let source =
    cardano_program ~contract:"C88-POLHEX" ~ws:ws_working
      ~stmts:(if_wrap ("FUNCTION COUNT-TX-INPUTS-AT-SCRIPT(x\"" ^ h28 ^ "\") = 0")) ()
  in
  assert_lowers ~label:"c88-polhex"
    (parse_source ~filename:"c88-polhex.cabol" source)

(* Two wrong-width SELECTs: located at the right side. *)
let t_two_selects _ =
  let source =
    cardano_program ~contract:"C88-TWOSEL" ~ws:ws_working
      ~select:[ sel_sh_valid; sel_sh_short ]
      ~stmts:(if_wrap "SHV = SHS") ()
  in
  assert_cbl88_refused_at ~label:"c88-twosel" ~needle:"= SHS" ~needle_offset:2
    ~message:
      "cannot compare SELECT SHV (28-byte hash) with SELECT SHS (2 \
       bytes): SELECT SHV (28-byte hash) is 28 bytes, so this check can \
       never match"
    ~hint:hint_hash28 source

(* Datum hash slot is 32 bytes; a 28-byte SELECT there is dead. *)
let t_datumhash_slot _ =
  let bad =
    cardano_program ~contract:"C88-DHBAD" ~ws:ws_working
      ~select:[ sel_dh_valid; sel_sh_valid ]
      ~stmts:(if_wrap "DHV = SHV") ()
  in
  assert_cbl88_refused_at ~label:"c88-dhbad" ~needle:"DHV = SHV"
    ~message:
      "cannot compare SELECT SHV (28-byte hash) with SELECT DHV (32 \
       bytes): SELECT SHV (28-byte hash) is 28 bytes, so this check can \
       never match"
    ~hint:
      "a 28-byte hash is 56 hexadecimal characters, a 56-character \
       x\"...\" hex literal, a hash-typed constant or parameter, or a \
       value read from the ledger"
    bad;
  let ok =
    cardano_program ~contract:"C88-DHOK" ~ws:ws_working
      ~select:[ sel_dh_valid; sel_dh_valid2 ]
      ~stmts:(if_wrap "DHV = DHW") ()
  in
  assert_lowers ~label:"c88-dhok" (parse_source ~filename:"c88-dhok.cabol" ok)

(* Token names: at most 32 bytes. SELECT names are Data, so the
   width gate meets SELECT counterparts (a literal meets CBL-67
   first): a short name and the empty name live, a 33-byte name is a
   located CBL-88 refusal. *)
let t_assetname_bounds _ =
  let an33 = "       SELECT AN33 ASSIGN TO ASSET-NAME \"" ^ String.make 33 't' ^ "\".\n" in
  let ane = "       SELECT ANE ASSIGN TO ASSET-NAME \"\".\n" in
  let base selects stmts contract =
    cardano_program ~contract ~ws:ws_working ~select:selects ~stmts ()
  in
  assert_lowers ~label:"c88-anok"
    (parse_source ~filename:"c88-anok.cabol"
       (base [ sel_an_pool; sel_an_pool2 ] (if_wrap "ANP = ANQ") "C88-ANOK"));
  assert_lowers ~label:"c88-anempty"
    (parse_source ~filename:"c88-anempty.cabol"
       (base [ sel_an_pool; ane ] (if_wrap "ANP = ANE") "C88-ANEMPTY"));
  assert_cbl88_refused_at ~label:"c88-an33" ~needle:"= AN33" ~needle_offset:2
    ~message:
      "cannot compare SELECT ANP (token name, at most 32 bytes) with SELECT \
       AN33 (33 bytes): SELECT ANP (token name, at most 32 bytes) is at \
       most 32 bytes, so this check can never match"
    ~hint:
      "this ledger field is at most 32 bytes; compare a value of at most \
       32 bytes, or a value read from the ledger"
    (base [ sel_an_pool; an33 ]
       (if_wrap "ANP = AN33")
       "C88-AN33")

(* CURRENT-POLICY-ID under MINTING is a 28-byte slot. *)
let t_current_policy_minting _ =
  let bad =
    cardano_program ~contract:"C88-CPMBAD" ~purpose:"MINTING" ~ws:ws_working
      ~stmts:(if_wrap "CURRENT-POLICY-ID = \"abc\"") ()
  in
  assert_cbl88_refused_at ~label:"c88-cpmbad" ~needle:"\"abc\"" ~needle_offset:4
    ~message:
      "cannot compare CURRENT-POLICY-ID (28-byte minting policy) with the \
       \"abc\" literal (3 bytes): CURRENT-POLICY-ID (28-byte minting \
       policy) is 28 bytes, so this check can never match"
    ~hint:hint_hash28 bad;
  let ok =
    cardano_program ~contract:"C88-CPMOK" ~purpose:"MINTING" ~ws:ws_working
      ~stmts:(if_wrap ("CURRENT-POLICY-ID = \"" ^ String.make 28 'm' ^ "\"")) ()
  in
  assert_lowers ~label:"c88-cpmok" (parse_source ~filename:"c88-cpmok.cabol" ok)

(* ASSERT OUTPUT ... AT SCRIPT-HASH with a short SELECT is dead. *)
let t_assert_output_at_script _ =
  let bad =
    cardano_program ~contract:"C88-ASSBAD" ~ws:ws_working
      ~select:[ sel_pid_short ]
      ~stmts:"           ASSERT OUTPUT 0 AT SCRIPT-HASH PIDS.\n           ACCEPT.\n" ()
  in
  assert_cbl88_refused_at ~label:"c88-assbad" ~needle:"SCRIPT-HASH PIDS"
    ~needle_offset:12
    ~message:
      "cannot compare ASSERT OUTPUT 0 AT SCRIPT-HASH PIDS (28-byte hash) \
       with SELECT PIDS (2 bytes): ASSERT OUTPUT 0 AT SCRIPT-HASH PIDS \
       (28-byte hash) is 28 bytes, so this check can never match"
    ~hint:hint_hash28 bad;
  let ok =
    cardano_program ~contract:"C88-ASSOK" ~ws:ws_working
      ~select:[ sel_sh_valid ]
      ~stmts:"           ASSERT OUTPUT 0 AT SCRIPT-HASH SHV.\n           ACCEPT.\n" ()
  in
  assert_lowers ~label:"c88-assok" (parse_source ~filename:"c88-assok.cabol" ok)

(* ASSERT TX-INPUT AT SCRIPT-HASH with a short SELECT is dead. *)
let t_assert_txinput_at_script _ =
  let bad =
    cardano_program ~contract:"C88-ATXBAD" ~ws:ws_working
      ~select:[ sel_sh_short ]
      ~stmts:"           ASSERT TX-INPUT AT SCRIPT-HASH SHS.\n           ACCEPT.\n" ()
  in
  assert_cbl88_refused_at ~label:"c88-atxbad" ~needle:"SCRIPT-HASH SHS"
    ~needle_offset:12
    ~message:
      "cannot compare ASSERT TX-INPUT AT SCRIPT-HASH SHS (28-byte hash) \
       with SELECT SHS (2 bytes): ASSERT TX-INPUT AT SCRIPT-HASH SHS \
       (28-byte hash) is 28 bytes, so this check can never match"
    ~hint:hint_hash28 bad

(* ASSERT CONTINUING OUTPUT clauses: hash id, policy, name. *)
let t_assert_continuing _ =
  let bad_policy =
    cardano_program ~contract:"C88-CONBAD" ~ws:ws_working
      ~select:[ sel_sh_valid ]
      ~stmts:
        "           ASSERT CONTINUING OUTPUT 0 AT SCRIPT-HASH SHV HAS-VALUE \"ab\" \"POOL\" IS 1.\n           ACCEPT.\n" ()
  in
  assert_cbl88_refused_at ~label:"c88-conbad" ~needle:"ASSERT CONTINUING"
    ~message:
      "cannot compare ASSERT CONTINUING OUTPUT 0 HAS-VALUE currency \
       symbol (28-byte policy id) with the \"ab\" literal (2 bytes): \
       ASSERT CONTINUING OUTPUT 0 HAS-VALUE currency symbol (28-byte \
       policy id) is 28 bytes, so this check can never match"
    ~hint:hint_hash28 bad_policy;
  let bad_name =
    cardano_program ~contract:"C88-CONBADN" ~ws:ws_working
      ~select:[ sel_pid_valid ]
      ~stmts:
        ("           ASSERT CONTINUING OUTPUT 0 AT SCRIPT-HASH PIDV HAS-VALUE \""
        ^ String.make 28 'p' ^ "\" \"" ^ String.make 33 'n' ^ "\" IS 1.\n           ACCEPT.\n")
        ()
  in
  assert_cbl88_refused_at ~label:"c88-conbadn" ~needle:"ASSERT CONTINUING"
    ~message:
      ("cannot compare ASSERT CONTINUING OUTPUT 0 HAS-VALUE token name \
        (at most 32 bytes) with the \"" ^ String.make 24 'n' ^ "...\" \
        literal (33 bytes): ASSERT CONTINUING OUTPUT 0 HAS-VALUE token \
        name (at most 32 bytes) is at most 32 bytes, so this check can \
        never match")
    ~hint:
      "this ledger field is at most 32 bytes; compare a value of at most \
       32 bytes, or a value read from the ledger"
    bad_name;
  (* Both empty is the Ada lovelace leg: silent. *)
  let ada =
    cardano_program ~contract:"C88-CONADA" ~ws:ws_working
      ~select:[ sel_sh_valid ]
      ~stmts:
        "           ASSERT CONTINUING OUTPUT 0 AT SCRIPT-HASH SHV HAS-VALUE \"\" \"\" IS 1.\n           ACCEPT.\n" ()
  in
  assert_lowers ~label:"c88-conada" (parse_source ~filename:"c88-conada.cabol" ada)

(* VALIDATE SIGNATURES with a short SELECT is dead. *)
let t_validate_signatures _ =
  let bad =
    cardano_program ~contract:"C88-VSIGBAD" ~ws:ws_working
      ~select:[ sel_sh_short ]
      ~stmts:"           VALIDATE SIGNATURES OF SHS AT LEAST 1.\n           ACCEPT.\n" ()
  in
  assert_cbl88_refused_at ~label:"c88-vsigbad" ~needle:"SIGNATURES OF SHS"
    ~needle_offset:14
    ~message:
      "cannot compare VALIDATE SIGNATURES signer SHS (28-byte payment \
       key hash) with SELECT SHS (2 bytes): VALIDATE SIGNATURES signer \
       SHS (28-byte payment key hash) is 28 bytes, so this check can \
       never match"
    ~hint:hint_hash28 bad;
  let ok =
    cardano_program ~contract:"C88-VSIGOK" ~ws:ws_working
      ~select:[ sel_sh_valid ]
      ~stmts:"           VALIDATE SIGNATURES OF SHV AT LEAST 1.\n           ACCEPT.\n" ()
  in
  assert_lowers ~label:"c88-vsigok" (parse_source ~filename:"c88-vsigok.cabol" ok)

(* COUNT helpers: CALL and FUNCTION spellings. *)
let t_count_at_script _ =
  let bad_call =
    cardano_program ~contract:"C88-CNTBAD" ~ws:ws_working
      ~stmts:
        "           CALL \"count-tx-inputs-at-script\" USING \"ab\" RETURNING WS-N.\n           ACCEPT.\n" ()
  in
  assert_cbl88_refused_at ~label:"c88-cntbad" ~needle:"CALL \"count-tx-inputs-at-script\""
    ~message:
      "cannot compare CALL \"COUNT-TX-INPUTS-AT-SCRIPT\" script hash (28 \
       bytes) with the \"ab\" literal (2 bytes): CALL \
       \"COUNT-TX-INPUTS-AT-SCRIPT\" script hash (28 bytes) is 28 bytes, \
       so this check can never match"
    ~hint:hint_hash28 bad_call;
  let bad_fn =
    cardano_program ~contract:"C88-CNTBADF" ~ws:ws_working
      ~stmts:(if_wrap "FUNCTION COUNT-TX-OUTPUTS-AT-SCRIPT(\"abcdef\") = 1") ()
  in
  assert_cbl88_refused_at ~label:"c88-cntbadf"
    ~needle:"IF FUNCTION COUNT-TX-OUTPUTS-AT-SCRIPT"
    ~message:
      "cannot compare FUNCTION \"COUNT-TX-OUTPUTS-AT-SCRIPT\" script hash \
       (28 bytes) with the \"abcdef\" literal (6 bytes): FUNCTION \
       \"COUNT-TX-OUTPUTS-AT-SCRIPT\" script hash (28 bytes) is 28 \
       bytes, so this check can never match"
    ~hint:hint_hash28 bad_fn;
  let ok =
    cardano_program ~contract:"C88-CNTOK" ~ws:ws_working
      ~select:[ sel_sh_valid ]
      ~stmts:(if_wrap "FUNCTION COUNT-TX-INPUTS-AT-SCRIPT(SHV) = 0") ()
  in
  assert_lowers ~label:"c88-cntok" (parse_source ~filename:"c88-cntok.cabol" ok)

(* Asset builtins: Ada both-empty lives; a short policy is dead. *)
let t_asset_builtins _ =
  let ada =
    cardano_program ~contract:"C88-ADAOK" ~ws:ws_working
      ~stmts:(if_wrap "FUNCTION VALUE-SPENT-OF-ASSET(\"\", \"\") = 0") ()
  in
  assert_lowers ~label:"c88-adaok" (parse_source ~filename:"c88-adaok.cabol" ada);
  let bad =
    cardano_program ~contract:"C88-ABAD" ~ws:ws_working
      ~stmts:(if_wrap "FUNCTION VALUE-SPENT-OF-ASSET(\"ab\", \"POOL\") = 0") ()
  in
  assert_cbl88_refused_at ~label:"c88-abad"
    ~needle:"IF FUNCTION VALUE-SPENT-OF-ASSET"
    ~message:
      "cannot compare FUNCTION \"VALUE-SPENT-OF-ASSET\" currency symbol \
       (28-byte policy id) with the \"ab\" literal (2 bytes): FUNCTION \
       \"VALUE-SPENT-OF-ASSET\" currency symbol (28-byte policy id) is 28 \
       bytes, so this check can never match"
    ~hint:hint_hash28 bad

(* NOT EQUAL refuses (CBL-67 first on the kind mismatch); ordering on a
   same-kind pair stays silent (lexicographic, not dead). *)
let t_notequal_and_ordering _ =
  let neq =
    cardano_program ~contract:"C88-NEQ" ~ws:ws_working ~select:[ sel_sh_valid ]
      ~stmts:(if_wrap "SHV IS NOT EQUAL TO \"ab\"") ()
  in
  assert_cbl67_refused_at ~label:"c88-neq" ~needle:"SHV IS NOT EQUAL"
    ~message:
      ("cannot compare Data item SHV with alphanumeric literal \"ab\"\n"
      ^ "hint: compare a PIC 9 or PIC X item, or use FUNCTION EQ-DATA")
    neq;
  let lt =
    cardano_program ~contract:"C88-LT" ~ws:ws_working
      ~linkage:linkage_txid
      ~stmts:(if_wrap "TXID < \"abcde\"") ()
  in
  assert_lowers ~label:"c88-lt" (parse_source ~filename:"c88-lt.cabol" lt)

(* EVALUATE WHEN and PERFORM UNTIL funnel through the same gate — and
   the same CBL-67 precedence on the kind mismatch. *)
let t_evaluate_and_until _ =
  let eval =
    cardano_program ~contract:"C88-EVAL" ~ws:ws_working ~select:[ sel_sh_valid ]
      ~stmts:
        "           EVALUATE SHV WHEN \"ab\" ACCEPT WHEN OTHER ACCEPT END-EVALUATE.\n" ()
  in
  assert_cbl67_refused_at ~label:"c88-eval" ~needle:"\"ab\"" ~needle_offset:3
    ~message:
      ("cannot compare Data item SHV with alphanumeric literal \"ab\"\n"
      ^ "hint: compare a PIC 9 or PIC X item, or use FUNCTION EQ-DATA")
    eval;
  let until =
    cardano_program ~contract:"C88-UNTIL" ~ws:ws_working ~select:[ sel_sh_valid ]
      ~stmts:"           PERFORM UNTIL SHV = \"ab\" ACCEPT END-PERFORM.\n" ()
  in
  assert_cbl67_refused_at ~label:"c88-until" ~needle:"SHV = \"ab\""
    ~message:
      ("cannot compare Data item SHV with alphanumeric literal \"ab\"\n"
      ^ "hint: compare a PIC 9 or PIC X item, or use FUNCTION EQ-DATA")
    until

(* Midnight is unaffected. *)
let t_midnight_unaffected _ =
  let ws_mid = "       01 SHV PIC X(28).\n" ^ ws_working in
  let source =
    midnight_program ~contract:"C88-MID" ~ws:ws_mid
      ~stmts:(if_wrap "SHV = \"ab\"") ()
  in
  assert_lowers ~label:"c88-mid" (parse_source ~filename:"c88-mid.cabol" source)

(* -O1 refuses identically (checks run in lowering, before optimization). *)
let t_o1_parity _ =
  let source =
    cardano_program ~contract:"C88-OPAR" ~ws:ws_working
      ~linkage:linkage_txid
      ~stmts:(if_wrap "TXID = \"ab\"") ()
  in
  let program = parse_source ~filename:"c88-opar.cabol" source in
  assert_valid ~label:"c88-opar" program;
  (match
     (try
        let _ =
          Transform.transform_program
            ~optimization:(Some Cabol_common.Optimization_level.O1)
            program
      in
        None
      with Cabol_cps.Transform_error.Error err -> Some err)
   with
  | None -> assert_failure "c88-opar: expected CBL-88 refusal at -O1"
  | Some (Cabol_cps.Transform_error.StringRule (_, code, _)) ->
      assert_equal ~msg:"c88-opar: -O1 code" "CBL-88" code
  | Some err ->
      assert_failure
        ("c88-opar: expected CBL-88 at -O1, got: "
        ^ Cabol_cps.Transform_error.to_string err))

(* ---- CLI twins (text-compile path, default and -O1) ---- *)

let cabol_exe = Sys.getenv_opt "CABOL_REVIEW_CLI"

let run_cli source args =
  match cabol_exe with
  | None ->
      skip_if true "CABOL_REVIEW_CLI not set";
      assert_failure "unreachable: skip_if raises"
  | Some exe ->
      let path = Filename.temp_file "cabol-c88-" ".cabol" in
      let out = path ^ ".uplc" in
      Out_channel.with_open_bin path (fun oc -> output_string oc source);
      Fun.protect
        ~finally:(fun () ->
          List.iter
            (fun p -> try Sys.remove p with Sys_error _ -> ())
            [ path; out ])
        (fun () ->
          let argv =
            Array.of_list
              ([ exe; "compile"; path; "-o"; out ] @ args)
          in
          let stdout_ch, stdin_ch, stderr_ch =
            Unix.open_process_args_full exe argv (Unix.environment ())
          in
          close_out stdin_ch;
          let buf = Buffer.create 1024 in
          let drain ch =
            (try
               while true do
                 Buffer.add_channel buf ch 1
               done
             with End_of_file -> ())
          in
          drain stdout_ch;
          drain stderr_ch;
          let rc =
            match Unix.close_process_full (stdout_ch, stdin_ch, stderr_ch) with
            | Unix.WEXITED n -> n
            | _ -> 256
          in
          let output = Buffer.contents buf in
          (rc, output, Sys.file_exists out))

let line_of_needle source needle =
  let idx = index_after source 0 needle in
  fst (line_col_of source idx)

(* Negative twin refuses on the CLI with file:line:col + CBL-88. *)
let t_cli_negative _ =
  let source =
    cardano_program ~contract:"C88-CLINEG" ~ws:ws_working
      ~linkage:linkage_txid
      ~stmts:(if_wrap "TXID = \"ab\"") ()
  in
  let expected_line = line_of_needle source "TXID = \"ab\"" in
  List.iter
    (fun args ->
      let rc, output, uplc_exists = run_cli source args in
      let tag = String.concat " " args in
      assert_bool ("c88-clineg@" ^ tag ^ ": CLI must refuse") (rc <> 0);
      assert_bool
        ("c88-clineg@" ^ tag ^ ": CBL-88 in " ^ output)
        (let re = Str.regexp_string "[CBL-88]" in
         try ignore (Str.search_forward re output 0); true
         with Not_found -> false);
      assert_bool
        ("c88-clineg@" ^ tag ^ ": line " ^ string_of_int expected_line ^ " in "
       ^ output)
        (let re = Str.regexp_string (":" ^ string_of_int expected_line ^ ":") in
         try ignore (Str.search_forward re output 0); true
         with Not_found -> false);
      assert_bool ("c88-clineg@" ^ tag ^ ": no UPLC written") (not uplc_exists))
    [ []; [ "-O"; "1" ] ]

(* Positive twin compiles on the CLI with identical default/-O1 behavior. *)
let t_cli_positive _ =
  let source =
    cardano_program ~contract:"C88-CLIPOS" ~ws:ws_working
      ~linkage:linkage_txid
      ~stmts:(if_wrap ("TXID = \"" ^ String.make 32 'z' ^ "\"")) ()
  in
  List.iter
    (fun args ->
      let rc, output, uplc_exists = run_cli source args in
      let tag = String.concat " " args in
      assert_equal ~msg:("c88-clipos@" ^ tag ^ ": CLI must accept, got: " ^ output)
        0 rc;
      assert_bool ("c88-clipos@" ^ tag ^ ": UPLC written") uplc_exists)
    [ []; [ "-O"; "1" ] ]

let () =
  run_test_tt_main
    ("reg-cbl88-txid-width"
    >::: [
           "own-ref-vs-literal-is-cbl67" >:: t_own_ref_vs_literal_is_cbl67;
           "own-ref-vs-utxo-name" >:: t_own_ref_vs_utxo_name;
           "utxo-vs-utxo" >:: t_utxo_vs_utxo;
           "utxo-bind-short-hash" >:: t_utxo_bind_short_hash;
           "utxo-bind-malformed-not-c88" >:: t_utxo_bind_malformed_not_c88;
           "txid-linkage-valid" >:: t_txid_linkage_valid;
           "txid-linkage-short-literal" >:: t_txid_linkage_short_literal;
           "txid-linkage-28key" >:: t_txid_linkage_28key;
           "txid-linkage-short-select" >:: t_txid_linkage_short_select;
           "txid-append-concat" >:: t_txid_append_concat;
           "txid-cons-valid" >:: t_txid_cons_valid;
           "digest-widths" >:: t_digest_widths;
           "signatories-group" >:: t_signatories_group;
           "inspect-for-utxo" >:: t_inspect_for_utxo;
           "inspect-for-hash-select" >:: t_inspect_for_hash_select;
           "inspect-for-any-asset" >:: t_inspect_for_any_asset;
           "txid-ws-unknown" >:: t_txid_ws_unknown;
           "own-ref-vs-data" >:: t_own_ref_vs_data;
           "policy-select-short-literal" >:: t_policy_select_short_literal;
           "policy-select-valid" >:: t_policy_select_valid;
           "policy-hex-literal" >:: t_policy_hex_literal;
           "two-selects" >:: t_two_selects;
           "datumhash-slot" >:: t_datumhash_slot;
           "assetname-bounds" >:: t_assetname_bounds;
           "current-policy-minting" >:: t_current_policy_minting;
           "assert-output-at-script" >:: t_assert_output_at_script;
           "assert-txinput-at-script" >:: t_assert_txinput_at_script;
           "assert-continuing" >:: t_assert_continuing;
           "validate-signatures" >:: t_validate_signatures;
           "count-at-script" >:: t_count_at_script;
           "asset-builtins" >:: t_asset_builtins;
           "notequal-and-ordering" >:: t_notequal_and_ordering;
           "evaluate-and-until" >:: t_evaluate_and_until;
           "midnight-unaffected" >:: t_midnight_unaffected;
           "o1-parity" >:: t_o1_parity;
           "cli-negative" >:: t_cli_negative;
           "cli-positive" >:: t_cli_positive;
         ])
