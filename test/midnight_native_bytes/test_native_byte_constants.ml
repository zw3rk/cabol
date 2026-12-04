(** Native byte-constant lane: general binary/non-ASCII literals must
    preserve actual bytes through parser/lowerer/native IR.

    Authentic source lowering only (parser → [Midnight_ir.lower_program] →
    [Exec_ir_emit.render]). No synthesized dictionaries or hand-built
    output expectations: every expected hex below is the independently
    computed byte encoding of the CABOL source literal (see the byte
    table in each test), asserted against the actual [VBytes] hex in
    the emitted exec-IR wire constants ([circuits[].wires[].constant])
    and ledger cell initials ([cells[].initial]).

    Background: [Midnight_ir.compact_string_escaped] renders control and
    non-ASCII bytes as [\xHH] inside [pad(N, "...")] wire constants, and
    [Exec_ir_emit.parse_pad] used to drop the backslash and keep the
    literal characters [xHH], producing wrong bytes and spurious
    constant-pad-overflow. The emitter now decodes exactly the escapes
    the escaper emits ([\\], an escaped double quote, [\xHH]) and fails closed on anything
    else.

    Provenance: inline authentic CABOL sources in the committed
    WORKING-STORAGE / LEDGER-STORAGE shape (cf.
    [test/golden/midnight/pure_hash_commitment/pure_hash_commitment.cabol]).
    The PERSISTENT-HASH moves only reference the constants so their
    wires are emitted; the asserted values are the constant wires
    themselves, not hash outputs. *)

open OUnit2

let assoc_list = function
  | `Assoc fields -> fields
  | _ -> []

let field name json = List.assoc_opt name (assoc_list json)

let string_field name json =
  match field name json with
  | Some (`String value) -> Some value
  | _ -> None

let list_field name json =
  match field name json with
  | Some (`List values) -> values
  | _ -> []

let find_row ~what ~key ~value rows =
  match
    List.find_opt
      (fun row -> string_field key row = Some value)
      rows
  with
  | Some row -> row
  | None -> assert_failure ("missing " ^ what ^ " " ^ value)

let lower_source ~filename source =
  match Cabol_parser.Parse.parse_string ~filename source with
  | Error error -> assert_failure (Cabol_parser.Parse.format_error error)
  | Ok program -> Cabol_midnight.Midnight_ir.lower_program program

let lower_clean_source ~filename source =
  let ir = lower_source ~filename source in
  assert_equal ~msg:"authentic source lowers without diagnostics" []
    ir.Cabol_midnight.Midnight_ir.diagnostics;
  ir

let exec_json ir =
  Yojson.Safe.from_string (Cabol_midnight.Exec_ir_emit.render ir)

let exec_circuits ir = list_field "circuits" (exec_json ir)

let exec_cells ir = list_field "cells" (exec_json ir)

(* One contract carrying every positive-case constant. Widths are exact
   for OCTET-VECTOR (lowering requires exact there) and short for the
   PIC X padding case (short is admitted there and pads right). *)
let byte_constants_source =
  "IDENTIFICATION DIVISION.\nCONTRACT-ID. NATIVE-BYTE-CONSTANTS.\n"
  ^ "ENVIRONMENT DIVISION.\nCONFIGURATION SECTION.\n"
  ^ "       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.\nDATA DIVISION.\n"
  ^ "WORKING-STORAGE SECTION.\n"
  ^ "01  BIN-CONST     OCTET-VECTOR LENGTH 8 VALUE x\"00FF41C3A9ED7F22\".\n"
  ^ "01  PAD-CONST     PIC X(8) VALUE \"AB\".\n"
  ^ "01  QUOTE-CONST   OCTET-VECTOR LENGTH 5 VALUE \"a\\\"b\\\\c\".\n"
  ^ "01  UTF-CONST     OCTET-VECTOR LENGTH 4 VALUE \"éAB\".\n"
  ^ "01  CTRL-CONST    OCTET-VECTOR LENGTH 5 VALUE \"A\\nB\\tC\".\n"
  ^ "01  SINK-ONE      OCTET-VECTOR LENGTH 32.\n"
  ^ "01  SINK-TWO      OCTET-VECTOR LENGTH 32.\n"
  ^ "01  SINK-THREE    OCTET-VECTOR LENGTH 32.\n"
  ^ "LEDGER-STORAGE SECTION.\n"
  ^ "01  LEDGER-BIN    OCTET-VECTOR LENGTH 4 VALUE x\"00FF0041\".\n"
  ^ "PROCEDURE DIVISION.\n"
  ^ "ENTRY-POINT RUN-HASHES.\n"
  ^ "    MOVE FUNCTION PERSISTENT-HASH(BIN-CONST, PAD-CONST)\n"
  ^ "        TO SINK-ONE.\n"
  ^ "    MOVE FUNCTION PERSISTENT-HASH(QUOTE-CONST, UTF-CONST)\n"
  ^ "        TO SINK-TWO.\n"
  ^ "    MOVE FUNCTION PERSISTENT-HASH(CTRL-CONST, BIN-CONST)\n"
  ^ "        TO SINK-THREE.\n"
  ^ "    GOBACK RETURNING SINK-THREE.\n"
  ^ "END CONTRACT NATIVE-BYTE-CONSTANTS.\n"

let circuit_wires ir ~circuit =
  let row =
    find_row ~what:"exec circuit" ~key:"compactName" ~value:circuit
      (exec_circuits ir)
  in
  list_field "wires" row

(* Assert the actual VBytes hex of one constant wire: exact expected
   bytes, exact declared width ([Bytes<N>]), and zero right padding
   (hex length is exactly [2 * width]). Rendered strings are never
   consulted: [constant] is the resolved value JSON. *)
let assert_constant_hex ~what ~width ~expected wires name =
  let wire = find_row ~what:"constant wire" ~key:"name" ~value:name wires in
  assert_equal ~msg:(what ^ ": wire type carries exact width")
    (Some (Printf.sprintf "Bytes<%d>" width))
    (string_field "type" wire);
  let constant =
    match field "constant" wire with
    | Some (`Assoc _ as constant) -> constant
    | _ -> assert_failure (what ^ ": wire " ^ name ^ " has no constant value")
  in
  assert_equal ~msg:(what ^ ": constant kind") (Some "bytes")
    (string_field "kind" constant);
  let hex =
    match string_field "hex" constant with
    | Some hex -> hex
    | None -> assert_failure (what ^ ": constant has no hex")
  in
  assert_equal ~msg:(what ^ ": exact bytes") expected hex;
  assert_equal ~msg:(what ^ ": zero right padding to full width")
    (width * 2) (String.length hex)

(* x"00FF41C3A9ED7F22": NUL, 0xFF, 'A', U+00E9 in UTF-8 (C3 A9),
   0xED, 0x7F, '"' — 8 bytes exact. The old decoder kept the [xHH]
   text (4 chars per byte) and either produced wrong bytes or a
   spurious constant-pad-overflow. *)
let test_hex_literal_bytes_exact _ =
  let ir =
    lower_clean_source ~filename:"native-byte-constants.cabol"
      byte_constants_source
  in
  let wires = circuit_wires ir ~circuit:"run_hashes" in
  assert_constant_hex ~what:"hex literal" ~width:8
    ~expected:"00ff41c3a9ed7f22" wires "bin_const"

(* PIC X(8) VALUE "AB": 2 content bytes plus 6 zero pad bytes. *)
let test_short_literal_pads_right _ =
  let ir =
    lower_clean_source ~filename:"native-byte-constants.cabol"
      byte_constants_source
  in
  let wires = circuit_wires ir ~circuit:"run_hashes" in
  assert_constant_hex ~what:"short literal" ~width:8
    ~expected:"4142000000000000" wires "pad_const"

(* "a\"b\\c": 61 22 62 5c 63 — quote and backslash survive the
   Compact escape round trip as single bytes. *)
let test_quote_backslash_roundtrip _ =
  let ir =
    lower_clean_source ~filename:"native-byte-constants.cabol"
      byte_constants_source
  in
  let wires = circuit_wires ir ~circuit:"run_hashes" in
  assert_constant_hex ~what:"quote/backslash" ~width:5
    ~expected:"6122625c63" wires "quote_const"

(* "éAB": U+00E9 is bytes C3 A9 in the UTF-8 source, so 4 bytes. *)
let test_utf8_multibyte_preserved _ =
  let ir =
    lower_clean_source ~filename:"native-byte-constants.cabol"
      byte_constants_source
  in
  let wires = circuit_wires ir ~circuit:"run_hashes" in
  assert_constant_hex ~what:"utf8" ~width:4 ~expected:"c3a94142" wires
    "utf_const"

(* "A\nB\tC" (CABOL backslash escapes): 41 0a 42 09 43 — controls
   are real bytes, not the letters [n]/[t]. *)
let test_control_escapes_are_bytes _ =
  let ir =
    lower_clean_source ~filename:"native-byte-constants.cabol"
      byte_constants_source
  in
  let wires = circuit_wires ir ~circuit:"run_hashes" in
  assert_constant_hex ~what:"controls" ~width:5 ~expected:"410a420943"
    wires "ctrl_const"

(* Ledger binary initial with a NUL byte exercises the raw-operand
   [resolve_initial] path (unchanged regression control): cells carry
   the exact bytes, zero-padded only when short. *)
let test_ledger_binary_initial _ =
  let ir =
    lower_clean_source ~filename:"native-byte-constants.cabol"
      byte_constants_source
  in
  let cell =
    find_row ~what:"ledger cell" ~key:"compactName" ~value:"ledger_bin"
      (exec_cells ir)
  in
  let initial =
    match field "initial" cell with
    | Some (`Assoc _ as initial) -> initial
    | _ -> assert_failure "ledger_bin cell has no initial value"
  in
  assert_equal ~msg:"ledger initial kind" (Some "bytes")
    (string_field "kind" initial);
  assert_equal ~msg:"ledger initial exact bytes" (Some "00ff0041")
    (string_field "hex" initial)

(* Overlong literals never truncate: lowering refuses with
   MIDNIGHT-SIZE-001 before any exec constant is resolved. *)
let overlong_source =
  "IDENTIFICATION DIVISION.\nCONTRACT-ID. NATIVE-BYTES-OVERLONG.\n"
  ^ "ENVIRONMENT DIVISION.\nCONFIGURATION SECTION.\n"
  ^ "       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.\nDATA DIVISION.\n"
  ^ "WORKING-STORAGE SECTION.\n"
  ^ "01  OVER-CONST    OCTET-VECTOR LENGTH 4 VALUE \"ABCDE\".\n"
  ^ "01  SINK          OCTET-VECTOR LENGTH 32.\n"
  ^ "PROCEDURE DIVISION.\n"
  ^ "ENTRY-POINT RUN.\n"
  ^ "    MOVE FUNCTION PERSISTENT-HASH(OVER-CONST, OVER-CONST)\n"
  ^ "        TO SINK.\n"
  ^ "    GOBACK RETURNING SINK.\n"
  ^ "END CONTRACT NATIVE-BYTES-OVERLONG.\n"

let contains_substring needle haystack =
  let needle_len = String.length needle in
  let haystack_len = String.length haystack in
  let rec loop index =
    if index + needle_len > haystack_len then false
    else if String.sub haystack index needle_len = needle then true
    else loop (index + 1)
  in
  loop 0

let test_overlong_literal_refused _ =
  let ir =
    lower_source ~filename:"native-bytes-overlong.cabol" overlong_source
  in
  let messages =
    List.map
      (fun (diagnostic : Cabol_midnight.Midnight_ir.diagnostic) ->
        diagnostic.Cabol_midnight.Midnight_ir.code
        ^ ": "
        ^ diagnostic.Cabol_midnight.Midnight_ir.message)
      ir.Cabol_midnight.Midnight_ir.diagnostics
  in
  assert_bool
    ("expected MIDNIGHT-SIZE-001 refusal, got: " ^ String.concat " | " messages)
    (List.exists
       (fun message ->
         contains_substring "MIDNIGHT-SIZE-001" message
         && contains_substring "does not silently truncate" message)
       messages)

(* ---- Official native-ZKIR IrSource seam (Direct_zkir_emit) ----
   Same authentic source; the working-constant wires carry pad(N, "...")
   constantValue strings built by Compact_gen.compact_value_for_decl, and
   initialize_constant_wire must resolve them to the exact bytes as
   load_imm immediates (uppercase hex in this layer). *)
let official_rows ir =
  let json =
    Yojson.Safe.from_string
      (Cabol_midnight.Direct_zkir_emit.render_official_text ir)
  in
  list_field "circuits" json

let official_blockers row =
  List.filter_map
    (function `String value -> Some value | _ -> None)
    (list_field "officialIrSourceJsonCandidateBlockers" row)

(* Wire-constant codec family: absence pins the parse_pad_literal decode.
   Overall readiness is NOT asserted here (pure-circuit/transcript
   blockers are out of scope for this lane). *)
let wire_constant_codec_blockers =
  [
    "official-irsource-constant-literal-unsupported";
    "official-irsource-constant-json-unsupported";
    "official-irsource-constant-missing";
    "official-irsource-constant-type-unsupported";
    "official-irsource-constant-overwide";
    "official-irsource-constant-width-mismatch";
    "official-irsource-constant-escape-malformed";
    "official-irsource-constant-escape-truncated";
    "official-irsource-constant-escape-nonhex";
    "official-irsource-pad-literal-malformed";
    "official-irsource-pad-width-malformed";
    "official-irsource-pad-width-mismatch";
  ]

let load_imm_values candidate =
  List.filter_map
    (fun instruction ->
      match (string_field "op" instruction, string_field "imm" instruction) with
      | Some "load_imm", Some imm -> Some imm
      | _ -> None)
    (list_field "instructions" candidate)

let test_official_constant_bytes_exact _ =
  let ir =
    lower_clean_source ~filename:"native-byte-constants.cabol"
      byte_constants_source
  in
  let row =
    find_row ~what:"official circuit" ~key:"compactName"
      ~value:"run_hashes" (official_rows ir)
  in
  let blockers = official_blockers row in
  List.iter
    (fun code ->
      assert_bool
        ("unexpected official wire-constant codec blocker: " ^ code)
        (not (List.mem code blockers)))
    wire_constant_codec_blockers;
  let candidate =
    match field "officialIrSourceJsonCandidate" row with
    | Some (`Assoc _ as candidate) -> candidate
    | _ -> assert_failure "run_hashes lacks an official IR candidate"
  in
  let imms = load_imm_values candidate in
  assert_bool "official candidate carries load_imm instructions"
    (imms <> []);
  List.iter
    (fun expected ->
      assert_bool
        ("official load_imm missing exact constant bytes: " ^ expected)
        (List.mem expected imms))
    [
      "00FF41C3A9ED7F22";
      "4142000000000000";
      "6122625C63";
      "C3A94142";
      "410A420943";
    ]

(* ---- Compact reference seam (Compact_gen) ----
   Hand-computed single-escaped pad lines (escaper rule: bytes <32 or
   >126 -> \xHH lowercase; backslash/quote escaped; else verbatim).
   These pin the literal_to_compact paths as regression controls; the
   rhs_for_target branch test below is the discriminating one. *)
let compact_text ir = Cabol_midnight.Compact_gen.render ir

let test_compact_constructor_single_escaped _ =
  let ir =
    lower_clean_source ~filename:"native-byte-constants.cabol"
      byte_constants_source
  in
  let compact = compact_text ir in
  assert_bool "ledger constructor keeps single-escaped binary pad"
    (contains_substring {|ledger_bin = pad(4, "\x00\xff\x00A");|} compact)

let test_compact_local_constants_single_escaped _ =
  let ir =
    lower_clean_source ~filename:"native-byte-constants.cabol"
      byte_constants_source
  in
  let compact = compact_text ir in
  List.iter
    (fun expected ->
      assert_bool
        ("compact local constant not single-escaped: " ^ expected)
        (contains_substring expected compact))
    [
      {|const bin_const: Bytes<8> = pad(8, "\x00\xffA\xc3\xa9\xed\x7f\"");|};
      {|const pad_const: Bytes<8> = pad(8, "AB");|};
      {|const quote_const: Bytes<5> = pad(5, "a\"b\\c");|};
      {|const utf_const: Bytes<4> = pad(4, "\xc3\xa9AB");|};
      {|const ctrl_const: Bytes<5> = pad(5, "A\x0aB\x09C");|};
    ]

(* The rhs_for_target quoted branch must splice the already-escaped
   literal as-is instead of double-encoding it. Inputs are pipeline
   artifacts, not hand-built fixtures: the target is the real
   SINK-ONE declaration from authentic lowering, and the source
   literal is BIN-CONST's own OpLiteral value rendered by the
   production literal_to_compact (the same renderer the pipeline uses
   for such sources). Expected output is hand-computed from the byte
   table, never copied from encoder output: pre-fix code produces
   pad(8, "\\x00\\xff...") here. *)
let test_rhs_for_target_no_double_encode _ =
  let ir =
    lower_clean_source ~filename:"native-byte-constants.cabol"
      byte_constants_source
  in
  let find_decl name =
    match
      List.find_opt
        (fun (decl : Cabol_midnight.Midnight_ir.declaration) ->
          String.equal decl.Cabol_midnight.Midnight_ir.compact_name name)
        ir.Cabol_midnight.Midnight_ir.declarations
    with
    | Some decl -> decl
    | None -> assert_failure ("authentic IR lacks declaration " ^ name)
  in
  let target_decl = find_decl "sink_one" in
  let target =
    Cabol_midnight.Midnight_ir.expression
      target_decl.Cabol_midnight.Midnight_ir.source_name
      target_decl.Cabol_midnight.Midnight_ir.compact_name
  in
  let bin_decl = find_decl "bin_const" in
  let literal =
    match bin_decl.Cabol_midnight.Midnight_ir.value with
    | Some (Cabol_common.Ast.OpLiteral literal) -> literal
    | _ -> assert_failure "bin_const carries no OpLiteral value"
  in
  let source =
    Cabol_midnight.Midnight_ir.expression "BIN-CONST"
      (Cabol_midnight.Midnight_ir.literal_to_compact literal)
  in
  assert_equal
    ~msg:"rhs_for_target must not double-encode the escaped literal"
    {|pad(32, "\x00\xffA\xc3\xa9\xed\x7f\"")|}
    (Cabol_midnight.Compact_gen.rhs_for_target ir target source)

(* For this fixture's known bytes the trigram backslash-backslash-x
   cannot legitimately occur (the only raw backslash byte sits in
   quote_const, followed by 'c'), so its absence across the whole
   rendered contract guards the seam against double-encoding through
   any render path. *)
let test_compact_no_double_escape_trigram _ =
  let ir =
    lower_clean_source ~filename:"native-byte-constants.cabol"
      byte_constants_source
  in
  assert_bool "rendered compact must not contain a double-escaped \\\\x trigram"
    (not (contains_substring {|\\x|} (compact_text ir)))

(* ---- Malformed wire-constant regressions (Exec_ir_emit seam) ----
   Real wire program from authentic lowering, one Bytes pad constant
   replaced, projected through the EXPORTED
   to_yojson_from_wire_program seam. Each must fail closed as an
   unavailable circuit with a located structured reason — never wrong
   bytes, never a Failure exception, never a width-sized allocation.
   No source-text matching: the IR is the authentic lowered fixture,
   the mutation is on the wire JSON. *)

let is_bytes_pad_wire wire =
  match (string_field "type" wire, field "constantValue" wire) with
  | Some typ, Some (`String constant) ->
      let constant = String.trim constant in
      String.length typ >= 7
      && String.sub typ 0 6 = "Bytes<"
      && String.length constant >= 4
      && String.sub constant 0 4 = "pad("
  | _ -> false

let replace_field name value = function
  | `Assoc fields -> `Assoc ((name, value) :: List.remove_assoc name fields)
  | json -> json

(* Replace the first Bytes pad constantValue; returns the mutated wire
   id with the program so the refusal detail can be checked for that
   location. *)
let mutate_first_bytes_pad_wire replacement wire_program =
  let changed = ref None in
  let mutate_wire wire =
    if !changed <> None || not (is_bytes_pad_wire wire) then wire
    else
      let wire_id =
        match string_field "wireId" wire with
        | Some id -> id
        | None -> assert_failure "bytes pad wire has no wireId"
      in
      changed := Some wire_id;
      replace_field "constantValue" (`String replacement) wire
  in
  let mutate_circuit = function
    | `Assoc _ as circuit -> (
        match field "wireTable" circuit with
        | Some (`List wires) ->
            replace_field "wireTable"
              (`List (List.map mutate_wire wires))
              circuit
        | _ -> circuit)
    | json -> json
  in
  let mutated =
    match field "circuits" wire_program with
    | Some (`List circuits) ->
        replace_field "circuits"
          (`List (List.map mutate_circuit circuits))
          wire_program
    | _ -> assert_failure "wire program has no circuits"
  in
  match !changed with
  | Some wire_id -> (wire_id, mutated)
  | None -> assert_failure "fixture exposed no Bytes pad wire constant"

(* Same, but also retype the wire (used for the exact reported shape:
   declared Bytes<4> carrying pad(8, ...)). *)
let mutate_first_bytes_wire_to ~typ replacement wire_program =
  let changed = ref None in
  let mutate_wire wire =
    if !changed <> None || not (is_bytes_pad_wire wire) then wire
    else
      let wire_id =
        match string_field "wireId" wire with
        | Some id -> id
        | None -> assert_failure "bytes pad wire has no wireId"
      in
      changed := Some wire_id;
      wire
      |> replace_field "type" (`String typ)
      |> replace_field "constantValue" (`String replacement)
  in
  let mutate_circuit = function
    | `Assoc _ as circuit -> (
        match field "wireTable" circuit with
        | Some (`List wires) ->
            replace_field "wireTable"
              (`List (List.map mutate_wire wires))
              circuit
        | _ -> circuit)
    | json -> json
  in
  let mutated =
    match field "circuits" wire_program with
    | Some (`List circuits) ->
        replace_field "circuits"
          (`List (List.map mutate_circuit circuits))
          wire_program
    | _ -> assert_failure "wire program has no circuits"
  in
  match !changed with
  | Some wire_id -> (wire_id, mutated)
  | None -> assert_failure "fixture exposed no Bytes pad wire constant"

let assert_wire_constant_refused ~what ~wire_id ~expected_reasons exec =
  assert_equal ~msg:(what ^ ": exec status is partial") (Some "partial")
    (string_field "status" exec);
  let circuits = list_field "circuits" exec in
  assert_bool (what ^ ": exec carries a circuit") (circuits <> []);
  let circuit = List.hd circuits in
  assert_equal ~msg:(what ^ ": circuit is unavailable") (Some "unavailable")
    (string_field "status" circuit);
  let unavailable =
    match field "unavailable" circuit with
    | Some (`Assoc _ as unavailable) -> unavailable
    | _ -> assert_failure (what ^ ": circuit has no unavailable payload")
  in
  let reason =
    match string_field "reason" unavailable with
    | Some reason -> reason
    | None -> assert_failure (what ^ ": unavailable has no reason")
  in
  assert_bool
    (what ^ ": unexpected reason " ^ reason ^ ", expected one of "
    ^ String.concat "/" expected_reasons)
    (List.mem reason expected_reasons);
  let detail =
    match string_field "detail" unavailable with
    | Some detail -> detail
    | None -> assert_failure (what ^ ": unavailable has no detail")
  in
  assert_bool
    (what ^ ": refusal detail is not located at wire " ^ wire_id ^ ": "
    ^ detail)
    (contains_substring wire_id detail);
  let notes = list_field "notes" exec in
  assert_bool
    (what ^ ": top-level notes omit structured refusal " ^ reason)
    (List.exists
       (fun note -> string_field "code" note = Some reason)
       notes)

let exec_from_mutated_wire_program mutated ir =
  Cabol_midnight.Exec_ir_emit.to_yojson_from_wire_program mutated ir

(* Reported shape: declared Bytes<4> carrying pad(8, "A") must not
   resolve to 8 bytes; the pad width must equal the declared width. *)
let test_wire_typ_pad_mismatch_exact _ =
  let ir =
    lower_clean_source ~filename:"native-byte-constants.cabol"
      byte_constants_source
  in
  let wire_program =
    Cabol_midnight.Direct_zkir_wire_program.to_yojson ir
  in
  let wire_id, mutated =
    mutate_first_bytes_wire_to ~typ:"Bytes<4>" {|pad(8, "A")|} wire_program
  in
  let exec = exec_from_mutated_wire_program mutated ir in
  assert_wire_constant_refused ~what:"typ/pad mismatch"
    ~wire_id
    ~expected_reasons:[ "constant-pad-width-mismatch" ]
    exec

(* Same declared type, shorter pad width: still a mismatch, still
   refused before any allocation. *)
let test_wire_pad_shorter_than_typ _ =
  let ir =
    lower_clean_source ~filename:"native-byte-constants.cabol"
      byte_constants_source
  in
  let wire_program =
    Cabol_midnight.Direct_zkir_wire_program.to_yojson ir
  in
  let wire_id, mutated =
    mutate_first_bytes_pad_wire {|pad(4, "AB")|} wire_program
  in
  let exec = exec_from_mutated_wire_program mutated ir in
  assert_wire_constant_refused ~what:"short pad mismatch"
    ~wire_id
    ~expected_reasons:[ "constant-pad-width-mismatch" ]
    exec

(* Oversized decimal beyond int range: checked conversion must refuse
   with a structured code, never raise Failure. *)
let test_wire_pad_overflow_decimal _ =
  let ir =
    lower_clean_source ~filename:"native-byte-constants.cabol"
      byte_constants_source
  in
  let wire_program =
    Cabol_midnight.Direct_zkir_wire_program.to_yojson ir
  in
  let wire_id, mutated =
    mutate_first_bytes_pad_wire {|pad(9999999999999999999999, "A")|}
      wire_program
  in
  let exec = exec_from_mutated_wire_program mutated ir in
  assert_wire_constant_refused ~what:"overflow pad width"
    ~wire_id
    ~expected_reasons:[ "constant-pad-width-malformed" ]
    exec

let test_wire_pad_negative _ =
  let ir =
    lower_clean_source ~filename:"native-byte-constants.cabol"
      byte_constants_source
  in
  let wire_program =
    Cabol_midnight.Direct_zkir_wire_program.to_yojson ir
  in
  let wire_id, mutated =
    mutate_first_bytes_pad_wire {|pad(-1, "A")|} wire_program
  in
  let exec = exec_from_mutated_wire_program mutated ir in
  assert_wire_constant_refused ~what:"negative pad width"
    ~wire_id
    ~expected_reasons:[ "constant-pad-width-malformed" ]
    exec

(* A width beyond the hex string representation limit must refuse
   before any width-sized allocation. *)
let test_wire_pad_unreasonably_large _ =
  let ir =
    lower_clean_source ~filename:"native-byte-constants.cabol"
      byte_constants_source
  in
  let wire_program =
    Cabol_midnight.Direct_zkir_wire_program.to_yojson ir
  in
  let wire_id, mutated =
    mutate_first_bytes_pad_wire
      (Printf.sprintf "pad(%d, \"A\")" (Sys.max_string_length / 2 + 1)) wire_program
  in
  let exec = exec_from_mutated_wire_program mutated ir in
  assert_wire_constant_refused ~what:"oversized pad width"
    ~wire_id
    ~expected_reasons:[ "constant-pad-width-too-large" ]
    exec

let test_wire_pad_beyond_uplc_heuristic _ =
  let ir = lower_clean_source ~filename:"native-byte-constants.cabol"
      byte_constants_source in
  let wire_program = Cabol_midnight.Direct_zkir_wire_program.to_yojson ir in
  let wire_id, mutated =
    mutate_first_bytes_wire_to ~typ:"Bytes<1025>" {|pad(1025, "A")|} wire_program in
  let exec = exec_from_mutated_wire_program mutated ir in
  let wires = list_field "wires" (List.hd (list_field "circuits" exec)) in
  let wire = find_row ~what:"wide constant" ~key:"id" ~value:wire_id wires in
  let constant = Option.get (field "constant" wire) in
  assert_equal ~msg:"Midnight preserves widths beyond the UPLC heuristic"
    (Some ("41" ^ String.make (1024 * 2) '0')) (string_field "hex" constant)

let () =
  run_test_tt_main
    ("native byte constants" >:::
     [
       "hex literal bytes exact" >:: test_hex_literal_bytes_exact;
       "short literal pads right" >:: test_short_literal_pads_right;
       "quote backslash roundtrip" >:: test_quote_backslash_roundtrip;
       "utf8 multibyte preserved" >:: test_utf8_multibyte_preserved;
       "control escapes are bytes" >:: test_control_escapes_are_bytes;
       "ledger binary initial" >:: test_ledger_binary_initial;
       "overlong literal refused" >:: test_overlong_literal_refused;
       "official constant bytes exact" >:: test_official_constant_bytes_exact;
       "compact constructor single escaped"
       >:: test_compact_constructor_single_escaped;
       "compact local constants single escaped"
       >:: test_compact_local_constants_single_escaped;
       "rhs for target no double encode"
       >:: test_rhs_for_target_no_double_encode;
       "compact no double escape trigram"
       >:: test_compact_no_double_escape_trigram;
       "wire typ/pad mismatch exact" >:: test_wire_typ_pad_mismatch_exact;
       "wire pad shorter than typ" >:: test_wire_pad_shorter_than_typ;
       "wire pad overflow decimal" >:: test_wire_pad_overflow_decimal;
       "wire pad negative" >:: test_wire_pad_negative;
       "wire pad unreasonably large" >:: test_wire_pad_unreasonably_large;
       "wire pad beyond UPLC heuristic" >:: test_wire_pad_beyond_uplc_heuristic;
     ])
