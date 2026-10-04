%{
(** Parser for CABOL language using Menhir *)
open Cabol_common.Ast

(** Helper to create a located node *)
let mk_node node startpos endpos =
  let loc = {
    filename = startpos.Lexing.pos_fname;
    line_start = startpos.Lexing.pos_lnum;
    line_end = endpos.Lexing.pos_lnum;
    col_start = startpos.Lexing.pos_cnum - startpos.Lexing.pos_bol;
    col_end = endpos.Lexing.pos_cnum - endpos.Lexing.pos_bol;
  } in
  { node; loc }

(** Helper for optional values *)
let opt_value = function
  | Some v -> v
  | None -> []

(** M8: grammar-action failures are located typed errors. Actions used to
    call [failwith]; [Parse] could then only surface the raw message at
    the raw lookahead position with no diagnostic code. [Semantic_error]
    carries a stable code plus the [Lexing] span of the offending
    production, and the [Parse] entry points map it to a located
    [parse_error] carrying that code.

    Code registry (stable; do not renumber; one code per failwith site):
    - PARSE-001  expected-keyword mismatch ([expect_keyword])
    - PARSE-002  bad SELECT ... ASSIGN TO literal kind
    - PARSE-003  non-01 level number on an 01 record entry
    - PARSE-004  OCTET-ECTOR storage shorthand
    - PARSE-005  unknown USAGE (blockchain) type
    - PARSE-006  unknown FIELD-INDEX name
    - PARSE-007  unknown Blaster theorem parameter usage
    - PARSE-008 .. PARSE-029  unknown IO/container keyword in a Blaster
      at-script-hash / at-address predicate (grammar order)
    - PARSE-030  integer comparison desugar met an equality operator
    - PARSE-031 .. PARSE-035  unknown CURRENT-* context in a Blaster
      current-state predicate (grammar order)
    - PARSE-036 / PARSE-037  unknown CURRENT-VOTER role
    - PARSE-038  OCCURS table on the ZK-storage shorthand
      (OCTET-VECTOR LENGTH N / ZK-FIELD-ELEMENT): ledger-storage tables
      have no backend lowering, so the construct is rejected by design
    - PARSE-039  COBOL word-form MOD with a compound (non-operand) side:
      the desugar target [FUNCTION MOD-INTEGER] carries [operand]
      arguments, so the diagnostic names the temp-variable rewrite
    - PARSE-040  COBOL word-form MOD by a literal zero divisor: every
      [x MOD 0] fails the script at runtime (modInteger divisor 0),
      so the program is refused at parse time — the word-form sibling
      of the validator's STMT002 literal-zero lint for [/]
    Diagnostics that already carried an established CABOL-* code keep it:
    CABOL-TARGET-MISSING, CABOL-TARGET-UNSUPPORTED, CABOL-TARGET-UNKNOWN,
    CABOL-DISCLOSURE-DIRECTION.

    The exception itself lives in [Syntax_helper] (menhir generates an
    abstract [parser.mli], so a header exception would be invisible to
    [Parse]). *)

let raise_semantic code startpos endpos message =
  raise (Syntax_helper.Semantic_error (code, message, startpos, endpos))

let expect_keyword ~startpos ~endpos expected actual =
  if String.uppercase_ascii actual <> expected then
    raise_semantic "PARSE-001" startpos endpos
      (Printf.sprintf "Expected %s, got %s" expected actual)

(* M-C: COBOL word-form integer modulo, `COMPUTE X = A MOD B` (and the
   same expression inside IF conditions). The rule desugars to the
   canonical [FUNCTION MOD-INTEGER(A, B)] operand tree, so the word
   spelling and the FUNCTION spelling share one lowering — CPS [PMod]
   to UPLC [modInteger], Haskell-mod semantics (sign follows the
   divisor) — and stay byte-identical in compiled output.

   Two guards run at parse time, both located at the MOD operator:
   - PARSE-040: a literal-zero divisor is refused outright. Every
     [x MOD 0] fails the script at runtime, and the failure is
     detectable at parse time, so the program never compiles. This is
     the word-form sibling of the validator's STMT002 literal-zero
     lint for the [/] glyph operator.
   - PARSE-039: a compound (non-operand) side is refused with the
     temp-variable rewrite. [OpFunctionCall] carries [operand]
     arguments, so [A + B] cannot be passed inline; computing it into
     a WORKING-STORAGE item first is always expressible, and the
     FUNCTION spelling has the same restriction. *)
let mc_mod_operand side side_desc mod_startpos mod_endpos =
  match side.node with
  | AEOperand op -> op
  | _ ->
      raise_semantic "PARSE-039" mod_startpos mod_endpos
        (Printf.sprintf
           "MOD requires a simple operand (identifier or literal) as its %s \
            operand; COMPUTE the sub-expression into a WORKING-STORAGE item \
            first, then write WS-ITEM MOD n. The FUNCTION spelling \
            MOD-INTEGER has the same operand restriction."
           side_desc)

let mc_desugar_mod left right mod_startpos mod_endpos startpos endpos =
  let l = mc_mod_operand left "left" mod_startpos mod_endpos in
  let r = mc_mod_operand right "right" mod_startpos mod_endpos in
  (match right.node with
   | AEOperand (OpInteger 0) ->
       raise_semantic "PARSE-040" mod_startpos mod_endpos
         "MOD by literal zero always fails: the compiled script rejects at \
          runtime (modInteger divisor 0). Use a nonzero literal divisor, or \
          guard the divisor with IF before the MOD."
   | _ -> ());
  mk_node (AEOperand (OpFunctionCall ("MOD-INTEGER", [l; r]))) startpos endpos

(** FIX2 Track B: OCCURS on the ZK-storage shorthand parses only to be
    rejected with a named diagnostic. The general PIC/USAGE spelling
    accepts OCCURS, but the shorthand never did — it died with a generic
    CABOL-SYNTAX-ERROR. Ledger-storage tables have no backend lowering,
    so the construct stays rejected; this just makes the rejection
    deliberate, located (at the OCCURS clause), and actionable. *)
let reject_zk_occurs name storage_kind count startpos endpos =
  raise_semantic "PARSE-038" startpos endpos
    (Printf.sprintf
       "Item %s: OCCURS %d TIMES on %s storage is not yet supported: \
        ledger-storage tables have no backend lowering. Remove the OCCURS \
        clause or expand the table into scalar items."
       name count storage_kind)
%}

(* Parser conflicts documentation (audited 2026-06-18):
   Menhir currently reports 5 shift/reduce conflict states and
   6 reduce/reduce conflict states (7 shift/reduce conflicts and
   180 reduce/reduce conflicts total). --explain emits representative
   conflict blocks for these known ambiguity classes.

   - Shift/reduce states on NOT inside nested ON SIZE ERROR clauses.
     Shift is correct: NOT binds to the innermost open NOT ON SIZE
     ERROR handler.
   - Reduce/reduce states around TRUE/FALSE/IDENTIFIER/FUNCTION calls
     as either condition_term atoms or operands, plus SET id TO
     TRUE/FALSE as either the boolean SET form or the operand SET form.
     Menhir's first-production choice preserves the intended COBOL
     condition and boolean SET spelling.
   - Blaster theorem operand ambiguities remain localized to theorem
     parsing and do not affect ordinary CABOL procedure parsing. *)

/* Token declarations */
%token IDENTIFICATION DIVISION CONTRACT_ID AUTHOR VERSION DATE_WRITTEN CONTRACT_HASH MINTING_POLICY_OF SCRIPT_PURPOSE SPENDING MINTING CERTIFYING REWARDING VOTING PROPOSING
%token ENVIRONMENT CONFIGURATION SECTION COMPILER_TARGET SPECIAL_NAMES DECIMAL_POINT IS COMMA
%token ON_CHAIN_IO REFERENCE_SCRIPT_CONTROL REFERENCE_INPUT_CONTROL SELECT ASSIGN TO SCRIPT_HASH KEY_HASH UTXO_REFERENCE REFERENCE_INPUT TX_INPUT
%token DATA WORKING_STORAGE LEDGER_STORAGE WITNESS_STORAGE LINKAGE
%token VERIFICATION BLASTER THEOREM END_THEOREM ASSUME PARAMETER SCRIPT ACCEPTS THEN TRANSACTION
/* Blaster theorem metric keywords. The lexer emits these only inside a
   theorem body (see [blaster_mode] in lexer.mll); elsewhere the same words
   lex as IDENTIFIER. As real tokens they let the parser tell the metric
   apart from a CABOL array-access operand, which admits ( ) grouping in
   theorem integer expressions. */
%token TOTAL_QUANTITY ASSET_COUNT
%token PICTURE PIC USAGE DISPLAY COMP_5 BINARY OCTET_VECTOR OCTET_VECTOR_TYPO COMPUTATIONAL_X ZK_FIELD_ELEMENT OCCURS TIMES INDEXED BY VALUE ZERO ZEROS ZEROES SPACES LOW_VALUES REDEFINES FIELD_INDEX
%token STAKE_CREDENTIAL REWARD_ADDRESS
%token PROCEDURE ENTRY_POINT IF ELSE ELSIF END_IF EVALUATE WHEN OTHER END_EVALUATE PERFORM VARYING FROM UNTIL END_PERFORM EXIT EXIT_CIRCUIT CONTINUE MAP_OF BYTESTRING INTEGER MATCHING CONSTR CONSTR_TAG EACH END_FOR
%token MOVE CORRESPONDING ADD SUBTRACT COMPUTE INSPECT TALLYING REPLACING LEADING FIRST FOR ANY ASSET OF
%token LENGTH LENGTH_OF
%token STRING UNSTRING DELIMITED INTO END_STRING END_UNSTRING SIZE POINTER SET
%token VALIDATE SIGNATURE SIGNATURES TIME_RANGE AFTER BEFORE ASSERT CONTINUING OUTPUT COUNT HAS_VALUE HAS_DATUM MATCHES MINTED_VALUE DATUM_FIELD DATA_FIELD
%token WITH_KW
%token REJECT REJECT_TRANSACTION CODE GOBACK ACCEPT CALL USING RETURNING BECAUSE END CONTRACT NOT CONTAINS CONTAINING IN AND OR TRUE FALSE FUNCTION ALL DISCLOSE DISCLOSURE
%token SEARCH END_SEARCH AT THRU WHERE LEAST
%token ON ERROR END_ADD END_SUBTRACT END_COMPUTE
%token DOT PLUS MINUS MULTIPLY DIVIDE MOD EQUAL LESS_THAN GREATER_THAN LESS_EQUAL GREATER_EQUAL LESS GREATER THAN LPAREN RPAREN COMMA_DELIM
%token UNDERSCORE
%token LEVEL77 LEVEL01 LEVEL05 LEVEL10 LEVEL15 LEVEL20 LEVEL25 LEVEL88
%token <string> IDENTIFIER
%token <string> STRING_LITERAL
%token <int> INTEGER_LITERAL
%token <string> PICTURE_STRING
%token EOF

/* Operator precedence and associativity */
%left OR
%left AND
%left PLUS MINUS
/* COBOL word-form MOD shares the multiplicative tier with * and /
   (CBL/GRAMMAR §5 term level), so A + B MOD 2 parses as
   A + (B MOD 2) and A * B MOD C as (A * B) MOD C. */
%left MULTIPLY DIVIDE MOD

/* Start symbol */
%start <Cabol_common.Ast.program> program

%%

/* Top-level program structure */
program:
  | id_div = identification_division
    env_div = environment_division
    data_div = option(data_division)
    verify_before = option(verification_division)
    proc_div = procedure_division
    verify_after = option(verification_division)
    END CONTRACT end_name = IDENTIFIER DOT
    EOF
    { let empty_verification =
          mk_node { blaster_theorems = [] } Lexing.dummy_pos Lexing.dummy_pos
        in
      let verification =
        match verify_before, verify_after with
        | None, None -> empty_verification
        | Some v, None | None, Some v -> v
        | Some v1, Some v2 ->
            { v1 with node = {
                blaster_theorems =
                  v1.node.blaster_theorems @ v2.node.blaster_theorems
              } }
      in
      { identification = id_div;
        environment = env_div;
        data = (match data_div with 
                | Some d -> { d with node = Hierarchy_builder.process_data_division d.node }
                | None -> mk_node { working_storage = [];
                                    ledger_storage = [];
                                    witness_storage = [];
                                    linkage_records = [] } Lexing.dummy_pos Lexing.dummy_pos);
        verification;
        procedure = proc_div;
        end_contract_name = end_name } }

/* IDENTIFICATION DIVISION */
identification_division:
  | IDENTIFICATION DIVISION DOT
    contract_id = contract_id_paragraph
    author = option(author_paragraph)
    version = option(version_paragraph)
    date_written = option(date_written_paragraph)
    contract_hash = option(contract_hash_paragraph)
    minting_policy = option(minting_policy_paragraph)
    script_purpose = option(script_purpose_paragraph)
    { let purpose = match script_purpose with
        | Some p -> p
        | None -> Spending  (* Default to spending validator *)
      in
      mk_node { contract_id; author; version; date_written;
                contract_hash; minting_policy;
                script_purpose = purpose;
                script_purpose_declared = Option.is_some script_purpose }
              $startpos $endpos }

contract_id_paragraph:
  | CONTRACT_ID DOT id = IDENTIFIER DOT { id }

author_paragraph:
  | AUTHOR DOT auth = author_value DOT { auth }

author_value:
  | id = IDENTIFIER { id }
  | lit = STRING_LITERAL { lit }

version_paragraph:
  | VERSION DOT ver = STRING_LITERAL DOT { ver }

date_written_paragraph:
  | DATE_WRITTEN DOT date = STRING_LITERAL DOT { date }

contract_hash_paragraph:
  | CONTRACT_HASH IS hash = STRING_LITERAL DOT { hash }

minting_policy_paragraph:
  | MINTING_POLICY_OF policy = STRING_LITERAL DOT { policy }

script_purpose_paragraph:
  | SCRIPT_PURPOSE DOT SPENDING DOT   { Spending }
  | SCRIPT_PURPOSE DOT MINTING DOT    { Minting }
  | SCRIPT_PURPOSE DOT CERTIFYING DOT { Certifying }
  | SCRIPT_PURPOSE DOT REWARDING DOT  { Rewarding }
  | SCRIPT_PURPOSE DOT VOTING DOT     { Voting }
  | SCRIPT_PURPOSE DOT PROPOSING DOT  { Proposing }

/* ENVIRONMENT DIVISION */
environment_division:
  | ENVIRONMENT DIVISION DOT
    config_sec = configuration_section
    onchain_io = option(on_chain_io_section)
    { let (compiler_target, decimal_comma) = config_sec in
      let (scripts, inputs) = match onchain_io with
        | Some (s, i) -> (s, i)
        | None -> ([], []) in
      mk_node { compiler_target;
                decimal_point_is_comma = decimal_comma;
                reference_scripts = scripts;
                reference_inputs = inputs } $startpos $endpos }

configuration_section:
  | CONFIGURATION SECTION DOT
    target = compiler_target_paragraph
    special = option(special_names_paragraph)
    { (target, match special with Some b -> b | None -> false) }
  | CONFIGURATION SECTION DOT
    _special = option(special_names_paragraph)
    { raise_semantic "CABOL-TARGET-MISSING" $startpos $endpos
        "CONFIGURATION SECTION requires COMPILER-TARGET. Expected COMPILER-TARGET. CARDANO-UPLC-V3. or COMPILER-TARGET. MIDNIGHT-ZKIR-V1."
    }

compiler_target_paragraph:
  | COMPILER_TARGET DOT target = IDENTIFIER DOT
    { match String.uppercase_ascii target with
      | "CARDANO-UPLC-V3" -> CardanoUplcV3
      | "MIDNIGHT-ZKIR-V1" -> MidnightZkirV1
      | "PLUTUS-UPLC-V3" ->
          raise_semantic "CABOL-TARGET-UNSUPPORTED" $startpos $endpos
            "Unknown COMPILER-TARGET PLUTUS-UPLC-V3. PLUTUS-UPLC-V3 is not an alias; use CARDANO-UPLC-V3 for the Cardano UPLC backend or MIDNIGHT-ZKIR-V1 for Midnight."
      | other ->
          raise_semantic "CABOL-TARGET-UNKNOWN" $startpos $endpos (Printf.sprintf
            "Unknown COMPILER-TARGET %s. Expected CARDANO-UPLC-V3 or MIDNIGHT-ZKIR-V1"
            other)
    }

special_names_paragraph:
  | SPECIAL_NAMES DOT
    decimal_comma = option(decimal_point_clause)
    { match decimal_comma with
      | Some () -> true
      | None -> false }

decimal_point_clause:
  | DECIMAL_POINT IS COMMA DOT { () }

on_chain_io_section:
  | ON_CHAIN_IO SECTION DOT
    scripts = option(reference_script_control)
    inputs = option(reference_input_control)
    { (opt_value scripts, opt_value inputs) }

reference_script_control:
  | REFERENCE_SCRIPT_CONTROL DOT
    stmts = list(select_script_statement)
    { stmts }

reference_input_control:
  | REFERENCE_INPUT_CONTROL DOT
    stmts = list(reference_input_statement)
    { stmts }

reference_input_statement:
  | s = select_utxo_statement              { s }
  | s = select_reference_input_statement   { s }

select_script_statement:
  | SELECT id = IDENTIFIER ASSIGN TO SCRIPT_HASH hash = STRING_LITERAL DOT
    { SelectScript (id, hash) }
  | SELECT id = IDENTIFIER ASSIGN TO KEY_HASH hash = STRING_LITERAL DOT
    { SelectKeyHash (id, hash) }
  | SELECT id = IDENTIFIER ASSIGN TO kind = select_literal_kind
      value = STRING_LITERAL DOT
    {
      match kind with
      | `Bytes kind -> SelectBytes (id, kind, value)
      | `Data -> SelectData (id, value)
    }
  | SELECT id = IDENTIFIER ASSIGN TO address = IDENTIFIER AT
      kind = select_address_kind hash = STRING_LITERAL DOT
    {
      expect_keyword ~startpos:$startpos ~endpos:$endpos "ADDRESS" address;
      SelectAddress (id, kind, hash)
    }

select_literal_kind:
  | kind = IDENTIFIER
    {
      match String.uppercase_ascii kind with
      | "POLICY-ID" -> `Bytes SelectPolicyId
      | "ASSET-NAME" -> `Bytes SelectAssetName
      | "DATUM-HASH" -> `Bytes SelectDatumHash
      | "DATUM" -> `Data
      | _ ->
          raise_semantic "PARSE-002" $startpos $endpos (Printf.sprintf
            "Expected POLICY-ID, ASSET-NAME, DATUM-HASH, DATUM, or ADDRESS AT ... after SELECT ... ASSIGN TO, got %s"
            kind)
    }

select_address_kind:
  | SCRIPT_HASH { SelectScriptAddress }
  | KEY_HASH { SelectKeyAddress }

select_utxo_statement:
  | SELECT id = IDENTIFIER ASSIGN TO UTXO_REFERENCE ref = STRING_LITERAL DOT
    { SelectUtxo (id, ref) }

select_reference_input_statement:
  | SELECT id = IDENTIFIER ASSIGN TO REFERENCE_INPUT
      AT SCRIPT_HASH hash = script_hash_target filters = list(reference_input_filter) DOT
    { SelectReferenceInput (id, hash, filters) }

script_hash_target:
  | hash = STRING_LITERAL
    { ScriptHashLiteral hash }
  | id = IDENTIFIER
    { ScriptHashBinding id }

reference_input_filter:
  | CONTAINING ASSET policy = operand name = operand
    { ReferenceInputContainingAsset (policy, name) }
  | WITH_KW DATUM_FIELD idx = INTEGER_LITERAL EQUAL TO expected = operand
    { ReferenceInputDatumFieldEquals (idx, expected) }
  | WITH_KW DATUM_FIELD idx = INTEGER_LITERAL
    op = blaster_integer_comparison expected = blaster_int_expr
    { ReferenceInputDatumFieldCompare (idx, op, expected) }
  | WITH_KW DATUM_FIELD idx = INTEGER_LITERAL CONSTR_TAG IS expected = operand
    { ReferenceInputDatumFieldConstrTagIs (idx, expected) }

/* DATA DIVISION */
data_division:
  | DATA DIVISION DOT
    ws = option(working_storage_section)
    ledger = option(ledger_storage_section)
    witness = option(witness_storage_section)
    link = option(linkage_section)
    { mk_node { working_storage = opt_value ws;
                ledger_storage = opt_value ledger;
                witness_storage = opt_value witness;
                linkage_records = opt_value link } $startpos $endpos }

working_storage_section:
  | WORKING_STORAGE SECTION DOT
    entries = list(data_entry)
    { entries }

ledger_storage_section:
  | LEDGER_STORAGE SECTION DOT
    entries = list(data_entry)
    { entries }

witness_storage_section:
  | WITNESS_STORAGE SECTION DOT
    entries = list(data_entry)
    { entries }

linkage_section:
  | LINKAGE SECTION DOT
    records = list(linkage_record)
    { records }


linkage_record:
  | LEVEL01 name = record_name DOT
    entries = list(data_entry_non_01)
    { let np = $startpos(name) in
      let loc = {
        filename = np.Lexing.pos_fname;
        line_start = np.Lexing.pos_lnum;
        line_end = $endpos.Lexing.pos_lnum;
        col_start = np.Lexing.pos_cnum - np.Lexing.pos_bol;
        col_end = $endpos.Lexing.pos_cnum - $endpos.Lexing.pos_bol;
      } in
      (name, loc, entries) }
  | n = INTEGER_LITERAL name = record_name DOT
    entries = list(data_entry_non_01)
    { if n = 1 then
        let np = $startpos(name) in
        let loc = {
          filename = np.Lexing.pos_fname;
          line_start = np.Lexing.pos_lnum;
          line_end = $endpos.Lexing.pos_lnum;
          col_start = np.Lexing.pos_cnum - np.Lexing.pos_bol;
          col_end = $endpos.Lexing.pos_cnum - $endpos.Lexing.pos_bol;
        } in
        (name, loc, entries)
      else raise_semantic "PARSE-003" $startpos $endpos "Expected 01 level" }

record_name:
  | id = IDENTIFIER { id }

(* Data entries that are not 01 level *)
data_entry_non_01:
  | desc = data_description_entry_non_01 { desc }
  | cond = condition_name_entry { cond }

data_description_entry_non_01:
  | level = level_number_non_01
    name = IDENTIFIER
    zk = zk_storage_clause
    occurs = option(occurs_clause)
    value = option(value_clause)
    DOT
    { let (pic, usage, storage_kind) = zk in
      (match occurs with
       | Some (n, _) ->
           reject_zk_occurs name storage_kind n $startpos(occurs) $endpos(occurs)
       | None -> ());
      mk_node (DataDescription { level; name; picture = Some pic; usage = Some usage;
                                 occurs = None; value; redefines = None;
                                 field_index = None; map_of = None; subordinates = [] })
              $startpos(name) $endpos }
  | level = level_number_non_01
    name = IDENTIFIER
    redefines = option(redefines_clause)
    field_index = option(field_index_clause)
    pic = option(pic_clause)
    usage = option(usage_clause)
    occurs = option(occurs_clause)
    map_of = option(map_of_clause)
    value = option(value_clause)
    DOT
    { mk_node (DataDescription { level; name; picture = pic; usage; occurs; value; redefines; field_index; map_of; subordinates = [] })
              $startpos(name) $endpos }

level_number_non_01:
  | LEVEL77 { Level77 }
  | LEVEL05 { Level05 }  
  | LEVEL10 { Level10 }
  | LEVEL15 { Level15 }
  | LEVEL20 { Level20 }
  | LEVEL25 { Level25 }

data_entry:
  | desc = data_description_entry { desc }
  | cond = condition_name_entry { cond }

data_description_entry:
  | level = level_number
    name = IDENTIFIER
    zk = zk_storage_clause
    occurs = option(occurs_clause)
    value = option(value_clause)
    DOT
    { let (pic, usage, storage_kind) = zk in
      (match occurs with
       | Some (n, _) ->
           reject_zk_occurs name storage_kind n $startpos(occurs) $endpos(occurs)
       | None -> ());
      mk_node (DataDescription { level; name; picture = Some pic; usage = Some usage;
                                 occurs = None; value; redefines = None;
                                 field_index = None; map_of = None; subordinates = [] })
              $startpos(name) $endpos }
  | level = level_number
    name = IDENTIFIER
    redefines = option(redefines_clause)
    field_index = option(field_index_clause)
    pic = option(pic_clause)
    usage = option(usage_clause)
    occurs = option(occurs_clause)
    map_of = option(map_of_clause)
    value = option(value_clause)
    DOT
    { mk_node (DataDescription { level; name; picture = pic; usage; occurs; value; redefines; field_index; map_of; subordinates = [] })
              $startpos(name) $endpos }

map_of_clause:
  | MAP_OF k = map_type TO v = map_type
    { { key_type = k; value_type = v } }

map_type:
  | BYTESTRING { MapBytestring }
  | INTEGER    { MapInteger }
  | DATA       { MapData }

zk_storage_clause:
  | OCTET_VECTOR LENGTH n = INTEGER_LITERAL usage = option(zk_storage_usage_clause)
    { let usage = match usage with Some u -> u | None -> OctetVector in
      ("X(" ^ string_of_int n ^ ")", usage, "OCTET-VECTOR") }
  | OCTET_VECTOR_TYPO bad_octet_vector_tail
    { raise_semantic "PARSE-004" $startpos $endpos
        "Unknown storage shorthand OCTET-ECTOR. Did you mean OCTET-VECTOR LENGTH N? OCTET-ECTOR is not an alias."
    }
  | ZK_FIELD_ELEMENT usage = option(zk_storage_usage_clause)
    { let usage = match usage with Some u -> u | None -> ComputationalX in
      ("9(78)", usage, "ZK-FIELD-ELEMENT") }

bad_octet_vector_tail:
  | /* empty */ { () }
  | LENGTH INTEGER_LITERAL { () }
  | LENGTH INTEGER_LITERAL zk_storage_usage_clause { () }

zk_storage_usage_clause:
  | USAGE usage = zk_storage_usage_type { usage }
  | USAGE IS usage = zk_storage_usage_type { usage }

zk_storage_usage_type:
  | OCTET_VECTOR { OctetVector }
  | COMPUTATIONAL_X { ComputationalX }
  | ZK_FIELD_ELEMENT { ComputationalX }

condition_name_entry:
  | LEVEL88 name = condition_name VALUE IS lit = STRING_LITERAL DOT
    { mk_node (ConditionName { cn_name = name; cn_value = lit }) $startpos $endpos }
  | LEVEL88 name = condition_name VALUE lit = STRING_LITERAL DOT
    { mk_node (ConditionName { cn_name = name; cn_value = lit }) $startpos $endpos }
  | LEVEL88 name = condition_name VALUE IS n = INTEGER_LITERAL DOT
    { mk_node (ConditionName { cn_name = name; cn_value = string_of_int n }) $startpos $endpos }
  | LEVEL88 name = condition_name VALUE n = INTEGER_LITERAL DOT
    { mk_node (ConditionName { cn_name = name; cn_value = string_of_int n }) $startpos $endpos }

(* Condition-name slot: accepts a regular IDENTIFIER or CONTINUE.
   CONTINUE is reserved as a statement keyword but is harmless when
   used as a condition-name (88-level) identifier — common in
   legacy COBOL where CONTINUE describes an enum value rather than
   the no-op statement. *)
condition_name:
  | name = IDENTIFIER { name }
  | CONTINUE { "CONTINUE" }

level_number:
  | LEVEL77 { Level77 }
  | LEVEL01 { Level01 }
  | LEVEL05 { Level05 }
  | LEVEL10 { Level10 }
  | LEVEL15 { Level15 }
  | LEVEL20 { Level20 }
  | LEVEL25 { Level25 }

redefines_clause:
  | REDEFINES id = IDENTIFIER { id }

pic_clause:
  | PICTURE pic = picture_string { pic }
  | PICTURE IS pic = picture_string { pic }
  | PIC pic = picture_string { pic }
  | PIC IS pic = picture_string { pic }

/* Handle picture strings */
picture_string:
  | p = PICTURE_STRING { p }
  | n = INTEGER_LITERAL LPAREN m = INTEGER_LITERAL RPAREN
    { string_of_int n ^ "(" ^ string_of_int m ^ ")" }
  | i = IDENTIFIER LPAREN n = INTEGER_LITERAL RPAREN
    { i ^ "(" ^ string_of_int n ^ ")" }
  | i = IDENTIFIER { i }

usage_clause:
  | USAGE usage = usage_type { usage }
  | USAGE IS usage = usage_type { usage }
  | usage = usage_type { usage }

usage_type:
  | DISPLAY { Display }
  | COMP_5 { Comp5 }
  | BINARY { Binary }
  | DATA { Data }
  | OCTET_VECTOR { OctetVector }
  | COMPUTATIONAL_X { ComputationalX }
  | ZK_FIELD_ELEMENT { ComputationalX }
  | STAKE_CREDENTIAL { Blockchain StakeCredential }
  | REWARD_ADDRESS { Blockchain RewardAddress }
  | SCRIPT_HASH { Blockchain ScriptHash }
  | id = IDENTIFIER {
      (* Handle blockchain types as identifiers *)
      match String.uppercase_ascii id with
      | "PKH" -> Blockchain PKH
      | "POLICY-ID" -> Blockchain PolicyId
      | "TX-HASH" -> Blockchain TxHash
      | "SCRIPT-HASH" -> Blockchain ScriptHash
      | "ASSET-NAME" -> Blockchain AssetName
      | "DATUM-HASH" -> Blockchain DatumHash
      | "LOVELACE" -> Blockchain Lovelace
      | "TOKEN-AMOUNT" -> Blockchain TokenAmount
      | "TIMESTAMP" -> Blockchain Timestamp
      | "SLOT" -> Blockchain Slot
      | "EPOCH" -> Blockchain Epoch
      | "BPS" -> Blockchain Bps
      | "STAKE-CREDENTIAL" -> Blockchain StakeCredential
      | "REWARD-ADDRESS" -> Blockchain RewardAddress
      | _ -> raise_semantic "PARSE-005" $startpos $endpos (Printf.sprintf "Unknown usage type: %s" id)
    }

occurs_clause:
  | OCCURS n = INTEGER_LITERAL TIMES idx = option(indexed_clause)
    { (n, idx) }

indexed_clause:
  | INDEXED BY id = IDENTIFIER { id }

value_clause:
  | VALUE v = value_item { v }
  | VALUE IS v = value_item { v }

value_item:
  | lit = STRING_LITERAL { OpLiteral lit }
  | n = INTEGER_LITERAL { OpInteger n }
  | MINUS n = INTEGER_LITERAL { OpInteger (- n) }
  | ZERO { OpInteger 0 }
  | ZEROS { OpInteger 0 }
  | ZEROES { OpInteger 0 }
  | TRUE { OpBool true }
  | FALSE { OpBool false }
  | SPACES { OpLiteral "" }
  | LOW_VALUES { OpIdentifier "LOW-VALUES" }

field_index_clause:
  | FIELD_INDEX n = INTEGER_LITERAL { n }
  | FIELD_INDEX name = IDENTIFIER {
      match Cabol_common.Plutus_v3.txinfo_field_of_name
              (String.uppercase_ascii name) with
      | Some idx -> idx
      | None -> raise_semantic "PARSE-006" $startpos $endpos (Printf.sprintf
          "Unknown FIELD-INDEX name: %s" name)
    }

/* VERIFICATION DIVISION */
verification_division:
  | VERIFICATION DIVISION DOT
    blaster = option(blaster_section)
    { mk_node { blaster_theorems = opt_value blaster } $startpos $endpos }

blaster_section:
  | BLASTER SECTION DOT
    theorems = list(blaster_theorem)
    { theorems }

blaster_theorem:
  | THEOREM name = IDENTIFIER DOT
    purpose = option(blaster_for_clause)
    assume = option(blaster_assume_clause)
    parameters = list(blaster_parameter_clause)
    conclusion = blaster_conclusion
    END_THEOREM DOT
    { mk_node {
        theorem_name = name;
        theorem_purpose = purpose;
        assume_valid_context = Option.value assume ~default:false;
        theorem_parameters = parameters;
        conclusion;
      } $startpos $endpos }

blaster_for_clause:
  | FOR purpose = blaster_purpose DOT { purpose }

blaster_purpose:
  | SPENDING   { Spending }
  | MINTING    { Minting }
  | CERTIFYING { Certifying }
  | REWARDING  { Rewarding }
  | VOTING     { Voting }
  | PROPOSING  { Proposing }

blaster_assume_clause:
  | ASSUME valid_kw ledger_kw context_kw DOT { true }

blaster_parameter_clause:
  | PARAMETER name = IDENTIFIER USAGE kind = blaster_parameter_kind DOT
    { { blaster_parameter_name = name; blaster_parameter_kind = kind } }

blaster_parameter_kind:
  | INTEGER { BlasterParameterInteger }
  | BYTESTRING { BlasterParameterBytes }
  | DATA { BlasterParameterData }
  | KEY_HASH { BlasterParameterPubKeyHash }
  | SCRIPT_HASH { BlasterParameterScriptHash }
  | UTXO_REFERENCE { BlasterParameterTxOutRef }
  | id = IDENTIFIER {
      match String.uppercase_ascii id with
      | "PKH" | "PUBKEY-HASH" | "PUBLIC-KEY-HASH" ->
          BlasterParameterPubKeyHash
      | "BYTES" | "BYTESTRING" | "POLICY-ID" | "TX-HASH" ->
          BlasterParameterBytes
      | "DATUM-HASH" -> BlasterParameterDatumHash
      | "TOKEN-NAME" | "ASSET-NAME" ->
          BlasterParameterTokenName
      | "INTEGER" -> BlasterParameterInteger
      | "DATA" -> BlasterParameterData
      | "ADDRESS" -> BlasterParameterAddress
      | "SCRIPT-HASH" -> BlasterParameterScriptHash
      | "UTXO-REFERENCE" | "TX-OUT-REF" ->
          BlasterParameterTxOutRef
      | _ ->
          raise_semantic "PARSE-007" $startpos $endpos (Printf.sprintf
            "Unknown Blaster theorem parameter usage: %s" id)
    }

blaster_conclusion:
  | IF script_kw accepts_kw then_kw TRUE DOT
    { BlasterAcceptsImplies [] }
  | IF script_kw accepts_kw then_kw
    preds = separated_nonempty_list(AND, blaster_predicate)
    DOT
    { BlasterAcceptsImplies preds }
  | IF preds = separated_nonempty_list(AND, blaster_predicate)
    then_kw script_kw accepts_kw DOT
    { BlasterPredicatesImplyAccepts preds }

blaster_predicate:
  | fn = blaster_function_operand IS TRUE
    { BlasterFunctionBoolIs (fn, true) }
  | fn = blaster_function_operand IS FALSE
    { BlasterFunctionBoolIs (fn, false) }
  | TRANSACTION signed_kw BY
    signers = separated_nonempty_list(COMMA_DELIM, blaster_field_operand)
    AT LEAST threshold = blaster_int_expr
    { BlasterTransactionSignedByAtLeast (signers, threshold) }
  | TRANSACTION signed_kw BY signer = blaster_field_operand
    { BlasterTransactionSignedBy signer }
  | TRANSACTION fee_kw = IDENTIFIER IS expected = blaster_int_expr
    { expect_keyword ~startpos:$startpos ~endpos:$endpos "FEE" fee_kw;
      BlasterTransactionFeeIs expected }
  | TRANSACTION fee_kw = IDENTIFIER
    op = blaster_integer_comparison expected = blaster_int_expr
    { expect_keyword ~startpos:$startpos ~endpos:$endpos "FEE" fee_kw;
      BlasterTransactionFeeCompare (op, expected) }
  | validity_range = IDENTIFIER start_kw IS AFTER deadline = blaster_int_expr
    { expect_keyword ~startpos:$startpos ~endpos:$endpos "VALIDITY-RANGE" validity_range;
      BlasterValidityRangeStartAfter deadline }
  | validity_range = IDENTIFIER start_kw IS BEFORE deadline = blaster_int_expr
    { expect_keyword ~startpos:$startpos ~endpos:$endpos "VALIDITY-RANGE" validity_range;
      BlasterValidityRangeStartBefore deadline }
  | validity_range = IDENTIFIER end_kw IS AFTER deadline = blaster_int_expr
    { expect_keyword ~startpos:$startpos ~endpos:$endpos "VALIDITY-RANGE" validity_range;
      BlasterValidityRangeEndAfter deadline }
  | validity_range = IDENTIFIER end_kw IS BEFORE deadline = blaster_int_expr
    { expect_keyword ~startpos:$startpos ~endpos:$endpos "VALIDITY-RANGE" validity_range;
      BlasterValidityRangeEndBefore deadline }
  | container = IDENTIFIER contain_kw ASSET policy = operand
    asset_name = operand TOTAL_QUANTITY expected = blaster_int_expr
    {
      expect_keyword ~startpos:$startpos ~endpos:$endpos "MINT" container;
      match policy with
      | OpIdentifier id
        when String.uppercase_ascii id = "CURRENT-POLICY-ID" ->
          BlasterMintCurrentPolicyAssetTotalQuantity
            (asset_name, expected)
      | _ ->
          BlasterMintAssetTotalQuantity
            (policy, asset_name, expected)
    }
  | container = IDENTIFIER contain_kw contained = blaster_field_operand
    tail = blaster_contains_tail
    {
      match tail with
      | `Inputs expected ->
          (match String.uppercase_ascii container with
           | "INPUTS" -> BlasterInputsContainCount (contained, expected)
           | "REFERENCE-INPUTS" ->
               BlasterReferenceInputsContainCount (contained, expected)
           | _ ->
               raise_semantic "PARSE-008" $startpos $endpos (Printf.sprintf
                 "Expected INPUTS or REFERENCE-INPUTS before CONTAIN, got %s"
                 container))
      | `MintAssetCount expected ->
          expect_keyword ~startpos:$startpos ~endpos:$endpos "MINT" container;
          (match contained with
           | OpIdentifier id
             when String.uppercase_ascii id = "CURRENT-POLICY-ID" ->
               BlasterMintCurrentPolicyAssetCount expected
           | _ -> BlasterMintPolicyAssetCount (contained, expected))
      | `MintTotalQuantity expected ->
          expect_keyword ~startpos:$startpos ~endpos:$endpos "MINT" container;
          (match contained with
           | OpIdentifier id -> expect_keyword ~startpos:$startpos ~endpos:$endpos "CURRENT-POLICY-ID" id
           | _ ->
               raise_semantic "PARSE-009" $startpos $endpos
                 "Expected CURRENT-POLICY-ID after MINT CONTAINS");
          BlasterMintCurrentPolicyTotalQuantity expected
    }
  | io = IDENTIFIER AT SCRIPT_HASH script_hash = operand
    expected = blaster_count_expr
    {
      match String.uppercase_ascii io with
      | "INPUTS" -> BlasterInputsAtScriptHashCount (script_hash, expected)
      | "REFERENCE-INPUTS" ->
          BlasterReferenceInputsAtScriptHashCount
            (script_hash, expected)
      | "OUTPUTS" -> BlasterOutputsAtScriptHashCount (script_hash, expected)
      | _ ->
          raise_semantic "PARSE-010" $startpos $endpos (Printf.sprintf
            "Expected INPUTS, REFERENCE-INPUTS, or OUTPUTS before AT SCRIPT-HASH, got %s"
            io)
    }
  | input_kw = IDENTIFIER n = INTEGER_LITERAL AT SCRIPT_HASH script_hash = operand
    WITH_KW DATUM_FIELD idx = INTEGER_LITERAL EQUAL TO expected = operand
    {
      expect_keyword ~startpos:$startpos ~endpos:$endpos "INPUT" input_kw;
      BlasterInputAtScriptHashDatumFieldEquals
        (n, script_hash, idx, expected)
    }
  | input_kw = IDENTIFIER n = INTEGER_LITERAL AT SCRIPT_HASH script_hash = operand
    WITH_KW lovelace_kw = IDENTIFIER TOTAL_QUANTITY expected = blaster_int_expr
    {
      expect_keyword ~startpos:$startpos ~endpos:$endpos "INPUT" input_kw;
      expect_keyword ~startpos:$startpos ~endpos:$endpos "LOVELACE" lovelace_kw;
      BlasterInputAtScriptHashLovelaceTotalQuantity
        (n, script_hash, expected)
    }
  | input_kw = IDENTIFIER n = INTEGER_LITERAL AT SCRIPT_HASH script_hash = operand
    contain_kw ASSET policy_id = operand asset_name = operand
    TOTAL_QUANTITY expected = blaster_int_expr
    {
      expect_keyword ~startpos:$startpos ~endpos:$endpos "INPUT" input_kw;
      BlasterInputAtScriptHashAssetTotalQuantity
        (n, script_hash, policy_id, asset_name, expected)
    }
  | input_kw = IDENTIFIER n = INTEGER_LITERAL AT SCRIPT_HASH script_hash = operand
    {
      expect_keyword ~startpos:$startpos ~endpos:$endpos "INPUT" input_kw;
      BlasterInputAtScriptHash (n, script_hash)
    }
  | OUTPUT n = INTEGER_LITERAL AT SCRIPT_HASH script_hash = operand
    WITH_KW DATUM_FIELD idx = INTEGER_LITERAL EQUAL TO expected = operand
    { BlasterOutputAtScriptHashDatumFieldEquals
        (n, script_hash, idx, expected) }
  | OUTPUT n = INTEGER_LITERAL AT SCRIPT_HASH script_hash = operand
    WITH_KW lovelace_kw = IDENTIFIER TOTAL_QUANTITY expected = blaster_int_expr
    {
      expect_keyword ~startpos:$startpos ~endpos:$endpos "LOVELACE" lovelace_kw;
      BlasterOutputAtScriptHashLovelaceTotalQuantity
        (n, script_hash, expected)
    }
  | OUTPUT n = INTEGER_LITERAL AT SCRIPT_HASH script_hash = operand
    contain_kw ASSET policy_id = operand asset_name = operand
    TOTAL_QUANTITY expected = blaster_int_expr
    { BlasterOutputAtScriptHashAssetTotalQuantity
        (n, script_hash, policy_id, asset_name, expected) }
  | OUTPUT n = INTEGER_LITERAL AT SCRIPT_HASH script_hash = operand
    { BlasterOutputAtScriptHash (n, script_hash) }
  | OUTPUT n = INTEGER_LITERAL AT address_kw = IDENTIFIER address = operand
    WITH_KW lovelace_kw = IDENTIFIER AT LEAST minimum = operand
    {
      expect_keyword ~startpos:$startpos ~endpos:$endpos "ADDRESS" address_kw;
      expect_keyword ~startpos:$startpos ~endpos:$endpos "LOVELACE" lovelace_kw;
      BlasterOutputAtAddressLovelaceAtLeast (n, address, minimum)
    }
  | OUTPUT n = INTEGER_LITERAL AT address_kw = IDENTIFIER address = operand
    contain_kw ASSET policy_id = operand asset_name = operand
    TOTAL_QUANTITY expected = blaster_int_expr
    {
      expect_keyword ~startpos:$startpos ~endpos:$endpos "ADDRESS" address_kw;
      BlasterOutputAtAddressAssetTotalQuantity
        (n, address, policy_id, asset_name, expected)
    }
  | OUTPUT n = INTEGER_LITERAL AT address_kw = IDENTIFIER address = operand
    {
      expect_keyword ~startpos:$startpos ~endpos:$endpos "ADDRESS" address_kw;
      BlasterOutputAtAddress (n, address)
    }
  | io = IDENTIFIER AT SCRIPT_HASH script_hash = operand
    WITH_KW DATUM_FIELD idx = INTEGER_LITERAL EQUAL TO expected = operand
    count = blaster_count_operand
    {
      match String.uppercase_ascii io with
      | "INPUTS" ->
          BlasterInputsAtScriptHashDatumFieldEqualsCount
            (script_hash, idx, expected, count)
      | "REFERENCE-INPUTS" ->
          BlasterReferenceInputsAtScriptHashDatumFieldEqualsCount
            (script_hash, idx, expected, count)
      | "OUTPUTS" ->
          BlasterOutputsAtScriptHashDatumFieldEqualsCount
            (script_hash, idx, expected, count)
      | _ ->
          raise_semantic "PARSE-011" $startpos $endpos (Printf.sprintf
            "Expected INPUTS, REFERENCE-INPUTS, or OUTPUTS before AT SCRIPT-HASH, got %s"
            io)
    }
  | io = IDENTIFIER AT SCRIPT_HASH script_hash = operand
    WITH_KW DATUM_FIELD idx = INTEGER_LITERAL
    op = blaster_integer_comparison expected = blaster_int_expr
    count = blaster_count_operand
    {
      match String.uppercase_ascii io with
      | "INPUTS" ->
          BlasterInputsAtScriptHashDatumFieldCompareCount
            (script_hash, idx, op, expected, count)
      | "REFERENCE-INPUTS" ->
          BlasterReferenceInputsAtScriptHashDatumFieldCompareCount
            (script_hash, idx, op, expected, count)
      | "OUTPUTS" ->
          BlasterOutputsAtScriptHashDatumFieldCompareCount
            (script_hash, idx, op, expected, count)
      | _ ->
          raise_semantic "PARSE-012" $startpos $endpos (Printf.sprintf
            "Expected INPUTS, REFERENCE-INPUTS, or OUTPUTS before AT SCRIPT-HASH, got %s"
            io)
    }
  | io = IDENTIFIER AT SCRIPT_HASH script_hash = operand
    WITH_KW DATUM_FIELD idx = INTEGER_LITERAL CONSTR_TAG IS expected = operand
    count = blaster_count_operand
    {
      match String.uppercase_ascii io with
      | "INPUTS" ->
          BlasterInputsAtScriptHashDatumFieldConstrTagCount
            (script_hash, idx, expected, count)
      | "REFERENCE-INPUTS" ->
          BlasterReferenceInputsAtScriptHashDatumFieldConstrTagCount
            (script_hash, idx, expected, count)
      | "OUTPUTS" ->
          BlasterOutputsAtScriptHashDatumFieldConstrTagCount
            (script_hash, idx, expected, count)
      | _ ->
          raise_semantic "PARSE-013" $startpos $endpos (Printf.sprintf
            "Expected INPUTS, REFERENCE-INPUTS, or OUTPUTS before AT SCRIPT-HASH, got %s"
            io)
    }
  | io = IDENTIFIER AT SCRIPT_HASH script_hash = operand
    WITH_KW datum_kw = IDENTIFIER FROM source = IDENTIFIER
    replacements = option(datum_replacement_clause)
    count = blaster_count_operand
    {
      expect_keyword ~startpos:$startpos ~endpos:$endpos "DATUM" datum_kw;
      match String.uppercase_ascii io with
      | "INPUTS" ->
          BlasterInputsAtScriptHashDatumFromCount
            (script_hash, source, opt_value replacements, count)
      | "REFERENCE-INPUTS" ->
          BlasterReferenceInputsAtScriptHashDatumFromCount
            (script_hash, source, opt_value replacements, count)
      | "OUTPUTS" ->
          BlasterOutputsAtScriptHashDatumFromCount
            (script_hash, source, opt_value replacements, count)
      | _ ->
          raise_semantic "PARSE-014" $startpos $endpos (Printf.sprintf
            "Expected INPUTS, REFERENCE-INPUTS, or OUTPUTS before AT SCRIPT-HASH, got %s"
            io)
    }
  | io = IDENTIFIER AT SCRIPT_HASH script_hash = operand
    WITH_KW datum_hash_kw = IDENTIFIER expected = operand
    count = blaster_count_operand
    {
      expect_keyword ~startpos:$startpos ~endpos:$endpos "DATUM-HASH" datum_hash_kw;
      match String.uppercase_ascii io with
      | "INPUTS" ->
          BlasterInputsAtScriptHashDatumHashCount
            (script_hash, expected, count)
      | "REFERENCE-INPUTS" ->
          BlasterReferenceInputsAtScriptHashDatumHashCount
            (script_hash, expected, count)
      | "OUTPUTS" ->
          BlasterOutputsAtScriptHashDatumHashCount
            (script_hash, expected, count)
      | _ ->
          raise_semantic "PARSE-015" $startpos $endpos (Printf.sprintf
            "Expected INPUTS, REFERENCE-INPUTS, or OUTPUTS before AT SCRIPT-HASH ... WITH DATUM-HASH, got %s"
            io)
    }
  | io = IDENTIFIER AT SCRIPT_HASH script_hash = operand
    contain_kw ASSET policy_id = operand asset_name = operand
    expected = blaster_count_expr
    {
      match String.uppercase_ascii io with
      | "INPUTS" ->
          BlasterInputsAtScriptHashAssetCount
            (script_hash, policy_id, asset_name, expected)
      | "REFERENCE-INPUTS" ->
          BlasterReferenceInputsAtScriptHashAssetCount
            (script_hash, policy_id, asset_name, expected)
      | "OUTPUTS" ->
          BlasterOutputsAtScriptHashAssetCount
            (script_hash, policy_id, asset_name, expected)
      | _ ->
          raise_semantic "PARSE-016" $startpos $endpos (Printf.sprintf
            "Expected INPUTS, REFERENCE-INPUTS, or OUTPUTS before AT SCRIPT-HASH, got %s"
            io)
    }
  | io = IDENTIFIER AT SCRIPT_HASH script_hash = operand
    contain_kw ASSET policy_id = operand asset_name = operand
    TOTAL_QUANTITY expected = blaster_int_expr
    {
      match String.uppercase_ascii io with
      | "INPUTS" ->
          BlasterInputsAtScriptHashAssetTotalQuantity
            (script_hash, policy_id, asset_name, expected)
      | "REFERENCE-INPUTS" ->
          BlasterReferenceInputsAtScriptHashAssetTotalQuantity
            (script_hash, policy_id, asset_name, expected)
      | "OUTPUTS" ->
          BlasterOutputsAtScriptHashAssetTotalQuantity
            (script_hash, policy_id, asset_name, expected)
      | _ ->
          raise_semantic "PARSE-017" $startpos $endpos (Printf.sprintf
            "Expected INPUTS, REFERENCE-INPUTS, or OUTPUTS before AT SCRIPT-HASH, got %s"
            io)
    }
  | io = IDENTIFIER AT SCRIPT_HASH script_hash = operand
    WITH_KW lovelace_kw = IDENTIFIER AT LEAST minimum = operand
    count = blaster_count_operand
    {
      expect_keyword ~startpos:$startpos ~endpos:$endpos "LOVELACE" lovelace_kw;
      match String.uppercase_ascii io with
      | "INPUTS" ->
          BlasterInputsAtScriptHashLovelaceAtLeastCount
            (script_hash, minimum, count)
      | "REFERENCE-INPUTS" ->
          BlasterReferenceInputsAtScriptHashLovelaceAtLeastCount
            (script_hash, minimum, count)
      | "OUTPUTS" ->
          BlasterOutputsAtScriptHashLovelaceAtLeastCount
            (script_hash, minimum, count)
      | _ ->
          raise_semantic "PARSE-018" $startpos $endpos (Printf.sprintf
            "Expected INPUTS, REFERENCE-INPUTS, or OUTPUTS before AT SCRIPT-HASH, got %s"
            io)
    }
  | io = IDENTIFIER AT SCRIPT_HASH script_hash = operand
    WITH_KW lovelace_kw = IDENTIFIER TOTAL_QUANTITY expected = blaster_int_expr
    {
      expect_keyword ~startpos:$startpos ~endpos:$endpos "LOVELACE" lovelace_kw;
      match String.uppercase_ascii io with
      | "INPUTS" ->
          BlasterInputsAtScriptHashLovelaceTotalQuantity
            (script_hash, expected)
      | "REFERENCE-INPUTS" ->
          BlasterReferenceInputsAtScriptHashLovelaceTotalQuantity
            (script_hash, expected)
      | "OUTPUTS" ->
          BlasterOutputsAtScriptHashLovelaceTotalQuantity
            (script_hash, expected)
      | _ ->
          raise_semantic "PARSE-019" $startpos $endpos (Printf.sprintf
            "Expected INPUTS, REFERENCE-INPUTS, or OUTPUTS before AT SCRIPT-HASH, got %s"
            io)
    }
  | io = IDENTIFIER AT address_kw = IDENTIFIER address = operand
    expected = blaster_count_expr
    {
      expect_keyword ~startpos:$startpos ~endpos:$endpos "ADDRESS" address_kw;
      match String.uppercase_ascii io with
      | "INPUTS" -> BlasterInputsAtAddressCount (address, expected)
      | "REFERENCE-INPUTS" ->
          BlasterReferenceInputsAtAddressCount (address, expected)
      | "OUTPUTS" -> BlasterOutputsAtAddressCount (address, expected)
      | _ ->
          raise_semantic "PARSE-020" $startpos $endpos (Printf.sprintf
            "Expected INPUTS, REFERENCE-INPUTS, or OUTPUTS before AT ADDRESS, got %s"
            io)
    }
  | io = IDENTIFIER AT address_kw = IDENTIFIER address = operand
    WITH_KW lovelace_kw = IDENTIFIER AT LEAST minimum = operand
    count = blaster_count_operand
    {
      expect_keyword ~startpos:$startpos ~endpos:$endpos "ADDRESS" address_kw;
      expect_keyword ~startpos:$startpos ~endpos:$endpos "LOVELACE" lovelace_kw;
      match String.uppercase_ascii io with
      | "INPUTS" ->
          BlasterInputsAtAddressLovelaceAtLeastCount
            (address, minimum, count)
      | "REFERENCE-INPUTS" ->
          BlasterReferenceInputsAtAddressLovelaceAtLeastCount
            (address, minimum, count)
      | "OUTPUTS" ->
          BlasterOutputsAtAddressLovelaceAtLeastCount
            (address, minimum, count)
      | _ ->
          raise_semantic "PARSE-021" $startpos $endpos (Printf.sprintf
            "Expected INPUTS, REFERENCE-INPUTS, or OUTPUTS before AT ADDRESS, got %s"
            io)
    }
  | io = IDENTIFIER AT address_kw = IDENTIFIER address = operand
    WITH_KW datum_hash_kw = IDENTIFIER expected = operand
    count = blaster_count_operand
    {
      expect_keyword ~startpos:$startpos ~endpos:$endpos "ADDRESS" address_kw;
      expect_keyword ~startpos:$startpos ~endpos:$endpos "DATUM-HASH" datum_hash_kw;
      match String.uppercase_ascii io with
      | "INPUTS" ->
          BlasterInputsAtAddressDatumHashCount
            (address, expected, count)
      | "REFERENCE-INPUTS" ->
          BlasterReferenceInputsAtAddressDatumHashCount
            (address, expected, count)
      | "OUTPUTS" ->
          BlasterOutputsAtAddressDatumHashCount
            (address, expected, count)
      | _ ->
          raise_semantic "PARSE-022" $startpos $endpos (Printf.sprintf
            "Expected INPUTS, REFERENCE-INPUTS, or OUTPUTS before AT ADDRESS ... WITH DATUM-HASH, got %s"
            io)
    }
  | io = IDENTIFIER AT address_kw = IDENTIFIER address = operand
    WITH_KW datum_kw = IDENTIFIER FROM source = IDENTIFIER
    replacements = option(datum_replacement_clause)
    count = blaster_count_operand
    {
      expect_keyword ~startpos:$startpos ~endpos:$endpos "ADDRESS" address_kw;
      expect_keyword ~startpos:$startpos ~endpos:$endpos "DATUM" datum_kw;
      match String.uppercase_ascii io with
      | "INPUTS" ->
          BlasterInputsAtAddressDatumFromCount
            (address, source, opt_value replacements, count)
      | "REFERENCE-INPUTS" ->
          BlasterReferenceInputsAtAddressDatumFromCount
            (address, source, opt_value replacements, count)
      | "OUTPUTS" ->
          BlasterOutputsAtAddressDatumFromCount
            (address, source, opt_value replacements, count)
      | _ ->
          raise_semantic "PARSE-023" $startpos $endpos (Printf.sprintf
            "Expected INPUTS, REFERENCE-INPUTS, or OUTPUTS before AT ADDRESS ... WITH DATUM FROM, got %s"
            io)
    }
  | io = IDENTIFIER AT address_kw = IDENTIFIER address = operand
    WITH_KW lovelace_kw = IDENTIFIER TOTAL_QUANTITY expected = blaster_int_expr
    {
      expect_keyword ~startpos:$startpos ~endpos:$endpos "ADDRESS" address_kw;
      expect_keyword ~startpos:$startpos ~endpos:$endpos "LOVELACE" lovelace_kw;
      match String.uppercase_ascii io with
      | "INPUTS" ->
          BlasterInputsAtAddressLovelaceTotalQuantity
            (address, expected)
      | "REFERENCE-INPUTS" ->
          BlasterReferenceInputsAtAddressLovelaceTotalQuantity
            (address, expected)
      | "OUTPUTS" ->
          BlasterOutputsAtAddressLovelaceTotalQuantity
            (address, expected)
      | _ ->
          raise_semantic "PARSE-024" $startpos $endpos (Printf.sprintf
            "Expected INPUTS, REFERENCE-INPUTS, or OUTPUTS before AT ADDRESS, got %s"
            io)
    }
  | io = IDENTIFIER AT address_kw = IDENTIFIER address = operand
    contain_kw ASSET policy_id = operand asset_name = operand
    expected = blaster_count_expr
    {
      expect_keyword ~startpos:$startpos ~endpos:$endpos "ADDRESS" address_kw;
      match String.uppercase_ascii io with
      | "INPUTS" ->
          BlasterInputsAtAddressAssetCount
            (address, policy_id, asset_name, expected)
      | "REFERENCE-INPUTS" ->
          BlasterReferenceInputsAtAddressAssetCount
            (address, policy_id, asset_name, expected)
      | "OUTPUTS" ->
          BlasterOutputsAtAddressAssetCount
            (address, policy_id, asset_name, expected)
      | _ ->
          raise_semantic "PARSE-025" $startpos $endpos (Printf.sprintf
            "Expected INPUTS, REFERENCE-INPUTS, or OUTPUTS before AT ADDRESS, got %s"
            io)
    }
  | io = IDENTIFIER AT address_kw = IDENTIFIER address = operand
    contain_kw ASSET policy_id = operand asset_name = operand
    TOTAL_QUANTITY expected = blaster_int_expr
    {
      expect_keyword ~startpos:$startpos ~endpos:$endpos "ADDRESS" address_kw;
      match String.uppercase_ascii io with
      | "INPUTS" ->
          BlasterInputsAtAddressAssetTotalQuantity
            (address, policy_id, asset_name, expected)
      | "REFERENCE-INPUTS" ->
          BlasterReferenceInputsAtAddressAssetTotalQuantity
            (address, policy_id, asset_name, expected)
      | "OUTPUTS" ->
          BlasterOutputsAtAddressAssetTotalQuantity
            (address, policy_id, asset_name, expected)
      | _ ->
          raise_semantic "PARSE-026" $startpos $endpos (Printf.sprintf
            "Expected INPUTS, REFERENCE-INPUTS, or OUTPUTS before AT ADDRESS, got %s"
            io)
    }
  | io = IDENTIFIER AT address_kw = IDENTIFIER address = operand
    WITH_KW DATUM_FIELD idx = INTEGER_LITERAL EQUAL TO expected = operand
    count = blaster_count_operand
    {
      expect_keyword ~startpos:$startpos ~endpos:$endpos "ADDRESS" address_kw;
      match String.uppercase_ascii io with
      | "INPUTS" ->
          BlasterInputsAtAddressDatumFieldEqualsCount
            (address, idx, expected, count)
      | "REFERENCE-INPUTS" ->
          BlasterReferenceInputsAtAddressDatumFieldEqualsCount
            (address, idx, expected, count)
      | "OUTPUTS" ->
          BlasterOutputsAtAddressDatumFieldEqualsCount
            (address, idx, expected, count)
      | _ ->
          raise_semantic "PARSE-027" $startpos $endpos (Printf.sprintf
            "Expected INPUTS, REFERENCE-INPUTS, or OUTPUTS before AT ADDRESS ... WITH DATUM-FIELD, got %s"
            io)
    }
  | io = IDENTIFIER AT address_kw = IDENTIFIER address = operand
    WITH_KW DATUM_FIELD idx = INTEGER_LITERAL
    op = blaster_integer_comparison expected = blaster_int_expr
    count = blaster_count_operand
    {
      expect_keyword ~startpos:$startpos ~endpos:$endpos "ADDRESS" address_kw;
      match String.uppercase_ascii io with
      | "INPUTS" ->
          BlasterInputsAtAddressDatumFieldCompareCount
            (address, idx, op, expected, count)
      | "REFERENCE-INPUTS" ->
          BlasterReferenceInputsAtAddressDatumFieldCompareCount
            (address, idx, op, expected, count)
      | "OUTPUTS" ->
          BlasterOutputsAtAddressDatumFieldCompareCount
            (address, idx, op, expected, count)
      | _ ->
          raise_semantic "PARSE-028" $startpos $endpos (Printf.sprintf
            "Expected INPUTS, REFERENCE-INPUTS, or OUTPUTS before AT ADDRESS ... WITH DATUM-FIELD, got %s"
            io)
    }
  | io = IDENTIFIER AT address_kw = IDENTIFIER address = operand
    WITH_KW DATUM_FIELD idx = INTEGER_LITERAL CONSTR_TAG IS expected = operand
    count = blaster_count_operand
    {
      expect_keyword ~startpos:$startpos ~endpos:$endpos "ADDRESS" address_kw;
      match String.uppercase_ascii io with
      | "INPUTS" ->
          BlasterInputsAtAddressDatumFieldConstrTagCount
            (address, idx, expected, count)
      | "REFERENCE-INPUTS" ->
          BlasterReferenceInputsAtAddressDatumFieldConstrTagCount
            (address, idx, expected, count)
      | "OUTPUTS" ->
          BlasterOutputsAtAddressDatumFieldConstrTagCount
            (address, idx, expected, count)
      | _ ->
          raise_semantic "PARSE-029" $startpos $endpos (Printf.sprintf
            "Expected INPUTS, REFERENCE-INPUTS, or OUTPUTS before AT ADDRESS ... WITH DATUM-FIELD, got %s"
            io)
    }
  | current = IDENTIFIER op = blaster_integer_comparison expected = blaster_int_expr
    {
      match String.uppercase_ascii current with
      | "CURRENT-CERT-INDEX" ->
          BlasterCurrentCertIndexCompare (op, expected)
      | "CURRENT-PROPOSAL-INDEX" ->
          BlasterCurrentProposalIndexCompare (op, expected)
      | _ ->
          (* General integer comparison of two operands. `a < b` desugars
             to the `FUNCTION LT-INTEGER(a,b) IS TRUE` form so it reuses the
             existing function-bool lowering; >, <=, >= map to LT/LE-INTEGER
             with the operands swapped. blaster_integer_comparison only
             yields the four inequality operators (never Equal/NotEqual),
             so equality stays the explicit FUNCTION EQ-INTEGER form. *)
          let fn, l, r =
            match op with
            | LessThan       -> "LT-INTEGER", OpIdentifier current, expected
            | GreaterThan    -> "LT-INTEGER", expected, OpIdentifier current
            | NotGreaterThan -> "LE-INTEGER", OpIdentifier current, expected
            | NotLessThan    -> "LE-INTEGER", expected, OpIdentifier current
            | Equal | NotEqual ->
                raise_semantic "PARSE-030" $startpos $endpos "integer comparison desugar: unexpected equality op"
          in
          BlasterFunctionBoolIs (OpFunctionCall (fn, [l; r]), true)
    }
  | current = IDENTIFIER IS input_kw = IDENTIFIER n = INTEGER_LITERAL
    {
      expect_keyword ~startpos:$startpos ~endpos:$endpos "CURRENT-SPENDING-UTXO" current;
      expect_keyword ~startpos:$startpos ~endpos:$endpos "INPUT" input_kw;
      BlasterCurrentSpendingUtxoIsInput n
    }
  | current = IDENTIFIER IS expected = operand
    {
      match String.uppercase_ascii current with
      | "CURRENT-DATUM" -> BlasterCurrentDatumIs expected
      | "CURRENT-REDEEMER" -> BlasterCurrentRedeemerIs expected
      | "CURRENT-POLICY-ID" -> BlasterCurrentPolicyIdIs expected
      | "CURRENT-SPENDING-UTXO" -> BlasterCurrentSpendingUtxoIs expected
      | "CURRENT-CERTIFICATE" -> BlasterCurrentCertificateIs expected
      | "CURRENT-PROPOSAL" -> BlasterCurrentProposalIs expected
      | "CURRENT-PROPOSAL-ACTION" -> BlasterCurrentProposalActionIs expected
      | "CURRENT-STAKE-CRED" -> BlasterCurrentStakeCredentialIs expected
      | "CURRENT-VOTER" -> BlasterCurrentVoterIs expected
      | "CURRENT-CERT-INDEX" -> BlasterCurrentCertIndexIs expected
      | "CURRENT-PROPOSAL-INDEX" -> BlasterCurrentProposalIndexIs expected
      | _ ->
          raise_semantic "PARSE-031" $startpos $endpos (Printf.sprintf
            "Expected CURRENT-DATUM, CURRENT-REDEEMER, CURRENT-POLICY-ID, CURRENT-SPENDING-UTXO, CURRENT-CERTIFICATE, CURRENT-PROPOSAL, CURRENT-PROPOSAL-ACTION, CURRENT-STAKE-CRED, CURRENT-VOTER, CURRENT-CERT-INDEX, or CURRENT-PROPOSAL-INDEX, got %s"
            current)
    }
  | current = IDENTIFIER SCRIPT_HASH IS expected = operand
    {
      expect_keyword ~startpos:$startpos ~endpos:$endpos "CURRENT-STAKE-CRED" current;
      BlasterCurrentStakeCredentialScriptHashIs expected
    }
  | current = IDENTIFIER KEY_HASH IS expected = operand
    {
      expect_keyword ~startpos:$startpos ~endpos:$endpos "CURRENT-STAKE-CRED" current;
      BlasterCurrentStakeCredentialKeyHashIs expected
    }
  | current = IDENTIFIER CONSTR_TAG IS expected = operand
    {
      match String.uppercase_ascii current with
      | "CURRENT-DATUM" -> BlasterCurrentDatumConstrTagIs expected
      | "CURRENT-REDEEMER" -> BlasterCurrentRedeemerConstrTagIs expected
      | "CURRENT-CERTIFICATE" -> BlasterCurrentCertificateConstrTagIs expected
      | "CURRENT-PROPOSAL" -> BlasterCurrentProposalConstrTagIs expected
      | "CURRENT-STAKE-CRED" ->
          BlasterCurrentStakeCredentialConstrTagIs expected
      | "CURRENT-VOTER" -> BlasterCurrentVoterConstrTagIs expected
      | _ ->
          raise_semantic "PARSE-032" $startpos $endpos (Printf.sprintf
            "Expected CURRENT-DATUM, CURRENT-REDEEMER, CURRENT-CERTIFICATE, CURRENT-PROPOSAL, CURRENT-STAKE-CRED, or CURRENT-VOTER before CONSTR-TAG, got %s"
            current)
    }
  | current = IDENTIFIER DATA_FIELD idx = INTEGER_LITERAL EQUAL TO expected = operand
    {
      match String.uppercase_ascii current with
      | "CURRENT-DATUM" ->
          BlasterCurrentDatumDataFieldEquals (idx, expected)
      | "CURRENT-REDEEMER" ->
          BlasterCurrentRedeemerDataFieldEquals (idx, expected)
      | "CURRENT-CERTIFICATE" ->
          BlasterCurrentCertificateDataFieldEquals (idx, expected)
      | "CURRENT-PROPOSAL" ->
          BlasterCurrentProposalDataFieldEquals (idx, expected)
      | "CURRENT-STAKE-CRED" ->
          BlasterCurrentStakeCredentialDataFieldEquals (idx, expected)
      | "CURRENT-VOTER" ->
          BlasterCurrentVoterDataFieldEquals (idx, expected)
      | _ ->
          raise_semantic "PARSE-033" $startpos $endpos (Printf.sprintf
            "Expected CURRENT-DATUM, CURRENT-REDEEMER, CURRENT-CERTIFICATE, CURRENT-PROPOSAL, CURRENT-STAKE-CRED, or CURRENT-VOTER before DATA-FIELD, got %s"
            current)
    }
  | current = IDENTIFIER DATA_FIELD idx = INTEGER_LITERAL
    op = blaster_integer_comparison expected = blaster_int_expr
    {
      match String.uppercase_ascii current with
      | "CURRENT-DATUM" ->
          BlasterCurrentDatumDataFieldCompare (idx, op, expected)
      | "CURRENT-REDEEMER" ->
          BlasterCurrentRedeemerDataFieldCompare (idx, op, expected)
      | "CURRENT-CERTIFICATE" ->
          BlasterCurrentCertificateDataFieldCompare (idx, op, expected)
      | "CURRENT-PROPOSAL" ->
          BlasterCurrentProposalDataFieldCompare (idx, op, expected)
      | "CURRENT-STAKE-CRED" ->
          BlasterCurrentStakeCredentialDataFieldCompare (idx, op, expected)
      | "CURRENT-VOTER" ->
          BlasterCurrentVoterDataFieldCompare (idx, op, expected)
      | _ ->
          raise_semantic "PARSE-034" $startpos $endpos (Printf.sprintf
            "Expected CURRENT-DATUM, CURRENT-REDEEMER, CURRENT-CERTIFICATE, CURRENT-PROPOSAL, CURRENT-STAKE-CRED, or CURRENT-VOTER before DATA-FIELD, got %s"
            current)
    }
  | current = IDENTIFIER DATA_FIELD idx = INTEGER_LITERAL CONSTR_TAG IS expected = operand
    {
      match String.uppercase_ascii current with
      | "CURRENT-DATUM" ->
          BlasterCurrentDatumDataFieldConstrTagIs (idx, expected)
      | "CURRENT-REDEEMER" ->
          BlasterCurrentRedeemerDataFieldConstrTagIs (idx, expected)
      | "CURRENT-CERTIFICATE" ->
          BlasterCurrentCertificateDataFieldConstrTagIs (idx, expected)
      | "CURRENT-PROPOSAL" ->
          BlasterCurrentProposalDataFieldConstrTagIs (idx, expected)
      | "CURRENT-STAKE-CRED" ->
          BlasterCurrentStakeCredentialDataFieldConstrTagIs (idx, expected)
      | "CURRENT-VOTER" ->
          BlasterCurrentVoterDataFieldConstrTagIs (idx, expected)
      | _ ->
          raise_semantic "PARSE-035" $startpos $endpos (Printf.sprintf
            "Expected CURRENT-DATUM, CURRENT-REDEEMER, CURRENT-CERTIFICATE, CURRENT-PROPOSAL, CURRENT-STAKE-CRED, or CURRENT-VOTER before DATA-FIELD, got %s"
            current)
    }
  | current = IDENTIFIER action = IDENTIFIER CONSTR_TAG IS expected = operand
    {
      expect_keyword ~startpos:$startpos ~endpos:$endpos "CURRENT-PROPOSAL" current;
      expect_keyword ~startpos:$startpos ~endpos:$endpos "ACTION" action;
      BlasterCurrentProposalActionConstrTagIs expected
    }
  | current = IDENTIFIER action = IDENTIFIER DATA_FIELD idx = INTEGER_LITERAL EQUAL TO expected = operand
    {
      expect_keyword ~startpos:$startpos ~endpos:$endpos "CURRENT-PROPOSAL" current;
      expect_keyword ~startpos:$startpos ~endpos:$endpos "ACTION" action;
      BlasterCurrentProposalActionDataFieldEquals (idx, expected)
    }
  | current = IDENTIFIER action = IDENTIFIER DATA_FIELD idx = INTEGER_LITERAL
    op = blaster_integer_comparison expected = blaster_int_expr
    {
      expect_keyword ~startpos:$startpos ~endpos:$endpos "CURRENT-PROPOSAL" current;
      expect_keyword ~startpos:$startpos ~endpos:$endpos "ACTION" action;
      BlasterCurrentProposalActionDataFieldCompare (idx, op, expected)
    }
  | current = IDENTIFIER action = IDENTIFIER DATA_FIELD idx = INTEGER_LITERAL CONSTR_TAG IS expected = operand
    {
      expect_keyword ~startpos:$startpos ~endpos:$endpos "CURRENT-PROPOSAL" current;
      expect_keyword ~startpos:$startpos ~endpos:$endpos "ACTION" action;
      BlasterCurrentProposalActionDataFieldConstrTagIs (idx, expected)
    }
  | current = IDENTIFIER role = IDENTIFIER SCRIPT_HASH IS expected = operand
    {
      expect_keyword ~startpos:$startpos ~endpos:$endpos "CURRENT-VOTER" current;
      match String.uppercase_ascii role with
      | "COMMITTEE" -> BlasterCurrentVoterCommitteeScriptHashIs expected
      | "DREP" -> BlasterCurrentVoterDRepScriptHashIs expected
      | _ ->
          raise_semantic "PARSE-036" $startpos $endpos (Printf.sprintf
            "Expected COMMITTEE or DREP after CURRENT-VOTER, got %s"
            role)
    }
  | current = IDENTIFIER role = IDENTIFIER KEY_HASH IS expected = operand
    {
      expect_keyword ~startpos:$startpos ~endpos:$endpos "CURRENT-VOTER" current;
      match String.uppercase_ascii role with
      | "COMMITTEE" -> BlasterCurrentVoterCommitteeKeyHashIs expected
      | "DREP" -> BlasterCurrentVoterDRepKeyHashIs expected
      | "STAKE-POOL" -> BlasterCurrentVoterStakePoolKeyHashIs expected
      | _ ->
          raise_semantic "PARSE-037" $startpos $endpos (Printf.sprintf
            "Expected COMMITTEE, DREP, or STAKE-POOL after CURRENT-VOTER, got %s"
            role)
    }

blaster_field_operand:
  | id = IDENTIFIER { OpIdentifier id }
  | field = IDENTIFIER OF rest = qualified_chain {
      match rest with
      | [record] -> OpQualified (field, record)
      | _ -> OpQualifiedMulti (field, rest)
    }
  | fn = blaster_function_operand { fn }

blaster_function_operand:
  | FUNCTION fname = IDENTIFIER LPAREN args = separated_list(COMMA_DELIM, operand) RPAREN
    { OpFunctionCall (fname, args) }

(* Native integer expressions in theorem operand positions. `a + b` etc.
   desugar to the same OpFunctionCall the explicit FUNCTION ADD-INTEGER(a,b)
   spelling produces, so both syntaxes lower identically in blaster_gen and
   the FUNCTION forms remain valid. Layered expr/mul/atom gives the usual
   left-associative +,-  /  *,/  precedence without %left declarations (which
   are reserved for the runtime arithmetic_expr grammar). The atom base is a
   plain `operand`, so identifiers, literals, and FUNCTION calls all compose. *)
blaster_int_expr:
  | t = blaster_int_mul { t }
  | l = blaster_int_expr PLUS r = blaster_int_mul
    { OpFunctionCall ("ADD-INTEGER", [l; r]) }
  | l = blaster_int_expr MINUS r = blaster_int_mul
    { OpFunctionCall ("SUBTRACT-INTEGER", [l; r]) }

blaster_int_mul:
  | a = blaster_int_atom { a }
  | l = blaster_int_mul MULTIPLY r = blaster_int_atom
    { OpFunctionCall ("MULTIPLY-INTEGER", [l; r]) }
  | l = blaster_int_mul DIVIDE r = blaster_int_atom
    { OpFunctionCall ("DIVIDE-INTEGER", [l; r]) }

blaster_int_atom:
  | op = operand { op }
  (* `( expr )` grouping. This is now unambiguous: the only theorem
     positions that put a `blaster_int_expr` directly after a bare
     IDENTIFIER were the metric positions (TOTAL-QUANTITY / ASSET-COUNT),
     and those metrics are now real tokens (lexed inside theorem bodies,
     see blaster_mode), so `<metric> ( x )` can no longer be mistaken for
     the CABOL array-access operand `IDENTIFIER LPAREN index-list RPAREN`.
     Every other `blaster_int_expr` position is already introduced by a
     keyword/operator token (COUNT, IS, AFTER, BEFORE, a comparison op,
     AT LEAST, …), so the grouping LPAREN never follows a bare IDENTIFIER
     and the earlier reduce/reduce conflict is gone. *)
  | LPAREN e = blaster_int_expr RPAREN { e }

blaster_integer_comparison:
  | IS LESS_THAN { LessThan }
  | IS LESS THAN { LessThan }
  | LESS_THAN { LessThan }
  | IS GREATER_THAN { GreaterThan }
  | IS GREATER THAN { GreaterThan }
  | GREATER_THAN { GreaterThan }
  | IS NOT LESS_THAN { NotLessThan }
  | IS NOT LESS THAN { NotLessThan }
  | GREATER_EQUAL { NotLessThan }
  | IS NOT GREATER_THAN { NotGreaterThan }
  | IS NOT GREATER THAN { NotGreaterThan }
  | LESS_EQUAL { NotGreaterThan }

blaster_count_expr:
  | COUNT expected = blaster_int_expr
    { BlasterCountExactly expected }
  | COUNT AT LEAST expected = blaster_int_expr
    { BlasterCountAtLeast expected }

blaster_count_operand:
  | COUNT expected = operand
    { BlasterCountExactly expected }
  | COUNT AT LEAST expected = operand
    { BlasterCountAtLeast expected }

blaster_contains_tail:
  | expected = blaster_count_expr
    { `Inputs expected }
  | ASSET_COUNT expected = blaster_metric_count_expr
    { `MintAssetCount expected }
  | TOTAL_QUANTITY expected = blaster_int_expr
    { `MintTotalQuantity expected }

blaster_metric_count_expr:
  | expected = blaster_int_expr
    { BlasterCountExactly expected }
  | AT LEAST expected = blaster_int_expr
    { BlasterCountAtLeast expected }

valid_kw:
  | id = IDENTIFIER { expect_keyword ~startpos:$startpos ~endpos:$endpos "VALID" id }

ledger_kw:
  | id = IDENTIFIER { expect_keyword ~startpos:$startpos ~endpos:$endpos "LEDGER" id }

context_kw:
  | id = IDENTIFIER { expect_keyword ~startpos:$startpos ~endpos:$endpos "CONTEXT" id }

script_kw:
  | SCRIPT { () }

accepts_kw:
  | ACCEPTS { () }

then_kw:
  | THEN { () }

signed_kw:
  | id = IDENTIFIER { expect_keyword ~startpos:$startpos ~endpos:$endpos "SIGNED" id }

start_kw:
  | id = IDENTIFIER { expect_keyword ~startpos:$startpos ~endpos:$endpos "START" id }

end_kw:
  | END { () }

contain_kw:
  | CONTAINS { () }
  | CONTAINING { () }
  | id = IDENTIFIER { expect_keyword ~startpos:$startpos ~endpos:$endpos "CONTAIN" id }

/* PROCEDURE DIVISION */
procedure_division:
  | PROCEDURE DIVISION DOT
    items = list(procedure_item)
    { let paragraphs, entry_points =
        List.fold_right
          (fun item (ps, es) ->
             match item with
             | `Paragraph p -> (p :: ps, es)
             | `EntryPoint e -> (ps, e :: es))
          items ([], [])
      in
      mk_node { paragraphs; entry_points } $startpos $endpos }

procedure_item:
  | p = paragraph { `Paragraph p }
  | e = entry_point { `EntryPoint e }

paragraph:
  | name = IDENTIFIER DOT
    sents = list(sentence)
    { mk_node { name; sentences = sents } $startpos $endpos }

entry_point:
  | ENTRY_POINT name = IDENTIFIER using_args = option(entry_point_using) DOT
    sents = list(sentence)
    { mk_node { entry_name = name;
                entry_using = opt_value using_args;
                entry_sentences = sents } $startpos $endpos }

entry_point_using:
  | USING args = nonempty_list(IDENTIFIER)
    { args }

sentence:
  | stmts = nonempty_list(statement) DOT
    { stmts }

statement:
  | s = if_statement { s }
  | s = evaluate_statement { s }
  | s = perform_statement { s }
  | s = for_each_statement { s }
  | s = move_statement { s }
  | s = add_statement { s }
  | s = subtract_statement { s }
  | s = compute_statement { s }
  | s = inspect_statement { s }
  | s = validate_statement { s }
  | s = assert_statement { s }
  | s = reject_statement { s }
  | s = goback_statement { s }
  | s = accept_statement { s }
  | s = display_statement { s }
  | s = string_statement { s }
  | s = unstring_statement { s }
  | s = set_statement { s }
  | s = search_statement { s }
  | s = call_statement { s }
  | s = exit_circuit_statement { s }
  | s = exit_perform_statement { s }
  | s = continue_statement { s }

if_statement:
  | IF cond = condition
    then_stmts = nonempty_list(statement)
    else_part = option(else_clause)
    END_IF
    { mk_node (IfStmt { condition = cond;
                        then_stmts = then_stmts;
                        else_stmts = else_part }) $startpos $endpos }

else_clause:
  | ELSE stmts = nonempty_list(statement)
    { stmts }
  (* #150 — CABOL ELSIF extension: chained ELSE-IF where the
     outer END-IF closes the whole ladder. ELSIF is one token
     so the parser unambiguously knows we're in chain mode
     (vs. the legacy `ELSE IF ... END-IF ... END-IF` nesting).
     `ELSIF cond ... [ELSIF ...] [ELSE ...] END-IF` desugars to
     the natural nested-IfStmt tree. *)
  | ELSIF cond = condition
    then_stmts = nonempty_list(statement)
    else_part = option(else_clause)
    { [ mk_node
          (IfStmt { condition = cond;
                    then_stmts = then_stmts;
                    else_stmts = else_part })
          $startpos $endpos ] }

evaluate_statement:
  | EVALUATE expr = evaluate_expr
    when_clauses = when_clause_list
    END_EVALUATE
    { let (clauses, other) = when_clauses in
      mk_node (EvaluateStmt { expr;
                              when_clauses = clauses;
                              when_other = other }) $startpos $endpos }
  | EVALUATE MATCHING scrutinee = IDENTIFIER
    arms_pair = when_constr_arm_list
    END_EVALUATE
    { let (arms, other) = arms_pair in
      mk_node (EvaluateMatchingStmt { scrutinee; arms;
                                      when_other = other })
              $startpos $endpos }

evaluate_expr:
  | id = IDENTIFIER { id }
  | TRUE { "TRUE" }
  | FALSE { "FALSE" }

when_constr_arm:
  | WHEN CONSTR tag = INTEGER_LITERAL
    LPAREN binds = separated_list(COMMA_DELIM, constr_bind) RPAREN
    stmts = nonempty_list(statement)
    { { arm_tag = tag; arm_binds = binds; arm_stmts = stmts } }

constr_bind:
  | id = IDENTIFIER { id }
  | UNDERSCORE { "_" }

when_constr_arm_list:
  | a = when_constr_arm rest = when_constr_arm_list
    { let (arms, other) = rest in (a :: arms, other) }
  | wo = when_other_clause
    { ([], Some wo) }
  | a = when_constr_arm
    { ([a], None) }

when_clause:
  | WHEN v = value_or_condition stmts = nonempty_list(statement)
    { (v, stmts) }

when_other_clause:
  | WHEN OTHER stmts = nonempty_list(statement)
    { stmts }

when_clause_list:
  | wc = when_clause rest = when_clause_list
    { let (clauses, other) = rest in (wc :: clauses, other) }
  | wo = when_other_clause
    { ([], Some wo) }
  | wc = when_clause
    { ([wc], None) }

value_or_condition:
  | op = operand { mk_node (ValueCond op) $startpos $endpos }
  | low = operand THRU high = operand
    { mk_node (RangeCond (low, high)) $startpos $endpos }
  | cond = condition { mk_node (Condition cond) $startpos $endpos }

perform_statement:
  | PERFORM from_para = IDENTIFIER THRU to_para = IDENTIFIER
    { mk_node (PerformStmt (PerformThru { from_para; to_para })) $startpos $endpos }
  | PERFORM para = IDENTIFIER
    { mk_node (PerformStmt (PerformParagraph para)) $startpos $endpos }
  | PERFORM VARYING var = IDENTIFIER
    FROM from_val = operand
    BY by_val = operand
    UNTIL until_cond = condition
    body = nonempty_list(statement)
    END_PERFORM
    { mk_node (PerformStmt (PerformVarying { varying = var;
                                              from = mk_node from_val $startpos(from_val) $endpos(from_val);
                                              by = mk_node by_val $startpos(by_val) $endpos(by_val);
                                              until = until_cond;
                                              body })) $startpos $endpos }
  | PERFORM VARYING key_var = IDENTIFIER COMMA_DELIM val_var = IDENTIFIER
    IN map_name = IDENTIFIER
    body = nonempty_list(statement)
    END_PERFORM
    { mk_node (PerformStmt (PerformVaryingMap {
        key_var; value_var = val_var; map_name; body
      })) $startpos $endpos }
  | PERFORM UNTIL until_cond = condition
    body = nonempty_list(statement)
    END_PERFORM
    { mk_node (PerformStmt (PerformUntil { until = until_cond;
                                            body })) $startpos $endpos }

(* FOR EACH alias for the PERFORM-VARYING-IN-MAP iteration form.
   The PERFORM idiom is documented as the COBOL-native preferred
   surface; this alias gives modern-syntax users an equivalent
   spelling. Both forms parse to the same PerformVaryingMap AST
   and share the transform_perform_varying_map lowering. *)
for_each_statement:
  | FOR EACH key_var = IDENTIFIER COMMA_DELIM val_var = IDENTIFIER
    IN map_name = IDENTIFIER
    body = nonempty_list(statement)
    END_FOR
    { mk_node (PerformStmt (PerformVaryingMap {
        key_var; value_var = val_var; map_name; body
      })) $startpos $endpos }

(* EXIT PERFORM: parsed as an early-loop-termination marker.
   The current CPS translation lowers it to a no-op (VUnit) — the
   surrounding fix combinator continues iterating. This is benign in
   the contracts that use it (multisig vote-counting where the
   blockchain guarantees signer uniqueness) but is documented as a
   semantic limitation in lode/GAPS.md (GAP-L9). *)
exit_perform_statement:
  | EXIT PERFORM { mk_node ExitPerformStmt $startpos $endpos }

(* CONTINUE: COBOL no-op. Lowers to VUnit. *)
continue_statement:
  | CONTINUE { mk_node ContinueStmt $startpos $endpos }

move_statement:
  | MOVE CORRESPONDING src = IDENTIFIER TO dest = IDENTIFIER disclosure = disclosure_suffix
    { mk_node (MoveCorresponding (src, dest, disclosure)) $startpos $endpos }
  | MOVE src = operand TO dest = operand WITH_KW DISCLOSURE
    { mk_node (MoveDisclosureStmt (mk_node src $startpos(src) $endpos(src), dest))
              $startpos $endpos }
  | DISCLOSE src = operand TO dest = operand
    { mk_node (MoveDisclosureStmt (mk_node src $startpos(src) $endpos(src), dest))
              $startpos $endpos }
  | DISCLOSE _dest = operand FROM _src = operand
    { raise_semantic "CABOL-DISCLOSURE-DIRECTION" $startpos $endpos
        "DISCLOSE target FROM source is invalid. Use DISCLOSE source TO target or MOVE source TO target WITH DISCLOSURE." }
  | MOVE src = operand TO dest = operand
    { mk_node (MoveStmt (mk_node src $startpos(src) $endpos(src), dest))
              $startpos $endpos }

disclosure_suffix:
  | WITH_KW DISCLOSURE { true }
  | { false }

(* ADD/SUBTRACT/COMPUTE: two forms each.
   - Bare form: no error handlers, no END-xxx terminator.
   - Scoped form: at least one error handler, terminated by END-xxx.
     The size_error_handlers rule requires at least one of ON SIZE ERROR
     or NOT ON SIZE ERROR, eliminating the shift/reduce conflict on NOT:
     if NOT follows the operands, it unambiguously starts
     NOT ON SIZE ERROR. *)

add_statement:
  | ADD src = operand TO dest = operand disclosure = disclosure_suffix
    { mk_node (AddStmt { source = mk_node src $startpos(src) $endpos(src);
                          dest;
                          disclosure;
                          on_size_error = None;
                          not_on_size_error = None }) $startpos $endpos }
  | ADD src = operand TO dest = operand disclosure = disclosure_suffix
    handlers = size_error_handlers
    END_ADD
    { let (ose, nose) = handlers in
      mk_node (AddStmt { source = mk_node src $startpos(src) $endpos(src);
                          dest;
                          disclosure;
                          on_size_error = ose;
                          not_on_size_error = nose }) $startpos $endpos }

subtract_statement:
  | SUBTRACT src = operand FROM dest = operand disclosure = disclosure_suffix
    { mk_node (SubtractStmt { source = mk_node src $startpos(src) $endpos(src);
                               dest;
                               disclosure;
                               on_size_error = None;
                               not_on_size_error = None }) $startpos $endpos }
  | SUBTRACT src = operand FROM dest = operand disclosure = disclosure_suffix
    handlers = size_error_handlers
    END_SUBTRACT
    { let (ose, nose) = handlers in
      mk_node (SubtractStmt { source = mk_node src $startpos(src) $endpos(src);
                               dest;
                               disclosure;
                               on_size_error = ose;
                               not_on_size_error = nose }) $startpos $endpos }

compute_statement:
  (* #152 — multi-target COMPUTE: `COMPUTE A B C = expr` binds
     the expression result into every target. The first target
     stays in [dest] for back-compat with downstream sites that
     only ever cared about one target; the rest go into
     [extra_dests] and the CPS lowering MOVE-shadows them. *)
  | COMPUTE dest = IDENTIFIER extra_dests = list(IDENTIFIER)
    EQUAL expr = arithmetic_expression
    { mk_node (ComputeStmt { dest; extra_dests; expr;
                              on_size_error = None;
                              not_on_size_error = None }) $startpos $endpos }
  | COMPUTE dest = IDENTIFIER extra_dests = list(IDENTIFIER)
    EQUAL expr = arithmetic_expression
    handlers = size_error_handlers
    END_COMPUTE
    { let (ose, nose) = handlers in
      mk_node (ComputeStmt { dest; extra_dests; expr;
                              on_size_error = ose;
                              not_on_size_error = nose }) $startpos $endpos }

(* Size error handlers: at least one of ON SIZE ERROR or NOT ON SIZE ERROR
   must be present. This avoids a shift/reduce conflict between the bare
   statement form and the scoped form when NOT is the lookahead token. *)
size_error_handlers:
  | ose = on_size_error_clause nose = option(not_on_size_error_clause)
    { (Some ose, nose) }
  | nose = not_on_size_error_clause
    { (None, Some nose) }

on_size_error_clause:
  | ON SIZE ERROR stmts = nonempty_list(statement)
    { stmts }

not_on_size_error_clause:
  | NOT ON SIZE ERROR stmts = nonempty_list(statement)
    { stmts }

inspect_statement:
  | INSPECT target = IDENTIFIER
    TALLYING counter = IDENTIFIER
    FOR what = inspect_for
    { mk_node (InspectStmt { target; tallying = counter; for_what = what })
              $startpos $endpos }
  | INSPECT target = IDENTIFIER
    REPLACING mode = inspect_replacing_mode
    search = operand BY replacement = operand
    { mk_node (InspectReplacingStmt { target; replacing = mode;
                                       search; replacement })
              $startpos $endpos }

inspect_for:
  | id = IDENTIFIER { InspectIdentifier id }
  | ANY ASSET OF id = IDENTIFIER { InspectAnyAsset id }
  | ALL id = IDENTIFIER { InspectAll id }

inspect_replacing_mode:
  | ALL { ReplacingAll }
  | FIRST { ReplacingFirst }
  | LEADING { ReplacingLeading }

validate_statement:
  | VALIDATE SIGNATURE OF id = IDENTIFIER
    { mk_node (ValidateStmt (ValidateSignature id)) $startpos $endpos }
  | VALIDATE SIGNATURES OF signers = identifier_csv
      flags = option(signature_where_clause)
      AT LEAST threshold = operand
    {
      mk_node (ValidateStmt (ValidateSignatureThreshold {
        threshold_signers = signers;
        threshold_present_flags = flags;
        threshold_at_least = threshold;
      })) $startpos $endpos
    }
  | VALIDATE TIME_RANGE IS AFTER id = IDENTIFIER
    { mk_node (ValidateStmt (ValidateTimeAfter id)) $startpos $endpos }
  | VALIDATE TIME_RANGE IS BEFORE id = IDENTIFIER
    { mk_node (ValidateStmt (ValidateTimeBefore id)) $startpos $endpos }
  | VALIDATE TIME_RANGE IS AT OR BEFORE bound = operand
    {
      (* T-C gap-closure 2026-10-03: the inclusive upper-bound fence.
         The shared validate_type ADT lives in src/common/ast.ml, which
         is outside this lane's ACL, so the new spelling desugars into
         the [validate-time-at-or-before] fence primitive of the CALL
         registry (src/cps/transform.ml). Semantics (WO-T-C): the tx
         validity range's effective inclusive upper endpoint must be
         <= the bound; a non-finite (NegInf / PosInf) upper bound makes
         the fence FALSE — fail-closed, never a wall clock, never a
         sentinel integer. The strict mirror [IS BEFORE] keeps its
         existing ValidateTimeBefore lowering unchanged. *)
      mk_node
        (CallStmt { call_target = CallLiteral "validate-time-at-or-before";
                    using_params = [ bound ];
                    returning = None })
        $startpos $endpos }
  | VALIDATE validity_range = IDENTIFIER end_kw IS AFTER id = IDENTIFIER
    {
      expect_keyword ~startpos:$startpos ~endpos:$endpos "VALIDITY-RANGE" validity_range;
      mk_node (ValidateStmt (ValidateRangeEndAfter id)) $startpos $endpos
    }

signature_where_clause:
  | WHERE flags = identifier_csv { flags }

identifier_csv:
  | ids = separated_nonempty_list(COMMA_DELIM, IDENTIFIER) { ids }

assert_statement:
  | ASSERT atype = assert_clause reason = option(because_clause)
    {
      let atype = match reason with
        | Some msg -> AssertWithReason (atype, msg)
        | None -> atype
      in
      mk_node (AssertStmt atype) $startpos $endpos
    }

assert_clause:
  | CONTINUING OUTPUT n = INTEGER_LITERAL AT SCRIPT_HASH id = IDENTIFIER
      clauses = list(continuing_assert_clause)
    { AssertContinuingOutput (n, id, clauses) }
  | OUTPUT n = INTEGER_LITERAL HAS_VALUE id = IDENTIFIER
    { AssertOutputHasValue (n, id) }
  | OUTPUT n = INTEGER_LITERAL HAS_DATUM id = IDENTIFIER
    { AssertOutputHasDatum (n, id) }
  | OUTPUT n = INTEGER_LITERAL HAS_DATUM FROM source = IDENTIFIER
      replacements = option(datum_replacement_clause)
    { AssertOutputDatumFrom (n, source, opt_value replacements) }
  | OUTPUT n = INTEGER_LITERAL MATCHES id = IDENTIFIER
    { AssertOutputMatches (n, id) }
  | OUTPUT n = INTEGER_LITERAL AT SCRIPT_HASH id = IDENTIFIER
    { AssertOutputAtScriptHash (n, id) }
  | MINTED_VALUE IS id = IDENTIFIER
    { AssertMintedValue id }
  | TX_INPUT AT SCRIPT_HASH id = IDENTIFIER
    { AssertTxInputAtScriptHash id }

continuing_assert_clause:
  | COUNT expected = blaster_int_expr
    { ContinuingCount expected }
  | HAS_DATUM FROM source = IDENTIFIER
      replacements = option(datum_replacement_clause)
    { ContinuingDatumFrom (source, opt_value replacements) }
  | HAS_VALUE policy = operand name = operand IS expected = operand
    { ContinuingValue (policy, name, expected) }

datum_replacement_clause:
  | REPLACING replacements = nonempty_list(datum_replacement)
    { replacements }

datum_replacement:
  | field = IDENTIFIER BY value = operand
    { { replace_field = field; replace_value = value } }
  | field = IDENTIFIER
    { { replace_field = field; replace_value = OpIdentifier field } }

reject_statement:
  | REJECT reason = option(because_clause)
    { mk_node (RejectStmt reason) $startpos $endpos }
  | REJECT_TRANSACTION reason = option(because_clause) code = reject_code_clause
    { mk_node (RejectTransactionStmt { reject_reason = reason; reject_code = code })
              $startpos $endpos }

reject_code_clause:
  | CODE code = STRING_LITERAL { code }

goback_statement:
  | GOBACK RETURNING value = operand
    { mk_node (GobackStmt (Some value)) $startpos $endpos }
  | GOBACK
    { mk_node (GobackStmt None) $startpos $endpos }

accept_statement:
  | ACCEPT
    { mk_node AcceptStmt $startpos $endpos }

exit_circuit_statement:
  | EXIT_CIRCUIT
    { mk_node ExitCircuitStmt $startpos $endpos }

display_statement:
  | DISPLAY value = operand
    { mk_node (DisplayStmt value) $startpos $endpos }

string_statement:
  | STRING
    sources = nonempty_list(string_source)
    INTO target = IDENTIFIER
    pointer = option(string_pointer_clause)
    END_STRING
    { mk_node (StringStmt { sources; target; string_pointer = pointer }) $startpos $endpos }

string_pointer_clause:
  | WITH_KW POINTER pointer = IDENTIFIER { pointer }
  | POINTER pointer = IDENTIFIER { pointer }

string_source:
  | op = operand DELIMITED BY delimiter = operand
    { (op, Some (DelimitedBy delimiter)) }
  | op = operand DELIMITED BY SIZE
    { (op, Some DelimitedSize) }
  | op = operand
    { (op, None) }

unstring_statement:
  | UNSTRING source = operand
    DELIMITED BY delimiters = separated_nonempty_list(OR, operand)
    INTO targets = nonempty_list(IDENTIFIER)
    opts = unstring_options
    END_UNSTRING
    { let (unstring_pointer, tallying) = opts in
      mk_node (UnstringStmt { source; delimiters; targets; unstring_pointer; tallying }) $startpos $endpos }

unstring_options:
  | opts = list(unstring_option)
    { List.fold_left
        (fun (pointer, tallying) opt ->
          match opt with
          | `Pointer p -> (Some p, tallying)
          | `Tallying t -> (pointer, Some t))
        (None, None) opts }

unstring_option:
  | pointer = string_pointer_clause { `Pointer pointer }
  | TALLYING counter = IDENTIFIER { `Tallying counter }
  | TALLYING IN counter = IDENTIFIER { `Tallying counter }

set_statement:
  | SET id = IDENTIFIER TO value = operand
    { mk_node (SetStmt (SetIndex (id, value))) $startpos $endpos }
  | SET id = IDENTIFIER TO TRUE
    { mk_node (SetStmt (SetCondition (id, true))) $startpos $endpos }
  | SET id = IDENTIFIER TO FALSE
    { mk_node (SetStmt (SetCondition (id, false))) $startpos $endpos }

search_statement:
  | SEARCH table = IDENTIFIER
    varying = option(search_varying)
    at_end = search_at_end
    when_clauses = nonempty_list(search_when)
    END_SEARCH
    { mk_node (SearchStmt (SearchBasic {
        table_name = table;
        varying = varying;
        at_end = at_end;
        when_clauses = when_clauses
      })) $startpos $endpos }
  | SEARCH ALL table = IDENTIFIER
    at_end = search_at_end
    when_clause = search_when
    END_SEARCH
    { mk_node (SearchStmt (SearchAll {
        table_name = table;
        at_end = at_end;
        when_clause = when_clause
      })) $startpos $endpos }

search_varying:
  | VARYING id = IDENTIFIER { id }

search_at_end:
  | { [] } (* AT END is optional *)
  | AT END stmts = nonempty_list(statement) { stmts }

search_when:
  | WHEN cond = condition stmts = nonempty_list(statement)
    { (cond, stmts) }

call_statement:
  | CALL target = call_target 
    params = option(call_using_clause)
    ret = option(call_returning_clause)
    { let using_params = Option.value params ~default:[] in
      let returning = ret in
      mk_node (CallStmt { call_target = target; using_params; returning }) $startpos $endpos }

call_target:
  | lit = STRING_LITERAL { CallLiteral lit }
  | id = IDENTIFIER { CallIdentifier id }

call_using_clause:
  | USING params = nonempty_list(operand) { params }

call_returning_clause:
  | RETURNING id = IDENTIFIER { id }

because_clause:
  | BECAUSE lit = STRING_LITERAL { lit }

/* Conditions */
condition:
  | c = condition_term { c }
  | c1 = condition AND c2 = condition
    { mk_node (CondAnd (c1, c2)) $startpos $endpos }
  | c1 = condition OR c2 = condition
    { mk_node (CondOr (c1, c2)) $startpos $endpos }

condition_term:
  | left = arithmetic_expression op = comparison_op right = arithmetic_expression
    { mk_node (CondCompare (left, op, right)) $startpos $endpos }
  | id1 = IDENTIFIER CONTAINS op = operand
    { mk_node (CondContainsOp (id1, op)) $startpos $endpos }
  | op = operand IN arr = IDENTIFIER
    { mk_node (CondIn (op, arr)) $startpos $endpos }
  | NOT c = condition_term
    { mk_node (CondNot c) $startpos $endpos }
  | TRUE
    { mk_node CondTrue $startpos $endpos }
  | FALSE
    { mk_node CondFalse $startpos $endpos }
  | LPAREN c = condition RPAREN
    { c }
  | id = IDENTIFIER
    { (* Level 88 condition name used as a boolean condition.
         Note: this and the FUNCTION-call branch below together
         create ~150 benign reduce/reduce conflicts with
         operand -> IDENTIFIER / operand -> FUNCTION ... . Menhir's
         default resolution (prefer EARLIER production in this file)
         correctly picks condition_term whenever the lookahead is a
         statement-terminator (REJECT, ACCEPT, END_IF, AND, OR,
         RPAREN of an outer condition, …) and picks operand /
         arithmetic_expression whenever the lookahead is a
         comparison_op (IS, EQUAL, LESS_THAN, …) — keeping both
         the bare-condition form and the legacy
         "IS EQUAL TO TRUE/FALSE" form parsing correctly. The
         choice IS load-bearing: if a future grammar change moves
         operand / arithmetic_expression rules ABOVE these
         condition_term branches in the file, bare conditions
         like `IF FOO REJECT` or `IF FUNCTION VERIFY-…(...) REJECT`
         silently start failing to parse. The condbool_surface_test
         regression contract guards against that drift. *)
      mk_node (CondIdentifier (id, "")) $startpos $endpos }
  | FUNCTION fname = IDENTIFIER LPAREN args = separated_list(COMMA_DELIM, operand) RPAREN
    { (* #123 — bare FUNCTION-call as condition. Syntactic sugar
         for `FUNCTION fname(args) IS EQUAL TO TRUE`, lowered as
         CondCompare(fn, Equal, OpBool true). The transform_condition
         short-circuit then strips the wrapper and uses [fn]'s Bool
         result directly. Lets sig-verify-style builtins be written
         as `IF FUNCTION VERIFY-…(...) REJECT END-IF` instead of the
         older `IS EQUAL TO TRUE/FALSE` wart. NOT FUNCTION ... is
         picked up by the existing `NOT condition_term` branch. *)
      let fn_op = OpFunctionCall (fname, args) in
      let fn_ae = mk_node (AEOperand fn_op) $startpos $endpos in
      let true_ae = mk_node (AEOperand (OpBool true)) $startpos $endpos in
      mk_node (CondCompare (fn_ae, Equal, true_ae)) $startpos $endpos }

comparison_op:
  | IS EQUAL TO { Equal }
  | IS NOT EQUAL TO { NotEqual }
  | IS NOT EQUAL { NotEqual }
  | NOT EQUAL TO { NotEqual }
  | NOT EQUAL { NotEqual }
  | EQUAL { Equal }
  | IS LESS_THAN { LessThan }
  | IS LESS THAN { LessThan }
  | IS NOT LESS_THAN { NotLessThan }
  | IS NOT LESS THAN { NotLessThan }
  | LESS_THAN { LessThan }
  | LESS_EQUAL { NotGreaterThan }  /* <= is equivalent to NOT GREATER THAN */
  | IS GREATER_THAN { GreaterThan }
  | IS GREATER THAN { GreaterThan }
  | IS NOT GREATER_THAN { NotGreaterThan }
  | IS NOT GREATER THAN { NotGreaterThan }
  | GREATER_THAN { GreaterThan }
  | GREATER_EQUAL { NotLessThan }  /* >= is equivalent to NOT LESS THAN */

/* Arithmetic expressions */
arithmetic_expression:
  | op = operand
    { mk_node (AEOperand op) $startpos $endpos }
  | LENGTH OF id = IDENTIFIER
    { mk_node (AELengthOf id) $startpos $endpos }
  | LENGTH_OF id = IDENTIFIER
    { mk_node (AELengthOf id) $startpos $endpos }
  | left = arithmetic_expression PLUS right = arithmetic_expression
    { mk_node (AEBinary (left, Add, right)) $startpos $endpos }
  | left = arithmetic_expression MINUS right = arithmetic_expression
    { mk_node (AEBinary (left, Subtract, right)) $startpos $endpos }
  | left = arithmetic_expression MULTIPLY right = arithmetic_expression
    { mk_node (AEBinary (left, Multiply, right)) $startpos $endpos }
  | left = arithmetic_expression DIVIDE right = arithmetic_expression
    { mk_node (AEBinary (left, Divide, right)) $startpos $endpos }
  (* M-C: COBOL word-form integer modulo. Same multiplicative tier as
     * and /; desugars to the canonical FUNCTION MOD-INTEGER tree via
     [mc_desugar_mod], which also rejects literal-zero divisors
     (PARSE-040) and compound operands (PARSE-039) at parse time. *)
  | left = arithmetic_expression _m = MOD right = arithmetic_expression
    { mc_desugar_mod left right $startpos(_m) $endpos(_m) $startpos $endpos }
  | LPAREN expr = arithmetic_expression RPAREN
    { expr }

/* Operands */
operand:
  | id = IDENTIFIER { OpIdentifier id }
  | field = IDENTIFIER OF rest = qualified_chain { 
      match rest with
      | [record] -> OpQualified (field, record)
      | _ -> OpQualifiedMulti (field, rest)
    }
  | arr = IDENTIFIER LPAREN indices = separated_nonempty_list(COMMA_DELIM, operand) RPAREN 
    { OpArrayAccess (arr, indices) }
  | field = IDENTIFIER OF record = IDENTIFIER LPAREN indices = separated_nonempty_list(COMMA_DELIM, operand) RPAREN
    { OpQualifiedArray (field, record, indices) }
  | FUNCTION fname = IDENTIFIER LPAREN args = separated_list(COMMA_DELIM, operand) RPAREN
    { OpFunctionCall (fname, args) }
  | lit = STRING_LITERAL { OpLiteral lit }
  | n = INTEGER_LITERAL { OpInteger n }
  (* TRUE / FALSE in operand position — needed so CALL can pass Bool
     flags to UPLC builtins (integer-to-bytestring's endianness etc.). *)
  | TRUE  { OpBool true }
  | FALSE { OpBool false }
  (* Level tokens that the lexer may emit for integers in the first 20 columns.
     In PROCEDURE DIVISION, these are just integer literals. *)
  | LEVEL01 { OpInteger 1 }
  | LEVEL05 { OpInteger 5 }
  | LEVEL10 { OpInteger 10 }
  | LEVEL15 { OpInteger 15 }
  | LEVEL20 { OpInteger 20 }
  | LEVEL25 { OpInteger 25 }
  | LEVEL77 { OpInteger 77 }
  | LEVEL88 { OpInteger 88 }
  | ZERO { OpInteger 0 }
  | ZEROS { OpInteger 0 }
  | ZEROES { OpInteger 0 }
  | SPACES { OpLiteral "" }
  | LOW_VALUES { OpIdentifier "LOW-VALUES" }

/* Helper for nested OF chains */
qualified_chain:
  | id = IDENTIFIER { [id] }
  | id = IDENTIFIER OF rest = qualified_chain { id :: rest }

%%
