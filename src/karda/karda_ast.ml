(** Karda surface AST: Arthur Whitney K3/K4 vector and dictionary algebra.

    Every node carries a {!Diagnostic.loc} that flows unchanged into
    [Cardano_ir] spans (and from there into Source Map v3). Evaluation order
    is K's: right to left, except that the dyadic [&] / [|] connectives
    between whole terms bind loosest (see {!Karda_parse}). *)

module D = Cabol_backend.Diagnostic

type span = D.loc

(** A located refusal: stable code, source span, message, optional help. *)
exception Refuse of string * span * string * string option

let refuse ?help code span message = raise (Refuse (code, span, message, help))

let join (a : span) (b : span) : span =
  { a with
    line_end = b.line_end;
    col_end = b.col_end }

type expr =
  | Int of Z.t * span
  | Bool of bool * span
  | Bytes of bytes * span  (** [0x..] literal. *)
  | Str of string * span  (** ["..."]: a byte-string literal. *)
  | Sym of string list * span  (** [`a] or [`a`b`c]. *)
  | Name of string list * span  (** Dotted path: [tx.out.pkh]. *)
  | Monad of string * expr * span  (** [verb x]. *)
  | Dyad of string * expr * expr * span  (** [x verb y]. *)
  | Derived of string * string * expr * span
      (** [Derived (verb, adverb, x)]: [+/ x], [+\ x], [&/ x]. *)
  | Each of expr * expr * span  (** [f' x]. *)
  | App of expr * expr list * span  (** [f[a;b]] or [f x]. *)
  | Lambda of string list * expr list * span  (** [{[a;b] s1; s2}]. *)
  | Cond of expr list * span  (** [$[c;t;f]]. *)
  | Block of expr list * span  (** [[s1; s2; e]]. *)
  | Assign of string * expr * span  (** [name: e]. *)
  | List of expr list * span  (** [(a;b;c)]. *)
  | Empty of span  (** [()]. *)

let span_of = function
  | Int (_, s) | Bool (_, s) | Bytes (_, s) | Str (_, s) | Sym (_, s)
  | Name (_, s) | Monad (_, _, s) | Dyad (_, _, _, s)
  | Derived (_, _, _, s) | Each (_, _, s) | App (_, _, s)
  | Lambda (_, _, s) | Cond (_, s) | Block (_, s) | Assign (_, _, s)
  | List (_, s) | Empty s ->
      s

type module_ = {
  imports : string list;
  stmts : expr list;  (** Top-level statements, in source order. *)
  source_path : string;
}
