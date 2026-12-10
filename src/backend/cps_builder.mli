(** Span-aware helpers for constructing well-formed CPS fragments.

    BE-005 intent:
    - Prefer well-formed forms by construction (finish/halt, let, letcont,
      app, cont_app, if, prim, error).
    - Every term helper takes a mandatory [span] so call sites cannot omit
      source attribution.
    - Under [Backend_input.No_fields] this module intentionally exposes
      **no** [TSelect] constructor. New frontends must lower field access
      before CPS (ADR-039). [Compile]'s [BE-E010] remains defence-in-depth
      for hand-built or deserialized CPS that still carries
      [Cps_ast.TSelect].

    Every term constructor retains its span in [Cps_ast.TLocated].
    Consumers must handle that semantically transparent wrapper. Prefer real
    source locations; use
    [synthetic_span] only for fixtures without a surface location. *)

open Cabol_cps

(** Source span for attribution (same shape as [Diagnostic.loc]). *)
type span = Diagnostic.loc

(** Synthetic span for tests / hand CPS without a surface file.
    Defaults to filename ["<cps-builder>"]. *)
val synthetic_span : ?filename:string -> unit -> span

(** {1 Values and variables} *)

val unit : span -> Cps_ast.term
val int : span -> int -> Cps_ast.term
val integer : span -> Z.t -> Cps_ast.term
val bool : span -> bool -> Cps_ast.term
val string : span -> string -> Cps_ast.term
val var : span -> Cps_ast.var -> Cps_ast.term
val value : span -> Cps_ast.value -> Cps_ast.term

(** {1 Control / binding}

    No [select] / [TSelect] helper — by design under No_fields. *)

val halt : span -> Cps_ast.term -> Cps_ast.term
(** Finish successfully with a value ([THalt]). *)

val error : span -> string -> Cps_ast.term
(** Explicit failure ([TError]). *)

val let_ : span -> Cps_ast.var -> Cps_ast.term -> Cps_ast.term -> Cps_ast.term
(** [let_ span x e body] → [TLet (x, e, body)]. *)

val letcont :
  span ->
  Cps_ast.cont ->
  Cps_ast.var list ->
  Cps_ast.term ->
  Cps_ast.term ->
  Cps_ast.term
(** [letcont span k params body rest] → [TLetCont (k, params, body, rest)]. *)

val app : span -> Cps_ast.term -> Cps_ast.term list -> Cps_ast.term
(** Function application ([TApp]). *)

val cont_app : span -> Cps_ast.cont -> Cps_ast.term list -> Cps_ast.term
(** Jump to a named continuation ([TContApp]). *)

val if_ :
  span -> Cps_ast.term -> Cps_ast.term -> Cps_ast.term -> Cps_ast.term
(** Conditional ([TIf]). *)

val prim :
  span ->
  Cps_ast.primop ->
  Cps_ast.term list ->
  Cps_ast.cont ->
  Cps_ast.term
(** Primitive with explicit result continuation ([TPrimApp]). *)

val constr : span -> int -> Cps_ast.term list -> Cps_ast.term
(** CIP-85 constructor ([TConstr]): tag >= 0, strict fields. *)

val case_ : span -> Cps_ast.term -> Cps_ast.term list -> Cps_ast.term
(** PV11 case ([TCase]): scrutinee plus branches. *)

(** {1 Programs} *)

val program :
  ?var_encodings:(Cps_ast.var * Cps_ast.value_encoding) list ->
  name:string ->
  params:Cps_ast.var list ->
  body:Cps_ast.term ->
  unit ->
  Cps_ast.program

(** {1 C00 fixtures}

    Minimal always-accept / always-reject CPS for backend tests.
    Built without [TSelect] (safe under [No_fields]). *)

val c00_accept : ?name:string -> unit -> Cps_ast.program
(** Halt with unit; default name ["C00-ACCEPT"], param [["ctx"]]. *)

val c00_reject :
  ?name:string -> ?message:string -> unit -> Cps_ast.program
(** Explicit [TError]; default name ["C00-REJECT"], message ["c00-reject"]. *)
