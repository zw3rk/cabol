(** Abstract Syntax Tree for CABOL language

    This module defines the AST types for the CABOL compiler. It follows the
    structure defined in the formal grammar specification. *)

(** {1 Location Information} *)

type loc = {
  filename : string;
  line_start : int;
  line_end : int;
  col_start : int;
  col_end : int;
}
(** Source location information for error reporting *)

val dummy_loc : loc
(** Create a dummy location for testing *)

val merge_loc : loc -> loc -> loc
(** Merge two locations to create a spanning location *)

type 'a node = { node : 'a; loc : loc }
(** Node with location information *)

(** {1 Basic Types} *)

type identifier = string
type literal = string
type integer = int
type picture_string = string

(** Level numbers for data items *)
type level_number =
  | Level77
  | Level01
  | Level05
  | Level10
  | Level15
  | Level20
  | Level25
  | Level88

(** Blockchain-specific usage types *)
type blockchain_usage =
  | PKH              (** Public Key Hash - PIC X(56) *)
  | PolicyId         (** Policy ID - PIC X(56) *)
  | TxHash           (** Transaction Hash - PIC X(64) *)
  | ScriptHash       (** Script Hash - PIC X(56) *)
  | AssetName        (** Asset Name - PIC X(64) *)
  | DatumHash        (** Datum Hash - PIC X(64) *)
  | Lovelace         (** ADA amount in lovelace - PIC S9(18) COMP-5 *)
  | TokenAmount      (** Token amount - PIC S9(18) COMP-5 *)
  | Timestamp        (** POSIX timestamp - PIC S9(18) COMP-5 *)
  | Slot             (** Slot number - PIC 9(10) COMP-5 *)
  | Epoch            (** Epoch number - PIC 9(5) COMP-5 *)
  | Bps              (** Basis points - PIC S9(18) COMP-5 *)
  | StakeCredential  (** Stake Credential - PIC X(56) *)
  | RewardAddress    (** Reward Address - PIC X(57) *)

(** Data usage types *)
type usage = 
  | Display 
  | Comp5 
  | Binary
  | Data
  | OctetVector
  | ComputationalX
  | Blockchain of blockchain_usage  (** New blockchain-specific types *)

(** {1 Expressions and Conditions} *)

(** Arithmetic operators *)
type arithmetic_op = Add | Subtract | Multiply | Divide

(** Comparison operators *)
type comparison_op =
  | Equal
  | NotEqual
  | LessThan
  | NotLessThan
  | GreaterThan
  | NotGreaterThan

(** Arithmetic expressions *)
type arithmetic_expr =
  | AEOperand of operand
  | AEBinary of arithmetic_expr node * arithmetic_op * arithmetic_expr node
  | AELengthOf of identifier
    (** LENGTH OF <id>: runtime length of a list-valued identifier. *)

and operand =
  | OpIdentifier of identifier
  | OpQualified of identifier * identifier (* field OF record *)
  | OpQualifiedMulti of
      identifier * identifier list (* field OF group OF record *)
  | OpLiteral of literal
  | OpInteger of integer
  | OpDecimal of integer * integer
    (** Decimal literal with an explicit decimal point ([1.5] is
        [OpDecimal (15, 1)]): the scaled integer value and its fraction
        scale. Lane 86 r29 (ADDENDUM 17(1)): literals align on the
        decimal point, so the scale travels with the literal. The
        scaled value always lies within +/- (2^62-1). *)
  | OpBool of bool
    (** TRUE / FALSE literal in operand position — used by CALL arg
        slots for builtins that take a Bool flag at the UPLC layer. *)
  | OpArrayAccess of identifier * operand list (* Array(idx1, idx2, ...) *)
  | OpQualifiedArray of
      identifier * identifier * operand list (* field OF record(idx1, idx2) *)
  | OpFunctionCall of identifier * operand list (* FUNCTION name(args) *)

(** Conditions for IF and PERFORM statements *)
type condition =
  | CondCompare of arithmetic_expr node * comparison_op * arithmetic_expr node
  | CondIdentifier of identifier * identifier (* identifier condition-name *)
  | CondQualified of
      identifier
      * identifier
      * identifier (* condition-name OF field OF record *)
  | CondContains of identifier * identifier
  | CondContainsOp of
      identifier * operand (* list CONTAINS item (with array access) *)
  | CondIn of operand * identifier (* item IN array *)
  | CondNot of condition node (* NOT condition *)
  | CondAnd of condition node * condition node (* condition AND condition *)
  | CondOr of condition node * condition node (* condition OR condition *)
  | CondTrue (* TRUE literal *)
  | CondFalse (* FALSE literal *)

(** Value or condition for EVALUATE statements *)
type value_or_condition =
  | ValueCond of operand
  | Condition of condition node
  | RangeCond of operand * operand  (** WHEN low THRU high *)

(** {1 Data Descriptions} *)

(** Element type of a Plutus Map declared via [MAP-OF KEY TO VALUE].
    Each end is one of:
      BYTESTRING — Data Bytestring (PIC X-like)
      INTEGER    — Data Integer (PIC S9 COMP-5-like)
      DATA       — raw Data (Constr, Map, List, etc.) *)
type map_type =
  | MapBytestring
  | MapInteger
  | MapData

(** [map_decl] captures the (key, value) types of a MAP-OF
    declaration. v1 supports the flat product; future extension
    could allow nested maps as the value side
    ([MAP-OF BYTESTRING TO MAP-OF BYTESTRING TO INTEGER] etc.). *)
type map_decl = {
  key_type : map_type;
  value_type : map_type;
}

(** {1 Script purpose} *)

(** Script purpose determines the Plutus V3 ScriptInfo constructor *)
type script_purpose =
  | Spending   (** ScriptInfo Constr 1: spending validator *)
  | Minting    (** ScriptInfo Constr 0: minting policy *)
  | Certifying (** ScriptInfo Constr 3: certificate validator *)
  | Rewarding  (** ScriptInfo Constr 2: reward-withdrawal validator *)
  | Voting     (** ScriptInfo Constr 4: Conway voting validator *)
  | Proposing  (** ScriptInfo Constr 5: Conway proposing validator *)

(** Declared program purpose (EP-CABOL: explicit purpose, R1/R2/named). *)
type program_purpose =
  | No_context
  (** No paragraph, no LINKAGE context, no USING (R1). The compiled
      script ignores its argument. *)
  | Any_purpose
  (** [SCRIPT-PURPOSE. ANY.] (R2): raw context, no purpose check. *)
  | Named of script_purpose
  (** [SCRIPT-PURPOSE. <purpose>.]: accepts under its own shape. *)

(** Typed USAGE words of the locked surface (CBL-09) that name a Plutus
    Data shape. The boundary checks each as PasCard checks its type. *)
type declared_type =
  | DtInteger          (** USAGE INTEGER: an integer *)
  | DtPosixTime        (** USAGE POSIX-TIME: an integer *)
  | DtPosixTimeRange   (** USAGE POSIX-TIME-RANGE: the validity interval *)
  | DtByteString       (** USAGE BYTE-STRING: bytes (any length) *)
  | DtPaymentKeyHash   (** USAGE PAYMENT-KEY-HASH: 28 bytes *)

type data_description = {
  level : level_number;
  name : identifier;
  picture : picture_string option;
  usage : usage option;
  occurs : (integer * identifier option) option; (* times, indexed by *)
  value : operand option;
  redefines : identifier option; (* REDEFINES clause *)
  field_index : int option; (* FIELD-INDEX clause: explicit txInfo field position *)
  map_of : map_decl option;  (** MAP-OF KEY-TYPE TO VALUE-TYPE clause *)
  tag : (tag_clause * loc) option;
  (** TAG clause with its source span: [TAG n] or [TAG <purpose-word>]. *)
  optional_item : bool; (** OPTIONAL clause: Maybe wrapper. *)
  declared_type : declared_type option;
  (** The typed USAGE word the item was declared with, when it is one of
      the Plutus-typed words whose Data shape the boundary checks
      (the parser folds each into a shared [usage]; this keeps the word). *)
  occurs_dynamic : bool;
  (** [OCCURS DYNAMIC]: the item is a Data list of [declared_type]. *)
  occurs_depending : (int * identifier) option;
  (** [OCCURS lo TO hi TIMES DEPENDING ON cnt]: [(lo, cnt)]; [hi] is
      carried by [occurs] as [Some (hi, _)] and [occurs_dynamic] stays
      false. [None] for fixed and dynamic forms. *)
  subordinates : data_entry node list; (* Subordinate data items for group items *)
}
(** Data description entry *)

and tag_clause =
  | TagNumber of integer
  (** [TAG n]: Plutus Data constructor alternative. *)
  | TagPurpose of script_purpose
  (** [TAG SPENDING] (etc.): purpose word; only on the script-info group. *)

and condition_name = { cn_name : identifier; cn_value : literal }
(** Condition name entry (88 level) *)

(** Data entry can be regular or condition name *)
and data_entry =
  | DataDescription of data_description
  | ConditionName of condition_name

(** {1 Statements} *)

(** Statement types *)
type statement =
  | IfStmt of {
      condition : condition node;
      then_stmts : statement node list;
      else_stmts : statement node list option;
    }
  | EvaluateStmt of {
      expr : identifier;
      when_clauses : (value_or_condition node * statement node list) list;
      when_other : statement node list option;
    }
  | EvaluateMatchingStmt of {
      scrutinee : identifier;
      arms : when_constr_arm list;
      when_other : statement node list option;
    }
    (** [EVALUATE MATCHING <data-var>] — Constr pattern match.
        Each arm carries an integer tag, a list of identifier
        binds for the matching fields, and a body. Sugar over the
        [data-constr-tag] + [data-constr-field-*] CALL family. *)
  | PerformStmt of perform_stmt
  | MoveStmt of operand node * operand
  | MoveDisclosureStmt of operand node * operand
  | MoveCorresponding of identifier * identifier * bool
  | AddStmt of {
      source : operand node;
      dest : operand;
      disclosure : bool;
      rounded : bool;
      on_size_error : statement node list option;
      not_on_size_error : statement node list option;
    }
  | SubtractStmt of {
      source : operand node;
      dest : operand;
      disclosure : bool;
      rounded : bool;
      on_size_error : statement node list option;
      not_on_size_error : statement node list option;
    }
  | ComputeStmt of {
      dest : identifier;
      dest_rounded : bool;
      extra_dests : identifier list;
      extra_rounded : bool list;
      expr : arithmetic_expr node;
      on_size_error : statement node list option;
      not_on_size_error : statement node list option;
    }
  | InspectStmt of {
      target : identifier;
      tallying : identifier;
      for_what : inspect_for;
    }
  | InspectReplacingStmt of {
      target : identifier;
      replacing : inspect_replacing;
      search : operand;
      replacement : operand;
    }
  | ValidateStmt of validate_type
  | AssertStmt of assert_type
  | RejectStmt of literal option
  | RejectTransactionStmt of {
      reject_reason : literal option;
      reject_code : literal;
    }
  | GobackStmt of operand option (* GOBACK RETURNING value *)
  | AcceptStmt (* ACCEPT TRANSACTION *)
  | DisplayStmt of operand (* DISPLAY for debugging *)
  | StringStmt of string_stmt
  | UnstringStmt of unstring_stmt
  | SetStmt of set_stmt
  | SearchStmt of search_stmt
  | CallStmt of call_stmt
  | ExitCircuitStmt
  | ExitPerformStmt
  | ExitPerformCycleStmt
  | ContinueStmt

and when_constr_arm = {
  arm_tag : integer;
  arm_binds : identifier list;
  arm_stmts : statement node list;
}
(** One [WHEN CONSTR N (bind, ...) stmts] arm of an
    [EVALUATE MATCHING] block. *)

and inspect_for =
  | InspectIdentifier of identifier
  | InspectAnyAsset of identifier
  | InspectAll of identifier

and inspect_replacing =
  | ReplacingAll
  | ReplacingFirst
  | ReplacingLeading

and string_stmt = {
  sources : (operand * string_delimiter option) list;
  target : identifier;
  string_pointer : identifier option;
}

and string_delimiter =
  | DelimitedSize
  | DelimitedBy of operand

and unstring_stmt = {
  source : operand;
  delimiters : operand list;
  targets : identifier list;
  unstring_pointer : identifier option;
  tallying : identifier option;
}

and set_stmt =
  | SetIndex of identifier * operand (* SET index TO value *)
  | SetCondition of identifier * bool (* SET condition-name TO TRUE/FALSE *)

and search_stmt =
  | SearchBasic of {
      table_name : identifier;
      varying : identifier option; (* Optional VARYING clause *)
      at_end : statement node list;    (* AT END statements *)
      when_clauses : (condition node * statement node list) list; (* WHEN condition statements *)
    }
  | SearchAll of {
      table_name : identifier;
      at_end : statement node list;
      when_clause : condition node * statement node list; (* Single WHEN for SEARCH ALL *)
    }

and call_stmt = {
  call_target : call_target;
  using_params : operand list;
  returning : identifier option;
}

and call_target =
  | CallLiteral of string      (* CALL "function-name" *)
  | CallIdentifier of string   (* CALL identifier *)

and validate_type =
  | ValidateSignature of identifier
  | ValidateSignatureThreshold of signature_threshold
  | ValidateTimeAfter of identifier
  | ValidateTimeBefore of identifier
  | ValidateRangeEndAfter of identifier

and signature_threshold = {
  threshold_signers : identifier list;
  threshold_present_flags : identifier list option;
  threshold_at_least : operand;
}

and assert_type =
  | AssertWithReason of assert_type * literal
  | AssertOutputHasValue of integer * identifier
  | AssertOutputAtScriptHash of integer * identifier
    (** ASSERT OUTPUT N AT SCRIPT-HASH id — verifies the output's
        payment credential is a ScriptCredential hashing to id. *)
  | AssertOutputDatumConstr of integer * integer * operand list
    (** Internal output datum constructor comparison used after
        HAS-DATUM FROM replacement expansion. Checks the output's
        inline datum equals [Constr tag [<ops lifted to Data>]]. *)
  | AssertOutputHasDatum of integer * identifier
  | AssertOutputDatumFrom of integer * identifier * datum_replacement list
  | AssertOutputMatches of integer * identifier
  | AssertMintedValue of identifier
  | AssertTxInputAtScriptHash of identifier
    (** ASSERT TX-INPUT AT SCRIPT-HASH <id> — at least one
        txInfo.inputs entry has a Script payment credential whose
        hash matches the Data ByteString bound to <id>. *)
  | AssertContinuingOutput of integer * identifier * continuing_assert_clause list

and continuing_assert_clause =
  | ContinuingCount of operand
  | ContinuingDatumConstr of integer * operand list
  | ContinuingDatumFrom of identifier * datum_replacement list
  | ContinuingValue of operand * operand * operand

and datum_replacement = {
  replace_field : identifier;
  replace_value : operand;
}

and perform_stmt =
  | PerformParagraph of identifier
  | PerformThru of { from_para : identifier; to_para : identifier }
  | PerformVarying of {
      varying : identifier;
      from : operand node;
      by : operand node;
      until : condition node;
      body : statement node list;
    }
  | PerformUntil of {
      until : condition node;
      body : statement node list;
    }
  | PerformTimes of {
      count : operand node;
      body : statement node list;
    }
    (** [PERFORM n TIMES ... END-PERFORM] — inline fixed-count
        loop (lane 44 r7, G1). *)
  | PerformTestAfter of perform_stmt
    (** [WITH TEST AFTER] wrapper (lane 44 r7, G1): the wrapped
        inline loop runs its body before the first test. *)
  | PerformVaryingMap of {
      key_var : identifier;
      value_var : identifier;
      map_name : identifier;
      body : statement node list;
    }
    (** [PERFORM VARYING <key>, <val> IN <map-name> ... END-PERFORM]
        — binds key_var and value_var to each entry's key and
        value (as raw Data), iterates once per entry. *)

type sentence = statement node list
(** Sentence is a list of statements terminated by period *)

type paragraph = { name : identifier; sentences : sentence list }
(** Paragraph in PROCEDURE DIVISION *)

type entry_point = {
  entry_name : identifier;
  entry_using : identifier list;
  entry_sentences : sentence list;
}
(** Midnight exported circuit entry point. *)

(** {1 Environment Configuration} *)

(** Named byte constant kinds. *)
type select_bytes_kind =
  | SelectPolicyId
  | SelectAssetName
  | SelectDatumHash

type select_address_kind =
  | SelectScriptAddress
  | SelectKeyAddress

(** Select statements for on-chain constants and reference inputs *)
type select_stmt =
  | SelectScript of identifier * literal (* name, script-hash *)
  | SelectKeyHash of identifier * literal (* name, key-hash *)
  | SelectBytes of identifier * select_bytes_kind * literal
      (* name, bytes-kind, value *)
  | SelectData of identifier * literal (* name, Data.B literal *)
  | SelectAddress of identifier * select_address_kind * literal
      (* name, payment-credential-kind, hash *)
  | SelectUtxo of identifier * literal (* name, utxo-reference *)
  | SelectReferenceInput of identifier * script_hash_target * reference_input_filter list
    (** SELECT name ASSIGN TO REFERENCE-INPUT AT SCRIPT-HASH <target> —
        binds [name] to the inline datum of the reference UTxO whose
        address has the given script-credential hash. Author declares
        a LINKAGE record of the same name for field-access shape. *)

and script_hash_target =
  | ScriptHashLiteral of literal
  | ScriptHashBinding of identifier

and reference_input_filter =
  | ReferenceInputContainingAsset of operand * operand
  | ReferenceInputDatumFieldEquals of integer * operand
  | ReferenceInputDatumFieldCompare of integer * comparison_op * operand
  | ReferenceInputDatumFieldConstrTagIs of integer * operand

(** {1 Program Divisions} *)

(** Compiler target determines the host ledger / artifact backend. *)
type compiler_target =
  | CardanoUplcV3
  | MidnightZkirV1

type identification_division = {
  contract_id : identifier;
  author : identifier option;
  version : literal option;
  date_written : literal option;
  contract_hash : literal option;
  minting_policy : literal option;
  script_purpose : program_purpose;  (** Declared program purpose (R1/R2/named) *)
  script_purpose_declared : bool;
      (** True when SCRIPT-PURPOSE appeared explicitly in source. *)
}
(** IDENTIFICATION DIVISION *)

type environment_division = {
  compiler_target : compiler_target;
  (** CONFIGURATION SECTION CHECKING clauses that turn a class off.
      IS ON is not recorded: it does not beat --unchecked. *)
  check_directives : Check_policy.source_directive list;
  decimal_point_is_comma : bool;
  reference_scripts : select_stmt list;
  reference_inputs : select_stmt list;
}
(** ENVIRONMENT DIVISION *)

type data_division = {
  working_storage : data_entry node list;
  ledger_storage : data_entry node list;
  witness_storage : data_entry node list;
  (* Store linkage records as a list of (name, location, entries) *)
  linkage_records : (string * loc * data_entry node list) list;
}
(** DATA DIVISION *)

type procedure_division = {
  paragraphs : paragraph node list;
  entry_points : entry_point node list;
  procedure_using : identifier option;
  (** [PROCEDURE DIVISION USING <record>]: must name the LINKAGE 01 record. *)
}
(** PROCEDURE DIVISION *)

type blaster_theorem = {
  theorem_name : identifier;
  theorem_purpose : script_purpose option;
  assume_valid_context : bool;
  theorem_parameters : blaster_theorem_parameter list;
  conclusion : blaster_conclusion;
}

and blaster_theorem_parameter = {
  blaster_parameter_name : identifier;
  blaster_parameter_kind : blaster_parameter_kind;
}

and blaster_parameter_kind =
  | BlasterParameterPubKeyHash
  | BlasterParameterBytes
  | BlasterParameterTokenName
  | BlasterParameterInteger
  | BlasterParameterData
  | BlasterParameterAddress
  | BlasterParameterScriptHash
  | BlasterParameterDatumHash
  | BlasterParameterTxOutRef

and blaster_conclusion =
  | BlasterAcceptsImplies of blaster_predicate list
  | BlasterPredicatesImplyAccepts of blaster_predicate list

and blaster_count_expectation =
  | BlasterCountExactly of operand
  | BlasterCountAtLeast of operand

and blaster_predicate =
  | BlasterFunctionBoolIs of operand * bool
  | BlasterTransactionSignedBy of operand
  | BlasterTransactionSignedByAtLeast of operand list * operand
  | BlasterTransactionFeeIs of operand
  | BlasterTransactionFeeCompare of comparison_op * operand
  | BlasterValidityRangeStartAfter of operand
  | BlasterValidityRangeStartBefore of operand
  | BlasterValidityRangeEndAfter of operand
  | BlasterValidityRangeEndBefore of operand
  | BlasterInputsContainCount of operand * blaster_count_expectation
  | BlasterReferenceInputsContainCount of operand * blaster_count_expectation
  | BlasterInputsAtScriptHashCount of operand * blaster_count_expectation
  | BlasterReferenceInputsAtScriptHashCount of
      operand * blaster_count_expectation
  | BlasterInputsAtScriptHashDatumFieldEqualsCount of
      operand * int * operand * blaster_count_expectation
  | BlasterReferenceInputsAtScriptHashDatumFieldEqualsCount of
      operand * int * operand * blaster_count_expectation
  | BlasterInputsAtScriptHashDatumFieldCompareCount of
      operand * int * comparison_op * operand * blaster_count_expectation
  | BlasterReferenceInputsAtScriptHashDatumFieldCompareCount of
      operand * int * comparison_op * operand * blaster_count_expectation
  | BlasterInputsAtScriptHashDatumFieldConstrTagCount of
      operand * int * operand * blaster_count_expectation
  | BlasterReferenceInputsAtScriptHashDatumFieldConstrTagCount of
      operand * int * operand * blaster_count_expectation
  | BlasterInputsAtScriptHashDatumFromCount of
      operand * identifier * datum_replacement list * blaster_count_expectation
  | BlasterReferenceInputsAtScriptHashDatumFromCount of
      operand * identifier * datum_replacement list * blaster_count_expectation
  | BlasterOutputsAtScriptHashCount of operand * blaster_count_expectation
  | BlasterInputAtScriptHash of int * operand
  | BlasterInputAtScriptHashDatumFieldEquals of int * operand * int * operand
  | BlasterInputAtScriptHashLovelaceTotalQuantity of int * operand * operand
  | BlasterInputAtScriptHashAssetTotalQuantity of
      int * operand * operand * operand * operand
  | BlasterOutputAtScriptHash of int * operand
  | BlasterOutputAtScriptHashDatumFieldEquals of
      int * operand * int * operand
  | BlasterOutputAtScriptHashLovelaceTotalQuantity of
      int * operand * operand
  | BlasterOutputAtScriptHashAssetTotalQuantity of
      int * operand * operand * operand * operand
  | BlasterOutputAtAddress of int * operand
  | BlasterOutputAtAddressLovelaceAtLeast of int * operand * operand
  | BlasterOutputAtAddressAssetTotalQuantity of
      int * operand * operand * operand * operand
  | BlasterInputsAtScriptHashAssetCount of
      operand * operand * operand * blaster_count_expectation
  | BlasterReferenceInputsAtScriptHashAssetCount of
      operand * operand * operand * blaster_count_expectation
  | BlasterOutputsAtScriptHashAssetCount of
      operand * operand * operand * blaster_count_expectation
  | BlasterInputsAtScriptHashAssetTotalQuantity of
      operand * operand * operand * operand
  | BlasterReferenceInputsAtScriptHashAssetTotalQuantity of
      operand * operand * operand * operand
  | BlasterOutputsAtScriptHashAssetTotalQuantity of
      operand * operand * operand * operand
  | BlasterInputsAtScriptHashLovelaceTotalQuantity of operand * operand
  | BlasterReferenceInputsAtScriptHashLovelaceTotalQuantity of
      operand * operand
  | BlasterOutputsAtScriptHashLovelaceTotalQuantity of operand * operand
  | BlasterInputsAtScriptHashLovelaceAtLeastCount of
      operand * operand * blaster_count_expectation
  | BlasterReferenceInputsAtScriptHashLovelaceAtLeastCount of
      operand * operand * blaster_count_expectation
  | BlasterOutputsAtScriptHashLovelaceAtLeastCount of
      operand * operand * blaster_count_expectation
  | BlasterOutputsAtScriptHashDatumFieldEqualsCount of
      operand * int * operand * blaster_count_expectation
  | BlasterOutputsAtScriptHashDatumFieldCompareCount of
      operand * int * comparison_op * operand * blaster_count_expectation
  | BlasterOutputsAtScriptHashDatumFieldConstrTagCount of
      operand * int * operand * blaster_count_expectation
  | BlasterOutputsAtScriptHashDatumFromCount of
      operand * identifier * datum_replacement list * blaster_count_expectation
  | BlasterInputsAtScriptHashDatumHashCount of
      operand * operand * blaster_count_expectation
  | BlasterReferenceInputsAtScriptHashDatumHashCount of
      operand * operand * blaster_count_expectation
  | BlasterOutputsAtScriptHashDatumHashCount of
      operand * operand * blaster_count_expectation
  | BlasterInputsAtAddressLovelaceAtLeastCount of
      operand * operand * blaster_count_expectation
  | BlasterReferenceInputsAtAddressLovelaceAtLeastCount of
      operand * operand * blaster_count_expectation
  | BlasterInputsAtAddressCount of operand * blaster_count_expectation
  | BlasterReferenceInputsAtAddressCount of
      operand * blaster_count_expectation
  | BlasterInputsAtAddressLovelaceTotalQuantity of operand * operand
  | BlasterReferenceInputsAtAddressLovelaceTotalQuantity of
      operand * operand
  | BlasterInputsAtAddressAssetCount of
      operand * operand * operand * blaster_count_expectation
  | BlasterReferenceInputsAtAddressAssetCount of
      operand * operand * operand * blaster_count_expectation
  | BlasterInputsAtAddressAssetTotalQuantity of
      operand * operand * operand * operand
  | BlasterReferenceInputsAtAddressAssetTotalQuantity of
      operand * operand * operand * operand
  | BlasterInputsAtAddressDatumFieldEqualsCount of
      operand * int * operand * blaster_count_expectation
  | BlasterReferenceInputsAtAddressDatumFieldEqualsCount of
      operand * int * operand * blaster_count_expectation
  | BlasterInputsAtAddressDatumFieldCompareCount of
      operand * int * comparison_op * operand * blaster_count_expectation
  | BlasterReferenceInputsAtAddressDatumFieldCompareCount of
      operand * int * comparison_op * operand * blaster_count_expectation
  | BlasterInputsAtAddressDatumFieldConstrTagCount of
      operand * int * operand * blaster_count_expectation
  | BlasterReferenceInputsAtAddressDatumFieldConstrTagCount of
      operand * int * operand * blaster_count_expectation
  | BlasterInputsAtAddressDatumFromCount of
      operand * identifier * datum_replacement list * blaster_count_expectation
  | BlasterReferenceInputsAtAddressDatumFromCount of
      operand * identifier * datum_replacement list * blaster_count_expectation
  | BlasterInputsAtAddressDatumHashCount of
      operand * operand * blaster_count_expectation
  | BlasterReferenceInputsAtAddressDatumHashCount of
      operand * operand * blaster_count_expectation
  | BlasterOutputsAtAddressCount of operand * blaster_count_expectation
  | BlasterOutputsAtAddressLovelaceAtLeastCount of
      operand * operand * blaster_count_expectation
  | BlasterOutputsAtAddressLovelaceTotalQuantity of operand * operand
  | BlasterOutputsAtAddressAssetCount of
      operand * operand * operand * blaster_count_expectation
  | BlasterOutputsAtAddressAssetTotalQuantity of
      operand * operand * operand * operand
  | BlasterOutputsAtAddressDatumFieldEqualsCount of
      operand * int * operand * blaster_count_expectation
  | BlasterOutputsAtAddressDatumFieldCompareCount of
      operand * int * comparison_op * operand * blaster_count_expectation
  | BlasterOutputsAtAddressDatumFieldConstrTagCount of
      operand * int * operand * blaster_count_expectation
  | BlasterOutputsAtAddressDatumFromCount of
      operand * identifier * datum_replacement list * blaster_count_expectation
  | BlasterOutputsAtAddressDatumHashCount of
      operand * operand * blaster_count_expectation
  | BlasterCurrentDatumIs of operand
  | BlasterCurrentDatumConstrTagIs of operand
  | BlasterCurrentDatumDataFieldEquals of int * operand
  | BlasterCurrentDatumDataFieldCompare of
      int * comparison_op * operand
  | BlasterCurrentDatumDataFieldConstrTagIs of int * operand
  | BlasterCurrentRedeemerIs of operand
  | BlasterCurrentRedeemerConstrTagIs of operand
  | BlasterCurrentRedeemerDataFieldEquals of int * operand
  | BlasterCurrentRedeemerDataFieldCompare of
      int * comparison_op * operand
  | BlasterCurrentRedeemerDataFieldConstrTagIs of int * operand
  | BlasterCurrentPolicyIdIs of operand
  | BlasterCurrentSpendingUtxoIs of operand
  | BlasterCurrentSpendingUtxoIsInput of int
  | BlasterCurrentCertificateIs of operand
  | BlasterCurrentCertificateConstrTagIs of operand
  | BlasterCurrentCertificateDataFieldEquals of int * operand
  | BlasterCurrentCertificateDataFieldCompare of
      int * comparison_op * operand
  | BlasterCurrentCertificateDataFieldConstrTagIs of int * operand
  | BlasterCurrentCertIndexIs of operand
  | BlasterCurrentCertIndexCompare of comparison_op * operand
  | BlasterCurrentProposalActionIs of operand
  | BlasterCurrentProposalActionConstrTagIs of operand
  | BlasterCurrentProposalActionDataFieldEquals of int * operand
  | BlasterCurrentProposalActionDataFieldCompare of
      int * comparison_op * operand
  | BlasterCurrentProposalActionDataFieldConstrTagIs of int * operand
  | BlasterCurrentProposalIs of operand
  | BlasterCurrentProposalConstrTagIs of operand
  | BlasterCurrentProposalDataFieldEquals of int * operand
  | BlasterCurrentProposalDataFieldCompare of
      int * comparison_op * operand
  | BlasterCurrentProposalDataFieldConstrTagIs of int * operand
  | BlasterCurrentProposalIndexIs of operand
  | BlasterCurrentProposalIndexCompare of comparison_op * operand
  | BlasterCurrentStakeCredentialIs of operand
  | BlasterCurrentStakeCredentialConstrTagIs of operand
  | BlasterCurrentStakeCredentialKeyHashIs of operand
  | BlasterCurrentStakeCredentialScriptHashIs of operand
  | BlasterCurrentStakeCredentialDataFieldEquals of int * operand
  | BlasterCurrentStakeCredentialDataFieldCompare of
      int * comparison_op * operand
  | BlasterCurrentStakeCredentialDataFieldConstrTagIs of int * operand
  | BlasterCurrentVoterIs of operand
  | BlasterCurrentVoterConstrTagIs of operand
  | BlasterCurrentVoterDataFieldEquals of int * operand
  | BlasterCurrentVoterDataFieldCompare of
      int * comparison_op * operand
  | BlasterCurrentVoterDataFieldConstrTagIs of int * operand
  | BlasterCurrentVoterCommitteeKeyHashIs of operand
  | BlasterCurrentVoterCommitteeScriptHashIs of operand
  | BlasterCurrentVoterDRepKeyHashIs of operand
  | BlasterCurrentVoterDRepScriptHashIs of operand
  | BlasterCurrentVoterStakePoolKeyHashIs of operand
  | BlasterMintCurrentPolicyAssetCount of blaster_count_expectation
  | BlasterMintPolicyAssetCount of operand * blaster_count_expectation
  | BlasterMintCurrentPolicyTotalQuantity of operand
  | BlasterMintCurrentPolicyAssetTotalQuantity of operand * operand
  | BlasterMintAssetTotalQuantity of operand * operand * operand

type verification_division = {
  blaster_theorems : blaster_theorem node list;
}
(** VERIFICATION DIVISION — source-level proof obligations.
    These annotations are metadata for off-chain verification and
    must not affect generated UPLC. *)

(** {1 Complete Program} *)

type write_spans = (loc * loc list) list
(** Written-operand locations per statement (CBL-57, additive carrier).

    The parser records, for every statement with a write target, the
    statement's own location paired with the source locations of its
    written operands in a fixed per-form order (documented at each
    statement production in parser.mly). The AST keeps bare
    [identifier]/[operand] destinations — no existing constructor or
    record field changes type — so the CPS transform (the Cardano
    lowering, which decides CBL-57) looks the written-operand location
    up by the innermost statement location instead of reading it off a
    node.

    Keyed by statement location: the location key is the fallback (see
    [write_span_stmts]); among location matches the lookup prefers an
    entry that records the requested target. A miss (a form the parser
    does not record) falls back to the statement location: the refusal
    stays located, just at the statement start. *)

type write_span_stmts = (statement node * loc list) list
(** Written-operand locations per statement node (CBL-57 finding 5,
    additive carrier): the primary lookup key, by physical identity,
    with [write_spans] as the location fallback. *)

type program = {
  identification : identification_division node;
  environment : environment_division node;
  data : data_division node;
  verification : verification_division node;
  procedure : procedure_division node;
  end_contract_name : identifier;
  script_parameters : (identifier * loc) list;
  write_spans : write_spans;
  write_span_stmts : write_span_stmts;
  function_call_spans : (operand * loc) list;
  read_operand_spans : (operand * loc) list;
  read_qual_chains : (identifier * identifier list) list;
  occ_identities : (identifier * int * loc) list;
}
(** Complete CABOL program.

    [occ_identities] carries the parser-assigned occurrence identity of
    every identifier occurrence the grammar reduced (lane 69 r10):
    one (token object, unique per-parse id, token span) triple per
    occurrence, in reduction order. Lookup is by physical identity
    ([==]) of the token string object, never by spelling or span.
    [[]] when the producer recorded none (never for parser output).

    [script_parameters] carries the SCRIPT-PARAMETERS SECTION
    declarations (CBL-41, residual-closure R4-P1): the ordered
    (name, source location) pairs of the section's entries, in
    declaration order. SUB-PARAM-1 law: a script parameter is a
    LEADING binder whose value is supplied at compile time from the
    deployment sidecar, NEVER from source text — the declaration names
    the binder only, which is why this carrier is the names and their
    locations, not values. [[]] for every program without the section;
    the CPS lowering prepends these names as leading binders of the
    program entry ([params = params @ ["ctx"]]) so the R4-P0 backend
    seam ([Backend_config.script_params]) can apply sidecar values. A
    parameter name is a compile-time constant: procedures may read it
    as raw Plutus Data (USAGE DATA semantics) but never write it.

    [write_spans] carries the written-operand locations recorded by the
    parser for CBL-57 (see [write_spans]); [[]] only if the producer
    did not record any (never for parser output).

    [write_span_stmts] carries the same entries keyed by the statement
    node the parser built (see [write_span_stmts]): the primary lookup
    key, by physical identity, with [write_spans] as the location
    fallback.

    [function_call_spans] carries the source span of every FUNCTION-call
    operand the parser reduced (CBL-58, round-2 finding 5), in outermost
    source order; the lowering ignores it.

    [read_operand_spans] carries the source span of every
    identifier-carrying operand plus every bare-identifier read token
    (CBL-62, round-3 finding 7); lookup is by physical identity.

    [read_qual_chains] carries the qualifier lists of the four
    qualifier-dropping read productions (VALIDATE SIGNATURE base,
    VALIDATE TIME-RANGE IS AFTER/BEFORE field, EVALUATE MATCHING
    scrutinee), keyed by physical identity of the field token. *)

(** {1 Helper Functions} *)

val make_node : 'a -> loc -> 'a node
(** Create a node with location information *)

val get_loc : 'a node -> loc
(** Get location from a node *)

(** {1 Pretty-printing Helpers} *)

val string_of_level : level_number -> string
val string_of_blockchain_usage : blockchain_usage -> string
val string_of_usage : usage -> string
val string_of_compiler_target : compiler_target -> string
val string_of_arithmetic_op : arithmetic_op -> string
val string_of_comparison_op : comparison_op -> string
