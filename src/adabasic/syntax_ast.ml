[@@@warning "-30"]

type identifier = {
  spelling : string;
  span : Syntax.span;
}

type type_name = {
  spelling : string;
  span : Syntax.span;
}

type unary_operator =
  | Negate
  | Positive
  | Not

type binary_operator =
  | Multiply
  | Divide
  | Mod
      (** Gap-closure 2026-10-03 lane M-A: [a MOD b] — integer remainder with
          the sign of the divisor (UPLC modInteger / Haskell [mod]). The
          spelling is a soft keyword: [MOD] only acts as an operator in
          multiplicative-operator position, so programs that use [MOD] as a
          name keep parsing. *)
  | Add
  | Subtract
  | Equal
  | Not_equal
  | Less
  | Less_equal
  | Greater
  | Greater_equal
  | And
  | Or

type expr = {
  node : expr_node;
  span : Syntax.span;
}

and expr_node =
  | Integer of Z.t
  | Boolean of bool
  | String of string
  | Identifier of identifier
  | Call of identifier * expr list
  | Transaction_outputs of Z.t option * Syntax.span
      (** [None] reads every output. [Some n] is the author's cap. *)
  | Field_projection of expr * identifier
  | Parenthesized of expr
  | Unary of unary_operator * expr
  | Binary of binary_operator * expr * expr
  | Membership of expr * expr
      (** [pkh IN signers] — Boolean membership, lowered to SIGNER_PRESENT. *)

type literal =
  | Integer_literal of Z.t
  | Boolean_literal of bool
  | String_literal of string
  | Enum_constructor_literal of identifier

type record_field = {
  name : identifier;
  type_name : type_name;
  span : Syntax.span;
}

type constr_field = record_field

type type_declaration_node =
  | Enum of identifier * identifier list
  | Record of identifier * record_field list
  | Constr of identifier * Z.t * constr_field list
  | List of identifier * type_name * Z.t * Syntax.span

type type_declaration = {
  node : type_declaration_node;
  span : Syntax.span;
}

type declaration_node =
  | Dim of identifier * type_name
  | Dim_init of identifier * type_name * expr
      (** Route landing 2026-10-03 lane QR-A: [DIM name AS Type = expr] — the
          locked fixture's typed local with an initializer
          ([DIM ClaimDatum AS VestingDatum = Ctx.Datum]). A separate
          constructor keeps the pre-lock [Dim] shape (and every match on it)
          exactly as it was; the checked routes gate the initializer with a
          located diagnostic until datum modules land. *)
  | Let of identifier * expr
  | Const of identifier * expr
  | Typed_const of identifier * type_name * expr

type declaration = {
  node : declaration_node;
  span : Syntax.span;
  leading : string list;
  trailing : string option;
}

type statement_node =
  | Require of expr
  | Accept
  | Reject of string
  | Assign of identifier * expr
  | Compute of identifier * type_name * expr
      (** Gap-closure 2026-10-03 lane M-A: [COMPUTE Fee AS INT = …] — the
          typed linear arithmetic statement. The declared type must be the
          type of the initializer; the name binds as an immutable LET-kind
          local for the rest of the validator. *)
  | Sum_into of expr * identifier
  | If of expr * block * block
  | Select of expr * case_arm list * default_arm option
  | For_each of identifier * expr * block
  | With_as of expr * type_name * block
  | Match_as of expr * match_arm list * default_arm

and statement = {
  node : statement_node;
  span : Syntax.span;
  leading : string list;
  trailing : string option;
}

and item =
  | Declaration of declaration
  | Statement of statement

and block = {
  items : item list;
  span : Syntax.span;
}

and case_bind = {
  bind_name : identifier;
  bind_type : type_name;
  span : Syntax.span;
}

and case_arm = {
  pattern : literal;
  (** R-A redeemer payload binds: [CASE Label (Name AS Type, …)]. Empty for
      the plain literal arm; a non-empty list makes the [SELECT CASE] a
      redeemer constr dispatch (checked/lowered with the MATCH rules). *)
  binds : case_bind list;
  body : block;
  span : Syntax.span;
}

and default_arm = {
  body : block;
  span : Syntax.span;
}

and match_arm = {
  type_name : type_name;
  body : block;
  span : Syntax.span;
}

type envelope_kind =
  | Program
  | Contract

type target = {
  spelling : string;
  span : Syntax.span;
}

type purpose =
  | Spending
  | Minting
  | Certifying
  | Rewarding
  | Voting
  | Proposing
  | Any
  | Unsupported_purpose of identifier

type parameter = {
  name : identifier;
  type_name : type_name;
  span : Syntax.span;
}

type function_parameter = {
  name : identifier;
  type_name : type_name;
  span : Syntax.span;
}

type function_declaration = {
  name : identifier;
  parameters : function_parameter list;
  return_type : type_name;
  return_expression : expr;
  return_span : Syntax.span;
  span : Syntax.span;
}

type validator = {
  name : identifier;
  purpose : purpose option;
  parameters : parameter list;
  context : identifier option;
  items : item list;
  span : Syntax.span;
  locked_header : bool;
}

type envelope = {
  kind : envelope_kind;
  name : identifier;
  span : Syntax.span;
}

(* EP-ADABASIC fix-up B-2: comments and blank lines that sit outside any
   item (before a terminator, around the envelope, after the last line).
   Keyed by physical source line; [format] looks the lines up by span.
   [above] is the comment/blank run directly above a code line ([""] is a
   blank line, runs collapsed); [trailing] is a code line's own comment;
   [else_lines] are the lines holding a bare ELSE; [footer] is the run
   after the last code line. *)
type trivia = {
  above : (int * string list) list;
  trailing : (int * string) list;
  else_lines : int list;
  footer : string list;
}

type program = {
  envelope : envelope;
  items : item list;
  span : Syntax.span;
  target : target option;
  uses : identifier list;
      (** Route landing 2026-10-03 lane QR-A: [USES <module>] lines (one
          module per line, ABA-03), in source order. Empty for every
          pre-lock program, which had no USES form. *)
  type_declarations : type_declaration list;
  functions : function_declaration list;
  validators : validator list;
  (** [PRAGMA SUPPRESS] lines after TARGET, in source order. *)
  checks : Cabol_common.Check_policy.source_directive list;
  trivia : trivia;
}

let no_trivia = { above = []; trailing = []; else_lines = []; footer = [] }

let identifier_name (identifier : identifier) = identifier.spelling
let type_name_name (type_name : type_name) = type_name.spelling

let literal_of_expr (expr : expr) =
  match expr.node with
  | Integer value -> Some (Integer_literal value)
  | Boolean value -> Some (Boolean_literal value)
  | String value -> Some (String_literal value)
  | Identifier _ | Call _ | Transaction_outputs _ | Field_projection _ | Parenthesized _ | Unary _
  | Binary _ | Membership _ ->
     None
