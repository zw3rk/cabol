(* Karda locked surface: shared roots (M2 split of locked_surface.ml).

   Diagnostic codes, spans, refusals, tokens, the surface AST, the checker
   IR (types, shapes, statics) and the backend aliases every locked module
   opens. *)
module S = Syntax
module C = Cabol_cps.Cps_ast
module H = Cabol_cps.Transform_v3_helpers
module Arts = Cabol_backend.Backend_artifacts
module Compile = Cabol_backend.Compile
module Backend_input = Cabol_backend.Backend_input
module Backend_config = Cabol_backend.Backend_config
module Cps_builder = Cabol_backend.Cps_builder
module Sr = Typed_schema.Structured_refuse
module FD = Family_datums

(* ------------------------------------------------------------------ *)
(* Diagnostic codes (the free KARD-E28xx block)                        *)
(* ------------------------------------------------------------------ *)

let code_lex = "KARD-E2800"
let code_parse = "KARD-E2801"
let code_import = "KARD-E2810"
let code_lambda = "KARD-E2820"
let code_name = "KARD-E2821"
let code_require = "KARD-E2822"
let code_cmp_types = "KARD-E2823"
let code_bool_result = "KARD-E2824"
let code_membership = "KARD-E2825"
let code_datum_key = "KARD-E2826"
let code_tx_view = "KARD-E2827"
let code_reduce = "KARD-E2828"
(* KARD-E2829 (user-lambda calls refused) is retired in M2: calls lower by
   static inlining. Its misuse cases moved to KARD-E2905. *)
let code_combinator = "KARD-E2830"
let code_export = "KARD-E2831"
let code_module_form = "KARD-E2832"
(* R4BS re-base: the byte views' checker code (the parser shapes refuse
   through KARD-E2801, as every grammar law does). *)
let code_byte_view = "KARD-E2833"
let code_check_route = "KARD-E2840"

(* M1 (EP-KARDA): the R1/R2 code block. *)
let code_r1_arity = "KARD-E2900"
let code_r2_arity = "KARD-E2901"
let code_ctx_path = "KARD-E2902"
let code_unnarrowed = "KARD-E2903"
let code_structural_bind = "KARD-E2904"
let code_call_misuse = "KARD-E2905"
let code_lib = "KARD-E2906"

(** Identifier character classes (the same q-name shapes Syntax lexes;
    local to this module — syntax.mli does not export its classifiers). *)
let is_ident_start c =
  (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') || c = '_'

let is_ident_char c = is_ident_start c || (c >= '0' && c <= '9')

let span_of ~line ~start_col ~end_col : S.span =
  { S.start_pos = { S.line; column = start_col };
    S.end_pos = { S.line; column = end_col } }

let point_span ~line ~col = span_of ~line ~start_col:col ~end_col:col

(** A located CPS term (the same provenance shape value_view stamps). *)
let located ~(path : string) (span : S.span) (term : C.term) : C.term =
  let loc : Cabol_common.Ast.loc =
    { Cabol_common.Ast.filename = path;
      line_start = span.S.start_pos.line;
      line_end = span.S.end_pos.line;
      col_start = span.S.start_pos.column - 1;
      col_end = span.S.end_pos.column - 1 }
  in
  C.TLocated (loc, term)

let located_of_span (span : S.span) : Sr.span =
  Sr.span ~start_line:span.S.start_pos.S.line
    ~start_col:span.S.start_pos.S.column
    ~end_line:span.S.end_pos.S.line ~end_col:span.S.end_pos.S.column

(** Raise a located structured refusal (the legacy Invalid_argument string
    carries the same code + span rendering as every karda diagnostic). *)
let refuse ?(origin = Cabol_backend.Diagnostic.Parser) code span message
    : 'a =
  let legacy =
    Printf.sprintf "%s %s: %s" code (S.string_of_span span) message
  in
  raise
    (Sr.Controlled
       (Sr.make ~code ~span:(located_of_span span) ~message ~origin
          ~legacy_invalid_argument:legacy ()))

(* ------------------------------------------------------------------ *)
(* AST                                                                 *)
(* ------------------------------------------------------------------ *)

type cmp_op = Ge | Gt | Le | Lt | Eq | Ne
type red_op = RSum | RAll

(** The mint view's policy-id slot (the locked minting policy leg, R3-MK):
    identity comes from the transaction context only (FAM-2) — the symbolic
    `` `script `` spelling.  Any other spelling (a symbol or a byte literal)
    parses so the checker refuses it located with the FAM-2/KRD-12 wording. *)
type mint_slot =
  | SlotScript of S.span          (* `script — the context-derived own policy id *)
  | SlotSym of string * S.span    (* another symbol — refused *)
  | SlotBytes of string * S.span  (* a literal — refused *)

(** Extension E (lane 90 r2): a `$` cast target — a spending purpose or a
    declared datum type. Spending and Minting narrow on the locked
    surface (extensions E/F); the governance purposes narrow since lane
    90 r3 (extension H); the rewarding purpose narrows since lane 90 r4
    (extension I: the rewarding-always twin must accept every Rewarding
    context, both PubKey and Script credentials, which the
    rewardingValidator credential cast cannot express); the datum target
    resolves like a combinator's declared type (KRD-14). *)
type cast_target =
  | CastSpending of S.span (* Spending $ x — purpose narrowing *)
  | CastMinting of S.span (* Minting $ x — purpose narrowing (extension F) *)
  | CastCertifying of S.span (* Certifying $ x — purpose narrowing (extension H) *)
  | CastVoting of S.span (* Voting $ x — purpose narrowing (extension H) *)
  | CastProposing of S.span (* Proposing $ x — purpose narrowing (extension H) *)
  | CastRewarding of S.span (* Rewarding $ x — purpose narrowing (extension I) *)
  | CastNominal of (string * S.span) * (string * S.span)
      (* M.T $ x — datum cast *)

type expr =
  | EBool of bool * S.span
  | EInt of Z.t * S.span
  | EStr of string * S.span
  | EHash of bytes * S.span
      (* 0x<56 hex> — a validated 28-byte PubKeyHash literal (FAM-2): the
         only key-hash literal on the locked surface. A quoted string is
         bytes, never a key. *)
  | EName of string * S.span
  | EKey of expr * string * S.span  (* x`key — symbol-key lookup *)
  | EIndex of expr * string list * S.span
      (* x[`k1;`k2;…] — index-at-depth with at least two keys (the validity
         views, and the R2 context paths such as ctx[`tx;`validity;`from]) *)
  | EMintAsset of mint_slot * string * S.span
      (* tx[`mint;`asset(`script;"<hex tn>")] — the minted quantity of one
         token under the context-derived own policy id (R3-MK) *)
  | EMintCountAt of mint_slot * S.span
      (* tx[`mint;`count_at(`script)] — the distinct token names minted
         under the context-derived own policy id (R4MV census). *)
  | EMintCount of S.span
      (* tx[`mint;`count] — the distinct (policy, token) assets of the
         whole mint map (R4MV census). *)
  | EPaidTo of expr * S.span
      (* tx[`outputs;`paid_to(KEY)] — the lovelace sum over outputs whose
         payment credential is KEY, bytewise (extension A; the paid-to
         gate of the shared examples and the FC05 claim arm). *)
  | EList of expr list * S.span
      (* [e1; e2; …] — a byte-list literal (extension D): every element is
         a 0x key literal, a quoted-string byte operand, or a name bound to
         one of those scalar shapes. The checked elements share one
         contract: all keys (BEHash28) or all plain bytes (BEPlain). *)
  | EIn of expr * expr * S.span
  | ECmp of cmp_op * expr * expr * S.span
  | EWhere of expr * expr * S.span
      (* LIST where MASK — the masked integer list (extension F): per-row
         selection of an integer list by a Boolean vector, the older
         `... where ...` masked-quantity leg *)
  | EAnd of expr * expr * S.span
  | EOr of expr * expr * S.span
  | EAdd of expr * expr * S.span
  | EMul of expr * expr * S.span
      (* B4 (lane 90 r4): integer multiplication, mirroring EAdd one
         precedence level up (`*` binds tighter than `+`) *)
  | EReduce of red_op * expr * S.span
  | EByteView of string * expr list * S.span
      (* R4BS re-base: bytes[`key(args)] — the checked byte views:
         `` `len `` (1 arg), `` `at `` (2), `` `slice `` (3),
         `` `concat `` (2), and `` `int `` (1) over byte values.  The
         `bytes` domain word is reserved at the parser: [name`key]
         symbol-key lookup keeps reading every other base (KRD-06), and
         the byte views are the locked surface's first computations over
         byte-valued operands — declared bytes-shaped datum fields,
         quoted-string byte operands (the sanctioned bytewise-equality
         operand class), and nested byte views. *)
  | ECall of string * expr list * S.span
      (* f[a1;…] or prefix `f x` — inlined where applied (M2) *)
  | EProj of string * expr list * S.span
      (* f[a1;…;] — a projection: the trailing elided slot leaves ≥1
         parameter open (M2) *)
  | ECast of cast_target * expr * S.span
      (* T $ x in binding position — a purpose narrowing
         ([Spending $ ctx`script]) or a datum cast ([M.T $ s`datum]),
         desugared in the checker to the combinator's own decode steps
         (extension E) *)
  | ETypeRef of (string * S.span) * (string * S.span)
      (* M.T in argument position — a static type argument (M2) *)

(** Extension C (lane 90 r2): a redeemer Constr declaration's field type.
    The closed scalar set mirrors the byte/int/bool widths the locked
    surface lowers (FAM-2 key hashes are not Constr fields; units such as
    PosixTime are not field widths — KRD-09). *)
type constr_field_type = FTBytes | FTInt | FTBool

(** Extension C: a declared redeemer variant — tag, exact arity (the field
    count) and typed fields. Checked once, never lowered (the dispatch
    entry re-verifies tag + arity at runtime, like the older constr-case). *)
type constr_decl = {
  cdname : string;
  cdtag : int;
  cdfields : (string * constr_field_type * S.span) list;
  cdspan : S.span;
}

type stmt =
  | SRequire of string * expr * S.span
  | SBind of string * expr * S.span
  | SExpr of expr * S.span (* a bare expression statement (M2) *)
  | SConstrDecl of constr_decl
      (* Extension C: [Name: Constr TAG [f: TYPE; …]] — declares a redeemer
         variant for the [on[…]] dispatch below; emits nothing. *)
  | SOn of {
      on_scrut : expr * S.span;
      on_arms : (string * (stmt * S.span) list * S.span) list;
      on_reject : string * S.span;
      on_span : S.span;
    }
      (* Extension C: [on[SCRUT; Name: [stmts]; …; other: reject "msg"]] —
         redeemer Constr dispatch. Each arm runs when the scrutinee is a
         Constr with the declared tag and exact arity; otherwise the next
         arm is tried, and the reject message errors when no arm matches
         (same verdicts as the older constr-case + other: reject). *)

(** Who wrote a lambda: the program (a helper), the program's exported
    policy (its result must be a scalar Boolean, KRD-04), or the PlutusV3
    adapter library (its calls may pass the checked transaction). *)
type lrole = RolePlain | RolePolicy | RoleLibrary

type lambda = {
  lrole : lrole;
  lname : string;
  lparams : string list;
  lbody : (stmt * S.span) list; (* in order *)
  lfinal : (expr * S.span) option; (* trailing expression value *)
  lspan : S.span;
}

(** The script purpose a combinator fixes (X-R lane): spendingValidator is
    the QR-landed boundary; rewardingValidator is the rewarding extension —
    the same four-part module form, the declared record types the reward
    credential (the datum-declared credential), and ScriptInfo must be the
    rewarding shape Constr 2 [Credential].  mintingValidator (R3-MK) is the
    minting extension: the declared record is the DATUM-DECLARED POLICY ID —
    the minting ScriptInfo IS a Constr whose shape the record declares
    (Constr 0 [CurrencySymbol] under a tag-0 single-bytes-field record), the
    combinator fixes its Constr tag + exact arity at runtime, and the
    policy's second parameter reads the declared fields off the ScriptInfo's
    own field list (field 0 = the context-derived own policy id, FAM-2).
    certifyingValidator / votingValidator / proposingValidator (R3-XK) are
    the three governance-purpose extensions: each combinator fixes its
    ScriptInfo shape (certifying Constr 3 [Integer; TxCert], voting
    Constr 4 [Voter], proposing Constr 5 [Integer; ProposalProcedure]) and
    the declared record types the ScriptInfo's SUBJECT CELL (the TxCert,
    the Voter, the ProposalProcedure) — its Constr tag + exact arity are
    the runtime predicate, and the policy's second parameter reads the
    subject's declared fields. *)
type kind =
  | KSpending
  | KRewarding
  | KMinting
  | KCertifying
  | KVoting
  | KProposing
  | KNoPurpose  (* M1 R1: validator[f], f takes no parameters *)
  | KAnyPurpose (* M1 R2: anyValidator[f], f takes the raw context *)

type combinator = {
  cbind : string;             (* binding name *)
  ccomb : string * S.span;    (* the spelled PlutusV3 combinator name *)
  cmodule : (string * S.span) option;  (* imported module spelling, if given *)
  ctype : (string * S.span) option;    (* declared type spelling, if given *)
  cpolicy : string * S.span;  (* policy lambda name *)
  cspan : S.span;
}

type export = { esym : string * S.span; evalue : string * S.span; espan : S.span }

type program = {
  pimports : (string * S.span) list; (* symbol vector after imports: *)
  pimport_span : S.span option;
  punchecked : (string * S.span) list; (* symbol vector after unchecked: *)
  plambdas : lambda list;            (* in definition order *)
  pcombinators : combinator list;
  pexports : export list;
}

(* ------------------------------------------------------------------ *)
(* Checker IR (moved from the Checking section for the M2 split)      *)
(* ------------------------------------------------------------------ *)

(** Data kind checked when a declared field is cast.

    [Shape_bytes] is any length. [Shape_int] is any integer. [Shape_bytes28]
    is a declared [PubKeyHash]: bytes whose length is
    [Locked_prim.pub_key_hash_bytes]. A [POSIXTime] field stays
    [NFChecked TPosix] so comparisons keep that type, and the cast checks
    it as [Shape_int]. *)
type shape_kind = Shape_bytes | Shape_int | Shape_bytes28

(** What a membership walk owes each element.

    [BEHash28] is the signatories view, or a list declared to contain
    [PubKeyHash]. Elements compare bytewise (D2/item-4): any width
    matches, kind mismatches compare false, and the walk does not stop
    at the first match. [BEPlain] is [Bytes],
    [ScriptHash], string, or a raw Data list used as bytes. Any width
    matches, and a non-bytes element is the previous [unBData] fault:
    that path does not promise a total kind decode. *)
type byte_elem = BEHash28 | BEPlain | BERow
      (* [BERow] is an extension-F per-row ledger list (input txids, mint
         policies): element-wise equality against a scalar, never a key
         slot and never a membership haystack. *)

(** M4 nominal values: a checked Constr cell of a declared type — either an
    imported datum-module constructor or a PlutusV3 library nominal with
    explicit fields. Arity-only types (TxInfo) and opaque types (ScriptInfo)
    are never nominal values: the first reads through declared views, the
    second has no checkable shape. *)
type nominal_field =
  | NFChecked of ty              (* a scalar datum field *)
  | NFTx of int * int            (* the checked TxInfo cell: Constr tag, arity *)
  | NFRaw                        (* PlutusV3.Data: raw unchecked data *)
  | NFNominal of nominal         (* a nested nominal cell *)
  | NFOpaque                     (* an opaque cell: reads below refuse E2903 *)
  | NFShape of shape_kind        (* a kind-checked Data field (TxOutRef) *)
and nominal = {
  nspelling : string;            (* "Module.Type" as the artifact spells it *)
  ntag : int;
  nfields : (string * nominal_field) list;
  nnoun : string option;         (* the policy's subject noun ("datum",
                                    "credential", ...) when this cell is the
                                    policy's second parameter: diagnostics
                                    word themselves after it *)
}
and ty =
  | TNominal of nominal       (* an explicit-field nominal cell (bindable) *)
  | TTx                       (* the checked TxInfo parameter *)
  | TScriptInfo               (* M1 R2: the unnarrowed script info *)
  | TBool
  | TBoolVec                  (* Boolean vector — needs a reduction (KRD-08) *)
  | TInt
  | TPosix
  | TBytes
  | TString                   (* a quoted-string byte operand (FAM-2) *)
  | TPubKeyHash               (* a validated 28-byte payment key hash (FAM-2) *)
  | TBytesList of byte_elem   (* signatories, or a datum byte-list field *)
  | TIntList                  (* extension F: a per-row integer list
                                 (input indexes, mint quantities) *)
  | TDataList                 (* M4: a Constr field list (constrFields) *)
  | TUnknown                  (* helper parameters: opaque, cannot refuse *)
  | TStatic                   (* M2: a static value (lambda/projection/type) *)

let ty_name = function
  | TNominal { nnoun = Some noun; _ } -> "the " ^ noun
  | TNominal n -> n.nspelling
  | TTx -> "TxInfo" | TBool -> "Boolean"
  | TScriptInfo -> "the unnarrowed script info"
  | TBoolVec -> "a Boolean vector" | TInt -> "Integer" | TPosix -> "PosixTime"
  | TBytes -> "bytes"
  (* FAM-2: a quoted string reads as bytes everywhere except the key
     slots, so every existing diagnostic keeps its wording; the key-slot
     refusals name the string explicitly. *)
  | TString -> "bytes"
  | TPubKeyHash -> "a payment key hash (PubKeyHash)"
  | TBytesList _ -> "a byte list" | TIntList -> "an integer list"
  | TDataList -> "a data list"
  | TUnknown -> "an unchecked value" | TStatic -> "a static value"

(** Integer-width comparison operators (ordering on PosixTime/integer
    widths, plus bytewise-attested equality). *)
type int_cmp = IGe | IGt | ILt | ILe | IEq

(** A cast target with a checked-TxInfo field (the ScriptContext): the
    cast also checks that field's Constr tag and arity and makes it the
    ambient transaction every TxInfo view reads. [si_idx] is the opaque
    script-info field, from which the own policy id derives. *)
type ctx_shape = {
  tx_idx : int;
  tx_tag : int;
  tx_arity : int;
  si_idx : int option;
}

(** Extension F: the row width an element-wise equality compares at —
    bytes (input txids, mint policies) or integers (input indexes, mint
    quantities). The checker records it on the node so the emitter
    decodes the scalar at the same width. *)
type eq_width = WBytes | WInt

(** The lowered form of an expression (post-check): every node resolved to a
    compile-time-known shape, ready for CPS emission. *)
type lexpr =
  | LBool of bool
  | LInt of Z.t
  | LBytes of Bytes.t                   (* a string literal, as bytes *)
  | LName of string
  | LTxSignatories                      (* the tx's signatory list *)
  | LValidityFrom
  | LValidityTo
  | LMintAsset of Bytes.t  (* tx[`mint;`asset(`script;"<hex tn>")] — the minted
                              quantity of one token under the context-derived
                              own policy id (the R3-MK policy leg) *)
  | LMintCountAt           (* tx[`mint;`count_at(`script)] — the distinct token
                              names minted under the own policy id (R4MV) *)
  | LMintCount             (* tx[`mint;`count] — the distinct (policy, token)
                              assets of the whole mint map (R4MV) *)
  | LPaidTo of lexpr          (* tx[`outputs;`paid_to(KEY)] — the lovelace
                              sum over distinct outputs whose payment
                              credential is KEY (S1 Set-parity). *)
  | LIn of lexpr * lexpr * byte_elem  (* scalar membership; the element contract *)
  | LInVec of lexpr * lexpr * byte_elem (* list-left membership: a vector *)
  | LInputsTxid                 (* tx[`inputs;`txid] — the per-input spent
                                   txid bytes (extension F) *)
  | LInputsIndex                (* tx[`inputs;`index] — the per-input spent
                                   output indexes (extension F) *)
  | LMintPolicy                 (* tx[`mint;`policy] — the per-row minted
                                   policy ids (extension F) *)
  | LMintQuantity               (* tx[`mint;`quantity] — the per-row minted
                                   quantities (extension F) *)
  | LEqVec of lexpr * lexpr * bool * eq_width (* element-wise =/<> of a
                                   per-row list against a scalar (extension
                                   F): a vector. The flag is true for `=`,
                                   false for `<>`; the width is the row
                                   width, so the emitter decodes the scalar
                                   at the same width *)
  | LAndVec of lexpr * lexpr    (* element-wise & of two Boolean vectors
                                   (extension F): a vector *)
  | LWhere of lexpr * lexpr     (* an integer list masked by a Boolean
                                   vector (extension F): an integer list *)
  | LBytesList of lexpr list * byte_elem (* a literal byte list (extension D) *)
  | LCmpInt of int_cmp * lexpr * lexpr  (* integer-width comparison *)
  | LEqBytes of lexpr * lexpr
  | LNeBytes of lexpr * lexpr
  | LEqBool of lexpr * lexpr
  | LNeBool of lexpr * lexpr
  | LAnd of lexpr * lexpr
  | LOr of lexpr * lexpr
  | LAdd of lexpr * lexpr
  | LMul of lexpr * lexpr                (* B4: integer multiplication *)
  | LSumVec of lexpr                    (* +/ — an integer count/sum *)
  | LAllVec of lexpr                    (* &/ — all-nonzero *)
  | LNot of lexpr                       (* negation (the Ne lowerings) *)
  | LConstrTag of lexpr                 (* M4: constrTag[x] — the Constr tag *)
  | LConstrFields of lexpr              (* M4: constrFields[x] — the field list *)
  | LCount of lexpr                     (* M4: count[xs] — the list length *)
  | LDataKind of lexpr                  (* B3 (lane 90 r4): chooseData[x] —
                                           the Data kind code (0 constr,
                                           1 map, 2 list, 3 int, 4 bytes) *)
  | LFirst of lexpr                     (* M4: first[xs] — the head element *)
  | LField of lexpr * int               (* 3G: field[xs; n] — positional projection *)
  | LCast of { ctag : int; carity : int; cspelling : string; csubject : lexpr;
               cctx : ctx_shape option; cshapes : shape_kind option list;
               cledger : bool; cnarrow : bool }
      (* M4: cast[T;x] — the checked cell (tag + exact arity, then the cell).
         [cshapes] is index-aligned with the fields. [None] is the historical
         cast (no field-kind check). [Some] is an explicit Data-kind check
         of that field, before any builtin unwrap.
         [cledger] is the ledger-decoder mark, set by the checker: the cast
         is written in the trusted adapter, targets a PlutusV3 ledger type,
         and its subject value is at a ledger-built position. Only such a
         cast may drop checks under ledger-context (the whole cast) or
         purpose (the tag of a purpose script). A user cast, a user-module
         target, and a ledger-named target over user Data stay checked.
         [cnarrow] marks a purpose-narrow desugar cast (the Spending /
         Minting / governance narrow nominals and their payload
         refinements): under ledger-context off the emitter may skip the
         whole cast when the bound name is never read, since the adapter
         requires already dropped and the binding validates nothing the
         rest of the program observes. Used bindings keep every check. *)
  | LNominalField of lexpr * int
      (* M4: a nominal field read — index into the subject cell's fields *)
  (* R4BS re-base: the byte views — computations over byte-valued
     operands.  The int-shaped results materialize as RAW integers
     (repr RInt); the byte-shaped results materialize as RAW bytestrings
     (repr RBytes) — the Data wrap is a use-site concern (emit_as_data),
     mirroring the datum field's raw-Data law. *)
  | LByteLen of lexpr                   (* bytes → Int: LengthOfByteString *)
  | LByteAt of lexpr * lexpr            (* bytes × Int → Int: IndexByteString *)
  | LByteSlice of lexpr * lexpr * lexpr (* bytes × Int × Int → bytes:
                                           SliceByteString(from, to−from) *)
  | LByteConcat of lexpr * lexpr        (* bytes × bytes → bytes:
                                           AppendByteString *)
  | LSha256 of lexpr                   (* bytes → bytes: Sha2_256 (Extension B:
                                           the only hash the karda surface
                                           supports; raw 32-byte digest) *)
  | LByteInt of lexpr                   (* bytes → Int, big-endian unsigned:
                                           ByteStringToInteger(true, x) *)

(** Field type mapping: Family_datums.plutus_type → the checker's lattice.
    Boolean and Value datum fields type as unchecked (no sanctioned wire
    encoding is pinned for them; every use validates at runtime instead of
    guessing a shape). *)
let ty_of_ftype (ftype : FD.plutus_type) : ty =
  match ftype with
  | FD.T_int -> TInt
  | FD.T_bytes | FD.T_string | FD.T_script_hash -> TBytes
  | FD.T_pub_key_hash -> TPubKeyHash
  | FD.T_posix_time -> TPosix
  | FD.T_list FD.T_pub_key_hash -> TBytesList BEHash28
  | FD.T_list FD.T_bytes | FD.T_list FD.T_script_hash | FD.T_list FD.T_string ->
      TBytesList BEPlain
  | FD.T_bool | FD.T_data | FD.T_unrecorded | FD.T_value
  | FD.T_list _ | FD.T_map _ | FD.T_pair _ | FD.T_option _ -> TUnknown

(** Boundary field of a declared datum scalar.

    [PubKeyHash] is checked as 28 bytes and projects as a payment key
    hash, so key slots keep its type. [POSIXTime] still projects as PosixTime;
    the cast's shape map checks it as an integer. Every other scalar
    keeps [ty_of_ftype] and is not given a new kind check: a plain byte
    string is not a payment key, and an integer's sign is not part of
    the boundary. *)
let field_of_ftype (ftype : FD.plutus_type) : nominal_field =
  match ftype with
  | FD.T_pub_key_hash -> NFShape Shape_bytes28
  | FD.T_posix_time -> NFChecked TPosix
  | other -> NFChecked (ty_of_ftype other)

(** A datum-module constructor as a nominal cast target. *)
let nominal_of_fields ~(tag : int) (fields : FD.field list) (spelling : string)
    : nominal =
  { nspelling = spelling;
    ntag = tag;
    nnoun = None;
    nfields =
      List.map (fun (f : FD.field) -> (f.FD.fname, field_of_ftype f.FD.ftype)) fields }

let nominal_of_ctor (ctor : FD.constructor) (spelling : string) : nominal =
  nominal_of_fields ~tag:ctor.FD.ctag ctor.FD.cfields spelling

(** The value representation a lexpr naturally materializes as.  RList
    marks a value that is ALREADY the untagged list: the tx`signatories
    view decodes TxInfo field 8 itself (signatories_list), so a binding
    over it must not be untagged a second time by a list consumer.  RBytes
    (R4BS re-base) marks a value that is ALREADY the raw bytestring: a
    byte view's byte-shaped result (slice/concat) is emitted unwrapped, so
    Data consumers wrap it once at the use (emit_as_data) and byte
    consumers (nested byte views) consume it directly. *)
type repr = RBool | RInt | RData | RList | RBytes

(** A datum field ALWAYS materializes as the raw Data cell (access_field_at
    reads the datum's field list): the integer decode is a use-site concern
    (emit_as_int applies UnIData to every RData name).  Typing an
    integer-family field RInt here would record a raw-Data binding under an
    integer repr and skip the decode at the name's uses — feeding Data into
    lessThanEqualsInteger, a residual that fails on every context while
    check reports ok.  The same use-site law covers list consumers: the
    signatories view emits the already-UNTAGGED list, so it carries RList
    and emit_as_list must skip the UnListData for names bound over it
    (round-2 NF1: a second untag is a CEK error on every context). *)
let preferred_repr (e : lexpr) : repr =
  match e with
  | LBool _ | LEqBool _ | LNeBool _ | LNot _ | LAnd _ | LOr _ | LAllVec _ ->
      RBool
  | LInt _ | LAdd _ | LMul _ | LSumVec _ | LMintAsset _ | LMintCountAt
  | LMintCount
  | LValidityFrom | LValidityTo | LConstrTag _ | LCount _ | LDataKind _ ->
      RInt
  | LPaidTo _ -> RInt
  | LByteLen _ | LByteAt _ | LByteInt _ -> RInt
  | LByteSlice _ | LByteConcat _ | LSha256 _ -> RBytes
  | LTxSignatories | LConstrFields _ | LBytesList _ | LInputsTxid
  | LInputsIndex | LMintPolicy | LMintQuantity | LWhere _ ->
      RList
  | LBytes _ | LEqBytes _ | LNeBytes _ | LIn _
  | LFirst _ | LField _ | LCast _ | LNominalField _ ->
      RData
  | LCmpInt _ -> RBool
  | LInVec _ | LEqVec _ | LAndVec _ -> RBool
      (* a vector: consumed only through a fused reduction *)
  | LName _ -> RData (* a name's repr resolves through the lowering env *)

let is_int_family = function TInt | TPosix -> true | _ -> false

let known_mismatch (l : ty) (r : ty) : bool =
  let known = function TUnknown -> false | _ -> true in
  if not (known l && known r) then false
  else
    match l, r with
    | TTx, _ | _, TTx -> true
    | TScriptInfo, _ | _, TScriptInfo -> true
    | TStatic, _ | _, TStatic -> true
    | ( TBool,
        (TInt | TPosix | TBytes | TString | TPubKeyHash | TBytesList _
        | TBoolVec) )
    | (TInt | TPosix | TBytes | TString | TPubKeyHash | TBytesList _ | TBoolVec),
      TBool ->
        true
    | (TBytes | TString | TPubKeyHash | TBytesList _), (TInt | TPosix)
    | (TInt | TPosix), (TBytes | TString | TPubKeyHash | TBytesList _) -> true
    | TBytesList _, (TBytes | TString | TPubKeyHash)
    | (TBytes | TString | TPubKeyHash), TBytesList _ -> true
    (* FAM-2: a key never meets a quoted string — the checker refuses
       that pair located with the key message before this rule fires. A
       key still meets computed or declared plain bytes bytewise. *)
    | TString, TPubKeyHash | TPubKeyHash, TString -> true
    | TBoolVec, (TInt | TPosix | TBytes | TString | TPubKeyHash | TBytesList _)
    | (TInt | TPosix | TBytes | TString | TPubKeyHash | TBytesList _), TBoolVec ->
        true
    | ( TDataList,
        ( TBool | TBoolVec | TInt | TPosix | TBytes | TString | TPubKeyHash
        | TBytesList _ ) )
    | ( TBool | TBoolVec | TInt | TPosix | TBytes | TString | TPubKeyHash
      | TBytesList _ ),
      TDataList ->
        true
    | TNominal _, TNominal _ -> false
    | TNominal _, _ | _, TNominal _ -> true
    | _ -> false

(** Where a require statement was written: the trusted PlutusV3 adapter
    ([Adapter_require]) or the program ([User_require]). Only a trusted
    require with a declared-purpose message may drop under purpose off;
    every user require stays, whatever its message. *)
type require_origin = User_require | Adapter_require

type checked_stmt =
  | CRequire of string * lexpr * S.span * require_origin
  | CBind of string * lexpr * ty
  | CExpr of lexpr * S.span (* M2: a bare expression statement *)
  | CConstrDecl of constr_decl
      (* Extension C: checked redeemer variant; emits nothing. *)
  | COn of {
      con_scrut : lexpr;
      con_bridge : string;
      con_arms :
        (string * int * (string * ty * int) list * checked_stmt list) list;
      con_reject : string;
      con_span : S.span;
    }
      (* Extension C: checked dispatch. [con_bridge] is the fresh cell the
         scrutinee binds over once (prefix [CBind]); each arm carries its
         declared tag, exact arity, typed fields (name, type, index) and
         checked body; [con_reject] errors when no arm matches. *)

(** PlutusV3 adapter ledger types, as the checker spells resolved targets
    ("Module.Type"). A user module's same-named type is a different
    spelling and never matches. *)
let is_plutus_ledger_spelling = function
  | "PlutusV3.ScriptContext" | "PlutusV3.TxInfo" | "PlutusV3.TxOutRef"
  | "PlutusV3.SpendingScript" | "PlutusV3.RewardingScript"
  | "PlutusV3.MintingScript" | "PlutusV3.CertifyingScript"
  | "PlutusV3.VotingScript" | "PlutusV3.ProposingScript" ->
      true
  | _ -> false

(** The purpose-script subset of the ledger spellings. *)
let is_plutus_script_spelling = function
  | "PlutusV3.SpendingScript" | "PlutusV3.RewardingScript"
  | "PlutusV3.MintingScript" | "PlutusV3.CertifyingScript"
  | "PlutusV3.VotingScript" | "PlutusV3.ProposingScript" ->
      true
  | _ -> false

type checked_program = {
  cp_kind : kind;            (* the purpose the combinator fixed *)
  cp_combinator : string;    (* the spelled combinator name *)
  cp_declared : string;      (* "Module.Type" as spelled; "" for R1/R2 *)
  cp_stmts : checked_stmt list; (* the inlined library lambda over the raw
                                   context, policy included *)
  cp_final : lexpr option;   (* the Boolean result expression *)
  cp_policy_span : S.span;
  cp_combinator_span : S.span;
    (* the spelled combinator name in the USER source. Inlined library
       guards carry library-text spans, which do not exist in the compiled
       source; the emitter attributes those guards here, so every source-map
       position names a real position of the compiled file
       (DEBT-RC-SOURCE-MAPS-LOCKED). *)
}

(** M2 static values: what a call argument or a bound name can be besides
    data. Lambdas, projections (a lambda with fixed leading arguments and
    ≥1 parameter still open) and declared types resolve entirely at
    checking time (static inlining: no recursion, no closures); nothing
    static ever lowers. *)
type static =
  | SNone
  | SLambda of lambda
  | SProj of lambda * static_arg list
  | SType of nominal * string (* the nominal type + its "Module.Type" spelling *)
and static_arg = AVal of lexpr * ty | AStatic of static

(** Resolve a name to its static value: the inlining table first, then the
    program's lambdas. Value bindings shadow both (the caller checks the
    value environment first). *)
let resolve_static ~(lambdas : lambda list)
    ~(statetbl : (string * static) list ref) (name : string) : static =
  match List.assoc_opt name !statetbl with
  | Some s -> s
  | None -> (
      match List.find_opt (fun (l : lambda) -> l.lname = name) lambdas with
      | Some lam -> SLambda lam
      | None -> SNone)

let span_of_expr = function
  | EBool (_, sp) | EInt (_, sp) | EStr (_, sp) | EHash (_, sp) -> sp
  | EName (_, sp) | EKey (_, _, sp) | EIndex (_, _, sp) -> sp
  | EMintAsset (_, _, sp) -> sp
  | EMintCountAt (_, sp) | EMintCount sp -> sp
  | EPaidTo (_, sp) -> sp
  | EList (_, sp) -> sp
  | ECast (_, _, sp) -> sp
  | EIn (_, _, sp) | ECmp (_, _, _, sp) | EWhere (_, _, sp) | EAnd (_, _, sp) -> sp
  | EOr (_, _, sp) | EAdd (_, _, sp) | EMul (_, _, sp) | EReduce (_, _, sp) -> sp
  | EByteView (_, _, sp) -> sp
  | ECall (_, _, sp) | EProj (_, _, sp) -> sp
  | ETypeRef ((_, sp), _) -> sp

(* ------------------------------------------------------------------ *)
(* Structural name resolution (unapplied helpers stay records)       *)
(* ------------------------------------------------------------------ *)

(** Structural name resolution for a lambda body (helper records): every
    name must resolve to a parameter or a binding; no type discipline.
    Calls and projections traverse their arguments; callees resolve only
    where applied (M2). *)
let check_names ~(params : string list) (lambda : lambda) : unit =
  let env = ref params in
  let rec names_of (e : expr) =
    match e with
    | EBool _ | EInt _ | EStr _ | EHash _ -> ()
    | EName (n, span) ->
        if not (List.mem n !env) then
          refuse code_name span
            (Printf.sprintf
               "unknown name `%s`: the locked surface resolves names only \
                through the lambda's parameters and bindings; there is no \
                fallback to a global name (KRD-06)" n)
    | EKey (s, _, _) | EIndex (s, _, _) -> names_of s
    | EMintAsset _ | EMintCountAt _ | EMintCount _ -> ()
    | EPaidTo (key, _) -> names_of key
    | EIn (l, r, _) | ECmp (_, l, r, _) | EAnd (l, r, _) | EOr (l, r, _)
    | EAdd (l, r, _) | EMul (l, r, _) | EWhere (l, r, _) ->
        names_of l;
        names_of r
    | EReduce (_, e, _) -> names_of e
    | EByteView (_, args, _) -> List.iter names_of args
    | ECall (_, args, _) | EProj (_, args, _) | EList (args, _) ->
        List.iter names_of args
    | ECast (_, subj, _) -> names_of subj
    | ETypeRef _ -> ()
  in
  List.iter
    (fun (stmt, _) ->
      match stmt with
      | SRequire (_, cond, _) -> names_of cond
      | SExpr (e, _) -> names_of e
      | SBind (name, value, _) ->
          names_of value;
          env := name :: !env
      | SConstrDecl _ -> ()
      | SOn { on_scrut = scrut, _; _ } ->
          (* Arm bodies are name-checked by the checker, which sees the
             declared fields in scope; the scrutinee checks here. *)
          names_of scrut)
    lambda.lbody;
  Option.iter (fun (e, _) -> names_of e) lambda.lfinal

let eof_span : S.span = point_span ~line:1 ~col:1

(** Structural scan: does the checked body read a mint view?  Programs
    without one lower exactly as before (the own-policy derivation is bound
    only when a mint view consumes it). *)
let rec expr_mentions_mint (e : lexpr) : bool =
  match e with
  | LMintAsset _ | LMintCountAt -> true
  | LPaidTo key -> expr_mentions_mint key
  | LBool _ | LInt _ | LBytes _ | LName _ | LTxSignatories
  | LValidityFrom | LValidityTo | LMintCount ->
      false
  | LIn (a, b, _) | LInVec (a, b, _) | LCmpInt (_, a, b) | LEqBytes (a, b)
  | LNeBytes (a, b) | LEqBool (a, b) | LNeBool (a, b) | LAnd (a, b)
  | LOr (a, b) | LAdd (a, b) | LMul (a, b) | LEqVec (a, b, _, _)
  | LAndVec (a, b) | LWhere (a, b) ->
      expr_mentions_mint a || expr_mentions_mint b
  | LInputsTxid | LInputsIndex | LMintPolicy | LMintQuantity -> false
  | LSumVec a | LAllVec a | LNot a -> expr_mentions_mint a
  | LConstrTag a | LConstrFields a | LCount a | LFirst a | LDataKind a ->
      expr_mentions_mint a
  | LField (a, _) -> expr_mentions_mint a
  | LCast { csubject = a; _ } -> expr_mentions_mint a
  | LNominalField (a, _) -> expr_mentions_mint a
  | LByteLen a | LByteInt a -> expr_mentions_mint a
  | LByteAt (a, b) -> expr_mentions_mint a || expr_mentions_mint b
  | LByteSlice (a, b, c) ->
      expr_mentions_mint a || expr_mentions_mint b || expr_mentions_mint c
  | LByteConcat (a, b) -> expr_mentions_mint a || expr_mentions_mint b
  | LSha256 a -> expr_mentions_mint a
  | LBytesList (elems, _) -> List.exists expr_mentions_mint elems

let rec stmt_mentions_mint = function
  | CRequire (_, cond, _, _) -> expr_mentions_mint cond
  | CBind (_, value, _) -> expr_mentions_mint value
  | CExpr (value, _) -> expr_mentions_mint value
  | CConstrDecl _ -> false
  | COn { con_scrut; con_arms; _ } ->
      expr_mentions_mint con_scrut
      || List.exists
           (fun (_, _, _, stmts) -> List.exists stmt_mentions_mint stmts)
           con_arms

(** Free names: every [LName] occurrence. Binders are ignored
    (conservative: shadowing only adds apparent uses, never hides one).
    No wildcard arm: a new lexpr constructor breaks this match and must
    be classified. *)
let rec free_expr acc = function
  | LName n -> n :: acc
  | LBool _ | LInt _ | LBytes _ | LTxSignatories | LValidityFrom
  | LValidityTo | LMintCount | LInputsTxid | LInputsIndex | LMintPolicy
  | LMintQuantity | LMintAsset _ | LMintCountAt ->
      acc
  | LPaidTo key -> free_expr acc key
  | LIn (a, b, _) | LInVec (a, b, _) | LCmpInt (_, a, b) | LEqBytes (a, b)
  | LNeBytes (a, b) | LEqBool (a, b) | LNeBool (a, b) | LAnd (a, b)
  | LOr (a, b) | LAdd (a, b) | LMul (a, b) | LEqVec (a, b, _, _)
  | LAndVec (a, b) | LWhere (a, b) ->
      free_expr (free_expr acc a) b
  | LSumVec a | LAllVec a | LNot a -> free_expr acc a
  | LConstrTag a | LConstrFields a | LCount a | LFirst a | LDataKind a ->
      free_expr acc a
  | LField (a, _) -> free_expr acc a
  | LCast { csubject = a; _ } -> free_expr acc a
  | LNominalField (a, _) -> free_expr acc a
  | LByteLen a | LByteInt a -> free_expr acc a
  | LByteAt (a, b) -> free_expr (free_expr acc a) b
  | LByteSlice (a, b, c) ->
      free_expr (free_expr (free_expr acc a) b) c
  | LByteConcat (a, b) -> free_expr (free_expr acc a) b
  | LSha256 a -> free_expr acc a
  | LBytesList (elems, _) -> List.fold_left free_expr acc elems

(** r12: pure literal values (no faults on lowering). A reference
    lowers by environment lookup, so a list of literal-or-name
    elements is pure too. Skippable in every check mode when dead:
    the checker resolved vector uses through to the literal, so the
    materialization binds nothing read. *)
let rec pure_literal = function
  | LBool _ | LInt _ | LBytes _ -> true
  | LBytesList (elems, _) -> List.for_all pure_elem elems
  | _ -> false
and pure_elem = function
  | LBool _ | LInt _ | LBytes _ | LName _ -> true
  | _ -> false

(** Live bind names over a statement tail and final expression: a single
    backward pass. Roots are the names read by non-bind statements, arm
    bodies (over-approximated, arms included), and the final expression;
    a [CBind] name joins only when read by live code, contributing its
    own value's names. Dead chains (an unread narrow cast whose only
    reader is another dead narrow cast) stay out. The set only grows, so
    shadowing can only keep a binding, never drop a read one; the
    emitter raises [Invalid_argument] on any unbound read, so a missed
    use would fail loudly at compile time rather than miscompile.
    [drop_req] mirrors the emitter's require gates: a dropped require
    contributes no roots, since it never evaluates. *)
let live_names ?(drop_req = fun _ _ -> false)
    (stmts : checked_stmt list) (final : lexpr option) : string list =
  let rec free_all_stmts acc = function
    | [] -> acc
    | CRequire (message, cond, _, origin) :: rest ->
        free_all_stmts
          (if drop_req origin message then acc else free_expr acc cond)
          rest
    | CBind (_, value, _) :: rest ->
        free_all_stmts (free_expr acc value) rest
    | CExpr (value, _) :: rest -> free_all_stmts (free_expr acc value) rest
    | CConstrDecl _ :: rest -> free_all_stmts acc rest
    | COn { con_scrut; con_arms; _ } :: rest ->
        let acc =
          List.fold_left
            (fun a (_, _, _, ss) -> free_all_stmts a ss)
            (free_expr acc con_scrut) con_arms
        in
        free_all_stmts acc rest
  in
  let roots =
    let r =
      match final with None -> [] | Some fe -> free_expr [] fe
    in
    List.fold_left
      (fun acc -> function
        | CRequire (message, cond, _, origin) ->
            if drop_req origin message then acc else free_expr acc cond
        | CBind _ -> acc
        | CExpr (value, _) -> free_expr acc value
        | CConstrDecl _ -> acc
        | COn { con_scrut; con_arms; _ } ->
            List.fold_left
              (fun a (_, _, _, ss) -> free_all_stmts a ss)
              (free_expr acc con_scrut) con_arms)
      r stmts
  in
  let live = ref roots in
  List.iter
    (function
      | CBind (name, value, _) ->
          if List.mem name !live then live := free_expr !live value
      | _ -> ())
    (List.rev stmts);
  !live

(** Bindings the emitter may drop under ledger-context off: unread narrow
    casts and dead pure aliases, closed under reference. Liveness alone is
    not enough: a dead-but-emitted bind (any other value shape) still
    evaluates its references, so skipping a name requires every mention to
    sit inside likewise-skipped binds. The fixpoint starts from the dead
    skippable-typed binds and shrinks to those whose mentions never escape
    the set; mentions from live code are impossible (they would be live).
    The escape test is per occurrence, not per name: a non-candidate
    occurrence is always emitted, so its mentions escape even when a
    same-named skipped alias shares the name (shadowing).
    The emitter additionally gates on ledger-context off. *)
let elidable_names ?(drop_req = fun _ _ -> false)
    (cur : checked_stmt) (rest : checked_stmt list)
    (final : lexpr option) : string list =
  (* [cur] joins the analysis so the bind under consideration is itself
     skippable, and so a live [cur] contributes its value's names (its
     dependencies must stay bound). A dead [cur] contributes nothing. *)
  let stmts = cur :: rest in
  let live = live_names ~drop_req stmts final in
  let show = function
    | CBind (n, LCast { cnarrow; cctx; _ }, _) ->
        Printf.sprintf "%s:cast(nw=%b,ctx=%s)" n cnarrow
          (match cctx with None -> "none" | Some _ -> "some")
    | CBind (n, LName _, _) -> n ^ ":alias"
    | CBind (n, _, _) -> n ^ ":other"
    | CRequire (msg, _, _, _) ->
        "req:" ^ String.sub msg 0 (min 20 (String.length msg))
    | CExpr _ -> "expr"
    | CConstrDecl _ -> "decl"
    | COn _ -> "on"
  in
  let dump skip =
    if Sys.getenv_opt "LANE90_DUMP_ELIDABLE" <> None then
      Printf.eprintf "LANE90 live=[%s] skip=[%s] binds=[%s]\n%!"
        (String.concat "," live)
        (String.concat "," skip)
        (String.concat "," (List.map show stmts))
  in
  let is_cand = function
    | CBind (_, LCast { cnarrow = true; cctx = None; _ }, _) -> true
    | CBind (_, LName _, _) -> true
    | CBind (_, v, _) when pure_literal v -> true
    | _ -> false
  in
  let rec binds_everywhere acc = function
    | [] -> acc
    | (CBind (n, v, _) as s) :: rest ->
        let acc = (n, v, is_cand s) :: acc in
        binds_everywhere acc rest
    | (CRequire _ | CExpr _ | CConstrDecl _) :: rest ->
        binds_everywhere acc rest
    | COn { con_arms; _ } :: rest ->
        binds_everywhere
          (List.fold_left
             (fun a (_, _, _, ss) -> binds_everywhere a ss)
             acc con_arms)
          rest
  in
  let all = binds_everywhere [] stmts in
  let cands =
    List.fold_left
      (fun acc (n, _, c) -> if c && not (List.mem n live) then n :: acc else acc)
      [] all
  in
  let rec close skip =
    let skip' =
      List.filter
        (fun n ->
          not
            (List.exists
               (fun (m, v, c) ->
                 (* An occurrence is emitted unless it is itself a skipped
                    candidate; a same-named skipped alias must not silence
                    the mentions of an emitted same-named cast (lane 90
                    r10: the V2-skeleton context cell and its shadowing
                    alias share [ctx]). *)
                 ((not c) || (not (List.mem m skip)))
                 && List.mem n (free_expr [] v))
               all))
        skip
    in
    if List.length skip' = List.length skip then skip else close skip'
  in
  let result = close cands in
  dump result;
  result

and body_mentions_mint (stmts : checked_stmt list) (final : lexpr option) :
    bool =
  List.exists stmt_mentions_mint stmts
  ||
  match final with Some fe -> expr_mentions_mint fe | None -> false

(** The hidden name of the script's one argument (the raw context). *)
let rawctx_name = "$rawctx"
