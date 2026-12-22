(** Shared language-agnostic Blaster substrate for the CABOL language
    family ([cabol], [pascard], [adabasic], [cardalog], [karda]).

    Every frontend parses its authentic-lineage theorem surface into
    [Cabol_common.Ast.blaster_theorem] nodes plus the clean schema
    carrier below; [emit_project] synthesises the shared CABOL
    [Cabol_common.Ast.program] the existing generator consumes and
    delegates to [Blaster_scaffold_internal.generate_with_prep_fuel],
    so [CabolBlaster/{Spec,Prepared,Obligations,Theorems,Diagnostics,
    Optimize}.lean], [artifacts/*], [manifest.json] and [README.md]
    are emitted by exactly one generator for all thirteen languages.
    CABOL's own route ([Blaster_gen.generate_with_prep_fuel]) is
    untouched, keeping its outputs byte-identical. *)

(** The thirteen family languages. *)
type language =
  | Cabol
  | Pascard
  | Adabasic
  | Cardalog
  | Karda
  | Cardaql
  | Uplc_c
  | Spada
  | Forthano
  | Lamada
  | Linada
  | Adatalk
  | Obj_uplc

val language_name : language -> string
(** ["cabol"] / ["pascard"] / ["adabasic"] / ["cardalog"] / ["karda"]. *)

val language_of_string : string -> language option
(** Case-insensitive inverse of [language_name]. *)

(** Plutus purposes as spelled (case-insensitive) in a theorem surface:
    [spending]/[minting]/[certifying]/[rewarding]/[voting]/[proposing]
    (the short verb forms [spend]/[mint]/... are also accepted). *)
val purpose_of_string : string -> Cabol_common.Ast.script_purpose option

val purpose_name : Cabol_common.Ast.script_purpose -> string
(** Lowercase purpose word, e.g. ["spending"]. *)

(** Leaf kinds of a datum/redeemer field. [Bool] is carried as a
    0/1 integer at the Blaster boundary, matching the CABOL model's
    integer field kind. *)
type field_kind =
  | PubKeyHash
  | Bytes
  | Integer
  | TokenName
  | PolicyId
  | ScriptHash
  | DatumHash
  | Bool
  | Data_kind

(** A typed schema field type: a leaf, or a composition
    ([Option]/[List]/[Map]/variant/record) over fields. *)
type field_type =
  | Leaf of field_kind
  | Option_t of field_type
  | List_t of field_type * int option (** [max] occurrences, if bounded *)
  | Map_t
  | Variant_t of (int * family_field list) list (** [(tag, fields)] arms *)
  | Record_t of family_field list

and family_field = {
  ff_name : string;
  ff_type : field_type;
  ff_index : int option; (** explicit Constr/TxInfo field position *)
  ff_occurs : (int * int) option; (** [(min, max)] OCCURS bound *)
  ff_tag : int option; (** variant-arm [CONSTR tag] *)
}

val leaf_field : ?index:int -> ?occurs:int * int -> ?tag:int ->
  string -> field_kind -> family_field

val typed_field : ?index:int -> ?occurs:int * int -> ?tag:int ->
  string -> field_type -> family_field

(** The role a record plays in the ScriptContext. [Other] records are
    carried as reference-input records, as in CABOL LINKAGE. *)
type record_role =
  | Datum_role
  | Redeemer_role
  | TxInfo_role
  | Certificate_role
  | ProposalAction_role
  | Proposal_role
  | StakeCredential_role
  | Voter_role
  | Other_role

type family_record = {
  fr_name : string;
  fr_role : record_role;
  fr_fields : family_field list;
  fr_tag : int option;
}

val mk_record : ?tag:int -> string -> record_role -> family_field list ->
  family_record

(** A named byte/data constant, carried like a CABOL SELECT binding. *)
type const_kind =
  | ScriptHash_c
  | KeyHash_c
  | PolicyId_c
  | AssetName_c
  | DatumHash_c
  | Data_c
  | Address_c of bool (** [true]: script address; [false]: key address *)
  | Utxo_c

type family_const = { fc_name : string; fc_kind : const_kind; fc_value : string }

(** An OCCURS bound on one TxInfo ledger table field (by TxInfo field
    index and COBOL-style name, e.g. [(2, "OUTPUTS", 0, 4)]). *)
type txinfo_bound = {
  tb_field : int;
  tb_name : string;
  tb_min : int;
  tb_max : int;
}

type schema = {
  records : family_record list;
  constants : family_const list;
  txinfo_bounds : txinfo_bound list;
}

val empty_schema : schema

(** {1 Program synthesis and emission} *)

val program_of_family :
  language:language ->
  filename:string ->
  contract_id:string ->
  purpose:Cabol_common.Ast.script_purpose ->
  schema:schema ->
  theorems:Cabol_common.Ast.blaster_theorem Cabol_common.Ast.node list ->
  Cabol_common.Ast.program
(** Lower the family carrier into the shared CABOL [program] the
    Blaster generator consumes: one LINKAGE [SCRIPT-CONTEXT] record
    (TxInfo group carrying the [txinfo_bounds], the redeemer group,
    and a ScriptInfo group carrying the datum/purpose payload
    records), SELECT bindings from [constants], and the theorems in
    the verification division. *)

val emit_project :
  language:language ->
  contract_id:string ->
  purpose:Cabol_common.Ast.script_purpose ->
  records:family_record list ->
  constants:family_const list ->
  occurs:txinfo_bound list ->
  theorems:Cabol_common.Ast.blaster_theorem Cabol_common.Ast.node list ->
  uplc_text:string ->
  flat_bytes:bytes ->
  ?prep_fuel:int ->
  ?solver_timeout:int ->
  output_dir:string ->
  unit ->
  unit
(** Emit a Blaster project via the single shared generator. Raises
    [Failure] with a clear diagnostic when [theorems] is empty (the
    generator itself would silently no-op) or when generation fails. *)

(** {1 Referenced-field augmentation} *)

val referenced_fields :
  datum_record:string ->
  redeemer_record:string ->
  Cabol_common.Ast.blaster_theorem Cabol_common.Ast.node list ->
  (string * field_kind) list * (string * field_kind) list
(** [(datum_refs, redeemer_refs)]: the datum/redeemer field names the
    theorems reference through qualified operands, each with the leaf
    kind inferred from its predicate context (integer contexts win
    over the bytes default), in first-reference order. Frontends whose
    typed schema does not declare a referenced field synthesise it
    through [augment_schema]. *)

val augment_schema :
  datum_record:string ->
  redeemer_record:string ->
  schema ->
  Cabol_common.Ast.blaster_theorem Cabol_common.Ast.node list ->
  schema
(** Append any referenced-but-undeclared datum/redeemer fields to the
    schema (creating the datum/redeemer records when absent). *)

(** {1 Shared predicate constructors} *)

val comparison_of_string : string -> Cabol_common.Ast.comparison_op option
(** ["="]/["=="] Equal, ["<>"]/["!="] NotEqual, ["<"] LessThan,
    [">"] GreaterThan, ["<="]/["=<"] NotGreaterThan, [">="]
    NotLessThan. *)

val compare_predicate :
  Cabol_common.Ast.operand ->
  Cabol_common.Ast.comparison_op ->
  Cabol_common.Ast.operand ->
  Cabol_common.Ast.blaster_predicate
(** The CABOL desugaring of a generic integer comparison to a
    [FUNCTION ... IS TRUE] predicate ([LT-INTEGER]/[LE-INTEGER] with
    operands swapped for the reversed operators, [EQ-INTEGER] for
    equality). *)

val equality_predicate :
  string ->
  Cabol_common.Ast.operand ->
  Cabol_common.Ast.operand ->
  Cabol_common.Ast.blaster_predicate
(** [FunctionBoolIs (OpFunctionCall (fn, [l; r]), true)] for the named
    equality function ([EQ-INTEGER], [EQ-BYTESTRING], [EQ-DATA], ...). *)

val start_after : Cabol_common.Ast.operand -> Cabol_common.Ast.blaster_predicate
val start_before : Cabol_common.Ast.operand -> Cabol_common.Ast.blaster_predicate
val end_after : Cabol_common.Ast.operand -> Cabol_common.Ast.blaster_predicate
val end_before : Cabol_common.Ast.operand -> Cabol_common.Ast.blaster_predicate
val start_ge : Cabol_common.Ast.operand -> Cabol_common.Ast.blaster_predicate
(** [validity-start >= e] as [StartAfter (e - 1)]: the generator's
    [After] is strict ([deadline < start]), so subtracting one keeps
    the inclusive reading exact over integers. *)

val end_le : Cabol_common.Ast.operand -> Cabol_common.Ast.blaster_predicate
(** [validity-end <= e] as [EndBefore (e + 1)], dually. *)

(** {1 Authentic-lineage theorem surfaces} *)

type surface = {
  stripped : string;
  theorems : Cabol_common.Ast.blaster_theorem Cabol_common.Ast.node list;
  schema : schema;
  purpose : Cabol_common.Ast.script_purpose option;
}

val extract_surface :
  language:language ->
  filename:string ->
  string ->
  (surface, string) result
(** Parse the language's theorem surface and return the source with
    those annotations replaced by same-length whitespace (newlines
    kept). CABOL is a no-op: its own parser owns [THEOREM] blocks.
    A source with no theorem annotation returns the original string
    and an empty theorem list. *)

val contract_id_of_filename : string -> string

(** {1 Uniform [blaster] CLI} *)

type blaster_args = {
  ba_file : string;
  ba_output_dir : string;
  ba_prep_fuel : int;
  ba_solver_timeout : int;
  ba_optimization : Cabol_common.Optimization_level.t option;
  ba_unchecked : Cabol_common.Check_policy.cli;
  ba_copy_dirs : string list;
  ba_verbose : bool;
}

val parse_blaster_argv :
  language:language -> string list -> (blaster_args, int) result
(** Parse the arguments after [<lang> blaster]: flags may precede or
    follow FILE. Accepts [-o]/[--output] OUT_DIR (also [--output-dir]),
    [--blaster-prep-fuel N], [--blaster-solver-timeout N], [-O0]..[-O3]
    / [-O N] / [--no-optimize], [--unchecked CLS[/=CLS]] / [--checked],
    [-I DIR] / [--copy-path DIR], [-v]/[--verbose]. [--stdout] is
    rejected with a clear diagnostic. On error the diagnostic is
    printed and [Error status] returned (2 usage, 0 after [--help]). *)

val pluc_flat_encode : string -> bytes
(** [pluc --echo --output-format flat] on textual UPLC. Raises
    [Failure] clearly when [pluc] is missing/fails or produces no
    output — Blaster artifacts cannot be emitted without the flat
    encoding, so there is no silent degradation. *)

val run_family_blaster :
  language:language ->
  blaster_args ->
  (Cabol_common.Optimization_level.t option ->
   Cabol_common.Check_policy.cli ->
   string list ->
   string ->
   string ->
   (string, string) result) ->
  int
(** Read FILE, extract theorems, compile the stripped source through
    the caller-supplied language pipeline to UPLC text, Flat-encode
    with [pluc], and [emit_project]. The compiler callback is
    [optimization -> check classes -> include dirs -> filename ->
    stripped source -> uplc text]. Returns a process status. *)

(** Emit safety implications for independently compiled invariant predicates.
    Every predicate accepts exactly when its source invariant holds. This
    supports compositional frontend expressions without translating them into
    the older, finite predicate vocabulary. Emission is not proof completion;
    both CEK preparations share an explicit finite fuel bound. *)
val emit_compiled_invariants :
  language:language ->
  purpose:Cabol_common.Ast.script_purpose ->
  validator:(string * bytes) ->
  invariants:(string * string * bytes) list ->
  prep_fuel:int -> solver_timeout:int -> output_dir:string -> unit
