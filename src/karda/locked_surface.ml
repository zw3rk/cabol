(* Karda locked-surface route (gap-closure QR lane, WO-QR-karda 2026-10-03).

   Route landing: the base [karda check] route accepts the locked FC01
   surface.  The locked artifacts are q/K-shaped (KRD-01..KRD-19, the locked
   fixture test/family/locked_fc01/family_vesting_claim.karda):

     / slash comments (KRD-02) — % is NOT a comment here;
     imports:`PlutusV3`VestingDatumV1;                     (the module form:
     name:{[tx;datum] require["m";cond]; ...; 1b };         KRD-03's four
     c:PlutusV3.spendingValidator[M.T; logic];              locked parts —
     PlutusV3.exportValidator[`c;c];                        imports:, the pure
                                                            policy lambda, the
                                                            purpose combinator,
                                                            the exportValidator
                                                            registration)

   Rewarding boundary (gap-closure X-R lane, 2026-10-03): the same four-part
   module form extends additively with the rewardingValidator combinator —
   name:{[tx;cred] ...}; c:PlutusV3.rewardingValidator[M.T; logic];.  The
   declared record is the DATUM-DECLARED CREDENTIAL: the module declares the
   reward credential's shape (the V3 Credential is PubKeyCredential Constr 0
   [B] / ScriptCredential Constr 1 [B], so a tag-0 single-PubKeyHash record
   declares exactly the stake-key credential), the combinator fixes its
   Constr tag + exact arity at runtime, and the policy's second parameter
   cred reads the declared fields through the datum-field machinery (typed
   views, unknown-key refusals, decode-at-use).  ScriptInfo must be the
   rewarding shape Constr 2 [Credential]; a wrong purpose or malformed
   shape rejects fail-closed, and the boundary never fabricates identity
   (FAM-2).

   Minting policy leg (residual-closure R3 lane MK, 2026-10-08): the locked
   TxInfo views gain the MINT VALUE VIEW —
   tx[`mint;`asset(`script;"<even-length-hex token name>")>] — the minted
   quantity of one token under the CONTEXT-DERIVED own policy id (FAM-2:
   identity comes from the ScriptInfo — the minting currency symbol, or the
   spending own-reference resolution — never a literal; KRD-12's literal
   posture stands, and a literal policy slot refuses located).  Absent
   assets read 0 (the KRD-20 value law); the view is an Integer width
   consumed by the existing comparison/arithmetic machinery, and the
   own-policy id is derived only when the policy body actually reads a mint
   view (programs without one lower exactly as before).

   Minting boundary (residual-closure R3 lane MK, 2026-10-08, step 2): the
   purpose combinator family gains the mintingValidator spelling —
   name:{[tx;policy] ...}; c:PlutusV3.mintingValidator[M.T; logic];.  The
   declared record is the DATUM-DECLARED POLICY ID: the minting ScriptInfo
   is itself a Constr (Constr 0 [CurrencySymbol]), the combinator fixes its
   tag + exact arity against the imported record (a wrong-purpose shape or
   a declared arity the minting shape cannot have rejects fail-closed), and
   the policy's second parameter reads the declared fields off the
   ScriptInfo's own field list (field 0 = the currency symbol — the own
   policy id, FAM-2; unknown keys refuse KARD-E2826 with the policy noun).
   Exactly one purpose combinator per artifact (KRD-05); the backend
   purpose stamps Script_context.Minting.

   Certifying / Voting / Proposing boundaries (residual-closure R3 lane XK,
   2026-10-08): the purpose combinator family gains the certifyingValidator
   / votingValidator / proposingValidator spellings — the same four-part
   module form, each combinator fixing ITS purpose's ScriptInfo shape
   (certifying: Constr 3 [Integer; TxCert], exact arity 2; voting: Constr 4
   [Voter], exact arity 1; proposing: Constr 5 [Integer;
   ProposalProcedure], exact arity 2 — src/common/plutus_v3.ml
   ScriptInfo.certifying_tag/voting_tag/proposing_tag) and declaring the
   ScriptInfo's SUBJECT CELL with the imported record: the declared
   record's Constr tag + exact arity are fixed at runtime against the
   certifying TxCert (field 1), the voting Voter (field 0), and the
   proposing ProposalProcedure (field 1) — a wrong-purpose ScriptInfo, a
   wrong ScriptInfo arity, or a subject shape the declared record cannot
   have all reject fail-closed (the declared shape IS the runtime
   predicate, the rewarding credential law).  The policy's second
   parameter reads the subject cell's declared fields through the
   datum-field machinery (the certifying pool keys / retirement epoch and
   DRep deposit; the voting voter key — the context-only signatory
   membership leg; the proposing deposit, return-address key, and the
   unchecked governance-action slot whose concrete use fails the CEK
   fail-closed).  Wrong-purpose and FAM-2 laws are unchanged: the mint
   view under these purposes still derives no own policy id (fail-closed
   CEK), and no identity literal is fabricated.

   Ownership is PER-FORM (the WO's method constraint 2): [owns] gates on the
   locked spellings themselves — an [imports:] line, the
   PlutusV3.spendingValidator / rewardingValidator / mintingValidator /
   certifyingValidator / votingValidator / proposingValidator /
   exportValidator combinator spellings, or a
   top-level q lambda definition [name:{[…].  A canonical (pre-lock)
   program carries none of these, so dispatch is additive: every program
   that parsed before keeps its exact route; a program rejected before
   either still rejects (canonical route, unchanged diagnostics) or — when
   it uses the locked spellings — rejects with a located locked-route
   diagnostic instead of the pre-lock lexer error.

   Ground truth for every accepted form is the corpus census (all 154
   locked-surface karda artifacts under examples/corpus-idiomatic/, read
   only, verified 2026-10-03 in this lane):

     - comments: / at line start or after whitespace; // after whitespace
       (KRD-02).  % never comments on the locked surface.
     - imports:`PlutusV3`<Module>; — the module resolves through the
       installed module set (Family_datums, lane D-S); unknown modules and
       unknown declared types refuse located (KRD-14: datum types come from
       imported modules, never inline).
     - lambdas: {[p1;…;pn] stmts }; with bindings name:expr;, two-argument
       require["msg";cond];, and a final expression (or the last binding)
       as the lambda's value.
     - policy (exported) lambda: exactly [tx;datum] — first parameter is the
       checked TxInfo, second the combinator's typed datum (KRD-03/KRD-04).
     - expressions (census-bounded): backtick symbol-key lookup
       (datum`field, tx`signatories — KRD-06), the index-at-depth validity
       views tx[`validity;`from] and tx[`validity;`to] (KRD-06/KRD-09/T-K),
       membership in (KRD-10; list-left membership is the KRD-08/KRD-10
       threshold vector), comparisons > >= < <= = <> (ordering is
       integer-family only — byte-array ordering has no locked comparison,
       CU-043's recorded note; equality is attested bytewise, CU-165),
       & | conjunction/disjunction, +/ &/ reductions (KRD-08), integer
       addition (CU-039:88's waitTime+lockTime fence), 1b/0b Boolean atoms
       (KRD-12), integer and string literals.
     - user-lambda APPLICATION inlines where applied (M2: no recursion,
       no closures; a lambda is typed from its call-site arguments).
       Arguments may be data, lambdas or declared types; a trailing
       elided slot projects (f[a;]), and `f x` applies one argument.
       Unapplied helpers stay checked records (the corpus's own words:
       "contract records, not entries").

   Checking laws (each refusal is a located structured error, KARD-E28xx):
   require takes ONE scalar Boolean and aborts on false (KRD-07 — a Boolean
   vector refuses: reduce it first, KRD-08); the exported policy's result is
   a Boolean (KRD-04); unknown names/keys refuse with no fallback (KRD-06);
   comparisons type-check (PosixTime never compares with bytes, KRD-09);
   imports resolve; the combinator names an imported module's declared type
   (tag + exact arity checked at runtime — "the combinator fixes … datum
   type"); the export names the combinator binding (KRD-05: entry selection
   is explicit and name-blind).

   Lowering: one purpose residual per exported policy — ScriptContext
   decode, the ScriptInfo shape the combinator fixed (spending: Constr 1
   with the required-Just datum, Nothing/wrong shape = CEK failure,
   fail-closed; rewarding: Constr 2 [Credential] with the declared
   record's tag + arity; certifying/voting/proposing (R3-XK): the
   purpose's ScriptInfo Constr shape + the declared record's tag + arity
   on the purpose's subject cell — the TxCert, the Voter, the
   ProposalProcedure), then the policy statements in order (require
   aborts = error with the message) and the Boolean→Unit boundary (1b
   accepts, 0b rejects).  Membership walks the complete signatory list with
   every element validated (KRD-10, no numeric cap); the validity endpoint
   walk mirrors value_view.ml's documented view (closed t→t, open t→t+1,
   infinite/malformed bounds reject on access — KRD-06/KRD-09). *)

module S = Syntax
module P = Cabol_common.Plutus_v3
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

(* M1 (EP-KARDA): the R1/R2 code block. *)
let code_r1_arity = "KARD-E2900"
let code_r2_arity = "KARD-E2901"
let code_ctx_path = "KARD-E2902"
let code_unnarrowed = "KARD-E2903"
let code_structural_bind = "KARD-E2904"
let code_call_misuse = "KARD-E2905"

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
(* Lexer                                                               *)
(* ------------------------------------------------------------------ *)

type token =
  | TIdent of string
  | TInt of Z.t
  | TStr of string
  | TSym of string  (* `name — a backtick symbol *)
  | TBool of bool   (* 1b / 0b *)
  | TLbrace | TRbrace | TLbrack | TRbrack | TLParen | TRParen
  | TSemi | TColon | TDot
  | TGe | TGt | TLe | TLt | TEq | TNe
  | TAmp | TBar | TPlus | TStar | TDiv
  | TSumRed  (* +/ *)
  | TAllRed  (* &/ *)
  | TIn      (* in *)
  | TMod     (* mod *)

type ltoken = { tok : token; line : int; col : int; end_col : int }

let token_of_keyword = function
  | "in" -> Some TIn
  | "mod" -> Some TMod
  | _ -> None

(** The locked-surface lexer: whole-file, position-tracked.  Slash comments
    per KRD-02: [/] at line start or after whitespace comments to EOL;
    [//] after whitespace likewise; an attached slash (the [+/]/[&/]
    iterators, or an infix position) is never a comment.  [%] is NOT a
    comment on the locked surface (KRD-02's DON'T) and refuses located. *)
let lex (src : string) : (ltoken list, S.span * string) result =
  let n = String.length src in
  let tokens = ref [] in
  let line = ref 1 and col = ref 1 in
  let saw_ws = ref true in
  (* only whitespace since line start *)
  let push tok ~l ~c ~e =
    tokens := { tok; line = l; col = c; end_col = e } :: !tokens
  in
  let fail ~l ~c message = Error (point_span ~line:l ~col:c, message) in
  let rec loop i =
    if i >= n then Ok ()
    else
      let ch = src.[i] in
      if ch = '\n' then (
        incr line;
        col := 1;
        saw_ws := true;
        loop (i + 1))
      else if ch = ' ' || ch = '\t' || ch = '\r' then (
        incr col;
        loop (i + 1))
      else begin
        let l = !line and c0 = !col in
        let was_ws = !saw_ws in
        saw_ws := false;
        let continue ?(len = 1) tok =
          push tok ~l ~c:c0 ~e:(c0 + len);
          col := c0 + len;
          loop (i + len)
        in
        if ch = '/' && (was_ws || (i + 1 < n && src.[i + 1] = '/')) then begin
          (* Slash comment (KRD-02): skip to end of line. *)
          let rec eol j =
            if j >= n || src.[j] = '\n' then j else eol (j + 1)
          in
          let j = eol i in
          col := c0 + (j - i);
          loop j
        end
        else
          match ch with
          | '/' -> continue TDiv
          | '%' ->
              fail ~l ~c:c0
                "unexpected character `%`: the locked surface's comments are \
                 q slashes (`/` at line start or after whitespace), never \
                 percent (KRD-02)"
          | '{' -> continue TLbrace
          | '}' -> continue TRbrace
          | '[' -> continue TLbrack
          | ']' -> continue TRbrack
          | '(' -> continue TLParen
          | ')' -> continue TRParen
          | ';' -> continue TSemi
          | ':' -> continue TColon
          | '.' -> continue TDot
          | '*' -> continue TStar
          | '+' ->
              if i + 1 < n && src.[i + 1] = '/' then continue ~len:2 TSumRed
              else continue TPlus
          | '&' ->
              if i + 1 < n && src.[i + 1] = '/' then continue ~len:2 TAllRed
              else continue TAmp
          | '|' -> continue TBar
          | '>' ->
              if i + 1 < n && src.[i + 1] = '=' then continue ~len:2 TGe
              else continue TGt
          | '<' ->
              if i + 1 < n && src.[i + 1] = '>' then continue ~len:2 TNe
              else if i + 1 < n && src.[i + 1] = '=' then continue ~len:2 TLe
              else continue TLt
          | '=' ->
              if i + 1 < n && src.[i + 1] = '=' then
                fail ~l ~c:c0 "unexpected `==`; use single `=`"
              else continue TEq
          | '`' ->
              let rec name_end j =
                if j < n && is_ident_char src.[j] then name_end (j + 1)
                else j
              in
              let j = name_end (i + 1) in
              if j = i + 1 then
                fail ~l ~c:c0 "a backtick symbol needs a name after the backtick"
              else begin
                let name = String.sub src (i + 1) (j - i - 1) in
                push (TSym name) ~l ~c:c0 ~e:(c0 + (j - i));
                col := c0 + (j - i);
                loop j
              end
          | '1' | '0'
            when i + 1 < n && src.[i + 1] = 'b'
                 && (i + 2 >= n || not (is_ident_char src.[i + 2])) ->
              continue ~len:2 (TBool (ch = '1'))
          | '-' when i + 1 < n && src.[i + 1] >= '0' && src.[i + 1] <= '9'
            ->
              let rec digits j =
                if j < n && src.[j] >= '0' && src.[j] <= '9' then digits (j + 1)
                else j
              in
              let j = digits (i + 1) in
              let text = String.sub src i (j - i) in
              push (TInt (Z.of_string text)) ~l ~c:c0 ~e:(c0 + (j - i));
              col := c0 + (j - i);
              loop j
          | '0' .. '9' ->
              let rec digits j =
                if j < n && src.[j] >= '0' && src.[j] <= '9' then digits (j + 1)
                else j
              in
              let j = digits i in
              let text = String.sub src i (j - i) in
              push (TInt (Z.of_string text)) ~l ~c:c0 ~e:(c0 + (j - i));
              col := c0 + (j - i);
              loop j
          | '"' ->
              let buffer = Buffer.create 16 in
              let rec string_loop j =
                if j >= n then fail ~l ~c:c0 "unterminated string literal"
                else
                  match src.[j] with
                  | '"' ->
                      let text = Buffer.contents buffer in
                      push (TStr text) ~l ~c:c0 ~e:(c0 + (j + 1 - i));
                      col := c0 + (j + 1 - i);
                      loop (j + 1)
                  | '\\' when j + 1 < n -> (
                      match src.[j + 1] with
                      | ('"' | '\\') as escaped ->
                          Buffer.add_char buffer escaped;
                          string_loop (j + 2)
                      | _ ->
                          fail ~l ~c:(c0 + (j - i))
                            "only \\\" and \\\\ escapes are supported")
                  | other ->
                      Buffer.add_char buffer other;
                      string_loop (j + 1)
              in
              string_loop (i + 1)
          | ch when is_ident_start ch ->
              let rec name_end j =
                if j < n && is_ident_char src.[j] then name_end (j + 1)
                else j
              in
              let j = name_end (i + 1) in
              let text = String.sub src i (j - i) in
              (match token_of_keyword text with
               | Some kw ->
                   push kw ~l ~c:c0 ~e:(c0 + (j - i));
                   col := c0 + (j - i);
                   loop j
               | None ->
                   push (TIdent text) ~l ~c:c0 ~e:(c0 + (j - i));
                   col := c0 + (j - i);
                   loop j)
          | other ->
              fail ~l ~c:c0
                (Printf.sprintf "unexpected character %C on the locked surface"
                   other)
      end
  in
  match loop 0 with
  | Error _ as error -> error
  | Ok () -> Ok (List.rev !tokens)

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

type expr =
  | EBool of bool * S.span
  | EInt of Z.t * S.span
  | EStr of string * S.span
  | EName of string * S.span
  | EKey of expr * string * S.span  (* x`key — symbol-key lookup *)
  | EIndex of expr * string list * S.span
      (* x[`k1;`k2;…] — index-at-depth with at least two keys (the validity
         views, and the R2 context paths such as ctx[`tx;`validity;`from]) *)
  | EMintAsset of mint_slot * string * S.span
      (* tx[`mint;`asset(`script;"<hex tn>")] — the minted quantity of one
         token under the context-derived own policy id (R3-MK) *)
  | EIn of expr * expr * S.span
  | ECmp of cmp_op * expr * expr * S.span
  | EAnd of expr * expr * S.span
  | EOr of expr * expr * S.span
  | EAdd of expr * expr * S.span
  | EReduce of red_op * expr * S.span
  | ECall of string * expr list * S.span
      (* f[a1;…] or prefix `f x` — inlined where applied (M2) *)
  | EProj of string * expr list * S.span
      (* f[a1;…;] — a projection: the trailing elided slot leaves ≥1
         parameter open (M2) *)
  | ETypeRef of (string * S.span) * (string * S.span)
      (* M.T in argument position — a static type argument (M2) *)

type stmt =
  | SRequire of string * expr * S.span
  | SBind of string * expr * S.span
  | SExpr of expr * S.span (* a bare expression statement (M2) *)

type lambda = {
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

let kind_name = function
  | KSpending -> "spendingValidator"
  | KRewarding -> "rewardingValidator"
  | KMinting -> "mintingValidator"
  | KCertifying -> "certifyingValidator"
  | KVoting -> "votingValidator"
  | KProposing -> "proposingValidator"
  | KNoPurpose -> "validator"
  | KAnyPurpose -> "anyValidator"

(** The checked-subject noun: what the policy's second parameter IS.  The
    datum/credential wordings of the symbol-key refusals follow it. *)
let kind_noun = function
  | KSpending -> "datum"
  | KRewarding -> "credential"
  | KMinting -> "policy"
  | KCertifying -> "certificate"
  | KVoting -> "voter"
  | KProposing -> "proposal"
  | KNoPurpose -> "datum" (* unused: R1 has no second parameter *)
  | KAnyPurpose -> "context"

(** [true] for the six named-purpose combinators (they declare a datum type
    and narrow the script info); [false] for R1/R2. *)
let is_named_kind = function
  | KSpending | KRewarding | KMinting | KCertifying | KVoting | KProposing ->
      true
  | KNoPurpose | KAnyPurpose -> false

type combinator = {
  cbind : string;             (* binding name *)
  ckind : kind;               (* the purpose the combinator fixes *)
  cmodule : (string * S.span) option;  (* imported module spelling (named only) *)
  ctype : (string * S.span) option;    (* declared type spelling (named only) *)
  cpolicy : string * S.span;  (* policy lambda name *)
  cspan : S.span;
}

type export = { esym : string * S.span; evalue : string * S.span; espan : S.span }

type program = {
  pimports : (string * S.span) list; (* symbol vector after imports: *)
  pimport_span : S.span option;
  plambdas : lambda list;            (* in definition order *)
  pcombinators : combinator list;
  pexports : export list;
}

(* ------------------------------------------------------------------ *)
(* Parser                                                              *)
(* ------------------------------------------------------------------ *)

type parser_state = { toks : ltoken array; mutable idx : int }

exception Parse_fail of S.span * string

let pfail span message = raise (Parse_fail (span, message))

let pcurrent (p : parser_state) =
  if p.idx < Array.length p.toks then Some p.toks.(p.idx) else None

let ppeek p = Option.map (fun t -> t.tok) (pcurrent p)

let ptake (p : parser_state) =
  let t = pcurrent p in
  if p.idx < Array.length p.toks then p.idx <- p.idx + 1;
  t

let tok_span (t : ltoken) =
  span_of ~line:t.line ~start_col:t.col ~end_col:t.end_col

let pexpect (p : parser_state) (kind : token) what =
  match pcurrent p with
  | Some t when t.tok = kind ->
      ignore (ptake p);
      t
  | Some _ ->
      pfail (tok_span (Option.get (pcurrent p))) (Printf.sprintf "expected %s" what)
  | None ->
      pfail (point_span ~line:1 ~col:1) (Printf.sprintf "expected %s" what)

let expect_ident (p : parser_state) what =
  match ptake p with
  | Some t -> (
      match t.tok with
      | TIdent name -> (name, tok_span t)
      | _ -> pfail (tok_span t) ("expected " ^ what))
  | None -> pfail (point_span ~line:1 ~col:1) ("expected " ^ what)

(* Expression precedence (low → high): | ; & ; comparisons + in ; + ;
   reductions; atoms with postfix key lookup / index-at-depth. *)
let rec parse_expr p = parse_or p
and parse_or p =
  let rec loop left =
    match ppeek p with
    | Some TBar ->
        let t = Option.get (pcurrent p) in
        ignore (ptake p);
        let right = parse_and p in
        loop (EOr (left, right, tok_span t))
    | _ -> left
  in
  loop (parse_and p)
and parse_and p =
  let rec loop left =
    match ppeek p with
    | Some TAmp ->
        let t = Option.get (pcurrent p) in
        ignore (ptake p);
        let right = parse_cmp p in
        loop (EAnd (left, right, tok_span t))
    | _ -> left
  in
  loop (parse_cmp p)
and parse_cmp p =
  let left = parse_add p in
  match ppeek p with
  | Some (TGe | TGt | TLe | TLt | TEq | TNe | TIn) ->
      let t = Option.get (pcurrent p) in
      ignore (ptake p);
      let right = parse_add p in
      (match t.tok with
       | TGe -> ECmp (Ge, left, right, tok_span t)
       | TGt -> ECmp (Gt, left, right, tok_span t)
       | TLe -> ECmp (Le, left, right, tok_span t)
       | TLt -> ECmp (Lt, left, right, tok_span t)
       | TEq -> ECmp (Eq, left, right, tok_span t)
       | TNe -> ECmp (Ne, left, right, tok_span t)
       | TIn -> EIn (left, right, tok_span t)
       | _ -> assert false)
  | _ -> left
and parse_add p =
  let rec loop left =
    match ppeek p with
    | Some TPlus ->
        let t = Option.get (pcurrent p) in
        ignore (ptake p);
        let right = parse_reduce p in
        loop (EAdd (left, right, tok_span t))
    | _ -> left
  in
  loop (parse_reduce p)
and parse_reduce p =
  match ppeek p with
  | Some (TSumRed | TAllRed) ->
      (* q's reduce applies to the expression at its right — the corpus
         spells the element-wise threshold idiom `+/x=y` (CU-052:93, the
         count of matching positions), so the operand parses at comparison
         level. *)
      let t = Option.get (pcurrent p) in
      ignore (ptake p);
      let operand = parse_cmp p in
      (match t.tok with
       | TSumRed -> EReduce (RSum, operand, tok_span t)
       | _ -> EReduce (RAll, operand, tok_span t))
  | _ -> parse_postfix p
and parse_postfix p =
  let atom = parse_atom p in
  let rec loop e =
    match pcurrent p with
    | Some ({ tok = TSym key; _ } as t) ->
        ignore (ptake p);
        loop (EKey (e, key, tok_span t))
    | Some ({ tok = TLbrack; line; col; _ } as open_t) -> (
        ignore (ptake p);
        match ppeek p with
        | Some (TSym k1) ->
            let t1 = Option.get (pcurrent p) in
            ignore (ptake p);
            (match ppeek p with
             | Some TSemi -> (
                 ignore (ptake p);
                 match ppeek p with
                 | Some (TSym "asset") when k1 = "mint" -> (
                     (* The mint view (R3-MK's policy leg):
                        tx[`mint;`asset(`script;"<hex tn>")].  The policy
                        slot parses generically (symbol or literal) so the
                        checker refuses non-`script` slots located with the
                        FAM-2/KRD-12 wording. *)
                     ignore (ptake p);
                     ignore
                       (pexpect p TLParen
                          "`(` (the mint view spells tx[`mint;`asset(`script;\"<token-name>\")])");
                     let slot =
                       match pcurrent p with
                       | Some { tok = TSym "script"; line; col; end_col; _ } ->
                           ignore (ptake p);
                           SlotScript (span_of ~line ~start_col:col ~end_col)
                       | Some { tok = TSym name; line; col; end_col; _ } ->
                           ignore (ptake p);
                           SlotSym (name, span_of ~line ~start_col:col ~end_col)
                       | Some { tok = TStr text; line; col; end_col; _ } ->
                           ignore (ptake p);
                           SlotBytes (text, span_of ~line ~start_col:col ~end_col)
                       | Some t ->
                           pfail (tok_span t)
                             "the mint view's policy slot is the symbolic `script, as in tx[`mint;`asset(`script;\"<token-name>\")]"
                       | None ->
                           pfail (tok_span open_t)
                             "the mint view's policy slot is missing"
                     in
                     ignore
                       (pexpect p TSemi
                          "`;` between the mint view's policy slot and the token name");
                     let tn =
                       match pcurrent p with
                       | Some { tok = TStr tn; _ } ->
                           ignore (ptake p);
                           tn
                       | Some t ->
                           pfail (tok_span t)
                             "expected the token name string in the mint view, as in tx[`mint;`asset(`script;\"6e6674\")]"
                       | None ->
                           pfail (tok_span open_t)
                             "expected the token name string in the mint view"
                     in
                     ignore (pexpect p TRParen "`)` closing the mint view's asset arguments");
                     let close = pexpect p TRbrack "`]` closing the mint view" in
                     let sp =
                       span_of ~line ~start_col:col ~end_col:close.end_col
                     in
                     loop (EMintAsset (slot, tn, sp)))
                 | Some (TSym k2) ->
                     ignore (ptake p);
                     (* Further `;`symbol keys extend the depth path (M1: the
                        R2 three-key context paths). *)
                     let keys = ref [ k2; k1 ] in
                     let rec more_keys () =
                       match ppeek p with
                       | Some TSemi ->
                           ignore (ptake p);
                           (match ppeek p with
                            | Some (TSym k) ->
                                ignore (ptake p);
                                keys := k :: !keys;
                                more_keys ()
                            | Some _ ->
                                pfail
                                  (tok_span (Option.get (pcurrent p)))
                                  "expected a backtick symbol as the next depth key"
                            | None ->
                                pfail (point_span ~line:1 ~col:1)
                                  "expected a backtick symbol")
                       | _ -> ()
                     in
                     more_keys ();
                     let close = pexpect p TRbrack "`]`" in
                     let sp =
                       span_of ~line ~start_col:col ~end_col:close.end_col
                     in
                     ignore t1;
                     loop (EIndex (e, List.rev !keys, sp))
                 | Some _ ->
                     pfail
                       (tok_span (Option.get (pcurrent p)))
                       "expected a backtick symbol as the second depth key"
                 | None ->
                     pfail (point_span ~line:1 ~col:1)
                       "expected a second backtick symbol")
             | Some TRbrack ->
                 (* one-depth index: not an attested locked view (the census
                    attests tx[`validity;`from] / tx[`validity;`to] only) *)
                 let close = Option.get (pcurrent p) in
                 ignore (ptake p);
                 pfail (span_of ~line ~start_col:col ~end_col:close.end_col)
                   "index-at-depth needs two keys, as in tx[`validity;`from]"
             | Some _ ->
                 pfail
                   (tok_span (Option.get (pcurrent p)))
                   "expected a backtick symbol after `[`"
             | None ->
                 pfail (point_span ~line:1 ~col:1)
                   "expected a backtick symbol after `[`")
        | Some _ ->
            (* A user-lambda call f[a1;…] (M2: inlined where applied) or a
               projection f[a1;…;] (the trailing elided slot leaves ≥1
               parameter open). *)
            (match e with
             | EName (name, name_span) ->
                 let args = ref [] in
                 let elided = ref false in
                 let rec args_loop () =
                   match ppeek p with
                   | Some TRbrack -> ignore (ptake p)
                   | _ ->
                       args := parse_arg p :: !args;
                       (match ppeek p with
                        | Some TSemi ->
                            ignore (ptake p);
                            (match ppeek p with
                             | Some TRbrack ->
                                 elided := true;
                                 ignore (ptake p)
                             | _ -> args_loop ())
                        | Some TRbrack -> ignore (ptake p)
                        | Some _ ->
                            pfail (tok_span (Option.get (pcurrent p)))
                              "expected `;` or `]` in the argument list"
                        | None ->
                            pfail (point_span ~line:1 ~col:1)
                              "expected `]` closing the argument list")
                 in
                 args_loop ();
                 if !elided then EProj (name, List.rev !args, name_span)
                 else ECall (name, List.rev !args, name_span)
             | _ ->
                 pfail (span_of ~line ~start_col:col ~end_col:(col + 1))
                   "expected a backtick symbol after `[`")
        | None ->
            pfail (point_span ~line:open_t.line ~col:open_t.col)
              "expected `[`")
    | Some { tok = TIdent _ | TInt _ | TStr _ | TBool _ | TLParen; _ } -> (
        (* M2 prefix application: `f x` applies the name to one argument.
           Anything else followed by an atom keeps its existing error
           downstream. *)
        match e with
        | EName (name, name_span) ->
            let arg = parse_postfix p in
            loop (ECall (name, [ arg ], name_span))
        | _ -> e)
    | _ -> e
  in
  loop atom
and parse_atom p =
  match ptake p with
  | Some ({ tok = TInt v; line; col; end_col; _ } as t) ->
      ignore t;
      EInt (v, span_of ~line ~start_col:col ~end_col)
  | Some ({ tok = TBool v; line; col; end_col; _ } as t) ->
      ignore t;
      EBool (v, span_of ~line ~start_col:col ~end_col)
  | Some ({ tok = TStr v; line; col; end_col; _ } as t) ->
      ignore t;
      EStr (v, span_of ~line ~start_col:col ~end_col)
  | Some ({ tok = TIdent name; line; col; end_col; _ } as t) ->
      ignore t;
      EName (name, span_of ~line ~start_col:col ~end_col)
  | Some ({ tok = TLParen; _ } as t) ->
      ignore t;
      let inner = parse_expr p in
      (match ppeek p with
       | Some TRParen ->
           ignore (ptake p);
           inner
       | Some _ ->
           pfail (tok_span (Option.get (pcurrent p))) "expected `)`"
       | None -> pfail (point_span ~line:1 ~col:1) "expected `)`")
  | Some t -> pfail (tok_span t) "expected an expression"
  | None -> pfail (point_span ~line:1 ~col:1) "expected an expression"
and parse_arg p =
  (* M2: a call argument is an expression or a Module.Type reference (a
     static type argument). *)
  match pcurrent p with
  | Some { tok = TIdent m; line; col; end_col; _ }
    when p.idx + 2 < Array.length p.toks
         && p.toks.(p.idx + 1).tok = TDot
         && (match p.toks.(p.idx + 2).tok with TIdent _ -> true | _ -> false)
    ->
      ignore (ptake p);
      ignore (ptake p);
      let (t, tspan) = expect_ident p "the declared type name" in
      ETypeRef ((m, span_of ~line ~start_col:col ~end_col), (t, tspan))
  | _ -> parse_expr p

(* Program-level grammar:

   program := (import | lambda_def | combinator_bind | export_stmt)*
   import          := `imports` `:` sym_vector `;`
   lambda_def      := ident `:` `{` `[` params `]` body `}` (`;`)?
   combinator_bind := ident `:` `PlutusV3` `.` `spendingValidator`
                      `[` ident `.` ident `;` expr `]` (`;`)?
   export_stmt     := `PlutusV3` `.` `exportValidator`
                      `[` sym `;` expr `]` (`;`)?

   A lambda body is `;`-separated units: require[...] / bindings, with the
   last unit — when it is a bare expression — the lambda's value.  A
   trailing binding without a following expression is the value (q's
   statement-value rule: the corpus's helpers all end with a bare name, the
   fixture ends with the `1b` atom). *)

let parse_sym_vector (p : parser_state) : (string * S.span) list =
  let rec loop acc =
    match pcurrent p with
    | Some ({ tok = TSym name; _ } as t) ->
        ignore (ptake p);
        loop ((name, tok_span t) :: acc)
    | _ -> List.rev acc
  in
  loop []

(** Parse one lambda body: statements and optional final expression. *)
let parse_lambda_body (p : parser_state) :
    (stmt * S.span) list * (expr * S.span) option =
  let stmts = ref [] in
  let final = ref None in
  let rec unit_loop () =
    match ppeek p with
    | Some TRbrace -> ignore (ptake p)
    | Some (TIdent "require") -> (
        let kw_t = Option.get (pcurrent p) in
        let kw_span = tok_span kw_t in
        ignore (ptake p);
        ignore (pexpect p TLbrack "`[` (require takes [\"msg\"; condition])");
        (match ppeek p with
         | Some (TStr message) ->
             ignore (ptake p);
             ignore (pexpect p TSemi "`;` between the require message and its condition");
             let cond = parse_expr p in
             ignore (pexpect p TRbrack "`]` closing the require");
             stmts := (SRequire (message, cond, kw_span), kw_span) :: !stmts;
             after_unit ()
         | Some _ ->
             pfail (tok_span (Option.get (pcurrent p)))
               "require takes a message string first: require[\"message\"; condition]"
         | None ->
             pfail kw_span "expected the require message string"))
    | Some (TIdent _) ->
        (* binding or final expression: a unit starting with a name is a
           binding when a colon follows the name, otherwise the head of the
           final expression (e.g. the corpus's `coveredCount>=1` unit). *)
        let name_t = Option.get (pcurrent p) in
        let colon_next =
          p.idx + 1 < Array.length p.toks
          && (match p.toks.(p.idx + 1).tok with TColon -> true | _ -> false)
        in
        if colon_next then begin
          ignore (ptake p);
          ignore (ptake p);
          let name =
            match name_t.tok with
            | TIdent name -> name
            | _ -> assert false
          in
          let value = parse_expr p in
          stmts :=
            (SBind (name, value, tok_span name_t), tok_span name_t) :: !stmts;
          after_unit ()
        end
        else begin
          (* An expression unit headed by a name: the lambda's final
             expression before `}`, a bare expression statement before `;`
             (M2: evaluated for its effects, e.g. a helper call). *)
          let value = parse_expr p in
          let span =
            match value with
            | EBool (_, sp) | EInt (_, sp) | EStr (_, sp) -> sp
            | EName (_, sp) | EKey (_, _, sp) | EIndex (_, _, sp)
            | EMintAsset (_, _, sp)
            | EIn (_, _, sp) | ECmp (_, _, _, sp) | EAnd (_, _, sp)
            | EOr (_, _, sp) | EAdd (_, _, sp) | EReduce (_, _, sp)
            | ECall (_, _, sp) | EProj (_, _, sp) -> sp
            | ETypeRef ((_, sp), _) -> sp
          in
          (match ppeek p with
           | Some TSemi ->
               ignore (ptake p);
               stmts := (SExpr (value, span), span) :: !stmts;
               unit_loop ()
           | Some TRbrace ->
               final := Some (value, span);
               ignore (ptake p)
           | Some _ ->
               pfail (tok_span (Option.get (pcurrent p)))
                 "expected `;` or `}` after the expression"
           | None ->
               pfail (point_span ~line:1 ~col:1)
                 "expected `}` closing the lambda body")
        end
    | Some _ ->
        (* A non-name expression unit (1b, 0b, a comparison, …): final
           before `}`, a bare statement before `;` (M2). *)
        let value = parse_expr p in
        let span =
          match value with
          | EBool (_, sp) | EInt (_, sp) | EStr (_, sp) -> sp
          | EName (_, sp) | EKey (_, _, sp) | EIndex (_, _, sp)
          | EMintAsset (_, _, sp)
          | EIn (_, _, sp) | ECmp (_, _, _, sp) | EAnd (_, _, sp)
          | EOr (_, _, sp) | EAdd (_, _, sp) | EReduce (_, _, sp)
          | ECall (_, _, sp) | EProj (_, _, sp) -> sp
          | ETypeRef ((_, sp), _) -> sp
        in
        (match ppeek p with
         | Some TSemi ->
             ignore (ptake p);
             stmts := (SExpr (value, span), span) :: !stmts;
             unit_loop ()
         | Some TRbrace ->
             final := Some (value, span);
             ignore (ptake p)
         | Some _ ->
             pfail (tok_span (Option.get (pcurrent p)))
               "expected `;` or `}` after the expression"
         | None ->
             pfail (point_span ~line:1 ~col:1)
               "expected `}` closing the lambda body")
    | None -> pfail (point_span ~line:1 ~col:1) "expected `}` closing the lambda body"
  and after_unit () =
    match ppeek p with
    | Some TSemi ->
        ignore (ptake p);
        unit_loop ()
    | Some TRbrace -> ignore (ptake p)
    | Some _ ->
        pfail (tok_span (Option.get (pcurrent p))) "expected `;` or `}` in the lambda body"
    | None ->
        pfail (point_span ~line:1 ~col:1) "expected `}` closing the lambda body"
  in
  unit_loop ();
  (List.rev !stmts, !final)

let parse_program (p : parser_state) : program =
  let imports = ref [] in
  let import_span = ref None in
  let lambdas = ref [] in
  let combinators = ref [] in
  let exports = ref [] in
  let take_export ~kw_span =
    ignore (pexpect p TLbrack "`[` (exportValidator[`name; value])");
    match ppeek p with
    | Some (TSym sym) ->
        let sym_t = Option.get (pcurrent p) in
        ignore (ptake p);
        ignore (pexpect p TSemi "`;` between the entry symbol and the value");
        let value = parse_expr p in
        ignore (pexpect p TRbrack "`]` closing the exportValidator");
        (match ppeek p with
         | Some TSemi -> ignore (ptake p)
         | _ -> ());
        (match value with
         | EName (value_name, _) ->
             exports :=
               !exports
               @ [ { esym = (sym, tok_span sym_t);
                     evalue = (value_name, kw_span);
                     espan = kw_span } ]
         | _ ->
             pfail kw_span
               "exportValidator's second argument is the registered binding's name")
    | Some _ ->
        pfail (tok_span (Option.get (pcurrent p)))
          "exportValidator takes a backtick symbol naming the entry first"
    | None -> pfail kw_span "expected the exportValidator symbol"
  in
  let rec loop () =
    match ppeek p with
    | None -> ()
    | Some (TIdent "imports") -> (
        let t = Option.get (pcurrent p) in
        ignore (ptake p);
        ignore (pexpect p TColon "`:` after `imports`");
        let syms = parse_sym_vector p in
        ignore (pexpect p TSemi "`;` closing the imports line");
        if syms = [] then
          pfail (tok_span t)
            "imports takes a backtick symbol vector, as in imports:`PlutusV3`VestingDatumV1;";
        imports := !imports @ syms;
        import_span := Some (tok_span t);
        loop ())
    | Some (TIdent "PlutusV3") -> (
        let kw = Option.get (pcurrent p) in
        let kw_span = tok_span kw in
        ignore (ptake p);
        ignore (pexpect p TDot "`.` after `PlutusV3`");
        match ppeek p with
        | Some (TIdent "exportValidator") ->
            ignore (ptake p);
            take_export ~kw_span;
            loop ()
        | Some _ ->
            pfail (tok_span (Option.get (pcurrent p)))
              "expected `exportValidator` after `PlutusV3.` at the top level"
        | None ->
            pfail kw_span "expected `exportValidator` after `PlutusV3.`")
    | Some (TIdent name) -> (
        let name_t = Option.get (pcurrent p) in
        let name_span = tok_span name_t in
        ignore (ptake p);
        ignore (pexpect p TColon "`:` after the binding name");
        match ppeek p with
        | Some TLbrace -> (
            ignore (ptake p);
            ignore (pexpect p TLbrack "`[` starting the parameter list");
            let params = ref [] in
            let rec params_loop () =
              match ppeek p with
              | Some (TIdent _) ->
                  let (pname, _) = expect_ident p "a parameter name" in
                  params := pname :: !params;
                  (match ppeek p with
                   | Some TSemi ->
                       ignore (ptake p);
                       params_loop ()
                   | Some TRbrack -> ()
                   | Some _ ->
                       pfail (tok_span (Option.get (pcurrent p)))
                         "expected `;` or `]` in the parameter list"
                   | None ->
                       pfail (point_span ~line:1 ~col:1)
                         "expected `]` closing the parameter list")
              | Some TRbrack -> ()
              | Some _ ->
                  pfail (tok_span (Option.get (pcurrent p)))
                    "expected a parameter name"
              | None ->
                  pfail (point_span ~line:1 ~col:1)
                    "expected `]` closing the parameter list"
            in
            params_loop ();
            ignore (pexpect p TRbrack "`]` closing the parameter list");
            let (stmts, final) = parse_lambda_body p in
            (match ppeek p with
             | Some TSemi -> ignore (ptake p)
             | _ -> ());
            lambdas :=
              !lambdas
              @ [ { lname = name;
                    lparams = List.rev !params;
                    lbody = stmts;
                    lfinal = final;
                    lspan = name_span } ];
            loop ())
        | Some (TIdent "PlutusV3") -> (
            let kw = Option.get (pcurrent p) in
            let kw_span = tok_span kw in
            ignore (ptake p);
            ignore (pexpect p TDot "`.` after `PlutusV3`");
            let combinator_kind = function
              | "spendingValidator" -> Some KSpending
              | "rewardingValidator" -> Some KRewarding
              | "mintingValidator" -> Some KMinting
              | "certifyingValidator" -> Some KCertifying
              | "votingValidator" -> Some KVoting
              | "proposingValidator" -> Some KProposing
              | "validator" -> Some KNoPurpose
              | "anyValidator" -> Some KAnyPurpose
              | _ -> None
            in
            match ppeek p with
            | Some (TIdent name2) when combinator_kind name2 <> None -> (
                let kind = Option.get (combinator_kind name2) in
                ignore (ptake p);
                let bracket_hint =
                  if is_named_kind kind then
                    Printf.sprintf "`[` (%s[DATUM-TYPE; policy])"
                      (kind_name kind)
                  else
                    Printf.sprintf "`[` (%s[policy]: no datum type)"
                      (kind_name kind)
                in
                ignore (pexpect p TLbrack bracket_hint);
                (* R1/R2 take the policy name alone (no datum type). *)
                let declared =
                  if is_named_kind kind then (
                    let (module_name, module_span) =
                      expect_ident p "the imported module name"
                    in
                    ignore
                      (pexpect p TDot
                         "`.` between the module and the datum type");
                    let (type_name, type_span) =
                      expect_ident p "the declared datum type name"
                    in
                    ignore
                      (pexpect p TSemi
                         "`;` between the datum type and the policy");
                    Some ((module_name, module_span), (type_name, type_span)))
                  else None
                in
                let policy = parse_expr p in
                ignore
                  (pexpect p TRbrack
                     (Printf.sprintf "`]` closing the %s" (kind_name kind)));
                (match ppeek p with
                 | Some TSemi -> ignore (ptake p)
                 | _ -> ());
                (match policy with
                 | EName (policy_name, _) ->
                     let cmodule = Option.map fst declared in
                     let ctype = Option.map snd declared in
                     combinators :=
                       !combinators
                       @ [ { cbind = name;
                             ckind = kind;
                             cmodule;
                             ctype;
                             cpolicy = (policy_name, kw_span);
                             cspan = name_span } ]
                 | _ ->
                     pfail name_span
                       (if is_named_kind kind then
                          Printf.sprintf
                            "%s's second argument is the policy lambda's name"
                            (kind_name kind)
                        else
                          Printf.sprintf
                            "%s's argument is the policy lambda's name"
                            (kind_name kind)));
                loop ())
            | Some (TIdent "exportValidator") ->
                ignore (ptake p);
                take_export ~kw_span;
                loop ()
            | Some _ ->
                pfail (tok_span (Option.get (pcurrent p)))
                  "expected `spendingValidator`, `rewardingValidator`, `mintingValidator`, `certifyingValidator`, `votingValidator`, `proposingValidator`, `validator`, `anyValidator`, or `exportValidator` after `PlutusV3.`"
            | None ->
                pfail kw_span
                  "expected `spendingValidator`, `rewardingValidator`, `mintingValidator`, `certifyingValidator`, `votingValidator`, `proposingValidator`, `validator`, `anyValidator`, or `exportValidator` after `PlutusV3.`")
        | Some _ ->
            pfail (tok_span (Option.get (pcurrent p)))
              "expected `{[` (a lambda definition) or `PlutusV3.` (a combinator) after `:`"
        | None ->
            pfail name_span
              "expected `{[` or `PlutusV3.` after `:`")
    | Some _ ->
        pfail (tok_span (Option.get (pcurrent p)))
          "expected `imports:`, a lambda definition, or the PlutusV3 combinators"
  in
  loop ();
  { pimports = !imports;
    pimport_span = !import_span;
    plambdas = !lambdas;
    pcombinators = !combinators;
    pexports = !exports }

(* ------------------------------------------------------------------ *)
(* Route ownership — per-form, comment-aware                           *)
(* ------------------------------------------------------------------ *)

(** [true] when the source uses a locked-surface spelling OUTSIDE comments:
    an [imports:] line start, the PlutusV3.spendingValidator /
    rewardingValidator / mintingValidator / certifyingValidator /
    votingValidator / proposingValidator / validator / anyValidator /
    exportValidator combinator spellings, or a top-level q lambda
    definition ([name:{[…]).
    Canonical (pre-lock) programs carry none of these spellings (verified
    over every canonical example and every test source in this lane), so
    the gate is additive: it never reroutes a program that parsed before. *)
let owns (src : string) : bool =
  let n = String.length src in
  let prefix_matches prefix i =
    let len = String.length prefix in
    i + len <= n && String.sub src i len = prefix
  in
  (* [imports:] is only a locked spelling at a line start (optionally
     indented); the combinators are locked spellings anywhere outside
     comments. *)
  let at_line_head i =
    let rec back j =
      if j < 0 then true
      else
        match src.[j] with
        | ' ' | '\t' -> back (j - 1)
        | '\n' -> true
        | _ -> false
    in
    back (i - 1)
  in
  (* A top-level lambda definition: [name:{[] where [name] is an identifier
     preceded only by whitespace back to the line start. *)
  let lambda_def_at i =
    let name_end = i in
    let rec name_start j =
      if j >= 0 && is_ident_char src.[j] then name_start (j - 1) else j + 1
    in
    let ns = name_start (name_end - 1) in
    ns < name_end
    && is_ident_start src.[ns]
    && at_line_head ns
  in
  let rec scan i =
    if i >= n then false
    else
      let ch = src.[i] in
      if ch = '\n' then scan (i + 1)
      else if ch = ' ' || ch = '\t' || ch = '\r' then scan (i + 1)
      else if ch = '/' then (
        (* slash comment (line start or after whitespace, or //): skip it *)
        let after_ws = i = 0 || (match src.[i - 1] with ' ' | '\t' | '\r' | '\n' -> true | _ -> false) in
        let double = i + 1 < n && src.[i + 1] = '/' in
        if after_ws || double then
          let rec eol j = if j >= n || src.[j] = '\n' then j else eol (j + 1) in
          scan (eol i)
        else scan (i + 1))
  else if (at_line_head i && prefix_matches "imports:" i)
          || prefix_matches "PlutusV3.spendingValidator[" i
          || prefix_matches "PlutusV3.rewardingValidator[" i
          || prefix_matches "PlutusV3.mintingValidator[" i
          || prefix_matches "PlutusV3.certifyingValidator[" i
          || prefix_matches "PlutusV3.votingValidator[" i
          || prefix_matches "PlutusV3.proposingValidator[" i
          || prefix_matches "PlutusV3.validator[" i
          || prefix_matches "PlutusV3.anyValidator[" i
          || prefix_matches "PlutusV3.exportValidator[" i then true
      else if prefix_matches ":{[" i && lambda_def_at i then true
      else scan (i + 1)
  in
  scan 0

(* ------------------------------------------------------------------ *)
(* Checking                                                            *)
(* ------------------------------------------------------------------ *)

type ty =
  | TTx                       (* the checked TxInfo parameter *)
  | TDatum                    (* the combinator's typed datum parameter *)
  | TCtx                      (* M1 R2: the raw context parameter *)
  | TScriptInfo               (* M1 R2: the unnarrowed script info *)
  | TBool
  | TBoolVec                  (* Boolean vector — needs a reduction (KRD-08) *)
  | TInt
  | TPosix
  | TBytes
  | TBytesList                (* tx`signatories / a datum's byte-list field *)
  | TUnknown                  (* helper parameters: opaque, cannot refuse *)
  | TStatic                   (* M2: a static value (lambda/projection/type) *)

let ty_name = function
  | TTx -> "TxInfo" | TDatum -> "the datum" | TBool -> "Boolean"
  | TCtx -> "the raw context" | TScriptInfo -> "the unnarrowed script info"
  | TBoolVec -> "a Boolean vector" | TInt -> "Integer" | TPosix -> "PosixTime"
  | TBytes -> "bytes" | TBytesList -> "a byte list" | TUnknown -> "an unchecked value"
  | TStatic -> "a static value"

(** Integer-width comparison operators (ordering on PosixTime/integer
    widths, plus bytewise-attested equality). *)
type int_cmp = IGe | IGt | ILt | ILe | IEq

(** The lowered form of an expression (post-check): every node resolved to a
    compile-time-known shape, ready for CPS emission. *)
type lexpr =
  | LBool of bool
  | LInt of Z.t
  | LBytes of Bytes.t                   (* a string literal, as bytes *)
  | LName of string
  | LRedeemer                           (* M1 R2: the raw redeemer Data cell *)
  | LTxSignatories                      (* the tx's signatory list *)
  | LDatumField of int * FD.plutus_type * string  (* index, declared type, spelling *)
  | LValidityFrom
  | LValidityTo
  | LMintAsset of Bytes.t  (* tx[`mint;`asset(`script;"<hex tn>")] — the minted
                              quantity of one token under the context-derived
                              own policy id (the R3-MK policy leg) *)
  | LIn of lexpr * lexpr                (* scalar membership *)
  | LInVec of lexpr * lexpr             (* list-left membership: a vector *)
  | LCmpInt of int_cmp * lexpr * lexpr  (* integer-width comparison *)
  | LEqBytes of lexpr * lexpr
  | LNeBytes of lexpr * lexpr
  | LEqBool of lexpr * lexpr
  | LNeBool of lexpr * lexpr
  | LAnd of lexpr * lexpr
  | LOr of lexpr * lexpr
  | LAdd of lexpr * lexpr
  | LSumVec of lexpr                    (* +/ — an integer count/sum *)
  | LAllVec of lexpr                    (* &/ — all-nonzero *)
  | LNot of lexpr                       (* negation (the Ne lowerings) *)

(** Field type mapping: Family_datums.plutus_type → the checker's lattice.
    Boolean and Value datum fields type as unchecked (no sanctioned wire
    encoding is pinned for them; every use validates at runtime instead of
    guessing a shape). *)
let ty_of_ftype (ftype : FD.plutus_type) : ty =
  match ftype with
  | FD.T_int -> TInt
  | FD.T_bytes | FD.T_string | FD.T_pub_key_hash | FD.T_script_hash -> TBytes
  | FD.T_posix_time -> TPosix
  | FD.T_list FD.T_bytes | FD.T_list FD.T_pub_key_hash
  | FD.T_list FD.T_script_hash | FD.T_list FD.T_string -> TBytesList
  | FD.T_bool | FD.T_data | FD.T_unrecorded | FD.T_value
  | FD.T_list _ | FD.T_map _ | FD.T_pair _ | FD.T_option _ -> TUnknown

(** The value representation a lexpr naturally materializes as.  RList
    marks a value that is ALREADY the untagged list: the tx`signatories
    view decodes TxInfo field 8 itself (signatories_list), so a binding
    over it must not be untagged a second time by a list consumer. *)
type repr = RBool | RInt | RData | RList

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
  | LInt _ | LAdd _ | LSumVec _ | LMintAsset _ | LValidityFrom | LValidityTo ->
      RInt
  | LTxSignatories -> RList
  | LBytes _ | LEqBytes _ | LNeBytes _ | LIn _ | LDatumField _
  | LRedeemer ->
      RData
  | LCmpInt _ -> RBool
  | LInVec _ -> RBool (* a vector: consumed only through a fused reduction *)
  | LName _ -> RData (* a name's repr resolves through the lowering env *)

let is_int_family = function TInt | TPosix -> true | _ -> false

let known_mismatch (l : ty) (r : ty) : bool =
  let known = function TUnknown -> false | _ -> true in
  if not (known l && known r) then false
  else
    match l, r with
    | TTx, _ | _, TTx | TDatum, _ | _, TDatum -> true
    | TCtx, _ | _, TCtx | TScriptInfo, _ | _, TScriptInfo -> true
    | TStatic, _ | _, TStatic -> true
    | TBool, (TInt | TPosix | TBytes | TBytesList | TBoolVec)
    | (TInt | TPosix | TBytes | TBytesList | TBoolVec), TBool -> true
    | (TBytes | TBytesList), (TInt | TPosix)
    | (TInt | TPosix), (TBytes | TBytesList) -> true
    | TBytesList, TBytes | TBytes, TBytesList -> true
    | TBoolVec, (TInt | TPosix | TBytes | TBytesList)
    | (TInt | TPosix | TBytes | TBytesList), TBoolVec -> true
    | _ -> false

type checked_stmt =
  | CRequire of string * lexpr * S.span
  | CBind of string * lexpr * ty
  | CExpr of lexpr * S.span (* M2: a bare expression statement *)

type checked_program = {
  cp_kind : kind;            (* the purpose the combinator fixed *)
  cp_declared : string;      (* "Module.Type" as the artifact spells it *)
  cp_tag : int;
  cp_arity : int;
  cp_stmts : checked_stmt list;
  cp_final : lexpr option;   (* the Boolean result expression *)
  cp_policy_span : S.span;
  cp_mentions_mint : bool;   (* the body reads a mint view: the own policy id
                                is derived (FAM-2) before the policy runs *)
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
  | SType of FD.constructor * string (* the ctor + its "Module.Type" spelling *)
and static_arg = AVal of lexpr * ty | AStatic of static

(** Fresh inlining names ([statetbl] keys and [$aN] argument bindings).
    Reset per program by [check_program]; single-threaded checking makes a
    module counter safe. *)
let fresh_id = ref 0

let fresh_static (prefix : string) : string =
  incr fresh_id;
  Printf.sprintf "$%s%d" prefix !fresh_id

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
  | EBool (_, sp) | EInt (_, sp) | EStr (_, sp) -> sp
  | EName (_, sp) | EKey (_, _, sp) | EIndex (_, _, sp) -> sp
  | EMintAsset (_, _, sp) -> sp
  | EIn (_, _, sp) | ECmp (_, _, _, sp) | EAnd (_, _, sp) -> sp
  | EOr (_, _, sp) | EAdd (_, _, sp) | EReduce (_, _, sp) -> sp
  | ECall (_, _, sp) | EProj (_, _, sp) -> sp
  | ETypeRef ((_, sp), _) -> sp

(** [check_expr] → (lowered, type).
    [noun] is the checked second parameter's name — "datum" under
    spendingValidator, "credential" under rewardingValidator (the X-R
    lane's datum-declared reward credential); the symbol-key refusals word
    themselves after it.  [env] carries each name's type AND lowered shape
    (so a reduction fuses through a bound vector: `count:+/signed;` with
    signed:(datum`sigs) in tx`signatories lowers as ONE count walk — a
    Boolean vector is only ever consumed by a reduction, KRD-08).  Every
    refusal is a located structured error citing the register law it
    enforces. *)
let rec check_expr ~(ctor_name : string) ~(ctor_fields : FD.field list)
    ~(noun : string) ~(env : (string * ty * lexpr) list)
    ~(lambdas : lambda list)
    ~(find_module : string -> FD.schema option) ~(stack : string list)
    ~(prefix : checked_stmt list ref)
    ~(statetbl : (string * static) list ref) (e : expr) : lexpr * ty =
  match e with
  | EBool (b, _) -> (LBool b, TBool)
  | EInt (v, _) -> (LInt v, TInt)
  | EStr (s, _) -> (LBytes (Bytes.of_string s), TBytes)
  | EName (name, span) -> (
      match List.find_opt (fun (n, _, _) -> n = name) env with
      | Some (_, ty, _) -> (LName name, ty)
      | None -> (
          (* M2: a lambda name in value position is a static lambda value
             (it can be passed and applied, never computed with). *)
          match resolve_static ~lambdas ~statetbl name with
          | SNone ->
              refuse code_name span
                (Printf.sprintf
                   "unknown name `%s`: the locked surface resolves names only \
                    through the lambda's parameters and bindings; there is no \
                    fallback to a global name (KRD-06)" name)
          | _ -> (LName name, TStatic)))
  | EKey (subject, key, span) -> (
      let (se, sty) = check_expr ~ctor_name ~ctor_fields ~noun ~env ~lambdas ~find_module ~stack ~prefix ~statetbl subject in
      ignore se;
      match sty with
      | TTx ->
          if key = "signatories" then (LTxSignatories, TBytesList)
          else
            refuse code_tx_view span
              (Printf.sprintf
                 "unknown TxInfo key `%s: the locked surface's documented \
                  TxInfo views are tx`signatories and tx[`validity;`from] / \
                  tx[`validity;`to]; unknown keys fail checking and there \
                  is no fallback to a global name (KRD-06)"
                 key)
      | TDatum -> (
          let rec field_at index = function
            | [] -> None
            | (f : FD.field) :: rest ->
                if f.FD.fname = key then Some (index, f) else field_at (index + 1) rest
          in
          match field_at 0 ctor_fields with
          | Some (index, f) ->
              (LDatumField (index, f.FD.ftype, key), ty_of_ftype f.FD.ftype)
          | None ->
              refuse code_datum_key span
                (if noun = "datum" then
                   Printf.sprintf
                     "unknown datum key `%s`: the declared datum type %s \
                      declares no such field (KRD-06: unknown keys fail \
                      checking; there is no fallback)"
                     key ctor_name
                 else
                   Printf.sprintf
                     "unknown %s key `%s`: the declared %s record %s \
                      declares no such field (KRD-06: unknown keys fail \
                      checking; there is no fallback)"
                     noun key noun ctor_name))
      | TCtx -> (
          (* M1 R2: the raw context carries exactly tx, redeemer and
             scriptInfo. The tx/scriptInfo placeholders never lower: key
             subjects ignore them and every value position refuses TTx /
             TScriptInfo before lowering (see the SBind structural law). *)
          match key with
          | "tx" -> (LName "$ctx_tx", TTx)
          | "redeemer" -> (LRedeemer, TBytes)
          | "scriptInfo" -> (LName "$script_info", TScriptInfo)
          | _ ->
              refuse code_ctx_path span
                (Printf.sprintf
                   "unknown context key `%s`: the raw context carries \
                    exactly tx, redeemer and scriptInfo (R2); unknown keys \
                    fail checking and there is no fallback to a global name \
                    (KRD-06)" key))
      | TScriptInfo ->
          refuse code_unnarrowed span
            "the script info is unnarrowed under anyValidator (R2): narrow \
             it to one purpose before reading below it"
      | TUnknown ->
          refuse code_tx_view span
            (if noun = "datum" then
               "key lookup on the locked surface reads the checked tx and \
                datum parameters (KRD-06); this subject is not one of them"
             else
               Printf.sprintf
                 "key lookup on the locked surface reads the checked tx and \
                  %s parameters (KRD-06); this subject is not one of them"
                 noun)
      | _ ->
          refuse code_tx_view span
            (Printf.sprintf
               "symbol-key lookup reads the checked tx or %s parameter; \
                this subject is %s"
               noun
               (if sty = TDatum then
                  if noun = "datum" then ty_name sty else "the " ^ noun
                else ty_name sty)))
  | EIndex (subject, keys, span) -> (
      let (se, sty) = check_expr ~ctor_name ~ctor_fields ~noun ~env ~lambdas ~find_module ~stack ~prefix ~statetbl subject in
      ignore se;
      match sty, keys with
      | TTx, [ "validity"; "from" ] -> (LValidityFrom, TPosix)
      | TTx, [ "validity"; "to" ] -> (LValidityTo, TPosix)
      | TTx, [ "validity"; other ] ->
          refuse code_tx_view span
            (Printf.sprintf
               "unknown validity endpoint `%s: the sanctioned index-at-depth \
                views are tx[`validity;`from] and tx[`validity;`to] (KRD-06, \
                KRD-20)" other)
      | TTx, "validity" :: _ ->
          refuse code_tx_view span
            "the validity index-at-depth view takes exactly two keys, as in \
             tx[`validity;`from] (KRD-06, KRD-20)"
      | TTx, other :: _ ->
          refuse code_tx_view span
            (Printf.sprintf
               "unknown index-at-depth view tx[`%s; …]: the sanctioned views \
                are tx[`validity;`from] and tx[`validity;`to] (KRD-06, \
                KRD-20)" other)
      | TTx, [] -> assert false (* the parser keeps at least two keys *)
      | TCtx, [ "tx"; "validity"; "from" ] -> (LValidityFrom, TPosix)
      | TCtx, [ "tx"; "validity"; "to" ] -> (LValidityTo, TPosix)
      | TCtx, [ "tx"; "signatories" ] -> (LTxSignatories, TBytesList)
      | TCtx, [ "tx"; "validity"; other ] ->
          refuse code_ctx_path span
            (Printf.sprintf
               "unknown validity endpoint `%s: the sanctioned R2 context \
                paths are ctx[`tx;`validity;`from], \
                ctx[`tx;`validity;`to] and ctx[`tx;`signatories]" other)
      | TCtx, "tx" :: _ ->
          refuse code_ctx_path span
            "the sanctioned R2 context paths under `tx` are \
             ctx[`tx;`validity;`from], ctx[`tx;`validity;`to] and \
             ctx[`tx;`signatories]"
      | TCtx, "redeemer" :: _ ->
          refuse code_ctx_path span
            "ctx`redeemer is raw data: it takes no sub-reads"
      | TCtx, "scriptInfo" :: _ ->
          refuse code_unnarrowed span
            "the script info is unnarrowed under anyValidator (R2): narrow \
             it to one purpose before reading below it"
      | TCtx, other :: _ ->
          refuse code_ctx_path span
            (Printf.sprintf
               "unknown context key `%s`: the raw context carries exactly \
                tx, redeemer and scriptInfo (R2)" other)
      | TCtx, [] -> assert false (* the parser keeps at least two keys *)
      | TScriptInfo, _ ->
          refuse code_unnarrowed span
            "the script info is unnarrowed under anyValidator (R2): narrow \
             it to one purpose before reading below it"
      | _ ->
          refuse code_tx_view span
            "index-at-depth reads the checked tx parameter (KRD-06); this \
             subject is not the TxInfo parameter")
  | EMintAsset (slot, tn, span) -> (
      (* R1 policies take no context, so the mint view — a transaction
         read — refuses there. (Whether a tx/ctx parameter is in scope is
         exact: structural values can never be bound, see the SBind law.) *)
      let tx_in_scope =
        List.exists (fun (_, ty, _) -> ty = TTx || ty = TCtx) env
      in
      if not tx_in_scope then
        refuse code_ctx_path span
          "the mint view reads the transaction, but this policy takes no \
           context (an R1 validator policy takes no parameters)";
      (* The mint view (R3-MK's policy leg).  Policy slot: identity from
         context ONLY (FAM-2) — the symbolic `script; KRD-12 leaves identity
         literals unspelled on this surface, so any other slot refuses. *)
      (match slot with
       | SlotScript _ -> ()
       | SlotSym (spelling, sspan) | SlotBytes (spelling, sspan) ->
           refuse code_tx_view sspan
             (Printf.sprintf
                "the mint view's policy slot is the symbolic `script — the \
                 minted value is read under the transaction context's own \
                 policy id (FAM-2: identity from context only); KRD-12 \
                 leaves identity literals unspelled on the locked surface, \
                 and `%s` in the policy slot would fabricate one" spelling));
      (* Token name: even-length hex up to 32 bytes, possibly empty (the
         KRD-20 value-view identity law; empty = the NFT's empty name). *)
      let hex_digit = function
        | '0' .. '9' as c -> Some (Char.code c - Char.code '0')
        | 'a' .. 'f' as c -> Some (Char.code c - Char.code 'a' + 10)
        | 'A' .. 'F' as c -> Some (Char.code c - Char.code 'A' + 10)
        | _ -> None
      in
      let hex_bytes (text : string) : Bytes.t option =
        let n = String.length text in
        if n mod 2 <> 0 || n > 64 then None
        else
          let buffer = Bytes.create (n / 2) in
          let rec fill i =
            if i = n then Some buffer
            else
              match (hex_digit text.[i], hex_digit text.[i + 1]) with
              | Some hi, Some lo ->
                  Bytes.set buffer (i / 2) (Char.chr ((hi * 16) + lo));
                  fill (i + 2)
              | _ -> None
          in
          fill 0
      in
      (match hex_bytes tn with
       | Some bytes -> (LMintAsset bytes, TInt)
       | None ->
           refuse code_tx_view span
             (Printf.sprintf
                "the mint view's token name is even-length hex up to 32 \
                 bytes, possibly empty (KRD-20's value-view identity law); \
                 `%s` is not" tn)))
  | EIn (left, right, span) ->
      let (re, rty) = check_expr ~ctor_name ~ctor_fields ~noun ~env ~lambdas ~find_module ~stack ~prefix ~statetbl right in
      (match rty with
       | TBytesList | TUnknown -> ()
       | _ ->
           refuse code_membership span
             "membership's right side is the signatory list (tx`signatories, \
              KRD-10)");
      let (le, lty) = check_expr ~ctor_name ~ctor_fields ~noun ~env ~lambdas ~find_module ~stack ~prefix ~statetbl left in
      (match lty with
       | TBytes | TUnknown -> (LIn (le, re), TBool)
       | TBytesList -> (LInVec (le, re), TBoolVec)
       | _ ->
           refuse code_membership span
             "membership tests a byte key (a signatory hash) against the \
              signatory list (KRD-10); this left side is not a byte value")
  | ECmp (op, left, right, span) ->
      let (le, lty) = check_expr ~ctor_name ~ctor_fields ~noun ~env ~lambdas ~find_module ~stack ~prefix ~statetbl left in
      let (re, rty) = check_expr ~ctor_name ~ctor_fields ~noun ~env ~lambdas ~find_module ~stack ~prefix ~statetbl right in
      let subject_tyname ty =
        if ty = TDatum && noun <> "datum" then "the " ^ noun else ty_name ty
      in
      if known_mismatch lty rty then
        refuse code_cmp_types span
          (Printf.sprintf
             "this comparison joins %s with %s; the locked surface compares \
              like units only — Lovelace and PosixTime are units rather than \
              widths, and byte arrays have only bytewise equality (KRD-09)"
             (subject_tyname lty) (subject_tyname rty))
      else
        (match op with
        | Eq | Ne -> (
            match lty, rty with
            | TBool, TBool ->
                ((if op = Eq then LEqBool (le, re) else LNeBool (le, re)), TBool)
            | TBytesList, _ | _, TBytesList ->
                refuse code_cmp_types span
                  "a byte list compares only through membership (KRD-10); \
                   use `in` instead"
            | TBoolVec, _ | _, TBoolVec ->
                refuse code_cmp_types span
                  "a Boolean vector is not a scalar: reduce it first (KRD-08)"
            | (TBool, TUnknown) | (TUnknown, TBool) ->
                refuse code_cmp_types span
                  "this comparison joins a Boolean with an unchecked datum \
                   field; no Boolean wire encoding is pinned for unchecked \
                   fields (T_bool/T_data/T_value), so the locked surface \
                   refuses the equality instead of guessing a shape at \
                   runtime (KRD-09: like units only)"
            | (TBytes | TUnknown), (TBytes | TUnknown) ->
                ((if op = Eq then LEqBytes (le, re) else LNeBytes (le, re)),
                 TBool)
            | _ ->
                (if op = Eq then (LCmpInt (IEq, le, re), TBool)
                 else (LNot (LCmpInt (IEq, le, re)), TBool)))
        | Ge | Gt | Le | Lt ->
            if
              not
                ((is_int_family lty || lty = TUnknown)
                && (is_int_family rty || rty = TUnknown))
            then
              refuse code_cmp_types span
                "ordering comparisons hold between integer widths (PosixTime \
                 and integer); byte arrays have no locked ordering comparison \
                 — only bytewise equality is attested";
            let node =
              match op with
              | Ge -> LCmpInt (IGe, le, re)
              | Gt -> LCmpInt (IGt, le, re)
              | Le -> LCmpInt (ILe, le, re)
              | Lt -> LCmpInt (ILt, le, re)
              | _ -> assert false
            in
            (node, TBool))
  | EAnd (left, right, span) ->
      let (le, lty) = check_expr ~ctor_name ~ctor_fields ~noun ~env ~lambdas ~find_module ~stack ~prefix ~statetbl left in
      let (re, rty) = check_expr ~ctor_name ~ctor_fields ~noun ~env ~lambdas ~find_module ~stack ~prefix ~statetbl right in
      if (lty = TBool || lty = TUnknown) && (rty = TBool || rty = TUnknown)
      then (LAnd (le, re), TBool)
      else
        refuse code_cmp_types span
          "this conjunction composes Booleans; a Boolean vector is not a \
           scalar — reduce it first (KRD-07, KRD-08)"
  | EOr (left, right, span) ->
      let (le, lty) = check_expr ~ctor_name ~ctor_fields ~noun ~env ~lambdas ~find_module ~stack ~prefix ~statetbl left in
      let (re, rty) = check_expr ~ctor_name ~ctor_fields ~noun ~env ~lambdas ~find_module ~stack ~prefix ~statetbl right in
      if (lty = TBool || lty = TUnknown) && (rty = TBool || rty = TUnknown)
      then (LOr (le, re), TBool)
      else
        refuse code_cmp_types span
          "this disjunction composes Booleans; a Boolean vector is not a \
           scalar — reduce it first (KRD-07, KRD-08)"
  | EAdd (left, right, span) ->
      let (le, lty) = check_expr ~ctor_name ~ctor_fields ~noun ~env ~lambdas ~find_module ~stack ~prefix ~statetbl left in
      let (re, rty) = check_expr ~ctor_name ~ctor_fields ~noun ~env ~lambdas ~find_module ~stack ~prefix ~statetbl right in
      let addable ty = is_int_family ty || ty = TUnknown in
      if addable lty && addable rty then
        (LAdd (le, re), (if lty = TPosix || rty = TPosix then TPosix else TInt))
      else
        refuse code_cmp_types span
          "addition holds between integer widths (PosixTime, integer; the \
           CU-039 waitTime+lockTime fence); these operands are not integer \
           widths"
  | EReduce (rop, operand, span) ->
      let (oe, oty) = check_expr ~ctor_name ~ctor_fields ~noun ~env ~lambdas ~find_module ~stack ~prefix ~statetbl operand in
      (* Fuse through bound vectors transitively (see check_expr's env law
         above): an alias chain (`b:a; +/b`) follows every LName link to the
         underlying LInVec.  Every chain link materializes nothing (CBind
         skips TBoolVec bindings), so an unfused link would leave the
         reduction reading a name that was never bound — an unlocated
         emission crash.  The check env is built sequentially (a binding
         only sees earlier names), so the walk terminates. *)
      let rec vector_of (e : lexpr) : lexpr option =
        match e with
        | LName n -> (
            match List.find_opt (fun (m, _, _) -> m = n) env with
            | Some (_, _, stored) -> vector_of stored
            | None -> None)
        | LInVec _ -> Some e
        | _ -> None
      in
      let oe = match vector_of oe with Some v -> v | None -> oe in
      let oty =
        match oe with
        | LInVec _ -> TBoolVec
        | _ -> oty
      in
      (match rop, oty with
      | RSum, (TBoolVec | TUnknown) -> (LSumVec oe, TInt)
      | RAll, (TBoolVec | TUnknown) -> (LAllVec oe, TBool)
      | RSum, TBool ->
          refuse code_reduce span
            "+/ reduces a Boolean vector (the KRD-08 threshold idiom), not a \
             scalar Boolean; this operand is already a scalar"
      | RAll, TBool ->
          refuse code_reduce span
            "&/ reduces a Boolean vector (the KRD-08 all-hold idiom), not a \
             scalar Boolean; this operand is already a scalar"
      | _ ->
          refuse code_reduce span
            (Printf.sprintf
               "the %s reduction reduces a Boolean vector or an integer list; \
                this operand is %s (KRD-08)"
               (if rop = RSum then "+/" else "&/")
               (ty_name oty)))
  | ECall (name, args, span) ->
      (* M2: a value binding shadows every lambda of the same name. *)
      if List.exists (fun (n, _, _) -> n = name) env then
        refuse code_call_misuse span
          (Printf.sprintf
             "`%s` is bound to data, not a function: only lambdas, \
              projections and types apply" name)
      else
        let (lam, fixed) =
          match resolve_static ~lambdas ~statetbl name with
          | SLambda lam -> (lam, [])
          | SProj (lam, fixed) -> (lam, fixed)
          | SType (_, spelling) ->
              refuse code_call_misuse span
                (Printf.sprintf "`%s` is the type %s, not a function" name
                   spelling)
          | SNone ->
              refuse code_call_misuse span
                (Printf.sprintf
                   "unknown function `%s`: calls apply a lambda defined in \
                    this artifact (KRD-06: no fallback to a global name)"
                   name)
        in
        let (lx, ty, st) =
          check_call ~ctor_name ~ctor_fields ~noun ~env ~lambdas ~find_module
            ~stack ~prefix ~statetbl ~callee:lam ~fixed ~span args
        in
        (match st with
         | SNone -> (lx, ty)
         | s ->
             (* A static result re-enters the table under a fresh name: the
                helper's own table is restored on return. *)
             let c = fresh_static "c" in
             statetbl := (c, s) :: !statetbl;
             (LName c, ty))
  | EProj (name, fixed_exprs, span) ->
      if List.exists (fun (n, _, _) -> n = name) env then
        refuse code_call_misuse span
          (Printf.sprintf
             "`%s` is bound to data, not a function: only lambdas and \
              projections project" name)
      else
        let (lam, prev) =
          match resolve_static ~lambdas ~statetbl name with
          | SLambda lam -> (lam, [])
          | SProj (lam, prev) -> (lam, prev)
          | SType (_, spelling) ->
              refuse code_call_misuse span
                (Printf.sprintf "`%s` is the type %s, not a function" name
                   spelling)
          | SNone ->
              refuse code_call_misuse span
                (Printf.sprintf
                   "unknown function `%s`: projections project a lambda \
                    defined in this artifact" name)
        in
        let total =
          prev
          @ List.map
              (check_static_arg ~ctor_name ~ctor_fields ~noun ~env ~lambdas
                 ~find_module ~stack ~prefix ~statetbl)
              fixed_exprs
        in
        if List.length total >= List.length lam.lparams then
          refuse code_call_misuse span
            (Printf.sprintf
               "`%s` takes %d parameters; the projection fixes %d and leaves \
                no parameter open — apply it instead"
               name (List.length lam.lparams) (List.length total));
        let p = fresh_static "p" in
        statetbl := (p, SProj (lam, total)) :: !statetbl;
        (LName p, TStatic)
  | ETypeRef ((module_name, module_span), (type_name, type_span)) -> (
      (* M2: a static type argument resolves like a combinator's declared
         type (KRD-14). *)
      match find_module module_name with
      | None ->
          refuse code_import module_span
            (Printf.sprintf
               "unknown datum module `%s: the installed module set does not \
                declare it; datum types come from imported modules, never \
                inline declarations (KRD-14)" module_name)
      | Some schema -> (
          match
            List.find_opt
              (fun (c : FD.constructor) -> c.FD.cname = type_name)
              schema.FD.constructors
          with
          | None ->
              refuse code_combinator type_span
                (Printf.sprintf
                   "type %s is not declared by the imported module %s (%s) \
                    (KRD-14)" type_name module_name schema.FD.module_name)
          | Some ctor ->
              let t = fresh_static "t" in
              statetbl :=
                (t, SType (ctor, module_name ^ "." ^ type_name)) :: !statetbl;
              (LName t, TStatic)))

(** M2: check one static argument (shared by calls and projections). *)
and check_static_arg ~(ctor_name : string) ~(ctor_fields : FD.field list)
    ~(noun : string) ~(env : (string * ty * lexpr) list)
    ~(lambdas : lambda list)
    ~(find_module : string -> FD.schema option) ~(stack : string list)
    ~(prefix : checked_stmt list ref)
    ~(statetbl : (string * static) list ref) (e : expr) : static_arg =
  let (lx, ty) =
    check_expr ~ctor_name ~ctor_fields ~noun ~env ~lambdas ~find_module
      ~stack ~prefix ~statetbl e
  in
  match ty with
  | TStatic -> (
      match lx with
      | LName m -> (
          match resolve_static ~lambdas ~statetbl m with
          | SNone ->
              invalid_arg "locked_surface: a static argument without a value"
          | s -> AStatic s)
      | _ -> invalid_arg "locked_surface: a static argument without a name")
  | TTx | TDatum | TCtx | TScriptInfo ->
      let what =
        match ty with
        | TTx -> "the tx parameter"
        | TDatum -> "the " ^ noun ^ " parameter"
        | TCtx -> "the context parameter"
        | TScriptInfo -> "the script info"
        | _ -> assert false
      in
      refuse code_call_misuse (span_of_expr e)
        (Printf.sprintf
           "%s is a checked value, not data: it cannot be passed as a call \
            argument — read its views first (KRD-06)" what)
  | _ -> AVal (lx, ty)

(** M2: inline one full application. Returns the result shape, type and
    static value ([SNone] for data). *)
and check_call ~(ctor_name : string) ~(ctor_fields : FD.field list)
    ~(noun : string) ~(env : (string * ty * lexpr) list)
    ~(lambdas : lambda list)
    ~(find_module : string -> FD.schema option) ~(stack : string list)
    ~(prefix : checked_stmt list ref)
    ~(statetbl : (string * static) list ref) ~(callee : lambda)
    ~(fixed : static_arg list) ~(span : S.span) (arg_exprs : expr list) :
    lexpr * ty * static =
  let new_args =
    List.map
      (check_static_arg ~ctor_name ~ctor_fields ~noun ~env ~lambdas
         ~find_module ~stack ~prefix ~statetbl)
      arg_exprs
  in
  let all = fixed @ new_args in
  let want = List.length callee.lparams and got = List.length all in
  if got <> want then
    refuse code_call_misuse span
      (Printf.sprintf "`%s` takes %d parameter%s; this call supplies %d"
         callee.lname want
         (if want = 1 then "" else "s")
         got);
  if List.mem callee.lname stack then
    refuse code_call_misuse span
      (Printf.sprintf
         "recursive call of `%s`: calls lower by static inlining, so a \
          lambda cannot apply itself, directly or through another lambda"
         callee.lname);
  (* Bind the parameters and inline the body (typed where applied). The
     inlining table is restored afterwards: helper-internal static
     bindings must not leak into the caller. *)
  let saved = !statetbl in
  Fun.protect
    ~finally:(fun () -> statetbl := saved)
    (fun () ->
      let env = ref env in
      List.iter2
        (fun pname arg ->
          match arg with
          | AVal (lx, ty) ->
              (* The argument evaluates once into [$aN]; the parameter
                 name materializes over it (uses lower through [pname],
                 so it must be bound — shadowing across calls is sound
                 because each inline body follows its own binds). *)
              let a = fresh_static "a" in
              prefix := CBind (a, lx, ty) :: !prefix;
              prefix := CBind (pname, LName a, ty) :: !prefix;
              env := (a, ty, lx) :: (pname, ty, LName a) :: !env
          | AStatic s -> statetbl := (pname, s) :: !statetbl)
        callee.lparams all;
      let stack = callee.lname :: stack in
      let (body_env, last) =
        check_body ~ctor_name ~ctor_fields ~noun ~lambdas ~find_module ~stack
          ~prefix ~statetbl !env callee.lbody
      in
      let (flx, fty) =
        match callee.lfinal with
        | Some (final_expr, _) ->
            check_expr ~ctor_name ~ctor_fields ~noun ~env:body_env ~lambdas
              ~find_module ~stack ~prefix ~statetbl final_expr
        | None -> (
            match last with
            | Some (lx, ty) -> (lx, ty)
            | None ->
                refuse code_call_misuse callee.lspan
                  (Printf.sprintf
                     "`%s` must end with a value: a final expression or a \
                      trailing binding" callee.lname))
      in
      let fst =
        if fty = TStatic then
          match flx with
          | LName m -> resolve_static ~lambdas ~statetbl m
          | _ -> SNone
        else SNone
      in
      (flx, fty, fst))

(** M2: check one body, accumulating checked statements into [prefix] in
    reverse (the caller reverses once). Returns the grown environment and
    the trailing binding, if any. *)
and check_body ~(ctor_name : string) ~(ctor_fields : FD.field list)
    ~(noun : string) ~(lambdas : lambda list)
    ~(find_module : string -> FD.schema option) ~(stack : string list)
    ~(prefix : checked_stmt list ref)
    ~(statetbl : (string * static) list ref)
    (env : (string * ty * lexpr) list) (body : (stmt * S.span) list) :
    (string * ty * lexpr) list * (lexpr * ty) option =
  (* The checked second parameter's rendering in type-naming refusals. *)
  let subject_tyname ty =
    if ty = TDatum && noun <> "datum" then "the " ^ noun else ty_name ty
  in
  List.fold_left
    (fun (env, last) (stmt, span) ->
      match stmt with
      | SRequire (message, cond, kw_span) ->
          let (ce, cty) =
            check_expr ~ctor_name ~ctor_fields ~noun ~env ~lambdas
              ~find_module ~stack ~prefix ~statetbl cond
          in
          (match cty with
           | TBool -> ()
           | TBoolVec ->
               refuse code_require kw_span
                 "require takes one scalar Boolean (KRD-07); this condition \
                  is a Boolean vector — reduce it first (KRD-08: +/ or &/)"
           | other ->
               refuse code_require kw_span
                 (Printf.sprintf
                    "require takes one scalar Boolean (KRD-07); this \
                     condition is %s" (subject_tyname other)));
          prefix := CRequire (message, ce, span) :: !prefix;
          (env, last)
      | SBind (name, value, _) ->
          let (ve, vty) =
            check_expr ~ctor_name ~ctor_fields ~noun ~env ~lambdas
              ~find_module ~stack ~prefix ~statetbl value
          in
          (* The SBind structural law: checked values never lower, so
             binding one refuses located instead of reaching an unbound
             name at lowering. Static bindings live in the inlining table
             only (never the value environment); a data binding removes
             any static of the same name (rebinding shadows). *)
          let env =
            match vty with
            | TStatic -> (
                let st =
                  match ve with
                  | LName m -> resolve_static ~lambdas ~statetbl m
                  | _ -> SNone
                in
                statetbl := (name, st) :: List.remove_assoc name !statetbl;
                env)
            | _ ->
                statetbl := List.remove_assoc name !statetbl;
                let structural_noun =
                  match vty with
                  | TTx -> Some "the tx parameter"
                  | TDatum -> Some ("the " ^ noun ^ " parameter")
                  | TCtx -> Some "the context parameter"
                  | TScriptInfo -> Some "the script info"
                  | _ -> None
                in
                (match structural_noun with
                 | Some what ->
                     refuse code_structural_bind span
                       (Printf.sprintf
                          "%s is a checked value, not data: it cannot be \
                           bound to a name — read its views directly \
                           (KRD-06)" what)
                 | None -> ());
                (name, vty, ve) :: env
          in
          prefix := CBind (name, ve, vty) :: !prefix;
          (env, Some (ve, vty))
      | SExpr (value, _) ->
          let (ve, vty) =
            check_expr ~ctor_name ~ctor_fields ~noun ~env ~lambdas
              ~find_module ~stack ~prefix ~statetbl value
          in
          (match vty with
           | TTx | TDatum | TCtx | TScriptInfo ->
               let what =
                 match vty with
                 | TTx -> "the tx parameter"
                 | TDatum -> "the " ^ noun ^ " parameter"
                 | TCtx -> "the context parameter"
                 | TScriptInfo -> "the script info"
                 | _ -> assert false
               in
               refuse code_structural_bind span
                 (Printf.sprintf
                    "%s is a checked value, not data: it cannot stand alone \
                     as a statement (KRD-06)" what)
           | _ -> ());
          prefix := CExpr (ve, span) :: !prefix;
          (env, last))
    (env, None) body


(** Structural scan: does the checked body read a mint view?  Programs
    without one lower exactly as before (the own-policy derivation is bound
    only when a mint view consumes it). *)
let rec expr_mentions_mint (e : lexpr) : bool =
  match e with
  | LMintAsset _ -> true
  | LBool _ | LInt _ | LBytes _ | LName _ | LTxSignatories | LDatumField _
  | LValidityFrom | LValidityTo | LRedeemer ->
      false
  | LIn (a, b) | LInVec (a, b) | LCmpInt (_, a, b) | LEqBytes (a, b)
  | LNeBytes (a, b) | LEqBool (a, b) | LNeBool (a, b) | LAnd (a, b)
  | LOr (a, b) | LAdd (a, b) ->
      expr_mentions_mint a || expr_mentions_mint b
  | LSumVec a | LAllVec a | LNot a -> expr_mentions_mint a

let body_mentions_mint (stmts : checked_stmt list) (final : lexpr option) :
    bool =
  List.exists
    (function
      | CRequire (_, cond, _) -> expr_mentions_mint cond
      | CBind (_, value, _) -> expr_mentions_mint value
      | CExpr (value, _) -> expr_mentions_mint value)
    stmts
  ||
  match final with Some fe -> expr_mentions_mint fe | None -> false

(** Structural name resolution for a lambda body (helper records): every
    name must resolve to a parameter or a binding; no type discipline.
    Calls and projections traverse their arguments; callees resolve only
    where applied (M2). *)
let check_names ~(params : string list) (lambda : lambda) : unit =
  let env = ref params in
  let rec names_of (e : expr) =
    match e with
    | EBool _ | EInt _ | EStr _ -> ()
    | EName (n, span) ->
        if not (List.mem n !env) then
          refuse code_name span
            (Printf.sprintf
               "unknown name `%s`: the locked surface resolves names only \
                through the lambda's parameters and bindings; there is no \
                fallback to a global name (KRD-06)" n)
    | EKey (s, _, _) | EIndex (s, _, _) -> names_of s
    | EMintAsset _ -> ()
    | EIn (l, r, _) | ECmp (_, l, r, _) | EAnd (l, r, _) | EOr (l, r, _)
    | EAdd (l, r, _) ->
        names_of l;
        names_of r
    | EReduce (_, e, _) -> names_of e
    | ECall (_, args, _) | EProj (_, args, _) -> List.iter names_of args
    | ETypeRef _ -> ()
  in
  List.iter
    (fun (stmt, _) ->
      match stmt with
      | SRequire (_, cond, _) -> names_of cond
      | SExpr (e, _) -> names_of e
      | SBind (name, value, _) ->
          names_of value;
          env := name :: !env)
    lambda.lbody;
  Option.iter (fun (e, _) -> names_of e) lambda.lfinal

let eof_span : S.span = point_span ~line:1 ~col:1

(** Check the whole program; raise a located refusal on the first law
    violation.  Returns the exported policy's checked shape. *)
let check_program (prog : program) : checked_program =
  (* 1. Imports resolve against the installed module set (Family_datums).
     Exact-canonical spelling first: the mined set contains case-colliding
     CamelCase siblings (MultiSigDatumV1/MultisigDatumV1,
     HoloLockerStateV1/HololockerStateV1) whose shapes were mined from
     DIFFERENT units, and the either-spelling lookup returns the data-order
     first match — shadowing a module the installed set declares under the
     artifact's exact spelling and refusing its declared type (KRD-14).  An
     exact canonical CamelCase/snake match wins; the either-spelling lookup
     stays the fallback, so every non-colliding spelling (and every
     case-variant of a non-exact form) resolves exactly as before. *)
  let find_schema name =
    match
      List.find_opt
        (fun (s : FD.schema) ->
          String.equal s.FD.module_name name
          || String.equal s.FD.snake_name name)
        (FD.load ())
    with
    | Some schema -> Some schema
    | None -> FD.find name
  in
  let modules =
    List.filter_map
      (fun (name, span) ->
        if name = "PlutusV3" then None
        else
          match find_schema name with
          | Some schema -> Some (FD.normalize name, schema)
          | None ->
              refuse code_import span
                (Printf.sprintf
                   "unknown datum module `%s: the installed module set does \
                    not declare it; datum types come from imported modules, \
                    never inline declarations (KRD-14)" name))
      prog.pimports
  in
  let find_module name = List.assoc_opt (FD.normalize name) modules in
  (* 2. The locked four-part module form (KRD-03). *)
  if prog.plambdas = [] then
    refuse code_module_form eof_span
      "the locked module form needs a policy lambda: \
       name:{[tx;datum] require[\"msg\"; condition]; ...; 1b }; (KRD-03)";
  (match prog.pcombinators with
   | [] ->
       refuse code_module_form eof_span
         "the locked module form applies a purpose combinator (KRD-03): \
          name:PlutusV3.spendingValidator[Module.Type; policy]; or \
          name:PlutusV3.rewardingValidator[Module.Type; policy]; or \
          name:PlutusV3.mintingValidator[Module.Type; policy]; or \
          name:PlutusV3.certifyingValidator[Module.Type; policy]; or \
          name:PlutusV3.votingValidator[Module.Type; policy]; or \
          name:PlutusV3.proposingValidator[Module.Type; policy]; or \
          name:PlutusV3.validator[policy]; or \
          name:PlutusV3.anyValidator[policy]; — this artifact applies none"
   | [ _ ] -> ()
   | first :: second :: _ ->
       refuse code_export second.cspan
         (Printf.sprintf
            "exactly one entry is selected: this artifact applies a purpose \
             combinator more than once (%s and %s) (KRD-05)"
            (kind_name first.ckind)
            (kind_name second.ckind)));
  let combinator = List.hd prog.pcombinators in
  let kind = combinator.ckind in
  let noun = kind_noun kind in
  let combinator_name = kind_name kind in
  (* R1/R2 declare no datum type; the named combinators resolve theirs
     through the imported module (KRD-14). *)
  let (ctor_fields, ctor_name, cp_tag, cp_arity, cp_declared) =
    match kind with
    | KNoPurpose | KAnyPurpose -> ([], "", 0, 0, "")
    | KSpending | KRewarding | KMinting | KCertifying | KVoting | KProposing ->
        let ((module_name, module_span), (type_name, type_span)) =
          match (combinator.cmodule, combinator.ctype) with
          | Some m, Some t -> (m, t)
          | _ -> assert false (* the parser fills both for named kinds *)
        in
        let schema =
          match find_module module_name with
          | Some schema -> schema
          | None ->
              refuse code_import module_span
                (Printf.sprintf
                   "%s's datum module %s is not imported by this \
                    artifact's imports: line (KRD-03: import the datum \
                    module; KRD-14: datum types come from imported modules)"
                   combinator_name module_name)
        in
        let ctor =
          match
            List.find_opt
              (fun (c : FD.constructor) -> c.FD.cname = type_name)
              schema.FD.constructors
          with
          | Some ctor -> ctor
          | None ->
              refuse code_combinator type_span
                (Printf.sprintf
                   "type %s is not declared by the imported module %s (%s): \
                    the module's constrType records declare %s (KRD-14)"
                   type_name module_name schema.FD.module_name
                   (match schema.FD.constructors with
                    | [] ->
                        "no recorded shape (the module is name-resolvable, \
                         shape-unrecorded)"
                    | cs ->
                        String.concat ", "
                          (List.map
                             (fun (c : FD.constructor) -> c.FD.cname)
                             cs)))
        in
        ( ctor.FD.cfields,
          ctor.FD.cname,
          ctor.FD.ctag,
          List.length ctor.FD.cfields,
          Printf.sprintf "%s.%s" module_name type_name )
  in
  (* 3. The policy lambda. *)
  let (policy_name, policy_span) = combinator.cpolicy in
  let policy =
    match
      List.find_opt (fun (l : lambda) -> l.lname = policy_name) prog.plambdas
    with
    | Some lambda -> lambda
    | None ->
        refuse code_combinator policy_span
          (Printf.sprintf
             "%s's policy `%s` is not a lambda defined in \
              this artifact (KRD-03: a named pure policy lambda)"
             combinator_name policy_name)
  in
  (* R1 takes no parameters; R2 takes exactly [ctx]; the named
     combinators take exactly [tx;subject]. *)
  (match kind with
   | KNoPurpose ->
       if policy.lparams <> [] then
         refuse code_r1_arity policy.lspan
           (Printf.sprintf
              "the validator policy takes no parameters — [] -> Bool (R1: \
               the program cannot read the transaction); this lambda takes \
               %d parameters" (List.length policy.lparams))
   | KAnyPurpose ->
       if List.length policy.lparams <> 1 then
         refuse code_r2_arity policy.lspan
           (Printf.sprintf
              "the anyValidator policy takes exactly [ctx] — [Context] -> \
               Bool (R2: the raw context with tx, redeemer and scriptInfo); \
               this lambda takes %d parameters"
              (List.length policy.lparams))
   | KSpending | KRewarding | KMinting | KCertifying | KVoting | KProposing ->
       if List.length policy.lparams <> 2 then
         refuse code_combinator policy.lspan
           (Printf.sprintf
              "the policy lambda takes exactly [tx;%s] — [TxInfo; %s] -> Bool \
               (KRD-03/KRD-04); this lambda takes %d parameters"
              (match kind with
               | KSpending -> "datum"
               | KRewarding -> "cred"
               | KMinting -> "policy"
               | KCertifying -> "cert"
               | KVoting -> "voter"
               | KProposing -> "proposal"
               | KNoPurpose | KAnyPurpose -> assert false)
              ctor_name (List.length policy.lparams)));
  (* Helper lambdas: structural records (closed names), no type discipline. *)
  List.iter
    (fun (l : lambda) ->
      if l.lname <> policy_name then check_names ~params:l.lparams l)
    prog.plambdas;
  (* The checked second parameter's rendering in type-naming refusals. *)
  let subject_tyname ty =
    if ty = TDatum && noun <> "datum" then "the " ^ noun else ty_name ty
  in
  let base_env =
    match kind, policy.lparams with
    | KNoPurpose, [] -> []
    | KAnyPurpose, [ ctx_param ] -> [ (ctx_param, TCtx, LName ctx_param) ]
    | ( (KSpending | KRewarding | KMinting | KCertifying | KVoting
        | KProposing),
        [ tx_param; datum_param ] ) ->
        [ (tx_param, TTx, LName tx_param);
          (datum_param, TDatum, LName datum_param) ]
    | _ -> assert false (* the arity checks above fix every shape *)
  in
  (* The policy body: statements in order; the environment grows with each
     binding (q's sequential scope). Calls inline into [prefix] (M2). *)
  fresh_id := 0;
  let prefix = ref [] in
  let statetbl = ref [] in
  let stack = [ policy.lname ] in
  let (body_env, _) =
    check_body ~ctor_name ~ctor_fields ~noun ~lambdas:prog.plambdas
      ~find_module ~stack ~prefix ~statetbl base_env policy.lbody
  in
  let stmts = List.rev !prefix in
  (* 4. The policy's result must be one scalar Boolean (KRD-04). *)
  let final =
    match policy.lfinal with
    | Some (final_expr, final_span) ->
        let (fe, fty) =
          check_expr ~ctor_name ~ctor_fields ~noun ~env:body_env
            ~lambdas:prog.plambdas ~find_module ~stack ~prefix ~statetbl
            final_expr
        in
        (match fty with
         | TBool -> ()
         | TBoolVec ->
             refuse code_bool_result final_span
               "the policy's result is a Boolean vector: reduce it first \
                (KRD-04: the adapter statically rejects a policy function \
                with a non-Boolean result; KRD-08 for the reduction)"
         | other ->
             refuse code_bool_result final_span
               (Printf.sprintf
                  "the policy's result must be a scalar Boolean (KRD-04: \
                   the adapter statically rejects a policy function with a \
                   non-Boolean result); this result is %s"
                  (subject_tyname other)));
        Some fe
    | None -> (
        (* A trailing binding is the value (q's statement-value rule). *)
        match List.rev stmts with
        | CBind (_, ve, vty) :: _ ->
            (match vty with
             | TBool -> ()
             | TBoolVec ->
                 refuse code_bool_result policy.lspan
                   "the policy's trailing binding is a Boolean vector: \
                    reduce it first (KRD-04, KRD-08)"
             | other ->
                 refuse code_bool_result policy.lspan
                   (Printf.sprintf
                      "the policy's trailing binding must be a scalar \
                       Boolean (KRD-04); this binding is %s"
                      (subject_tyname other)));
            Some ve
        | _ ->
            refuse code_bool_result policy.lspan
              "the policy lambda must end with a Boolean value: a require \
               sequence followed by 1b/0b, a name, or a comparison (KRD-03, \
               KRD-07")
  in
  (* 5. The export registration (KRD-05). *)
  (match prog.pexports with
   | [] ->
       refuse code_module_form eof_span
         "the locked module form registers its entry explicitly (KRD-03): \
          PlutusV3.exportValidator[`name; value]; — this artifact registers \
          no entry (a no-export posture records the gap in LIMITATIONS, it \
          does not check green)"
   | [ _ ] -> ()
   | _ :: second :: _ ->
       refuse code_export second.espan
         "exactly one entry is selected (KRD-05): this artifact registers \
          more than one exportValidator entry");
  let export = List.hd prog.pexports in
  let (sym_name, sym_span) = export.esym in
  let (value_name, _value_span) = export.evalue in
  if value_name <> combinator.cbind then
    refuse code_export export.espan
      (Printf.sprintf
         "the registered value must be the %s binding `%s` \
          (KRD-05: entry selection is explicit); this registration names `%s`"
         combinator_name combinator.cbind value_name);
  let sym_resolves =
    List.exists (fun (l : lambda) -> l.lname = sym_name) prog.plambdas
    || sym_name = combinator.cbind
  in
  if not sym_resolves then
    refuse code_export sym_span
      (Printf.sprintf
         "the export symbol `%s` names no binding in this artifact (KRD-05)"
         sym_name);
  { cp_kind = kind;
    cp_declared;
    cp_tag;
    cp_arity;
    cp_stmts = stmts;
    cp_final = final;
    cp_policy_span = policy.lspan;
    cp_mentions_mint = body_mentions_mint stmts final }

(* ------------------------------------------------------------------ *)
(* CPS lowering: the validity endpoints and the membership walks       *)
(* ------------------------------------------------------------------ *)

(** The effective validity endpoint (KRD-06/KRD-09/T-K): TxInfo.valid_range
    (field 7) → Interval (Constr 0, exactly two fields) → the lower/upper
    Bound (Constr 0 [Extended; Closure]) → Extended Finite (Constr 1 [t]) →
    the closure flag (closed t→t, open t→t+1 lower / t−1 upper).  The lower
    endpoint REJECTS an infinite or malformed bound on access (KRD-06); the
    upper endpoint routes every infinite bound to [infinite] (the T-K
    fail-closed fence law).  Mirrors value_view.ml's documented walk. *)
let validity_endpoint ~(upper : bool) ~(txinfo : C.var)
    ~(finite : C.var -> C.term) ~(infinite : C.term) : C.term =
  let malformed_msg =
    "karda locked surface: the tx validity interval is not a readable \
     Plutus V3 Interval"
  in
  let infinite_msg =
    if upper then
      "karda locked surface: the validity upper bound is infinite"
    else
      "karda locked surface: the validity lower bound is infinite"
  in
  let range_d = H.fresh_var "lk_range_d" in
  let iv_pair = H.fresh_var "lk_iv_pair" in
  let iv_tag = H.fresh_var "lk_iv_tag" in
  let iv_tag_ok = H.fresh_var "lk_iv_ok" in
  let iv_fields = H.fresh_var "lk_iv_fields" in
  let arity_tail1 = H.fresh_var "lk_iv_ar1" in
  let arity_tail2 = H.fresh_var "lk_iv_ar2" in
  let arity_exact = H.fresh_var "lk_iv_exact" in
  let bound_d = H.fresh_var "lk_bound_d" in
  let bound_pair = H.fresh_var "lk_bound_pair" in
  let bound_tag = H.fresh_var "lk_bound_tag" in
  let bound_tag_ok = H.fresh_var "lk_bound_ok" in
  let k_bound = H.fresh_cont "lk_k_bound" in
  let bound_fields = H.fresh_var "lk_bound_flds" in
  let ext_d = H.fresh_var "lk_ext_d" in
  let ext_pair = H.fresh_var "lk_ext_pair" in
  let ext_tag = H.fresh_var "lk_ext_tag" in
  let is_finite = H.fresh_var "lk_is_finite" in
  let is_posinf = H.fresh_var "lk_is_posinf" in
  let k_ext = H.fresh_cont "lk_k_ext" in
  let ext_fields = H.fresh_var "lk_ext_flds" in
  let raw_d = H.fresh_var "lk_raw_d" in
  let raw = H.fresh_var "lk_raw" in
  let closure_d = H.fresh_var "lk_cl_d" in
  let closure_pair = H.fresh_var "lk_cl_pair" in
  let closure_tag = H.fresh_var "lk_cl_tag" in
  let closed = H.fresh_var "lk_closed" in
  let adjusted = H.fresh_var "lk_adjusted" in
  let endpoint = H.fresh_var "lk_endpoint" in
  let k_eff = H.fresh_cont "lk_k_eff" in
  (* Closure decode: closed keeps the raw endpoint, open adjusts by one
     (lower +1, upper −1). *)
  let closure_then_effective =
    H.access_field_at bound_fields P.Interval.Bound.closure_idx closure_d
      (H.bind_primop C.PUnConstrData [ C.TVar closure_d ] closure_pair
         (H.bind_primop C.PFstPair [ C.TVar closure_pair ] closure_tag
            (H.bind_primop
               C.PEq [ C.TVar closure_tag; C.TValue (C.VInt 1) ] closed
               (C.TIf (C.TVar closed,
                  C.TContApp (k_eff, [ C.TVar raw ]),
                  H.bind_primop
                    (if upper then C.PSub else C.PAdd)
                    [ C.TVar raw; C.TValue (C.VInt 1) ]
                    adjusted
                    (C.TContApp (k_eff, [ C.TVar adjusted ])))))))
  in
  let ext_dispatch =
    H.bind_primop C.PSndPair [ C.TVar ext_pair ] ext_fields
      (H.bind_primop C.PHeadList [ C.TVar ext_fields ] raw_d
         (H.bind_primop C.PUnIData [ C.TVar raw_d ] raw closure_then_effective))
  in
  let ext_tag_test =
    H.bind_primop
      C.PEq [ C.TVar ext_tag; C.TValue (C.VInt P.Interval.Extended.finite_tag) ]
      is_finite
      (C.TIf (C.TVar is_finite, ext_dispatch,
         H.bind_primop
           C.PEq
           [ C.TVar ext_tag; C.TValue (C.VInt P.Interval.Extended.pos_inf_tag) ]
           is_posinf
           (C.TIf (C.TVar is_posinf, infinite,
              if upper then
                (* Degenerate NegInf upper bound: also infinite (the T-K
                   empty-interval law: every fence is FALSE). *)
                let is_neginf = H.fresh_var "lk_is_neginf" in
                H.bind_primop
                  C.PEq
                  [ C.TVar ext_tag;
                    C.TValue (C.VInt P.Interval.Extended.neg_inf_tag) ]
                  is_neginf
                  (C.TIf (C.TVar is_neginf, infinite, C.TError infinite_msg))
              else
                (* `from` rejects every infinite/malformed bound on access
                   (KRD-06). *)
                C.TError infinite_msg))))
  in
  let ext_tag_read =
    H.bind_primop C.PFstPair [ C.TVar ext_pair ] ext_tag
      (C.TContApp (k_ext, [ C.TVar ext_tag ]))
  in
  let ext_unpack =
    C.TLetCont (k_ext, [ ext_tag ], ext_tag_test, ext_tag_read)
  in
  let ext_unpack =
    H.bind_primop C.PUnConstrData [ C.TVar ext_d ] ext_pair ext_unpack
  in
  let bound_dispatch =
    H.bind_primop
      C.PEq
      [ C.TVar bound_tag; C.TValue (C.VInt P.Interval.Bound.constr_tag) ]
      bound_tag_ok
      (C.TIf (C.TVar bound_tag_ok,
         H.bind_primop C.PSndPair [ C.TVar bound_pair ] bound_fields
           (H.bind_primop C.PHeadList [ C.TVar bound_fields ] ext_d ext_unpack),
         C.TError malformed_msg))
  in
  let bound_tag_read =
    H.bind_primop C.PFstPair [ C.TVar bound_pair ] bound_tag
      (C.TContApp (k_bound, [ C.TVar bound_tag ]))
  in
  let bound_unpack =
    H.bind_primop C.PUnConstrData [ C.TVar bound_d ] bound_pair
      (C.TLetCont (k_bound, [ bound_tag ], bound_dispatch, bound_tag_read))
  in
  let bound_idx =
    if upper then P.Interval.upper_bound_idx else P.Interval.lower_bound_idx
  in
  let interval_fields =
    H.bind_primop C.PSndPair [ C.TVar iv_pair ] iv_fields
      (H.bind_primop C.PTailList [ C.TVar iv_fields ] arity_tail1
         (H.bind_primop C.PTailList [ C.TVar arity_tail1 ] arity_tail2
            (H.bind_primop C.PNullList [ C.TVar arity_tail2 ] arity_exact
               (C.TIf (C.TVar arity_exact,
                  H.access_field_at iv_fields bound_idx bound_d bound_unpack,
                  C.TError malformed_msg)))))
  in
  let interval_tag_check =
    H.bind_primop
      C.PEq [ C.TVar iv_tag; C.TValue (C.VInt P.Interval.constr_tag) ]
      iv_tag_ok
      (C.TIf (C.TVar iv_tag_ok, interval_fields, C.TError malformed_msg))
  in
  let interval_walk =
    H.extract_txinfo_field txinfo P.TxInfo.valid_range range_d
      (H.bind_primop C.PUnConstrData [ C.TVar range_d ] iv_pair
         (H.bind_primop C.PFstPair [ C.TVar iv_pair ] iv_tag interval_tag_check))
  in
  C.TLetCont (k_eff, [ endpoint ], finite endpoint, interval_walk)

(** One complete pass over a signatory list, validating EVERY element and
    oring the needle match into the accumulator.  The recursion always
    continues to the tail (no early exit), so the accumulator is only used
    after the whole list has been validated — a malformed later signer
    fails the walk (PUnBData) even when an earlier element matched (KRD-10:
    the complete no-cap walk; authority: "every element is validated before
    the membership result is used").  Shape: value_view.ml's fold_list fix
    chain — the null check lives INSIDE the walker body (the outermost
    lambda parameter is consumed by `fix`, so the walker applies with
    [list; accumulator]). *)
let signatory_match_term ~(needle : C.term) ~(k_out : C.cont) ~(lst : C.var)
    : C.term =
  let self = H.fresh_var "lk_in_self" in
  let walker = H.fresh_var "lk_in_walker" in
  let walk_lst = H.fresh_var "lk_in_lst" in
  let acc = H.fresh_var "lk_in_acc" in
  let is_empty = H.fresh_var "lk_in_empty" in
  let k_empty = H.fresh_cont "lk_in_k_empty" in
  let head = H.fresh_var "lk_in_head" in
  let validated = H.fresh_var "lk_in_valid" in
  let matched = H.fresh_var "lk_in_match" in
  let k_match = H.fresh_cont "lk_in_k_match" in
  let tail = H.fresh_var "lk_in_tail" in
  let yes = H.fresh_var "lk_in_yes" in
  let body =
    let inspect =
      H.bind_primop C.PHeadList [ C.TVar walk_lst ] head
        (H.bind_primop C.PUnBData [ C.TVar head ] validated
           (C.TPrimApp (C.PEqualsData, [ needle; C.TVar head ], k_match)))
    in
    let on_match =
      C.TIf (C.TVar matched,
        H.bind_primop C.PTailList [ C.TVar walk_lst ] tail
          (C.TLet (yes, C.TValue (C.VBool true),
             C.TApp (C.TVar self, [ C.TVar tail; C.TVar yes ]))),
        H.bind_primop C.PTailList [ C.TVar walk_lst ] tail
          (C.TApp (C.TVar self, [ C.TVar tail; C.TVar acc ])))
    in
    C.TLetCont (k_match, [ matched ], on_match, inspect)
  in
  let walker_body =
    C.TLetCont (k_empty, [ is_empty ],
      C.TIf (C.TVar is_empty, C.TContApp (k_out, [ C.TVar acc ]), body),
      C.TPrimApp (C.PNullList, [ C.TVar walk_lst ], k_empty))
  in
  let fix =
    C.TApp (C.TValue (C.VBuiltin "fix"),
      [ C.TApp (C.TValue (C.VBuiltin "lambda"),
          [ C.TVar self;
            C.TApp (C.TValue (C.VBuiltin "lambda"),
              [ C.TVar walk_lst;
                C.TApp (C.TValue (C.VBuiltin "lambda"),
                  [ C.TVar acc; walker_body ]) ]) ]) ])
  in
  C.TLet (walker, fix,
    C.TApp (C.TVar walker, [ C.TVar lst; C.TValue (C.VBool false) ]))

(** Scalar membership: the complete validated walk's result continues. *)
let scalar_membership ~(needle : C.term) ~(lst : C.var)
    ~(k_found : C.var -> C.term) : C.term =
  let k_out = H.fresh_cont "lk_in_k_out" in
  let found = H.fresh_var "lk_in_found" in
  C.TLetCont (k_out, [ found ], k_found found,
    signatory_match_term ~needle ~k_out ~lst)

(** The complete signatories extraction: TxInfo.signatories (field 8), an
    untagged Data list. *)
let signatories_list ~(txinfo : C.var) ~(k : C.var -> C.term) : C.term =
  let fld_d = H.fresh_var "lk_sign_fld" in
  let lst = H.fresh_var "lk_sign_lst" in
  H.extract_txinfo_field txinfo P.TxInfo.signatories fld_d
    (H.bind_primop C.PUnListData [ C.TVar fld_d ] lst (k lst))

(** The membership VECTOR fold (list-left membership, KRD-08/KRD-10): for
    every element of [needle_list] — which ARRIVES as the untagged list,
    the LInVec arm having normalized the needle through emit_as_list's
    repr consult — whether it is among the signatories — every signatory
    element validated per test (the inner walk is the complete validated
    walk).  [sum] folds +/ (an integer count; empty vector counts 0);
    otherwise &/ (all-hold; the empty vector vacuously holds, matching the
    corpus's recorded list.all reading). *)
let vector_membership_fold ~(sum : bool) ~(needle_list : C.var)
    ~(signatories : C.var) ~(k_out : C.var -> C.term) : C.term =
  let k_result = H.fresh_cont "lk_vec_k_out" in
  let result = H.fresh_var "lk_vec_result" in
  let o_self = H.fresh_var "lk_vec_self" in
  let o_walker = H.fresh_var "lk_vec_walker" in
  let o_lst = H.fresh_var "lk_vec_lst" in
  let o_acc = H.fresh_var "lk_vec_acc" in
  let o_empty = H.fresh_var "lk_vec_empty" in
  let k_o_empty = H.fresh_cont "lk_vec_k_empty" in
  let o_head = H.fresh_var "lk_vec_head" in
  let o_tail = H.fresh_var "lk_vec_tail" in
  let flag = H.fresh_var "lk_vec_flag" in
  let k_flag = H.fresh_cont "lk_vec_k_flag" in
  let new_acc = H.fresh_var "lk_vec_acc1" in
  let k_add = H.fresh_cont "lk_vec_k_add" in
  let one = H.fresh_var "lk_vec_one" in
  let zero = H.fresh_var "lk_vec_zero" in
  let false_v = H.fresh_var "lk_vec_false" in
  let start = if sum then C.TValue (C.VInt 0) else C.TValue (C.VBool true) in
  let body =
    let inspect =
      H.bind_primop C.PHeadList [ C.TVar o_lst ] o_head
        (scalar_membership ~needle:(C.TVar o_head) ~lst:signatories
           ~k_found:(fun b -> C.TContApp (k_flag, [ C.TVar b ])))
    in
    let update =
      if sum then
        C.TLetCont (k_add, [ new_acc ],
          H.bind_primop C.PTailList [ C.TVar o_lst ] o_tail
            (C.TApp (C.TVar o_self, [ C.TVar o_tail; C.TVar new_acc ])),
          C.TIf (C.TVar flag,
            C.TLet (one, C.TValue (C.VInt 1),
              C.TPrimApp (C.PAdd, [ C.TVar o_acc; C.TVar one ], k_add)),
            C.TLet (zero, C.TValue (C.VInt 0),
              C.TPrimApp (C.PAdd, [ C.TVar o_acc; C.TVar zero ], k_add))))
      else
        H.bind_primop C.PTailList [ C.TVar o_lst ] o_tail
          (C.TIf (C.TVar flag,
             C.TApp (C.TVar o_self, [ C.TVar o_tail; C.TVar o_acc ]),
             C.TLet (false_v, C.TValue (C.VBool false),
               C.TApp (C.TVar o_self, [ C.TVar o_tail; C.TVar false_v ]))))
    in
    C.TLetCont (k_flag, [ flag ], update, inspect)
  in
  let walker_body =
    C.TLetCont (k_o_empty, [ o_empty ],
      C.TIf (C.TVar o_empty, C.TContApp (k_result, [ C.TVar o_acc ]), body),
      C.TPrimApp (C.PNullList, [ C.TVar o_lst ], k_o_empty))
  in
  let fix =
    C.TApp (C.TValue (C.VBuiltin "fix"),
      [ C.TApp (C.TValue (C.VBuiltin "lambda"),
          [ C.TVar o_self;
            C.TApp (C.TValue (C.VBuiltin "lambda"),
              [ C.TVar o_lst;
                C.TApp (C.TValue (C.VBuiltin "lambda"),
                  [ C.TVar o_acc; walker_body ]) ]) ]) ])
  in
  (* the needle list arrives ALREADY the untagged list (the LInVec arm
     normalizes every needle shape through emit_as_list's repr consult,
     round-2 ITEM11): the walk starts on it directly — a non-list needle
     still fails the CEK at the first head/tail, fail-closed.  Keeping an
     unconditional UnListData here re-untagged RList needles (a bound
     tx`signatories view) into a CEK error on every context. *)
  C.TLetCont (k_result, [ result ], k_out result,
    C.TLet (o_walker, fix,
      C.TApp (C.TVar o_walker, [ C.TVar needle_list; start ])))

(* ------------------------------------------------------------------ *)
(* CPS lowering: expressions                                           *)
(* ------------------------------------------------------------------ *)

(** The lowering environment: names bound to (variable, representation). *)
type lenv = (string * C.var * repr) list

(** The hidden lowering name for the R2 redeemer cell. `$` never lexes, so
    no user binding can shadow or spell it. *)
let redeemer_name = "$redeemer"

let env_var (env : lenv) (name : string) : C.var =
  match List.find_opt (fun (n, _, _) -> n = name) env with
  | Some (_, v, _) -> v
  | None -> invalid_arg ("locked_surface: unbound name " ^ name)

let env_repr (env : lenv) (name : string) : repr =
  match List.find_opt (fun (n, _, _) -> n = name) env with
  | Some (_, _, r) -> r
  | None -> invalid_arg ("locked_surface: unbound name " ^ name)

(** Primitive application whose result continues through [k]. *)
let prim_k (prim : C.primop) (args : C.term list) ~(k : C.var -> C.term) :
    C.term =
  let kr = H.fresh_cont "lk_prim" in
  let result = H.fresh_var "lk_prim" in
  C.TLetCont (kr, [ result ], k result, C.TPrimApp (prim, args, kr))

let bool_const_term (b : bool) ~(k : C.var -> C.term) : C.term =
  let v = H.fresh_var "lk_bool" in
  C.TLet (v, C.TValue (C.VBool b), k v)

(** [a OP b] over integer values, in PLt/PLte/PEq operand order. *)
let int_cmp_k (op : int_cmp) (a : C.var) (b : C.var)
    ~(k : C.var -> C.term) : C.term =
  let prim, operands =
    match op with
    | IGe -> (C.PLte, [ C.TVar b; C.TVar a ])
    | IGt -> (C.PLt, [ C.TVar b; C.TVar a ])
    | ILe -> (C.PLte, [ C.TVar a; C.TVar b ])
    | ILt -> (C.PLt, [ C.TVar a; C.TVar b ])
    | IEq -> (C.PEq, [ C.TVar a; C.TVar b ])
  in
  prim_k prim operands ~k

(** The infinite-bound arms of a validity fence: the UPPER endpoint makes
    every fence FALSE (the T-K fail-closed law — the comparison result,
    never an error and never a wall-clock read); the LOWER endpoint rejects
    on access (KRD-06/KRD-09). *)
let fence_infinite ~(upper : bool) ~(k : C.var -> C.term) : C.term =
  if upper then bool_const_term false ~k
  else
    C.TError "karda locked surface: the validity lower bound is infinite"

(** The effective validity endpoint walk (KRD-06/KRD-09/T-K), mirroring
    value_view.ml: TxInfo.valid_range (field 7) → Interval (Constr 0, two
    fields) → Bound (Constr 0 [Extended; Closure]) → Extended Finite
    (Constr 1 [t]) with the closure adjustment (closed t→t, open t→t+1
    lower / t−1 upper).  Lower-view infinite/malformed bounds reject on
    access; the upper view routes every infinite bound (PosInf AND the
    degenerate NegInf) to [infinite]. *)
let rec emit_expr ~(path : string) ~(env : lenv) ~(datum_flds : C.var)
    ~(txinfo : C.var) ~(own_policy : C.var option) ~(k : C.var -> C.term)
    (e : lexpr) : C.term =
  match e with
  | LBool b -> bool_const_term b ~k
  | LInt n ->
      let v = H.fresh_var "lk_int" in
      C.TLet (v, C.TValue (C.VInteger n), k v)
  | LBytes bytes ->
      let v = H.fresh_var "lk_bytes" in
      H.bind_primop C.PBData [ C.TValue (C.VByteString bytes) ] v (k v)
  | LName name -> k (env_var env name)
  | LRedeemer -> k (env_var env redeemer_name)
  | LTxSignatories -> signatories_list ~txinfo ~k
  | LDatumField (index, _ftype, _name) ->
      let v = H.fresh_var "lk_field" in
      H.access_field_at datum_flds index v (k v)
  | LValidityFrom ->
      validity_endpoint ~upper:false ~txinfo
        ~finite:k
        ~infinite:
          (C.TError
             "karda locked surface: the validity lower bound is infinite")
  | LValidityTo ->
      (* Outside a direct fence comparison the infinite-upper corner has no
         readable value: fail closed on access (never a sentinel). *)
      validity_endpoint ~upper:true ~txinfo
        ~finite:k
        ~infinite:
          (C.TError
             "karda locked surface: the validity upper bound is infinite")
  | LMintAsset tn -> (
      (* The minted quantity of one token under the context-derived own
         policy id (FAM-2): tx.mint (TxInfo field 4) is the nested
         Map CurrencySymbol (Map TokenName Integer); the two-level
         value_of_asset_lookup reads the matched amount and ABSENT ASSETS
         READ 0 (the KRD-20 value law).  own_policy arrives pre-derived
         (a Data bytestring) whenever the checker saw a mint view. *)
      match own_policy with
      | None -> invalid_arg "locked_surface: mint view without the derived own policy id"
      | Some own -> (
          let name_d = H.fresh_var "lk_mint_name" in
          let mint_d = H.fresh_var "lk_mint_d" in
          let mint_pairs = H.fresh_var "lk_mint_pairs" in
          let amt = H.fresh_var "lk_mint_amt" in
          H.bind_primop C.PBData [ C.TValue (C.VByteString tn) ] name_d
            (C.TLet (amt,
                H.value_of_asset_lookup ~policy_data_term:(C.TVar own)
                  ~name_data_term:(C.TVar name_d)
                  (H.extract_txinfo_field txinfo P.TxInfo.mint mint_d
                     (H.bind_primop C.PUnMapData [ C.TVar mint_d ] mint_pairs
                        (C.TVar mint_pairs))),
                k amt))))
  | LIn (needle, list_side) ->
      emit_as_data ~path ~env ~datum_flds ~txinfo ~own_policy needle
        ~k:(fun nd ->
          emit_as_list ~path ~env ~datum_flds ~txinfo ~own_policy list_side
            ~k:(fun lst ->
              scalar_membership ~needle:(C.TVar nd) ~lst
                ~k_found:(fun found -> k found)))
  | LInVec (needles, list_side) ->
      (* The needle consults the SAME repr law as the list side (round-2
         ITEM11): a name bound over the tx`signatories view carries RList
         — its variable already holds the untagged list — and a datum list
         field carries RData and untags once here.  emit_as_list is the
         proven NF1 helper for exactly this decode-at-the-use decision;
         routing the repr-blind emit_as_data here made the fold re-untag
         an already-untagged list (the third unListData, a CEK error on
         every context while check reports ok). *)
      emit_as_list ~path ~env ~datum_flds ~txinfo ~own_policy needles
        ~k:(fun nd ->
          emit_as_list ~path ~env ~datum_flds ~txinfo ~own_policy list_side
            ~k:(fun lst ->
              vector_membership_fold ~sum:true ~needle_list:nd
                ~signatories:lst ~k_out:k))
  | LSumVec operand ->
      emit_reduce ~path ~env ~datum_flds ~txinfo ~own_policy ~sum:true operand ~k
  | LAllVec operand ->
      emit_reduce ~path ~env ~datum_flds ~txinfo ~own_policy ~sum:false operand ~k
  | LAnd (left, right) ->
      emit_expr ~path ~env ~datum_flds ~txinfo ~own_policy left ~k:(fun lv ->
          C.TIf (C.TVar lv,
            emit_expr ~path ~env ~datum_flds ~txinfo ~own_policy right ~k,
            bool_const_term false ~k))
  | LOr (left, right) ->
      emit_expr ~path ~env ~datum_flds ~txinfo ~own_policy left ~k:(fun lv ->
          C.TIf (C.TVar lv,
            bool_const_term true ~k,
            emit_expr ~path ~env ~datum_flds ~txinfo ~own_policy right ~k))
  | LNot operand ->
      emit_expr ~path ~env ~datum_flds ~txinfo ~own_policy operand ~k:(fun ov ->
          C.TIf (C.TVar ov,
            bool_const_term false ~k,
            bool_const_term true ~k))
  | LEqBool (left, right) ->
      emit_expr ~path ~env ~datum_flds ~txinfo ~own_policy left ~k:(fun lv ->
          emit_expr ~path ~env ~datum_flds ~txinfo ~own_policy right ~k:(fun rv ->
              C.TIf (C.TVar lv, k rv,
                C.TIf (C.TVar rv,
                  bool_const_term false ~k,
                  bool_const_term true ~k))))
  | LNeBool (left, right) ->
      emit_expr ~path ~env ~datum_flds ~txinfo ~own_policy
        (LNot (LEqBool (left, right)))
        ~k
  | LEqBytes (left, right) ->
      emit_as_data ~path ~env ~datum_flds ~txinfo ~own_policy left ~k:(fun lv ->
          emit_as_data ~path ~env ~datum_flds ~txinfo ~own_policy right
            ~k:(fun rv ->
              prim_k C.PEqualsData [ C.TVar lv; C.TVar rv ] ~k))
  | LNeBytes (left, right) ->
      emit_expr ~path ~env ~datum_flds ~txinfo ~own_policy
        (LNot (LEqBytes (left, right)))
        ~k
  | LAdd (left, right) ->
      emit_as_int ~path ~env ~datum_flds ~txinfo ~own_policy left ~k:(fun lv ->
          emit_as_int ~path ~env ~datum_flds ~txinfo ~own_policy right
            ~k:(fun rv -> prim_k C.PAdd [ C.TVar lv; C.TVar rv ] ~k))
  | LCmpInt (op, left, right) ->
      emit_cmp_int ~path ~env ~datum_flds ~txinfo ~own_policy op left right ~k

(** Integer-width comparison emission.  A direct validity fence keeps the
    T-K corner laws: an infinite UPPER bound makes every fence FALSE (the
    comparison result, not an error); an infinite LOWER bound rejects on
    access (KRD-06).  Operands normalize to integer values. *)
and emit_cmp_int ~(path : string) ~(env : lenv) ~(datum_flds : C.var)
    ~(txinfo : C.var) ~(own_policy : C.var option) (op : int_cmp)
    (left : lexpr) (right : lexpr) ~(k : C.var -> C.term) : C.term =
  let is_validity = function
    | LValidityFrom | LValidityTo -> true
    | _ -> false
  in
  match is_validity left, is_validity right with
  | true, false ->
      let upper = (left = LValidityTo) in
      emit_as_int ~path ~env ~datum_flds ~txinfo ~own_policy right
        ~k:(fun bound ->
          validity_endpoint ~upper ~txinfo
            ~finite:(fun endpoint -> int_cmp_k op endpoint bound ~k)
            ~infinite:(fence_infinite ~upper ~k))
  | false, true ->
      let upper = (right = LValidityTo) in
      emit_as_int ~path ~env ~datum_flds ~txinfo ~own_policy left
        ~k:(fun bound ->
          validity_endpoint ~upper ~txinfo
            ~finite:(fun endpoint -> int_cmp_k op bound endpoint ~k)
            ~infinite:(fence_infinite ~upper ~k))
  | false, false ->
      emit_as_int ~path ~env ~datum_flds ~txinfo ~own_policy left ~k:(fun lv ->
          emit_as_int ~path ~env ~datum_flds ~txinfo ~own_policy right
            ~k:(fun rv -> int_cmp_k op lv rv ~k))
  | true, true -> invalid_arg "locked_surface: two validity fence operands"

(** Integer-value normalization: Data-carrying operands (datum fields,
    Data-typed names) decode through UnIData — a non-integer field fails
    the CEK, fail-closed; integer-valued operands pass through. *)
and emit_as_int ~(path : string) ~(env : lenv) ~(datum_flds : C.var)
    ~(txinfo : C.var) ~(own_policy : C.var option) (e : lexpr)
    ~(k : C.var -> C.term) : C.term =
  match e with
  | LInt _ | LAdd _ | LSumVec _ | LInVec _ | LMintAsset _ | LValidityFrom
  | LValidityTo ->
      emit_expr ~path ~env ~datum_flds ~txinfo ~own_policy e ~k
  | LName name ->
      if env_repr env name = RData then
        let raw = env_var env name in
        prim_k C.PUnIData [ C.TVar raw ] ~k
      else k (env_var env name)
  | LDatumField _ ->
      emit_expr ~path ~env ~datum_flds ~txinfo ~own_policy e ~k:(fun raw ->
          prim_k C.PUnIData [ C.TVar raw ] ~k)
  | _ -> invalid_arg "locked_surface: emit_as_int on a non-integer operand"

(** Data normalization: byte values, Data-typed names, and datum fields. *)
and emit_as_data ~(path : string) ~(env : lenv) ~(datum_flds : C.var)
    ~(txinfo : C.var) ~(own_policy : C.var option) (e : lexpr)
    ~(k : C.var -> C.term) : C.term =
  match e with
  | LBytes _ | LName _ | LDatumField _ | LRedeemer ->
      emit_expr ~path ~env ~datum_flds ~txinfo ~own_policy e ~k
  | _ -> invalid_arg "locked_surface: emit_as_data on a non-Data operand"

(** List normalization for membership's right side: the signatories view
    emits the untagged list; a Data list operand untags through PUnListData
    (a non-list fails the CEK — fail-closed).  A bound name untags only
    when its binding repr is RData (the raw tagged Data cell): a name bound
    over the tx`signatories view carries RList and its variable already
    holds the untagged list — the RData consult mirrors emit_as_int's
    decode-at-the-use law (round-2 NF1). *)
and emit_as_list ~(path : string) ~(env : lenv) ~(datum_flds : C.var)
    ~(txinfo : C.var) ~(own_policy : C.var option) (e : lexpr)
    ~(k : C.var -> C.term) : C.term =
  match e with
  | LTxSignatories -> emit_expr ~path ~env ~datum_flds ~txinfo ~own_policy e ~k
  | LName name ->
      if env_repr env name = RData then
        prim_k C.PUnListData [ C.TVar (env_var env name) ] ~k
      else k (env_var env name)
  | LDatumField _ ->
      emit_expr ~path ~env ~datum_flds ~txinfo ~own_policy e ~k:(fun raw ->
          prim_k C.PUnListData [ C.TVar raw ] ~k)
  | _ -> invalid_arg "locked_surface: emit_as_list on a non-list operand"

(** The reduce lowering: over a membership vector it is the fused count /
    all-match fold; over an unknown-width list operand it is the integer
    walk ([+/] sums, [&/] tests all-nonzero) — the null check lives inside
    the walker body (the fold_list discipline). *)
and emit_reduce ~(path : string) ~(env : lenv) ~(datum_flds : C.var)
    ~(txinfo : C.var) ~(own_policy : C.var option) ~(sum : bool)
    (operand : lexpr) ~(k : C.var -> C.term) : C.term =
  match operand with
  | LInVec _ -> emit_expr ~path ~env ~datum_flds ~txinfo ~own_policy operand ~k
  | (LName _ | LDatumField _) ->
      emit_as_list ~path ~env ~datum_flds ~txinfo ~own_policy operand
        ~k:(fun lst ->
          let k_r = H.fresh_cont "lk_red_out" in
          let result = H.fresh_var "lk_red_result" in
          let r_self = H.fresh_var "lk_red_self" in
          let r_walker = H.fresh_var "lk_red_walker" in
          let r_lst = H.fresh_var "lk_red_lst" in
          let r_acc = H.fresh_var "lk_red_acc" in
          let r_empty = H.fresh_var "lk_red_empty" in
          let k_r_empty = H.fresh_cont "lk_red_k_empty" in
          let r_head = H.fresh_var "lk_red_head" in
          let r_tail = H.fresh_var "lk_red_tail" in
          let r_n = H.fresh_var "lk_red_n" in
          let r_zero = H.fresh_var "lk_red_zero" in
          let r_new = H.fresh_var "lk_red_acc1" in
          let k_r_add = H.fresh_cont "lk_red_k_add" in
          let start = if sum then C.TValue (C.VInt 0) else C.TValue (C.VBool true) in
          let step =
            if sum then
              H.bind_primop C.PUnIData [ C.TVar r_head ] r_n
                (C.TLetCont (k_r_add, [ r_new ],
                    H.bind_primop C.PTailList [ C.TVar r_lst ] r_tail
                      (C.TApp (C.TVar r_self,
                         [ C.TVar r_tail; C.TVar r_new ])),
                    C.TPrimApp (C.PAdd, [ C.TVar r_acc; C.TVar r_n ], k_r_add)))
            else
              H.bind_primop C.PUnIData [ C.TVar r_head ] r_n
                (H.bind_primop
                   C.PEq [ C.TVar r_n; C.TValue (C.VInt 0) ] r_zero
                   (C.TIf (C.TVar r_zero,
                      H.bind_primop C.PTailList [ C.TVar r_lst ] r_tail
                        (bool_const_term false ~k:(fun f ->
                             C.TApp (C.TVar r_self,
                               [ C.TVar r_tail; C.TVar f ]))),
                      H.bind_primop C.PTailList [ C.TVar r_lst ] r_tail
                        (C.TApp (C.TVar r_self,
                           [ C.TVar r_tail; C.TVar r_acc ])))))
          in
          let walker_body =
            C.TLetCont (k_r_empty, [ r_empty ],
              C.TIf (C.TVar r_empty, C.TContApp (k_r, [ C.TVar r_acc ]), step),
              C.TPrimApp (C.PNullList, [ C.TVar r_lst ], k_r_empty))
          in
          let fix =
            C.TApp (C.TValue (C.VBuiltin "fix"),
              [ C.TApp (C.TValue (C.VBuiltin "lambda"),
                  [ C.TVar r_self;
                    C.TApp (C.TValue (C.VBuiltin "lambda"),
                      [ C.TVar r_lst;
                        C.TApp (C.TValue (C.VBuiltin "lambda"),
                          [ C.TVar r_acc; walker_body ]) ]) ]) ])
          in
          C.TLetCont (k_r, [ result ], k result,
            C.TLet (r_walker, fix,
              C.TApp (C.TVar r_walker, [ C.TVar lst; start ]))))
  | _ -> invalid_arg "locked_surface: reduce over a non-vector operand"

(* ------------------------------------------------------------------ *)
(* CPS lowering: the context-derived own policy id (FAM-2, R3-MK)      *)
(* ------------------------------------------------------------------ *)

(** The running script's own policy id as a Data bytestring, derived from
    the ScriptInfo (never a literal, KRD-12/FAM-2).  The locked-route port
    of value_view's own-identity law: under the MINTING ScriptInfo
    (Constr 0 [CurrencySymbol]) the currency symbol IS the policy id; under
    the SPENDING shape the own TxOutRef resolves against TxInfo.inputs — a
    complete, no-cap walk comparing TxOutRefs as Data — and the resolved
    output's payment credential must be the Script credential (Constr 1
    [B hash]), whose payload continues.  Every other ScriptInfo shape, a
    PubKey credential at the own address, or an own reference absent from
    the inputs is a fail-closed CEK error — the boundary never fabricates
    identity. *)
let rec derive_own_policy ~(txinfo : C.var) ~(scriptinfo : C.var)
    ~(found : C.var -> C.term) : C.term =
  let si_pair = H.fresh_var "lk_op_si_pair" in
  let si_tag = H.fresh_var "lk_op_si_tag" in
  let si_fields = H.fresh_var "lk_op_si_flds" in
  let is_spending = H.fresh_var "lk_op_is_spend" in
  let is_minting = H.fresh_var "lk_op_is_mint" in
  let k_found = H.fresh_cont "lk_op_k_found" in
  (* Minting: the currency symbol at field 0 IS the script's own policy id. *)
  let own_policy = H.fresh_var "lk_op_own" in
  let minting_branch =
    H.access_field_at si_fields P.ScriptInfo.Minting.currency_symbol_idx
      own_policy (C.TContApp (k_found, [ C.TVar own_policy ]))
  in
  let spending_branch =
    let own_ref = H.fresh_var "lk_op_own_ref" in
    H.access_field_at si_fields P.ScriptInfo.Spending.tx_out_ref_idx own_ref
      (find_own_input ~txinfo ~own_ref
         ~with_payload:(fun payload ->
            C.TContApp (k_found, [ C.TVar payload ])))
  in
  (* k_found scopes the WHOLE dispatch: both branches converge on it. *)
  let dispatch =
    H.bind_primop
      C.PEq
      [ C.TVar si_tag; C.TValue (C.VInt P.ScriptInfo.spending_tag) ]
      is_spending
      (C.TIf (C.TVar is_spending, spending_branch,
         H.bind_primop
           C.PEq
           [ C.TVar si_tag; C.TValue (C.VInt P.ScriptInfo.minting_tag) ]
           is_minting
           (C.TIf (C.TVar is_minting, minting_branch,
              C.TError
                "karda locked surface: the ScriptInfo shape does not carry \
                 a derivable own policy id (minting does; this purpose does \
                 not)"))))
  in
  let bound = C.TLetCont (k_found, [ own_policy ], found own_policy, dispatch) in
  let fields_dispatch =
    H.bind_primop C.PSndPair [ C.TVar si_pair ] si_fields bound
  in
  let tag_of_pair =
    H.bind_primop C.PFstPair [ C.TVar si_pair ] si_tag fields_dispatch
  in
  H.bind_primop C.PUnConstrData [ C.TVar scriptinfo ] si_pair tag_of_pair

(** The spending branch's own-reference resolution: walk TxInfo.inputs
    (complete, no cap — KRD-10's law) for the TxInInfo whose TxOutRef is
    the script info's own reference (Data equality), then read the resolved
    output's Address payment credential; it must be the Script credential
    and its payload continues. *)
and find_own_input ~(txinfo : C.var) ~(own_ref : C.var)
    ~(with_payload : C.var -> C.term) : C.term =
  let field_d = H.fresh_var "lk_op_in_fld_d" in
  let lst = H.fresh_var "lk_op_in_lst" in
  let self = H.fresh_var "lk_op_in_self" in
  let walker = H.fresh_var "lk_op_in_walker" in
  let head = H.fresh_var "lk_op_in_head" in
  let is_empty = H.fresh_var "lk_op_in_empty" in
  let k_empty = H.fresh_cont "lk_op_in_k_empty" in
  let body =
    let in_flds = H.fresh_var "lk_op_in_flds" in
    let in_ref = H.fresh_var "lk_op_in_ref" in
    let matched = H.fresh_var "lk_op_in_match" in
    let k_match = H.fresh_cont "lk_op_in_k_match" in
    let txout_d = H.fresh_var "lk_op_txout_d" in
    let out_flds = H.fresh_var "lk_op_oflds" in
    let addr_d = H.fresh_var "lk_op_addr_d" in
    let addr_flds = H.fresh_var "lk_op_aflds" in
    let cred_d = H.fresh_var "lk_op_cred" in
    let cred_pair = H.fresh_var "lk_op_cpair" in
    let cred_tag = H.fresh_var "lk_op_ctag" in
    let is_script = H.fresh_var "lk_op_is_script" in
    let k_tag = H.fresh_cont "lk_op_k_tag" in
    let cred_flds = H.fresh_var "lk_op_cflds" in
    let payload = H.fresh_var "lk_op_payload" in
    let tail = H.fresh_var "lk_op_in_tail" in
    let script_payload =
      H.bind_primop C.PSndPair [ C.TVar cred_pair ] cred_flds
        (H.bind_primop C.PHeadList [ C.TVar cred_flds ] payload
           (with_payload payload))
    in
    let tag_test =
      C.TLetCont (k_tag, [ is_script ],
        C.TIf
          ( C.TVar is_script,
            script_payload,
            C.TError
              "karda locked surface: the spent output's payment credential \
               is not a script credential" ),
        C.TPrimApp
          ( C.PEq, [ C.TVar cred_tag; C.TValue (C.VInt 1) ], k_tag ))
    in
    let cred_fields =
      H.bind_primop C.PFstPair [ C.TVar cred_pair ] cred_tag tag_test
    in
    let unpack_cred =
      H.bind_primop C.PUnConstrData [ C.TVar cred_d ] cred_pair cred_fields
    in
    let cred_of_addr = H.access_field_at addr_flds 0 cred_d unpack_cred in
    let addr_fields = H.unpack_constr_fields addr_d addr_flds cred_of_addr in
    let address_of_out =
      H.access_field_at out_flds P.TxOut.address addr_d addr_fields
    in
    let on_match =
      C.TIf (C.TVar matched,
        (* the resolved TxOut: TxInInfo field 1 *)
        H.access_field_at in_flds 1 txout_d
          (H.unpack_constr_fields txout_d out_flds address_of_out),
        H.bind_primop C.PTailList [ C.TVar lst ] tail
          (C.TApp (C.TVar self, [ C.TVar tail ])))
    in
    let ref_match =
      C.TLetCont (k_match, [ matched ], on_match,
        C.TPrimApp (C.PEqualsData, [ C.TVar in_ref; C.TVar own_ref ], k_match))
    in
    let ref_of_head =
      H.unpack_constr_fields head in_flds
        (H.access_field_at in_flds 0 in_ref ref_match)
    in
    C.TLetCont (k_empty, [ is_empty ],
      C.TIf
        ( C.TVar is_empty,
          C.TError
            "karda locked surface: the spending ScriptInfo's own reference \
             is not among the transaction inputs",
          H.bind_primop C.PHeadList [ C.TVar lst ] head ref_of_head ),
      C.TPrimApp (C.PNullList, [ C.TVar lst ], k_empty))
  in
  let fix =
    C.TApp (C.TValue (C.VBuiltin "fix"),
      [ C.TApp (C.TValue (C.VBuiltin "lambda"),
          [ C.TVar self;
            C.TApp (C.TValue (C.VBuiltin "lambda"),
              [ C.TVar lst; body ]) ]) ])
  in
  H.extract_txinfo_field txinfo P.TxInfo.inputs field_d
    (H.bind_primop C.PUnListData [ C.TVar field_d ] lst
       (C.TLet (walker, fix, C.TApp (C.TVar walker, [ C.TVar lst ]))))

(* ------------------------------------------------------------------ *)
(* CPS lowering: the policy                                            *)
(* ------------------------------------------------------------------ *)

(** Emit the checked statements in order, then the Boolean result through
    the policy boundary: require aborts on false with its own message
    (KRD-07); 1b accepts as the V3 Unit, 0b rejects.  [own_policy] carries
    the context-derived own policy id when (and only when) the policy body
    reads a mint view — programs without one lower exactly as before. *)
let rec emit_stmts ~(path : string) ~(env : lenv) ~(datum_flds : C.var)
    ~(txinfo : C.var) ~(own_policy : C.var option)
    (stmts : checked_stmt list) (final : lexpr option)
    ~(k_result : C.var -> C.term) : C.term =
  match stmts with
  | [] -> (
      match final with
      | Some fe ->
          emit_expr ~path ~env ~datum_flds ~txinfo ~own_policy fe ~k:k_result
      | None -> invalid_arg "locked_surface: policy without a Boolean result")
  | CRequire (message, cond, span) :: rest ->
      emit_expr ~path ~env ~datum_flds ~txinfo ~own_policy cond ~k:(fun b ->
          located ~path span
            (C.TIf (C.TVar b,
               emit_stmts ~path ~env ~datum_flds ~txinfo ~own_policy rest
                 final ~k_result,
               C.TError message)))
  | CExpr (value, _) :: rest ->
      (* M2: a bare statement evaluates for effects; its value is dropped. *)
      emit_expr ~path ~env ~datum_flds ~txinfo ~own_policy value ~k:(fun _ ->
          emit_stmts ~path ~env ~datum_flds ~txinfo ~own_policy rest final
            ~k_result)
  | CBind (name, value, vty) :: rest ->
      if vty = TBoolVec || vty = TStatic then
        (* A vector binding materializes nothing: its only consumers are
           reductions, which fused through the checker to the underlying
           LInVec (KRD-08). A static binding (M2) likewise never lowers. *)
        emit_stmts ~path ~env ~datum_flds ~txinfo ~own_policy rest final
          ~k_result
      else begin
        let repr =
          match value with
          | LName n -> env_repr env n
          | other -> preferred_repr other
        in
        emit_expr ~path ~env ~datum_flds ~txinfo ~own_policy value ~k:(fun v ->
            emit_stmts ~path ~env:((name, v, repr) :: env) ~datum_flds
              ~txinfo ~own_policy rest final ~k_result)
      end

(** ScriptContext decode: tag check + TxInfo (field 0), redeemer (field
    1, M1 R2) and ScriptInfo (field 2) extraction; malformed context =
    located CEK failure.  The value_view bind_context shape with
    locked-route variable prefixes. *)
let bind_context ~(path : string) ~body : C.term =
  let _path = path in
  let pair = H.fresh_var "lk_sc_pair" in
  let tag = H.fresh_var "lk_sc_tag" in
  let tag_ok = H.fresh_var "lk_sc_tag_ok" in
  let fields = H.fresh_var "lk_sc_fields" in
  let scriptinfo = H.fresh_var "lk_sc_info" in
  let txinfo = H.fresh_var "lk_txinfo" in
  let redeemer = H.fresh_var "lk_redeemer" in
  H.bind_primop C.PUnConstrData [ C.TVar "ctx" ] pair
    (H.bind_primop C.PFstPair [ C.TVar pair ] tag
       (H.bind_primop
          C.PEq [ C.TVar tag; C.TValue (C.VInt P.ScriptContext.constr_tag) ]
          tag_ok
          (C.TIf (C.TVar tag_ok,
             H.bind_primop C.PSndPair [ C.TVar pair ] fields
               (H.access_field_at fields P.ScriptContext.script_info_idx
                  scriptinfo
                  (H.access_field_at fields P.ScriptContext.txinfo_idx txinfo
                     (H.access_field_at fields P.ScriptContext.redeemer_idx
                        redeemer
                        (body ~txinfo ~scriptinfo ~redeemer)))),
             C.TError
               "karda locked surface: the context is not a Plutus V3 \
                ScriptContext"))))

(** The spending combinator's datum decode: ScriptInfo must be the spending
    shape (Constr 1) and carry a required-Just datum (Nothing or a wrong
    Maybe shape = fail-closed error), whose Constr tag and arity must match
    the declared datum type.  Continuations are defined immediately around
    their unique jump site; [k_body] scopes the whole dispatch. *)
let decode_datum ~(declared_tag : int) ~(declared_arity : int)
    ~(declared_spelling : string) ~(scriptinfo : C.var)
    ~(body : flds:C.var -> C.term) : C.term =
  let absent_message =
    "karda spendingValidator: the spending datum is absent (the combinator \
     fixes datum presence: a required-Just datum is demanded)"
  in
  let wrong_type_message =
    Printf.sprintf
      "karda spendingValidator: the datum does not have the declared type \
       %s (expected Constr tag %d with exactly %d fields) — the combinator \
       fixes datum type"
      declared_spelling declared_tag declared_arity
  in
  let spending_shape_message =
    "karda spendingValidator: the ScriptInfo is not the spending shape \
     (Constr 1) — the combinator fixes the purpose at its call site"
  in
  let k_body = H.fresh_cont "lk_k_body" in
  let d_flds = H.fresh_var "lk_d_flds" in
  let d_pair = H.fresh_var "lk_d_pair" in
  let d_tag = H.fresh_var "lk_d_tag" in
  let tag_ok = H.fresh_var "lk_d_tag_ok" in
  let k_tag = H.fresh_cont "lk_k_tag" in
  let datum = H.fresh_var "lk_datum" in
  let m_flds = H.fresh_var "lk_m_flds" in
  let m_empty = H.fresh_var "lk_m_empty" in
  let k_empty = H.fresh_cont "lk_k_empty" in
  let m_pair = H.fresh_var "lk_m_pair" in
  let m_tag = H.fresh_var "lk_m_tag" in
  let is_just = H.fresh_var "lk_is_just" in
  let k_just = H.fresh_cont "lk_k_just" in
  let maybe_d = H.fresh_var "lk_maybe_d" in
  let si_pair = H.fresh_var "lk_si_pair" in
  let si_tag = H.fresh_var "lk_si_tag" in
  let is_spending = H.fresh_var "lk_si_spend" in
  let k_spend = H.fresh_cont "lk_k_spend" in
  let si_fields = H.fresh_var "lk_si_fields" in
  (* Datum tag + exact arity, then jump to the policy body. *)
  let datum_check =
    H.bind_primop C.PUnConstrData [ C.TVar datum ] d_pair
      (H.bind_primop C.PFstPair [ C.TVar d_pair ] d_tag
         (C.TLetCont (k_tag, [ tag_ok ],
             C.TIf (C.TVar tag_ok,
               H.bind_primop C.PSndPair [ C.TVar d_pair ] d_flds
                 (H.validate_exact_list ~from_var:d_flds
                    ~expected:declared_arity ~reject:wrong_type_message
                    (C.TContApp (k_body, [ C.TVar d_flds ]))),
               C.TError wrong_type_message),
             C.TPrimApp
               ( C.PEq,
                 [ C.TVar d_tag; C.TValue (C.VInt declared_tag) ],
                 k_tag ))))
  in
  (* Just (Constr 0): the wrapper's field head is the business datum. *)
  let just_branch =
    H.bind_primop C.PSndPair [ C.TVar m_pair ] m_flds
      (C.TLetCont (k_empty, [ m_empty ],
          C.TIf (C.TVar m_empty, C.TError absent_message,
            H.bind_primop C.PHeadList [ C.TVar m_flds ] datum datum_check),
          C.TPrimApp (C.PNullList, [ C.TVar m_flds ], k_empty)))
  in
  let maybe_check =
    C.TLetCont (k_just, [ is_just ],
      C.TIf (C.TVar is_just, just_branch, C.TError absent_message),
      C.TPrimApp
        ( C.PEq,
          [ C.TVar m_tag; C.TValue (C.VInt P.Maybe.just_tag) ],
          k_just ))
  in
  let maybe_read =
    H.access_field_at si_fields P.ScriptInfo.Spending.maybe_datum_idx maybe_d
      (H.bind_primop C.PUnConstrData [ C.TVar maybe_d ] m_pair
         (H.bind_primop C.PFstPair [ C.TVar m_pair ] m_tag maybe_check))
  in
  let spending_check =
    C.TLetCont (k_spend, [ is_spending ],
      C.TIf (C.TVar is_spending,
        H.bind_primop C.PSndPair [ C.TVar si_pair ] si_fields maybe_read,
        C.TError spending_shape_message),
      C.TPrimApp
        ( C.PEq,
          [ C.TVar si_tag; C.TValue (C.VInt P.ScriptInfo.spending_tag) ],
          k_spend ))
  in
  C.TLetCont (k_body, [ d_flds ], body ~flds:d_flds,
    H.bind_primop C.PUnConstrData [ C.TVar scriptinfo ] si_pair
      (H.bind_primop C.PFstPair [ C.TVar si_pair ] si_tag spending_check))

(** The rewarding combinator's credential decode (the X-R lane): ScriptInfo
    must be the rewarding shape (Constr 2 [Credential]) and the credential
    (field 0) must match the DATUM-DECLARED record — the declared Constr tag
    and exact arity the combinator fixes ("the combinator fixes datum
    type", mirrored for the reward credential).  A wrong-purpose or
    malformed shape = fail-closed located CEK error; the boundary never
    fabricates identity (FAM-2).  Same continuation discipline as
    [decode_datum]. *)
let decode_credential ~(declared_tag : int) ~(declared_arity : int)
    ~(declared_spelling : string) ~(scriptinfo : C.var)
    ~(body : flds:C.var -> C.term) : C.term =
  let wrong_type_message =
    Printf.sprintf
      "karda rewardingValidator: the reward credential does not have the \
       declared record %s (expected Constr tag %d with exactly %d fields) — \
       the combinator fixes credential type"
      declared_spelling declared_tag declared_arity
  in
  let rewarding_shape_message =
    "karda rewardingValidator: the ScriptInfo is not the rewarding shape \
     (Constr 2 [Credential]) — the combinator fixes the purpose at its \
     call site"
  in
  let k_body = H.fresh_cont "lk_k_body" in
  let c_flds = H.fresh_var "lk_c_flds" in
  let c_pair = H.fresh_var "lk_c_pair" in
  let c_tag = H.fresh_var "lk_c_tag" in
  let tag_ok = H.fresh_var "lk_c_tag_ok" in
  let k_tag = H.fresh_cont "lk_k_tag" in
  let credential = H.fresh_var "lk_credential" in
  let si_pair = H.fresh_var "lk_si_pair" in
  let si_tag = H.fresh_var "lk_si_tag" in
  let is_rewarding = H.fresh_var "lk_si_reward" in
  let k_reward = H.fresh_cont "lk_k_reward" in
  let si_fields = H.fresh_var "lk_si_fields" in
  (* Credential tag + exact arity, then jump to the policy body. *)
  let credential_check =
    H.bind_primop C.PUnConstrData [ C.TVar credential ] c_pair
      (H.bind_primop C.PFstPair [ C.TVar c_pair ] c_tag
         (C.TLetCont (k_tag, [ tag_ok ],
             C.TIf (C.TVar tag_ok,
               H.bind_primop C.PSndPair [ C.TVar c_pair ] c_flds
                 (H.validate_exact_list ~from_var:c_flds
                    ~expected:declared_arity ~reject:wrong_type_message
                    (C.TContApp (k_body, [ C.TVar c_flds ]))),
               C.TError wrong_type_message),
             C.TPrimApp
               ( C.PEq,
                 [ C.TVar c_tag; C.TValue (C.VInt declared_tag) ],
                 k_tag ))))
  in
  let rewarding_check =
    C.TLetCont (k_reward, [ is_rewarding ],
      C.TIf (C.TVar is_rewarding,
        H.bind_primop C.PSndPair [ C.TVar si_pair ] si_fields
          (H.access_field_at si_fields P.ScriptInfo.Rewarding.credential_idx
             credential credential_check),
        C.TError rewarding_shape_message),
      C.TPrimApp
        ( C.PEq,
          [ C.TVar si_tag; C.TValue (C.VInt P.ScriptInfo.rewarding_tag) ],
          k_reward ))
  in
  C.TLetCont (k_body, [ c_flds ], body ~flds:c_flds,
    H.bind_primop C.PUnConstrData [ C.TVar scriptinfo ] si_pair
      (H.bind_primop C.PFstPair [ C.TVar si_pair ] si_tag rewarding_check))

(** The minting combinator's policy-id decode (R3-MK): the minting
    ScriptInfo IS a Constr — Constr 0 [CurrencySymbol] — and the declared
    record is the DATUM-DECLARED POLICY ID: the combinator fixes the
    ScriptInfo's own Constr tag + exact arity against the declared record
    (a wrong-purpose shape — spending Constr 1, rewarding Constr 2, … — or
    a declared record whose arity the minting shape cannot have both
    reject fail-closed), then hands the policy its second parameter as the
    ScriptInfo's own field list: field 0 reads the currency symbol — the
    context-derived own policy id (FAM-2, never a literal, KRD-12).  Same
    continuation discipline as [decode_datum]/[decode_credential]. *)
let decode_minting ~(declared_tag : int) ~(declared_arity : int)
    ~(declared_spelling : string) ~(scriptinfo : C.var)
    ~(body : flds:C.var -> C.term) : C.term =
  let wrong_shape_message =
    Printf.sprintf
      "karda mintingValidator: the ScriptInfo does not have the declared \
       record %s (expected Constr tag %d with exactly %d fields) — the \
       combinator fixes the minting purpose at its call site"
      declared_spelling declared_tag declared_arity
  in
  let k_body = H.fresh_cont "lk_k_body" in
  let si_pair = H.fresh_var "lk_si_pair" in
  let si_tag = H.fresh_var "lk_si_tag" in
  let is_declared = H.fresh_var "lk_si_declared" in
  let k_declared = H.fresh_cont "lk_k_declared" in
  let si_fields = H.fresh_var "lk_si_fields" in
  (* The ScriptInfo's own tag + exact arity (the declared record's shape),
     then jump to the policy body with the ScriptInfo's field list. *)
  let declared_check =
    C.TLetCont (k_declared, [ is_declared ],
      C.TIf (C.TVar is_declared,
        H.bind_primop C.PSndPair [ C.TVar si_pair ] si_fields
          (H.validate_exact_list ~from_var:si_fields
             ~expected:declared_arity ~reject:wrong_shape_message
             (C.TContApp (k_body, [ C.TVar si_fields ]))),
        C.TError wrong_shape_message),
      C.TPrimApp
        ( C.PEq, [ C.TVar si_tag; C.TValue (C.VInt declared_tag) ],
          k_declared ))
  in
  let tag_read = H.bind_primop C.PFstPair [ C.TVar si_pair ] si_tag declared_check in
  C.TLetCont (k_body, [ si_fields ], body ~flds:si_fields,
    H.bind_primop C.PUnConstrData [ C.TVar scriptinfo ] si_pair tag_read)

(** The certifying combinator's certificate decode (R3-XK): ScriptInfo must
    be the certifying shape — Constr 3 [Integer; TxCert], exact arity 2,
    the purpose the combinator fixes — and the certificate (field 1) must
    match the DATUM-DECLARED record (the declared Constr tag + exact arity:
    "which cert kind" — the declared shape IS the runtime predicate, the
    rewarding credential law).  The policy's second parameter reads the
    TxCert's declared fields.  A wrong-purpose ScriptInfo, a wrong
    ScriptInfo arity, or a certificate shape the declared record cannot
    have rejects fail-closed with a located CEK error.  Same continuation
    discipline as [decode_datum]/[decode_credential]/[decode_minting]. *)
let decode_certifying ~(declared_tag : int) ~(declared_arity : int)
    ~(declared_spelling : string) ~(scriptinfo : C.var)
    ~(body : flds:C.var -> C.term) : C.term =
  let wrong_shape_message =
    "karda certifyingValidator: the ScriptInfo is not the certifying shape \
     (Constr 3 [Integer; TxCert]) — the combinator fixes the purpose at \
     its call site"
  in
  let wrong_type_message =
    Printf.sprintf
      "karda certifyingValidator: the certificate does not have the \
       declared record %s (expected Constr tag %d with exactly %d fields) \
       — the combinator fixes certificate type"
      declared_spelling declared_tag declared_arity
  in
  let k_body = H.fresh_cont "lk_k_body" in
  let c_flds = H.fresh_var "lk_c_flds" in
  let c_pair = H.fresh_var "lk_c_pair" in
  let c_tag = H.fresh_var "lk_c_tag" in
  let tag_ok = H.fresh_var "lk_c_tag_ok" in
  let k_tag = H.fresh_cont "lk_k_tag" in
  let certificate = H.fresh_var "lk_certificate" in
  let si_pair = H.fresh_var "lk_si_pair" in
  let si_tag = H.fresh_var "lk_si_tag" in
  let is_certifying = H.fresh_var "lk_si_cert" in
  let k_cert = H.fresh_cont "lk_k_cert" in
  let si_fields = H.fresh_var "lk_si_fields" in
  (* Certificate tag + exact arity, then jump to the policy body. *)
  let certificate_check =
    H.bind_primop C.PUnConstrData [ C.TVar certificate ] c_pair
      (H.bind_primop C.PFstPair [ C.TVar c_pair ] c_tag
         (C.TLetCont (k_tag, [ tag_ok ],
             C.TIf (C.TVar tag_ok,
               H.bind_primop C.PSndPair [ C.TVar c_pair ] c_flds
                 (H.validate_exact_list ~from_var:c_flds
                    ~expected:declared_arity ~reject:wrong_type_message
                    (C.TContApp (k_body, [ C.TVar c_flds ]))),
               C.TError wrong_type_message),
             C.TPrimApp
               ( C.PEq,
                 [ C.TVar c_tag; C.TValue (C.VInt declared_tag) ],
                 k_tag ))))
  in
  let certifying_check =
    C.TLetCont (k_cert, [ is_certifying ],
      C.TIf (C.TVar is_certifying,
        H.bind_primop C.PSndPair [ C.TVar si_pair ] si_fields
          (H.validate_exact_list ~from_var:si_fields
             ~expected:2 ~reject:wrong_shape_message
             (H.access_field_at si_fields P.ScriptInfo.Certifying.certificate_idx
                certificate certificate_check)),
        C.TError wrong_shape_message),
      C.TPrimApp
        ( C.PEq,
          [ C.TVar si_tag; C.TValue (C.VInt P.ScriptInfo.certifying_tag) ],
          k_cert ))
  in
  C.TLetCont (k_body, [ c_flds ], body ~flds:c_flds,
    H.bind_primop C.PUnConstrData [ C.TVar scriptinfo ] si_pair
      (H.bind_primop C.PFstPair [ C.TVar si_pair ] si_tag certifying_check))

(** The voting combinator's voter decode (R3-XK): ScriptInfo must be the
    voting shape — Constr 4 [Voter], exact arity 1, the purpose the
    combinator fixes — and the voter (field 0) must match the
    DATUM-DECLARED record (the declared Constr tag + exact arity: "which
    role voted" — committee member Constr 0 [PubKeyHash], DRep Constr 1
    [ScriptHash], stake pool Constr 2 [PubKeyHash]; the declared shape IS
    the runtime predicate, the rewarding credential law).  The policy's
    second parameter reads the Voter's declared fields (the voter's key
    hash — the context-only signatory-membership leg).  A wrong-purpose
    ScriptInfo, a wrong ScriptInfo arity, or a voter shape the declared
    record cannot have rejects fail-closed with a located CEK error. *)
let decode_voting ~(declared_tag : int) ~(declared_arity : int)
    ~(declared_spelling : string) ~(scriptinfo : C.var)
    ~(body : flds:C.var -> C.term) : C.term =
  let wrong_shape_message =
    "karda votingValidator: the ScriptInfo is not the voting shape \
     (Constr 4 [Voter]) — the combinator fixes the purpose at its call site"
  in
  let wrong_type_message =
    Printf.sprintf
      "karda votingValidator: the voter does not have the declared record \
       %s (expected Constr tag %d with exactly %d fields) — the combinator \
       fixes voter type"
      declared_spelling declared_tag declared_arity
  in
  let k_body = H.fresh_cont "lk_k_body" in
  let v_flds = H.fresh_var "lk_v_flds" in
  let v_pair = H.fresh_var "lk_v_pair" in
  let v_tag = H.fresh_var "lk_v_tag" in
  let tag_ok = H.fresh_var "lk_v_tag_ok" in
  let k_tag = H.fresh_cont "lk_k_tag" in
  let voter = H.fresh_var "lk_voter" in
  let si_pair = H.fresh_var "lk_si_pair" in
  let si_tag = H.fresh_var "lk_si_tag" in
  let is_voting = H.fresh_var "lk_si_vote" in
  let k_vote = H.fresh_cont "lk_k_vote" in
  let si_fields = H.fresh_var "lk_si_fields" in
  (* Voter tag + exact arity, then jump to the policy body. *)
  let voter_check =
    H.bind_primop C.PUnConstrData [ C.TVar voter ] v_pair
      (H.bind_primop C.PFstPair [ C.TVar v_pair ] v_tag
         (C.TLetCont (k_tag, [ tag_ok ],
             C.TIf (C.TVar tag_ok,
               H.bind_primop C.PSndPair [ C.TVar v_pair ] v_flds
                 (H.validate_exact_list ~from_var:v_flds
                    ~expected:declared_arity ~reject:wrong_type_message
                    (C.TContApp (k_body, [ C.TVar v_flds ]))),
               C.TError wrong_type_message),
             C.TPrimApp
               ( C.PEq,
                 [ C.TVar v_tag; C.TValue (C.VInt declared_tag) ],
                 k_tag ))))
  in
  let voting_check =
    C.TLetCont (k_vote, [ is_voting ],
      C.TIf (C.TVar is_voting,
        H.bind_primop C.PSndPair [ C.TVar si_pair ] si_fields
          (H.validate_exact_list ~from_var:si_fields
             ~expected:1 ~reject:wrong_shape_message
             (H.access_field_at si_fields P.ScriptInfo.Voting.voter_idx
                voter voter_check)),
        C.TError wrong_shape_message),
      C.TPrimApp
        ( C.PEq, [ C.TVar si_tag; C.TValue (C.VInt P.ScriptInfo.voting_tag) ],
          k_vote ))
  in
  C.TLetCont (k_body, [ v_flds ], body ~flds:v_flds,
    H.bind_primop C.PUnConstrData [ C.TVar scriptinfo ] si_pair
      (H.bind_primop C.PFstPair [ C.TVar si_pair ] si_tag voting_check))

(** The proposing combinator's procedure decode (R3-XK): ScriptInfo must be
    the proposing shape — Constr 5 [Integer; ProposalProcedure], exact
    arity 2, the purpose the combinator fixes — and the proposal procedure
    (field 1) must match the DATUM-DECLARED record (the declared Constr
    tag + exact arity: the ProposalProcedure is itself Constr 0 [deposit;
    returnAddr; governanceAction], so a tag-0 three-field record declares
    exactly the procedure shape).  The policy's second parameter reads the
    procedure's declared fields (the deposit Integer and the return
    address key hash; the governance action is an opaque nested Constr —
    a concrete use of it fails the CEK, fail-closed).  A wrong-purpose
    ScriptInfo, a wrong ScriptInfo arity, or a procedure shape the
    declared record cannot have rejects fail-closed with a located CEK
    error. *)
let decode_proposing ~(declared_tag : int) ~(declared_arity : int)
    ~(declared_spelling : string) ~(scriptinfo : C.var)
    ~(body : flds:C.var -> C.term) : C.term =
  let wrong_shape_message =
    "karda proposingValidator: the ScriptInfo is not the proposing shape \
     (Constr 5 [Integer; ProposalProcedure]) — the combinator fixes the \
     purpose at its call site"
  in
  let wrong_type_message =
    Printf.sprintf
      "karda proposingValidator: the proposal procedure does not have the \
       declared record %s (expected Constr tag %d with exactly %d fields) \
       — the combinator fixes procedure type"
      declared_spelling declared_tag declared_arity
  in
  let k_body = H.fresh_cont "lk_k_body" in
  let p_flds = H.fresh_var "lk_p_flds" in
  let p_pair = H.fresh_var "lk_p_pair" in
  let p_tag = H.fresh_var "lk_p_tag" in
  let tag_ok = H.fresh_var "lk_p_tag_ok" in
  let k_tag = H.fresh_cont "lk_k_tag" in
  let procedure = H.fresh_var "lk_procedure" in
  let si_pair = H.fresh_var "lk_si_pair" in
  let si_tag = H.fresh_var "lk_si_tag" in
  let is_proposing = H.fresh_var "lk_si_prop" in
  let k_prop = H.fresh_cont "lk_k_prop" in
  let si_fields = H.fresh_var "lk_si_fields" in
  (* Procedure tag + exact arity, then jump to the policy body. *)
  let procedure_check =
    H.bind_primop C.PUnConstrData [ C.TVar procedure ] p_pair
      (H.bind_primop C.PFstPair [ C.TVar p_pair ] p_tag
         (C.TLetCont (k_tag, [ tag_ok ],
             C.TIf (C.TVar tag_ok,
               H.bind_primop C.PSndPair [ C.TVar p_pair ] p_flds
                 (H.validate_exact_list ~from_var:p_flds
                    ~expected:declared_arity ~reject:wrong_type_message
                    (C.TContApp (k_body, [ C.TVar p_flds ]))),
               C.TError wrong_type_message),
             C.TPrimApp
               ( C.PEq,
                 [ C.TVar p_tag; C.TValue (C.VInt declared_tag) ],
                 k_tag ))))
  in
  let proposing_check =
    C.TLetCont (k_prop, [ is_proposing ],
      C.TIf (C.TVar is_proposing,
        H.bind_primop C.PSndPair [ C.TVar si_pair ] si_fields
          (H.validate_exact_list ~from_var:si_fields
             ~expected:2 ~reject:wrong_shape_message
             (H.access_field_at si_fields P.ScriptInfo.Proposing.procedure_idx
                procedure procedure_check)),
        C.TError wrong_shape_message),
      C.TPrimApp
        ( C.PEq,
          [ C.TVar si_tag; C.TValue (C.VInt P.ScriptInfo.proposing_tag) ],
          k_prop ))
  in
  C.TLetCont (k_body, [ p_flds ], body ~flds:p_flds,
    H.bind_primop C.PUnConstrData [ C.TVar scriptinfo ] si_pair
      (H.bind_primop C.PFstPair [ C.TVar si_pair ] si_tag proposing_check))

(** The whole exported policy: ScriptContext decode → the purpose shape the
    combinator fixed (spending: Constr 1 + required-Just datum of the
    declared type; rewarding: Constr 2 [Credential] with the declared
    record's tag + arity; minting: the ScriptInfo's own Constr shape as the
    declared record fixes it; certifying: Constr 3 [Integer; TxCert] with
    the declared record's tag + arity on the TxCert; voting: Constr 4
    [Voter] likewise on the Voter; proposing: Constr 5 [Integer;
    ProposalProcedure] likewise on the ProposalProcedure; R2: no purpose
    check; R1: no context decode at all) → the policy statements → the
    Boolean→Unit boundary. *)
let build_policy ~(path : string) ~(source : string) (checked : checked_program)
    : Compile.compile_outcome =
  let stmts = checked.cp_stmts in
  let final = checked.cp_final in
  let declared = checked.cp_declared in
  let combinator_name = kind_name checked.cp_kind in
  (* R1/R2 declare no datum type, so the boundary message names the rule. *)
  let policy_noun =
    match checked.cp_kind with
    | KNoPurpose -> "no-purpose"
    | KAnyPurpose -> "any-purpose"
    | KSpending | KRewarding | KMinting | KCertifying | KVoting | KProposing ->
        declared
  in
  let policy_false_message =
    Printf.sprintf
      "karda %s: the policy returned 0b (%s policy — the \
       Boolean-to-Unit conversion is combinator boundary work)"
      combinator_name policy_noun
  in
  let bool_boundary result =
    C.TIf (C.TVar result,
      C.THalt (C.TValue C.VUnit),
      C.TError policy_false_message)
  in
  let body ~(txinfo : C.var) ~(scriptinfo : C.var) ~(redeemer : C.var)
      : C.term =
    let decode =
      match checked.cp_kind with
      | KSpending -> decode_datum ~declared_tag:checked.cp_tag
            ~declared_arity:checked.cp_arity ~declared_spelling:declared
            ~scriptinfo
      | KRewarding -> decode_credential ~declared_tag:checked.cp_tag
            ~declared_arity:checked.cp_arity ~declared_spelling:declared
            ~scriptinfo
      | KMinting -> decode_minting ~declared_tag:checked.cp_tag
            ~declared_arity:checked.cp_arity ~declared_spelling:declared
            ~scriptinfo
      | KCertifying -> decode_certifying ~declared_tag:checked.cp_tag
            ~declared_arity:checked.cp_arity ~declared_spelling:declared
            ~scriptinfo
      | KVoting -> decode_voting ~declared_tag:checked.cp_tag
            ~declared_arity:checked.cp_arity ~declared_spelling:declared
            ~scriptinfo
      | KProposing -> decode_proposing ~declared_tag:checked.cp_tag
            ~declared_arity:checked.cp_arity ~declared_spelling:declared
            ~scriptinfo
      | KAnyPurpose ->
          (* R2 decodes the context and has no purpose check. The checker
             leaves no datum-field reads (no datum parameter), so the
             field list is an unused placeholder. *)
          fun ~body ->
            let flds = H.fresh_var "lk_unused_flds" in
            body ~flds
      | KNoPurpose ->
          invalid_arg "locked_surface: R1 never decodes a context shape"
    in
    (* R2 alone reads the redeemer cell (LRedeemer lowers through it). *)
    let init_env =
      match checked.cp_kind with
      | KAnyPurpose -> [ (redeemer_name, redeemer, RData) ]
      | KSpending | KRewarding | KMinting | KCertifying | KVoting | KProposing
      | KNoPurpose ->
          []
    in
    let policy_body ~flds ~own_policy =
      emit_stmts ~path ~env:init_env ~datum_flds:flds ~txinfo ~own_policy
        stmts final ~k_result:bool_boundary
    in
    if checked.cp_mentions_mint then
      (* The policy body reads the minted value: derive the own policy id
         from the context once (FAM-2 — identity from the ScriptInfo, never
         a literal), then run the policy against it.  Under the minting
         combinator the decode ALREADY fixed the ScriptInfo shape, so the
         own policy id is the declared field-0 read — no second dispatch. *)
      (match checked.cp_kind with
       | KMinting ->
           decode ~body:(fun ~flds ->
               let own = H.fresh_var "lk_own_policy" in
               H.access_field_at flds
                 P.ScriptInfo.Minting.currency_symbol_idx own
                 (policy_body ~flds ~own_policy:(Some own)))
       | KSpending | KRewarding | KCertifying | KVoting | KProposing
       | KAnyPurpose ->
           decode ~body:(fun ~flds ->
               derive_own_policy ~txinfo ~scriptinfo ~found:(fun own ->
                   policy_body ~flds ~own_policy:(Some own)))
       | KNoPurpose ->
           invalid_arg "locked_surface: R1 never reads the minted value")
    else
      (* No mint view: lower exactly as before (no identity walk). *)
      decode ~body:(fun ~flds -> policy_body ~flds ~own_policy:None)
  in
  let cps_program =
    let program_name =
      match checked.cp_kind with
      | KSpending -> "karda-locked-surface"
      | KRewarding -> "karda-locked-rewarding"
      | KMinting -> "karda-locked-minting"
      | KCertifying -> "karda-locked-certifying"
      | KVoting -> "karda-locked-voting"
      | KProposing -> "karda-locked-proposing"
      | KNoPurpose -> "karda-locked-validator"
      | KAnyPurpose -> "karda-locked-any"
    in
    match checked.cp_kind with
    | KNoPurpose ->
        (* R1: the script ignores its argument and decodes nothing — the
           closed policy value alone (the c00_accept shape for 1b). The
           placeholder variables stay unreferenced: the checker leaves no
           context reads in an R1 body. *)
        let flds = H.fresh_var "lk_unused_flds" in
        let txinfo = H.fresh_var "lk_unused_tx" in
        Cps_builder.program ~name:program_name ~params:[ "ctx" ]
          ~body:
            (emit_stmts ~path ~env:[] ~datum_flds:flds ~txinfo
               ~own_policy:None stmts final ~k_result:bool_boundary)
          ()
    | KSpending | KRewarding | KMinting | KCertifying | KVoting | KProposing
    | KAnyPurpose ->
        Cps_builder.program ~name:program_name ~params:[ "ctx" ]
          ~body:(bind_context ~path ~body) ()
  in
  let backend_purpose =
    match checked.cp_kind with
    | KSpending -> Some Cabol_kernel.Script_context.Spending
    | KRewarding -> Some Cabol_kernel.Script_context.Rewarding
    | KMinting -> Some Cabol_kernel.Script_context.Minting
    | KCertifying -> Some Cabol_kernel.Script_context.Certifying
    | KVoting -> Some Cabol_kernel.Script_context.Voting
    | KProposing -> Some Cabol_kernel.Script_context.Proposing
    | KNoPurpose | KAnyPurpose -> None
  in
  let input : Backend_input.t =
    { Backend_input.program = cps_program;
      source_files = [ { Backend_input.path; content = Some source } ];
      field_strategy = Backend_input.No_fields;
      language_id = "karda";
      language_version = "0.0.0";
      purpose = backend_purpose;
      source_map_locs = None }
  in
  let config =
    let c = Backend_config.default () in
    { c with
      Backend_config.language_id = "karda";
      language_version = "0.0.0";
      compiler_version = "karda-locked-surface";
      deterministic_seed = "karda-locked-surface";
      residual_mode = Some Arts.Residual;
      emit_source_map = true }
  in
  Compile.compile_from_cps config input

(* ------------------------------------------------------------------ *)
(* Compile entry                                                       *)
(* ------------------------------------------------------------------ *)

(** The locked-surface route: lex, parse, check, lower.  Refusals raise the
    structured controlled error with the code, the located span, and the
    legacy rendering — the same diagnostic shape as every karda route. *)
let compile ?(output_file : string option) ~(path : string) (src : string) :
    Compile.compile_outcome =
  ignore output_file;
  match lex src with
  | Error (span, message) -> refuse code_lex span message
  | Ok toks ->
      let parsed =
        try Ok (parse_program { toks = Array.of_list toks; idx = 0 })
        with Parse_fail (span, message) -> Error (span, message)
      in
      match parsed with
      | Error (span, message) -> refuse code_parse span message
      | Ok prog ->
          let checked = check_program prog in
          let outcome = build_policy ~path ~source:src checked in
          match outcome.Compile.artifacts with
          | None ->
              let backend_message =
                String.concat "; "
                  (List.map Cabol_backend.Diagnostic.to_string
                     outcome.diagnostics)
              in
              refuse ~origin:Cabol_backend.Diagnostic.Lowering code_parse
                checked.cp_policy_span
                (if backend_message = "" then
                   "the locked-surface backend produced no artifact"
                 else backend_message)
          | Some _ -> outcome
