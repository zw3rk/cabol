(** Abstract Syntax Tree for CABOL language *)

type loc = {
  filename : string;
  line_start : int;
  line_end : int;
  col_start : int;
  col_end : int;
}
(** Source location information for error reporting *)

(** Create a dummy location for testing *)
let dummy_loc =
  { filename = ""; line_start = 0; line_end = 0; col_start = 0; col_end = 0 }

(** Merge two locations *)
let merge_loc loc1 loc2 =
  {
    filename = loc1.filename;
    line_start = min loc1.line_start loc2.line_start;
    line_end = max loc1.line_end loc2.line_end;
    col_start = min loc1.col_start loc2.col_start;
    col_end = max loc1.col_end loc2.col_end;
  }

type 'a node = { node : 'a; loc : loc }
(** Node with location information *)

type identifier = string
(** Identifiers and literals *)

type literal = string
type integer = int

type picture_string = string
(** Picture string for data type definitions *)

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
    (** LENGTH OF / LENGTH-OF: runtime length of a list-valued
        identifier (FIELD-INDEX'd OCCURS group or LINKAGE list). *)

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
    (** Bool literal. Accepted in operand position so [CALL] can pass
        TRUE/FALSE to UPLC builtins that take a Bool flag (e.g.
        [integer-to-bytestring]'s endianness, [xor-bytestring]'s
        extend-to-left). Not yet emitted from arithmetic. *)
  | OpArrayAccess of identifier * operand list (* Array(idx1, idx2, ...) *)
  | OpQualifiedArray of
      identifier * identifier * operand list (* field OF record(idx1, idx2) *)
  | OpFunctionCall of identifier * operand list (* FUNCTION name(args) *)

(** Conditions *)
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

(** Element type of a Plutus Map declared via MAP-OF KEY TO VALUE *)
type map_type =
  | MapBytestring
  | MapInteger
  | MapData

type map_decl = {
  key_type : map_type;
  value_type : map_type;
}

(** Script purpose determines the Plutus V3 ScriptInfo constructor *)
type script_purpose =
  | Spending   (* ScriptInfo Constr 1: spending validator *)
  | Minting    (* ScriptInfo Constr 0: minting policy *)
  | Certifying (* ScriptInfo Constr 3: certificate validator *)
  | Rewarding  (* ScriptInfo Constr 2: reward-withdrawal validator *)
  | Voting     (* ScriptInfo Constr 4: Conway voting validator *)
  | Proposing  (* ScriptInfo Constr 5: Conway proposing validator *)

(** Declared program purpose (EP-CABOL: explicit purpose, R1/R2/named). *)
type program_purpose =
  | No_context
  | Any_purpose
  | Named of script_purpose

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
  map_of : map_decl option;  (* MAP-OF KEY TO VALUE clause *)
  tag : (tag_clause * loc) option;
  optional_item : bool;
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
  | TagPurpose of script_purpose

and condition_name = { cn_name : identifier; cn_value : literal }
(** Condition name entry (88 level) *)

(** Data entry can be regular or condition name *)
and data_entry =
  | DataDescription of data_description
  | ConditionName of condition_name

(** Statements *)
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
    (** [EVALUATE MATCHING <data-var>
            WHEN CONSTR <tag> (<bind>, <bind>, ...) <stmts>
            WHEN CONSTR <tag> (<bind>, ...) <stmts>
            WHEN OTHER <stmts>
          END-EVALUATE.]

        Sugar over [data-constr-tag] + [data-constr-field-*] CALL
        chains: the scrutinee is destructured as a Data Constr,
        the matching arm's fields are extracted by position and
        bound to the named identifiers. Each bind's leaf type
        comes from its declared PIC (UnBData for PIC X, UnIData
        for PIC S9/COMP-5, no-op for MAP-OF / data-bound names). *)
  | PerformStmt of perform_stmt
  | MoveStmt of operand node * operand
  | MoveDisclosureStmt of operand node * operand
  | MoveCorresponding of identifier * identifier * bool
      (* src_record, dest_record, WITH DISCLOSURE *)
  | AddStmt of {
      source : operand node;
      dest : operand;
      disclosure : bool;
      rounded : bool;
      (** Lane 86 r25 (ADDENDUM 14(1)): the [ROUNDED] phrase —
          round half away from zero at the receiver's last digit
          position instead of truncating. *)
      on_size_error : statement node list option;
      not_on_size_error : statement node list option;
    }
  | SubtractStmt of {
      source : operand node;
      dest : operand;
      disclosure : bool;
      rounded : bool;
      (** Lane 86 r25 (ADDENDUM 14(1)): the [ROUNDED] phrase — see
          [AddStmt.rounded]. *)
      on_size_error : statement node list option;
      not_on_size_error : statement node list option;
    }
  | ComputeStmt of {
      dest : identifier;
      (** Primary (first) target — preserved for back-compat with
          every site that only ever needed one. *)
      dest_rounded : bool;
      (** Lane 86 r25 (ADDENDUM 14(1)): [ROUNDED] on the primary
          receiver. *)
      extra_dests : identifier list;
      (** Additional targets for the COBOL `COMPUTE A B C = expr`
          form. Empty list ≡ classic single-target COMPUTE. CPS
          lowers the expression once and MOVE-shadows the result
          into each extra target. *)
      extra_rounded : bool list;
      (** Lane 86 r25 (ADDENDUM 14(1)): per-receiver [ROUNDED]
          flags, aligned with [extra_dests]. *)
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
      search : operand;   (* pattern to find *)
      replacement : operand;  (* replacement value *)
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
    (** EXIT PERFORM — terminate the innermost enclosing PERFORM
        loop. Currently lowered to a no-op at CPS level; see
        lode/GAPS.md GAP-L9 for the semantic limitation. *)
  | ExitPerformCycleStmt
    (** EXIT PERFORM CYCLE — skip the rest of the current iteration
        and continue with the next one (lane 44 r7, G1). *)
  | ContinueStmt
    (** CONTINUE — COBOL no-op statement. *)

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

(** INSPECT REPLACING mode *)
and inspect_replacing =
  | ReplacingAll     (* REPLACING ALL pattern BY replacement *)
  | ReplacingFirst   (* REPLACING FIRST pattern BY replacement *)
  | ReplacingLeading (* REPLACING LEADING pattern BY replacement *)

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
    (** ASSERT OUTPUT N AT SCRIPT-HASH id — verifies that
        txInfo.outputs[N].address.payment_credential is a
        ScriptCredential whose 28-byte hash equals the bytes bound
        by [SELECT id ASSIGN TO SCRIPT-HASH "…"]. Used by AMM-style
        validators to confirm the pool's output UTxO stays at the
        script address. *)
  | AssertOutputDatumConstr of integer * integer * operand list
    (** Internal output datum constructor comparison. Used by
        record-based datum assertions after replacement expansion.
        Constructs [Constr tag [<lifted_ops>]] inline (each operand
        lifted to Data via PIData for integers / PBData for
        bytestrings) and compares it against the unwrapped inner
        datum at txInfo.outputs[N].datum. The field list may be
        empty for nullary constructors (e.g. NoOutputDatum-style
        sentinel comparisons). *)
  | AssertOutputHasDatum of integer * identifier
  | AssertOutputDatumFrom of integer * identifier * datum_replacement list
  | AssertOutputMatches of integer * identifier
  | AssertMintedValue of identifier
  | AssertTxInputAtScriptHash of identifier
    (** ASSERT TX-INPUT AT SCRIPT-HASH <id> — passes when at least
        one entry in [txInfo.inputs] has a Script payment credential
        whose hash equals the Data ByteString bound to <id>. Used
        for cross-script coordination: "this validator's tx must
        also consume a UTxO at the named script" (Phase 3 order →
        pool matching). *)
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
      (** A literal or WS numeric item: the iteration count,
          evaluated once at loop entry. [n <= 0] runs zero times. *)
      body : statement node list;
    }
    (** [PERFORM n TIMES ... END-PERFORM] — inline fixed-count loop
        (lane 44 r7, G1). [`PERFORM para n TIMES`] desugars at parse
        time to [PerformTimes] over a [PerformParagraph] body. *)
  | PerformTestAfter of perform_stmt
    (** [WITH TEST AFTER] wrapper (lane 44 r7, G1): the wrapped
        inline loop ([PerformVarying] or [PerformUntil]) runs its
        body before the first UNTIL test. [WITH TEST BEFORE] parses
        to the unwrapped form. *)
  | PerformVaryingMap of {
      key_var : identifier;
      value_var : identifier;
      map_name : identifier;
      body : statement node list;
    }
    (** [PERFORM VARYING <key>, <val> IN <map-name> ... END-PERFORM] —
        binds key_var and value_var to each entry's key and value as
        raw Data, iterates once per entry. *)

type sentence = statement node list
(** Sentence is a list of statements terminated by period *)

type paragraph = { name : identifier; sentences : sentence list }
(** Paragraph *)

type entry_point = {
  entry_name : identifier;
  entry_using : identifier list;
  entry_sentences : sentence list;
}
(** Midnight exported circuit entry point. *)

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
    (** SELECT name ASSIGN TO REFERENCE-INPUT AT SCRIPT-HASH <target>.
        Declares that the V3 preamble must locate one entry in
        [txInfo.reference_inputs] whose address has the given
        script-credential hash and bind its inline datum to [name].
        The CABOL author also declares a LINKAGE record of the
        same [name] to describe the datum's shape. *)

and script_hash_target =
  | ScriptHashLiteral of literal
  | ScriptHashBinding of identifier

and reference_input_filter =
  | ReferenceInputContainingAsset of operand * operand
  | ReferenceInputDatumFieldEquals of integer * operand
  | ReferenceInputDatumFieldCompare of integer * comparison_op * operand
  | ReferenceInputDatumFieldConstrTagIs of integer * operand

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
  script_purpose : program_purpose;
  script_purpose_declared : bool;
      (* True when SCRIPT-PURPOSE appeared explicitly in source. Midnight
         validation uses this to reject Cardano-only source. *)
}
(** IDENTIFICATION DIVISION *)

type environment_division = {
  compiler_target : compiler_target;
  (* CONFIGURATION SECTION CHECKING clauses that turn a class off.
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

    Keyed by statement location: every pass between the parser and
    the lowering (blockchain type expansion, desugaring) preserves
    locations, so the table survives them. Two inclusions of one
    copybook produce identical keys; same-shape inclusions also
    produce identical operand locations, so the collision is harmless —
    but different REPLACING can record different target counts or
    positions under one key (finding 5: the second inclusion then
    reports the first inclusion's operand). The location key is
    therefore only the fallback (see [write_span_stmts]); among
    location matches the lookup prefers an entry that records the
    requested target. A miss (a form the parser does not record)
    falls back to the statement location: the refusal stays located,
    just at the statement start. *)
type write_spans = (loc * loc list) list

(** Written-operand locations per statement node (CBL-57 finding 5,
    additive carrier).

    The parser records, for every statement with a write target, the
    statement node it built paired with the source locations of its
    written operands (same per-form order as [write_spans]). The CPS
    transform looks the entry up by physical identity ([==]) of the
    innermost statement node it lowers: two COPY-expansions of one
    copybook line are distinct nodes, so identical locations from
    different expansions cannot collide. Desugaring reuses the
    parser's node for every statement it leaves structurally unchanged
    (see [Desugar.desugar_stmt]), so identity holds for all of them; a
    rebuilt statement — or one the parser did not record — misses and
    falls back to the [write_spans] location lookup. *)
type write_span_stmts = (statement node * loc list) list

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
(** Complete CABOL program

    [occ_identities] carries the parser-assigned occurrence identity of
    every identifier occurrence the grammar reduced (lane 69 r10,
    controller design ruling 2026-11-12): one (token object, unique
    per-parse id, token span) triple per occurrence, in reduction
    order. Lookup is by physical identity ([==]) of the token string
    object, which the AST preserves into the lowering — never by
    spelling or span — so two COPY expansions of one copybook line
    (same spelling, same span, distinct token objects) never collide.
    The lowering keys its CBL-84 records by these ids and carries them
    into CPS tags; a name with no entry (a desugared or synthesized
    identifier) has no occurrence identity and is a coverage gap
    (never a refusal). [[]] when the producer recorded none (never for
    parser output).

    [script_parameters] carries the SCRIPT-PARAMETERS SECTION declarations
    (CBL-41, residual-closure R4-P1): the ordered (name, source location)
    pairs of the section's entries, in declaration order. SUB-PARAM-1 law:
    a script parameter is a LEADING binder whose value is supplied at
    compile time from the deployment sidecar, NEVER from source text —
    the declaration names the binder only, which is why this carrier is
    the names and their locations, not values. [[]] for every program
    without the section; the CPS lowering prepends these names as leading
    binders of the program entry ([params = params @ ["ctx"]]) so the
    R4-P0 backend seam ([Backend_config.script_params]) can apply sidecar
    values. A parameter name is a compile-time constant: procedures may
    read it as raw Plutus Data (USAGE DATA semantics) but never write it.

    [write_spans] carries the written-operand locations recorded by the
    parser for CBL-57 (see [write_spans]); [[]] only if the producer
    did not record any (never for parser output).

    [write_span_stmts] carries the same entries keyed by the statement
    node the parser built (see [write_span_stmts]): the primary lookup
    key, by physical identity, with [write_spans] as the location
    fallback.

    [function_call_spans] carries the source span of every FUNCTION-call
    operand the parser reduced (CBL-58, round-2 finding 5): one
    (call, span) pair per [operand]-rule FUNCTION reduction, outermost
    source order. Bare nested operands (call arguments, array indices)
    have no [node] of their own, so the semantic check resolves a nested
    call's diagnostic span from this carrier, preferring a candidate
    inside the enclosing span and falling back to the enclosing span
    when the call is absent (parser desugars such as word-form MOD build
    calls without a source span). [[]] for programs without calls; the
    lowering ignores it, so existing spans and source maps are
    unchanged.

    [read_operand_spans] carries the source span of every
    identifier-carrying operand the parser reduced (CBL-62, round-3
    finding 7): one (operand, span) pair per [operand]-rule
    identifier reduction, plus one ([OpIdentifier id], span) pair per
    bare-identifier read position the productions below record
    (VALIDATE/ASSERT identifiers, the CALL target, 88 condition names,
    the EVALUATE MATCHING scrutinee, MOVE CORRESPONDING group names).
    Lookup is by physical identity ([==]): each reduction builds a
    fresh value (and each IDENTIFIER token a fresh string), so
    duplicate spellings never collide, while desugared or synthesized
    operands miss and fall back to the enclosing span — the same
    philosophy as [write_span_stmts]. [[]] for programs without
    identifier reads.

    [read_qual_chains] carries the qualifier lists of the four
    qualifier-dropping read productions (VALIDATE SIGNATURE base,
    VALIDATE TIME-RANGE IS AFTER/BEFORE field, EVALUATE MATCHING
    scrutinee): one (field-token, qualifiers) pair per reduction of
    those productions ([[]] for the unqualified spellings). The lowerings drop the
    qualifiers before reading (pre-existing desugar, kept
    byte-identical), but classify the qualified reference first, so a
    qualified table read refuses exactly like the equivalent operand.
    Lookup is by physical identity of the field token object, which
    the AST preserves into the lowering; a miss behaves as [[]]
    (the bare check the lowering already ran). *)

(** Helper functions for AST construction *)
let make_node node loc = { node; loc }

let get_loc n = n.loc

(** Pretty-printing helpers - useful for debugging *)
let string_of_level = function
  | Level77 -> "77"
  | Level01 -> "01"
  | Level05 -> "05"
  | Level10 -> "10"
  | Level15 -> "15"
  | Level20 -> "20"
  | Level25 -> "25"
  | Level88 -> "88"

let string_of_blockchain_usage = function
  | PKH -> "PKH"
  | PolicyId -> "POLICY-ID"
  | TxHash -> "TX-HASH"
  | ScriptHash -> "SCRIPT-HASH"
  | AssetName -> "ASSET-NAME"
  | DatumHash -> "DATUM-HASH"
  | Lovelace -> "LOVELACE"
  | TokenAmount -> "TOKEN-AMOUNT"
  | Timestamp -> "TIMESTAMP"
  | Slot -> "SLOT"
  | Epoch -> "EPOCH"
  | Bps -> "BPS"
  | StakeCredential -> "STAKE-CREDENTIAL"
  | RewardAddress -> "REWARD-ADDRESS"

let string_of_usage = function
  | Display -> "DISPLAY"
  | Comp5 -> "COMP-5"
  | Binary -> "BINARY"
  | Data -> "DATA"
  | OctetVector -> "OCTET-VECTOR"
  | ComputationalX -> "COMPUTATIONAL-X"
  | Blockchain bu -> string_of_blockchain_usage bu

let string_of_compiler_target = function
  | CardanoUplcV3 -> "CARDANO-UPLC-V3"
  | MidnightZkirV1 -> "MIDNIGHT-ZKIR-V1"

let string_of_arithmetic_op = function
  | Add -> "+"
  | Subtract -> "-"
  | Multiply -> "*"
  | Divide -> "/"

let string_of_comparison_op = function
  | Equal -> "="
  | NotEqual -> "NOT ="
  | LessThan -> "<"
  | NotLessThan -> "NOT <"
  | GreaterThan -> ">"
  | NotGreaterThan -> "NOT >"
