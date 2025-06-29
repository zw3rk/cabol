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
%}

/* Token declarations */
%token IDENTIFICATION DIVISION CONTRACT_ID AUTHOR VERSION DATE_WRITTEN CONTRACT_HASH MINTING_POLICY_OF
%token ENVIRONMENT CONFIGURATION SECTION SPECIAL_NAMES DECIMAL_POINT IS COMMA
%token ON_CHAIN_IO REFERENCE_SCRIPT_CONTROL REFERENCE_INPUT_CONTROL SELECT ASSIGN TO SCRIPT_HASH UTXO_REFERENCE
%token DATA WORKING_STORAGE LINKAGE
%token PICTURE PIC USAGE DISPLAY COMP_5 BINARY OCCURS TIMES INDEXED BY VALUE ZERO ZEROS ZEROES REDEFINES
%token STAKE_CREDENTIAL REWARD_ADDRESS
%token PROCEDURE IF ELSE END_IF EVALUATE WHEN OTHER END_EVALUATE PERFORM VARYING FROM UNTIL END_PERFORM
%token MOVE ADD SUBTRACT COMPUTE INSPECT TALLYING FOR ANY ASSET OF
%token STRING UNSTRING DELIMITED INTO END_STRING END_UNSTRING SIZE
%token VALIDATE SIGNATURE TIME_RANGE AFTER BEFORE ASSERT OUTPUT HAS_VALUE HAS_DATUM MATCHES MINTED_VALUE
%token REJECT GOBACK ACCEPT RETURNING BECAUSE END CONTRACT NOT CONTAINS IN AND OR TRUE FALSE FUNCTION ALL
%token DOT PLUS MINUS MULTIPLY DIVIDE EQUAL LESS_THAN GREATER_THAN LESS_EQUAL GREATER_EQUAL LESS GREATER THAN LPAREN RPAREN COMMA_DELIM
%token COPY REPLACING
%token LEVEL77 LEVEL01 LEVEL05 LEVEL10 LEVEL15 LEVEL20 LEVEL25 LEVEL88
%token <string> IDENTIFIER
%token <string> STRING_LITERAL
%token <int> INTEGER_LITERAL
%token <string> PICTURE_STRING
%token EOF

/* Operator precedence and associativity */
%left OR
%left AND
%nonassoc IN
%nonassoc EQUAL LESS_THAN GREATER_THAN
%left PLUS MINUS
%left MULTIPLY DIVIDE
%nonassoc NOT

/* Start symbol */
%start <Cabol_common.Ast.program> program

%%

/* Top-level program structure */
program:
  | id_div = identification_division
    env_div = environment_division
    data_div = data_division
    proc_div = procedure_division
    END CONTRACT end_name = IDENTIFIER DOT
    EOF
    { { identification = id_div;
        environment = env_div;
        data = data_div;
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
    { mk_node { contract_id; author; version; date_written; 
                contract_hash; minting_policy } $startpos $endpos }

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

/* ENVIRONMENT DIVISION */
environment_division:
  | ENVIRONMENT DIVISION DOT
    config_sec = option(configuration_section)
    onchain_io = option(on_chain_io_section)
    { let decimal_comma = match config_sec with
        | Some true -> true
        | _ -> false in
      let (scripts, inputs) = match onchain_io with
        | Some (s, i) -> (s, i)
        | None -> ([], []) in
      mk_node { decimal_point_is_comma = decimal_comma;
                reference_scripts = scripts;
                reference_inputs = inputs } $startpos $endpos }

configuration_section:
  | CONFIGURATION SECTION DOT
    special = option(special_names_paragraph)
    { match special with
      | Some b -> b
      | None -> false }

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
    stmts = list(select_utxo_statement)
    { stmts }

select_script_statement:
  | SELECT id = IDENTIFIER ASSIGN TO SCRIPT_HASH hash = STRING_LITERAL DOT
    { SelectScript (id, hash) }

select_utxo_statement:
  | SELECT id = IDENTIFIER ASSIGN TO UTXO_REFERENCE ref = STRING_LITERAL DOT
    { SelectUtxo (id, ref) }

/* DATA DIVISION */
data_division:
  | DATA DIVISION DOT
    ws = option(working_storage_section)
    link = option(linkage_section)
    { mk_node { working_storage = opt_value ws;
                linkage_records = opt_value link } $startpos $endpos }

working_storage_section:
  | WORKING_STORAGE SECTION DOT
    entries = list(data_entry)
    { entries }

linkage_section:
  | LINKAGE SECTION DOT
    records = list(linkage_record)
    { records }


linkage_record:
  | LEVEL01 name = record_name DOT
    entries = list(data_entry_non_01)
    { let loc = {
        filename = $startpos.Lexing.pos_fname;
        line_start = $startpos.Lexing.pos_lnum;
        line_end = $endpos.Lexing.pos_lnum;
        col_start = $startpos.Lexing.pos_cnum - $startpos.Lexing.pos_bol;
        col_end = $endpos.Lexing.pos_cnum - $endpos.Lexing.pos_bol;
      } in
      (name, loc, entries) }
  | n = INTEGER_LITERAL name = record_name DOT
    entries = list(data_entry_non_01)
    { if n = 1 then 
        let loc = {
          filename = $startpos.Lexing.pos_fname;
          line_start = $startpos.Lexing.pos_lnum;
          line_end = $endpos.Lexing.pos_lnum;
          col_start = $startpos.Lexing.pos_cnum - $startpos.Lexing.pos_bol;
          col_end = $endpos.Lexing.pos_cnum - $endpos.Lexing.pos_bol;
        } in
        (name, loc, entries) 
      else failwith "Expected 01 level" }

record_name:
  | id = IDENTIFIER { id }

(* Data entries that are not 01 level *)
data_entry_non_01:
  | desc = data_description_entry_non_01 { desc }
  | cond = condition_name_entry { cond }

data_description_entry_non_01:
  | level = level_number_non_01
    name = IDENTIFIER
    redefines = option(redefines_clause)
    pic = option(pic_clause)
    usage = option(usage_clause)
    occurs = option(occurs_clause)
    value = option(value_clause)
    DOT
    { mk_node (DataDescription { level; name; picture = pic; usage; occurs; value; redefines })
              $startpos $endpos }

level_number_non_01:
  | LEVEL77 { Level77 }
  | LEVEL05 { Level05 }  
  | LEVEL10 { Level10 }
  | LEVEL15 { Level15 }
  | LEVEL20 { Level20 }
  | LEVEL25 { Level25 }
  | n = INTEGER_LITERAL { 
      match n with
      | 77 -> Level77
      | 5 -> Level05
      | 10 -> Level10
      | 15 -> Level15
      | 20 -> Level20
      | 25 -> Level25
      | _ -> failwith (Printf.sprintf "Invalid non-01 level number: %d" n)
    }

data_entry:
  | desc = data_description_entry { desc }
  | cond = condition_name_entry { cond }

data_description_entry:
  | level = level_number
    name = IDENTIFIER
    redefines = option(redefines_clause)
    pic = option(pic_clause)
    usage = option(usage_clause)
    occurs = option(occurs_clause)
    value = option(value_clause)
    DOT
    { mk_node (DataDescription { level; name; picture = pic; usage; occurs; value; redefines })
              $startpos $endpos }

condition_name_entry:
  | LEVEL88 name = IDENTIFIER VALUE IS lit = STRING_LITERAL DOT
    { mk_node (ConditionName { name; value = lit }) $startpos $endpos }
  | LEVEL88 name = IDENTIFIER VALUE lit = STRING_LITERAL DOT
    { mk_node (ConditionName { name; value = lit }) $startpos $endpos }

level_number:
  | LEVEL77 { Level77 }
  | LEVEL01 { Level01 }
  | LEVEL05 { Level05 }
  | LEVEL10 { Level10 }
  | LEVEL15 { Level15 }
  | LEVEL20 { Level20 }
  | LEVEL25 { Level25 }
  | n = INTEGER_LITERAL { 
      match n with
      | 77 -> Level77
      | 1 -> Level01
      | 5 -> Level05
      | 10 -> Level10
      | 15 -> Level15
      | 20 -> Level20
      | 25 -> Level25
      | _ -> failwith (Printf.sprintf "Invalid level number: %d" n)
    }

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
  | STAKE_CREDENTIAL { Blockchain StakeCredential }
  | REWARD_ADDRESS { Blockchain RewardAddress }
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
      | "STAKE-CREDENTIAL" -> Blockchain StakeCredential
      | "REWARD-ADDRESS" -> Blockchain RewardAddress
      | _ -> failwith (Printf.sprintf "Unknown usage type: %s" id)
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
  | ZERO { OpInteger 0 }
  | ZEROS { OpInteger 0 }
  | ZEROES { OpInteger 0 }

/* PROCEDURE DIVISION */
procedure_division:
  | PROCEDURE DIVISION DOT
    paras = list(paragraph)
    { mk_node { paragraphs = paras } $startpos $endpos }

paragraph:
  | name = IDENTIFIER DOT
    sents = list(sentence)
    { mk_node { name; sentences = sents } $startpos $endpos }

sentence:
  | stmts = nonempty_list(statement) DOT
    { stmts }

statement:
  | s = if_statement { s }
  | s = evaluate_statement { s }
  | s = perform_statement { s }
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

evaluate_statement:
  | EVALUATE expr = evaluate_expr
    when_clauses = when_clause_list
    END_EVALUATE
    { let (clauses, other) = when_clauses in
      mk_node (EvaluateStmt { expr;
                              when_clauses = clauses;
                              when_other = other }) $startpos $endpos }

evaluate_expr:
  | id = IDENTIFIER { id }
  | TRUE { "TRUE" }
  | FALSE { "FALSE" }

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
  | cond = condition { mk_node (Condition cond) $startpos $endpos }

perform_statement:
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

move_statement:
  | MOVE src = operand TO dest = IDENTIFIER
    { mk_node (MoveStmt (mk_node src $startpos(src) $endpos(src), dest)) 
              $startpos $endpos }

add_statement:
  | ADD src = operand TO dest = IDENTIFIER
    { mk_node (AddStmt (mk_node src $startpos(src) $endpos(src), dest)) 
              $startpos $endpos }

subtract_statement:
  | SUBTRACT src = operand FROM dest = IDENTIFIER
    { mk_node (SubtractStmt (mk_node src $startpos(src) $endpos(src), dest)) 
              $startpos $endpos }

compute_statement:
  | COMPUTE dest = IDENTIFIER EQUAL expr = arithmetic_expression
    { mk_node (ComputeStmt (dest, expr)) $startpos $endpos }

inspect_statement:
  | INSPECT target = IDENTIFIER
    TALLYING counter = IDENTIFIER
    FOR what = inspect_for
    { mk_node (InspectStmt { target; tallying = counter; for_what = what })
              $startpos $endpos }

inspect_for:
  | id = IDENTIFIER { InspectIdentifier id }
  | ANY ASSET OF id = IDENTIFIER { InspectAnyAsset id }
  | ALL id = IDENTIFIER { InspectAll id }

validate_statement:
  | VALIDATE SIGNATURE OF id = IDENTIFIER
    { mk_node (ValidateStmt (ValidateSignature id)) $startpos $endpos }
  | VALIDATE TIME_RANGE IS AFTER id = IDENTIFIER
    { mk_node (ValidateStmt (ValidateTimeAfter id)) $startpos $endpos }
  | VALIDATE TIME_RANGE IS BEFORE id = IDENTIFIER
    { mk_node (ValidateStmt (ValidateTimeBefore id)) $startpos $endpos }

assert_statement:
  | ASSERT OUTPUT n = INTEGER_LITERAL HAS_VALUE id = IDENTIFIER
    { mk_node (AssertStmt (AssertOutputHasValue (n, id))) $startpos $endpos }
  | ASSERT OUTPUT n = INTEGER_LITERAL HAS_DATUM id = IDENTIFIER
    { mk_node (AssertStmt (AssertOutputHasDatum (n, id))) $startpos $endpos }
  | ASSERT OUTPUT n = INTEGER_LITERAL MATCHES id = IDENTIFIER
    { mk_node (AssertStmt (AssertOutputMatches (n, id))) $startpos $endpos }
  | ASSERT MINTED_VALUE IS id = IDENTIFIER
    { mk_node (AssertStmt (AssertMintedValue id)) $startpos $endpos }

reject_statement:
  | REJECT reason = option(because_clause)
    { mk_node (RejectStmt reason) $startpos $endpos }

goback_statement:
  | GOBACK RETURNING value = operand
    { mk_node (GobackStmt (Some value)) $startpos $endpos }
  | GOBACK
    { mk_node (GobackStmt None) $startpos $endpos }

accept_statement:
  | ACCEPT
    { mk_node AcceptStmt $startpos $endpos }

display_statement:
  | DISPLAY value = operand
    { mk_node (DisplayStmt value) $startpos $endpos }

string_statement:
  | STRING
    sources = nonempty_list(string_source)
    INTO target = IDENTIFIER
    END_STRING
    { mk_node (StringStmt { sources; target; string_pointer = None }) $startpos $endpos }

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
    END_UNSTRING
    { mk_node (UnstringStmt { source; delimiters; targets; unstring_pointer = None; tallying = None }) $startpos $endpos }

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
    { (* Single identifier - likely a level 88 condition name *)
      mk_node (CondIdentifier (id, "")) $startpos $endpos }
  | field = IDENTIFIER OF rest = qualified_chain
    { (* Qualified condition - convert to comparison *)
      let op = match rest with
        | [record] -> OpQualified (field, record)
        | _ -> OpQualifiedMulti (field, rest)
      in
      mk_node (CondCompare (
        mk_node (AEOperand op) $startpos $endpos,
        Equal,
        mk_node (AEOperand (OpIdentifier "TRUE")) $startpos $endpos
      )) $startpos $endpos }

comparison_op:
  | IS EQUAL TO { Equal }
  | IS NOT EQUAL TO { NotEqual }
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
  | left = arithmetic_expression PLUS right = arithmetic_expression
    { mk_node (AEBinary (left, Add, right)) $startpos $endpos }
  | left = arithmetic_expression MINUS right = arithmetic_expression
    { mk_node (AEBinary (left, Subtract, right)) $startpos $endpos }
  | left = arithmetic_expression MULTIPLY right = arithmetic_expression
    { mk_node (AEBinary (left, Multiply, right)) $startpos $endpos }
  | left = arithmetic_expression DIVIDE right = arithmetic_expression
    { mk_node (AEBinary (left, Divide, right)) $startpos $endpos }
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
  | field = IDENTIFIER IN record = IDENTIFIER { OpQualified (field, record) }
  | arr = IDENTIFIER LPAREN indices = separated_nonempty_list(COMMA_DELIM, operand) RPAREN 
    { OpArrayAccess (arr, indices) }
  | field = IDENTIFIER OF record = IDENTIFIER LPAREN indices = separated_nonempty_list(COMMA_DELIM, operand) RPAREN
    { OpQualifiedArray (field, record, indices) }
  | field = IDENTIFIER IN record = IDENTIFIER LPAREN indices = separated_nonempty_list(COMMA_DELIM, operand) RPAREN
    { OpQualifiedArray (field, record, indices) }
  | FUNCTION fname = IDENTIFIER LPAREN args = separated_list(COMMA_DELIM, operand) RPAREN
    { OpFunctionCall (fname, args) }
  | lit = STRING_LITERAL { OpLiteral lit }
  | n = INTEGER_LITERAL { OpInteger n }
  | ZERO { OpInteger 0 }
  | ZEROS { OpInteger 0 }
  | ZEROES { OpInteger 0 }

/* Helper for nested OF chains */
qualified_chain:
  | id = IDENTIFIER { [id] }
  | id = IDENTIFIER OF rest = qualified_chain { id :: rest }

%%