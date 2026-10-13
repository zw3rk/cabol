(** The m8 script-argument surface: one argument, paths, narrowing.

    Plutus V3 applies a script to ONE argument, and this surface says so: the
    source names that argument once, everything else is a path from it, and
    the single operation that proves a constructor is narrowing:

    {[
    plutus: v3
    ctx: ScriptContext
    VestingDatum: [beneficiary: PaymentKeyHash; deadline: PosixTime]

    s: Spending $ ctx`script
    d: VestingDatum $ s`datum

    signed:   d`beneficiary in ctx`tx`signatories
    unlocked: ctx`tx`validity`from >= d`deadline
    require["vesting claim failed"] signed & unlocked
    ]}

    What the previous round's header declared — [purpose:], [datum:] and the
    ignore marker — is gone, because each named something other than the one
    value the ledger passes:

    - narrowing [ctx`script] states the purpose, and the S-02 gate follows
      from the narrowing rather than from a line that could disagree with it;
    - the datum is reached by path ([Spending] opens it) and narrowed like
      any other sum, so the [Maybe] is honest: a program that narrows it
      rejects a context with no datum, and one that does not accepts it;
    - with one argument there is nothing to leave unbound, so there is no
      ignore marker.

    The ledger shape comes from {!Cabol_common.Ledger_v3} alone: what
    [ScriptContext] contains, which variants [ScriptInfo] has and what each
    carries, which element types exist. This module maps Karda's spelling
    onto those definitions; it defines none of its own.

    `$` is q's cast: bind the result, then path from that name. A bare
    `Spending $ ctx`script` does not open `ref` and `datum` into scope —
    that is Pascal `with`, and it is a bad fit here. `` ` `` is k's lookup
    (`s`datum`). `.` is apply-at-depth and special names (`.z`), not lookup.

    The rules that keep the names honest:

    - an unresolved name is an error, never a literal;
    - shadowing is reported, not silently rebound;
    - a name bound by a cast is in scope from that statement on — a use
      before the binding cannot name it. *)

type target = Decl_v1 | Decl_v2 | Decl_v3

type element = Cabol_common.Ledger_v3.element
(** A leaf element, named by the ledger. The surface writes the ledger's own
    spellings ([PaymentKeyHash], [PosixTime], ...) because the design's
    example does; they are resolved through {!Cabol_common.Ledger_v3}, so a
    name the ledger does not know is a located error. *)

type rfield = {
  name : string;
  element : element;
  line : int;
      (** The 1-based line the field is declared on. *)
  column : int;
      (** The 1-based column of the field name. *)
}

type record_decl = {
  record_name : string;
  fields : rfield list;
      (** Declaration order fixes each field's index in the Constr. *)
  line : int;
}

type constr_field = rfield
(** Constr payload fields reuse the record-field shape; declaration order
    fixes each field's Constr index. *)

type constr_decl = {
  constr_name : string;
  tag : int;
  constr_fields : constr_field list;
  line : int;
}

type arg_narrowing = {
  bound : string;
      (** The name the cast is bound to (`d` in `d: VestingDatum $ s`datum`). *)
  record : record_decl;
  subject : [ `Datum | `Redeemer ];
  line : int;
}

type split = {
  target : target;
  arg_name : string;
  arg_line : int;
  records : record_decl list;
  constrs : constr_decl list;
      (** Declared Constr tags/arities used by Constr-case programs. Empty for
          the ordinary single-body narrowing route. *)
  script_variant : string;
      (** A {!Cabol_common.Ledger_v3} variant name; the narrowing that gates
          the program. *)
  script_bind : string;
      (** The name the script cast is bound to (`s` in
          `s: Spending $ ctx.script`). *)
  script_line : int;
  arg_narrowings : arg_narrowing list;
      (** In source order. A [`Datum] subject is the Maybe opened by the
          Spending narrowing; a [`Redeemer] subject is the redeemer path from
          the argument. *)
  body : string;
      (** The program with declaration and narrowing lines blanked, so body
          diagnostics point at the original source lines. *)
  first_line : int;
      (** The first significant header line, for errors about the header. *)
}

(** [split source] is [Ok None] when the source is not this surface (no
    argument declaration, record declaration or narrowing line precedes the
    program — the older routes keep those sources), [Ok (Some …)] when it
    opens with this surface's declarations, and [Error _] — located — when
    the header or the narrowings are malformed or internally inconsistent. *)
val split : string -> (split option, Typed.error) result

(** Path/type-check a body in the environment of [split]. Optional
    [redeemer_fields] extend the root environment with Constr field names. *)
val typecheck_program :
  ?redeemer_fields:constr_field list ->
  split ->
  Syntax.program ->
  (unit, Typed.error) result

(** Compile a split source through [Residual_sc_fragment] bindings and
    [Compile.compile_from_cps].

    The script narrowing lowers to [declare_purpose] outermost — it is what
    states the purpose, and the outermost declared purpose is the program's —
    with the field bindings the body reads nested inside and the legs
    innermost. The declared target flows into [Backend_config.target], so a
    V1/V2 declaration surfaces the backend's own BE-E011. Refusals are raised
    as [Invalid_argument] carrying a located [Typed.string_of_error] message,
    the established [Surface.compile_auto] contract that
    [Surface.compile_located] converts back into diagnostics. *)
val compile : path:string -> split -> Cabol_backend.Compile.compile_outcome

(** [compile] with an explicit optimization request for this call. *)
val compile_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  path:string -> split -> Cabol_backend.Compile.compile_outcome
