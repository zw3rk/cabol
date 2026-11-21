(** CardaLog surface — minimal line-oriented facts → residual sum-threshold
    (W8), residual NAF stand-in (W9), and minimal RULE surface (W10).

    This is NOT a full Datalog surface grammar (see [AUDIT-PREVIEW] open
    items). It is a deliberately tiny line-oriented reader that loads ground
    integer facts, picks a predicate + column, and wires the result to a
    RESIDUAL path. Three residual paths ship:

    - **W8 plain sum-threshold** ([Relcore.compile_residual_sum_threshold]):
      the accept/reject outcome is decided by residual UPLC that folds a
      [List Data] of [IData] amounts on-chain and runs [PLte threshold sum]
      — NOT by a host boolean. Reached when NO [FORBID]/[RULE] directive is
      present.
    - **W9 residual NAF stand-in** ([Relcore.compile_residual_naf_stand_in]):
      the outcome is decided on-chain by the CONJUNCTION of the allow-sum
      fold ([PLte threshold sum]) AND a forbid-bag [PNullList] null check
      (accept iff the forbidden bag is empty). Reached when a [FORBID]
      directive is present. This is the stand-in for a Datalog rule like
      [ok :- payment(X), X >= 10, not forbidden(_).] (no rule/variable
      surface shipped — see [AUDIT-PREVIEW] §5).
    - **W10 minimal RULE surface** ([compile_rule]): a [RULE head :-
      pred(var).] directive is resolved HOST-SIDE by the finite RelCore join
      engine ([Relcore.saturate] derives the head atoms over a finite
      extensional relation), then the DERIVED head predicate's amount column
      feeds the SAME W6 residual sum-threshold fold. Reached when a [RULE]
      directive is present (and no [FORBID]). The rule is a SINGLE positive
      enumerating goal — trivially stratified, terminating, no negation, no
      recursion, no multi-stratum scheduler (see [AUDIT-PREVIEW] §3.5/§5).

    The host-decided paths ([Facts.compile_decision] /
    [Relcore.compile_payment_sum_threshold]) are deliberately NOT used here;
    this surface is the thin text entry point for the on-chain folds.

    Grammar (one statement per line; blank lines and [%]/[#] comments
    ignored; statements end with a period):

      {v
      FACT <pred>(<int>, <int>, ...).   one ground integer fact
      THRESHOLD <int>.                  required: on-chain sum must reach this
      PREDICATE <name>.                 optional: which pred to sum (else first FACT)
      COLUMN <int>.                     optional: which arg column (default 0)
      FORBID <name>.                    optional: forbidden pred (selects NAF path)
      RULE <head>(<v>) :- <pred>(<v>).  optional: finite rule → residual (W10)
      EXPLAIN <pred>.                  optional: planner explain tree (W11)
      v}

    WO surface residual example (W8 sum-threshold):

      {v
      FACT payment(10).
      FACT payment(20).
      THRESHOLD 25.
      v}

    Sums to 30 ≥ 25 → accept, decided by the on-chain fold (N=2 ≤
    [Relcore.max_residual_sum_n]). WO surface RULE residual example (W10):

      {v
      FACT payment(5).
      FACT payment(15).
      RULE ok(X) :- payment(X).
      THRESHOLD 10.
      v}

    Host derives [ok(X)] for X in {5, 15} via the finite RelCore join, then
    sums the DERIVED [ok] amounts (5 + 15 = 20 ≥ 10) → accept, decided by
    the on-chain fold over the projected head column. See [compile] for the
    one-shot path (auto-routes to NAF when [FORBID] is present, to the rule
    path when [RULE] is present) and [parse]/[resolve]/[compile_policy] for
    the staged sum-threshold path, [resolve_naf]/[compile_naf] for the
    staged NAF path, or [resolve_rule]/[compile_rule] for the staged rule
    path. *)

open Cabol_backend

(** {1 AST} *)

(** CLOG L2: ScriptContext policy legs in the CANONICAL grammar.

    These exist so a CardaLog source can state a residual policy through
    [parse] -- the language's own parser -- instead of only through the
    residual line scanner that [compile] tries first. Until now every family
    port was line-scanned and no CardaLog cell could pass L2 (L2-D001).

    They carry no host semantics: a program made of these is recognised whole
    and dispatched to the shared [Residual_sc_pred] builders, exactly as the
    scanner does, so both routes emit the same artifact. *)
type cardano_predicate =
  | Clog_always_accept  (** FC00 *)
  | Clog_signed_by of string  (** FC01/FC05/FC07 *)
  | Clog_lower_bound of int  (** FC01/FC05 *)
  | Clog_paid_to of string * int  (** FC05 *)
  | Clog_signer_count of int * string list  (** FC03 *)
  | Clog_redeemer_message of string  (** FC02 *)
  | Clog_redeemer_sha256 of string  (** FC06 *)
  | Clog_authority of string * int  (** FC04 *)
  | Clog_mints_one  (** FC04 *)
  | Clog_residual_sc_goal
      (** The [:- residual_sc.] directive that marks the program as a residual
          ScriptContext policy rather than a relational one. *)

(** A parsed surface statement. [line] is the 1-based source line, kept for
    error reporting and deterministic pretty-printing. *)
type stmt =
  | Cardano of { predicate : cardano_predicate; line : int }
  | Fact of { pred : string; args : int list; line : int }
  | Threshold of { value : int; line : int }
  | Predicate of { name : string; line : int }
  | Column of { index : int; line : int }
  | Forbid of { name : string; line : int }
  (** [MODE HOST-FOLD.] — an explicit compile-mode pragma (a parsed
      statement, never a comment sniff). [host_fold] selects the S1 teaching
      host-fold lowering for the plain W8 sum-threshold path; the default
      (no [MODE] directive) is the general residual route. Conflicts with
      the other route selectors ([FORBID]/[RULE]/goal) are rejected by
      [validate_program], so a [MODE] can never be silently ignored. *)
  | Mode of { host_fold : bool; line : int }
  (** [W10] — minimal finite rule surface. Host-resolved by the RelCore join
      engine, then the derived head column feeds the W6 residual fold (see
      [compile_rule]). The body is exactly ONE positive enumerating goal — a
      single [pred(var)] literal (no negation, no multi-body recursion, no
      comparison; see [AUDIT-PREVIEW] §3.5). *)
  | Rule of {
      head : string;
      body_pred : string;
      head_var : string;
      body_var : string;
      line : int;
    }
  (** [W11] — minimal EXPLAIN planner surface. Host-side: [EXPLAIN goal.]
      returns the RelCore [explain_goal] tree string for the (saturated) goal,
      plus a one-line residual-path note naming the on-chain fold path
      [Surface.compile] would take. This is the thin text entry point for the
      CLOG-6 planner: it does NOT compile UPLC and does NOT decide accept/reject
      — it describes the host decision tree and the residual path (see
      [explain]). *)
  | Explain of { pred : string; line : int }
  (** [W6-030/W6-031] — bare Horn goal directive [:- pred(args).]. This is the
      Prolog/Datalog query form.

      The predicate [threshold] is special-cased by W6-031: a goal
      [:- threshold(N).] drives a residual sum-threshold compile path on its
      own (it carries the threshold N; the facts name the relation to sum),
      so it is NOT partial. Other goal predicates and wrong-arity threshold
      goals remain parseable AST forms, but are rejected by compilation
      validation because they have no lowering path. *)
  | Goal of { pred : string; args : int list; line : int }
  (** Typed family/shared port accepted by [Syntax.parse]; compiled via
      [Family_ports]. *)
  | Typed_family_port of { line : int }
  (** [R4-P1 (CLG-28)] — [PARAM name/1.] declares a deployment parameter: a
      unary relation whose single value is fixed AT DEPLOYMENT and supplied
      ONLY by the deployment sidecar at compile time (SUB-PARAM-1; never
      from source text). On the residual sum-threshold route the declared
      parameter's value is the policy's comparison bound, consumed as a
      LEADING CPS binder ([Relcore.compile_residual_param_threshold]). The
      declaration carries NO value — a literal value in source would be the
      FAM-2 placeholder-mutation failure the shared law forbids. *)
  | Param of { name : string; line : int }

(** A parsed surface program: statements in source order. *)
type program = stmt list

(** Parse error: 1-based [line], human [msg], and the [raw] line text. *)
type parse_error = {
  line : int;
  msg : string;
  raw : string;
}

(** Format a parse error for display:
    [cardalog surface line N: <msg>: `<raw>`]. *)
let parse_error_message (e : parse_error) : string =
  Printf.sprintf "cardalog surface line %d: %s: `%s`" e.line e.msg e.raw

(** Deterministic one-line pretty form of a statement. *)
let stmt_to_string (s : stmt) : string =
  match s with
  | Cardano { predicate; _ } -> (
      match predicate with
      | Clog_always_accept -> "always_accept"
      | Clog_signed_by name -> Printf.sprintf "tx_signed_by(%s)" name
      | Clog_lower_bound n -> Printf.sprintf "tx_lower_bound(%d)" n
      | Clog_paid_to (a, n) -> Printf.sprintf "tx_paid_to(%s, %d)" a n
      | Clog_signer_count (n, names) ->
          Printf.sprintf "tx_signer_count(%d, %s)" n (String.concat ", " names)
      | Clog_redeemer_message m -> Printf.sprintf "tx_redeemer_message(%S)" m
      | Clog_redeemer_sha256 h -> Printf.sprintf "tx_redeemer_sha256(%S)" h
      | Clog_authority (tx, i) -> Printf.sprintf "authority_spent(%s, %d)" tx i
      | Clog_mints_one -> "mints_exactly_one"
      | Clog_residual_sc_goal -> ":- residual_sc")
  | Fact { pred; args; _ } ->
    Printf.sprintf "FACT %s(%s)" pred
      (String.concat ", " (List.map string_of_int args))
  | Threshold { value; _ } -> Printf.sprintf "THRESHOLD %d" value
  | Predicate { name; _ } -> Printf.sprintf "PREDICATE %s" name
  | Column { index; _ } -> Printf.sprintf "COLUMN %d" index
  | Mode { host_fold; _ } ->
    if host_fold then "MODE HOST-FOLD" else "MODE (unset)"
  | Forbid { name; _ } -> Printf.sprintf "FORBID %s" name
  | Rule { head; body_pred; head_var; body_var; _ } ->
    Printf.sprintf "RULE %s(%s) :- %s(%s)" head head_var body_pred body_var
  | Explain { pred; _ } -> Printf.sprintf "EXPLAIN %s" pred
  | Goal { pred; args; _ } ->
    Printf.sprintf ":- %s(%s)" pred
      (String.concat ", " (List.map string_of_int args))
  | Typed_family_port { line } -> Printf.sprintf "typed-family-port(line %d)" line
  | Param { name; _ } -> Printf.sprintf "PARAM %s/1" name

(** {1 Per-line scanning helpers} *)

let is_ident_start c =
  (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') || c = '_'

let is_ident_rest c = is_ident_start c || (c >= '0' && c <= '9')

let is_digit c = c >= '0' && c <= '9'

(** A valid surface identifier: nonempty, [a-zA-Z_] start, then
    [a-zA-Z0-9_]*. *)
let is_valid_ident s =
  let n = String.length s in
  n > 0 && is_ident_start s.[0] && String.for_all is_ident_rest s

(** Parse a decimal integer literal of the form [-?[0-9]+].

    Returns [Error `Not_integer] on non-decimal input and [Error `Overflow]
    when the literal is integer-shaped but does not fit an OCaml machine
    int — [int_of_string] RAISED [Failure] on overflow, which crashed
    [compile]/[compile_with_context]/[explain] with a raw Fatal error
    instead of a located diagnostic. Rejects hex ([0x10]) and other
    [int_of_string] extensions that would surprise a surface reader. *)
let parse_int_literal (s : string) : (int, [ `Not_integer | `Overflow ]) result
    =
  let n = String.length s in
  if n = 0 then Error `Not_integer
  else
    let start = if s.[0] = '-' then 1 else 0 in
    if start = n then Error `Not_integer (* just "-" *)
    else if not (String.for_all is_digit (String.sub s start (n - start)))
    then Error `Not_integer
    else
      match int_of_string_opt s with
      | Some v -> Ok v
      | None -> Error `Overflow

(** Human explanation of a [parse_int_literal] failure, phrased for the
    [raw] line it occurred on. [what] names the construct ("argument",
    "THRESHOLD", ...). *)
let int_literal_error ~what (bad : [ `Not_integer | `Overflow ]) (s : string) :
    string =
  match bad with
  | `Not_integer ->
    Printf.sprintf "%s: expected integer, found %S" what s
  | `Overflow ->
    Printf.sprintf
      "%s: integer literal %S is too large for this surface (does not fit a \
       machine integer)"
      what s

(** {1 Statement parsers} *)

let err ~line ~raw msg = Error { line; msg; raw }

(** Parse a comma-separated integer argument list (already inside the parens).

    Empty string ⇒ 0-arity fact. Each comma-part is trimmed and must be a
    decimal integer. *)
let rec parse_int_args ~line ~raw ~pred acc = function
  | [] -> Ok (List.rev acc)
  | p :: rest ->
    let p = String.trim p in
    match parse_int_literal p with
    | Ok n -> parse_int_args ~line ~raw ~pred (n :: acc) rest
    | Error bad ->
      err ~line ~raw
        (Printf.sprintf "FACT %s: %s" pred (int_literal_error ~what:"argument" bad p))

(** Parse [pred(args)] (the text after the [FACT] keyword).

    Expects exactly one [pred] identifier followed by [( ... )] with
    comma-separated integers. Errors point at the offending construct. *)
let parse_fact ~line ~raw (after : string) : (stmt, parse_error) result =
  let s = String.trim after in
  match String.index_opt s '(' with
  | None -> err ~line ~raw "FACT: expected '(' (form: FACT pred(args).)"
  | Some lp ->
    let pred = String.trim (String.sub s 0 lp) in
    if pred = "" then err ~line ~raw "FACT: missing predicate name before '('"
    else if not (is_valid_ident pred) then
      err ~line ~raw (Printf.sprintf "FACT: invalid predicate name %S" pred)
    else
      (* The matching ')' must be the final character of the statement body
         (trailing '.' already stripped by the caller). Reject anything after
         the ')' so [FACT p(1) garbage] is a loud error. *)
      let n = String.length s in
      if n < lp + 1 || s.[n - 1] <> ')' then
        err ~line ~raw "FACT: expected ')' closing the argument list"
      else
      let args_str = String.sub s (lp + 1) (n - lp - 2) in
      if String.trim args_str = "" then
        (* 0-arity fact [pred()]. A stray comma like [(,)] trims non-empty
           and is rejected by [parse_int_args] below. *)
        Ok (Fact { pred; args = []; line })
      else begin
        let parts = String.split_on_char ',' args_str in
        (match parse_int_args ~line ~raw ~pred [] parts with
         | Error e -> Error e
         | Ok args -> Ok (Fact { pred; args; line }))
      end

let parse_threshold ~line ~raw (after : string) : (stmt, parse_error) result =
  let s = String.trim after in
  match parse_int_literal s with
  | Ok n ->
    (* DEF-K-03 (defect packet 2026-09-27): a negative threshold is trivially
       true on-chain; mirror COLUMN's non-negative guard. *)
    if n < 0 then
      err ~line ~raw
        (Printf.sprintf "THRESHOLD: value must be non-negative, found %d" n)
    else Ok (Threshold { value = n; line })
  | Error bad -> err ~line ~raw (int_literal_error ~what:"THRESHOLD" bad s)

let parse_predicate ~line ~raw (after : string) : (stmt, parse_error) result =
  let s = String.trim after in
  if not (is_valid_ident s) then
    err ~line ~raw (Printf.sprintf "PREDICATE: expected identifier, found %S" s)
  else Ok (Predicate { name = s; line })

let parse_column ~line ~raw (after : string) : (stmt, parse_error) result =
  let s = String.trim after in
  match parse_int_literal s with
  | Ok n ->
    if n < 0 then
      err ~line ~raw
        (Printf.sprintf "COLUMN: index must be non-negative, found %d" n)
    else Ok (Column { index = n; line })
  | Error bad -> err ~line ~raw (int_literal_error ~what:"COLUMN" bad s)

(** Parse [FORBID <name>] — the forbidden predicate for the residual NAF
    stand-in (see [Relcore.compile_residual_naf_stand_in]). The forbid
    column defaults to 0; only ground integer facts under this predicate
    are projected as the forbid bag. *)
let parse_forbid ~line ~raw (after : string) : (stmt, parse_error) result =
  let s = String.trim after in
  if not (is_valid_ident s) then
    err ~line ~raw (Printf.sprintf "FORBID: expected identifier, found %S" s)
  else Ok (Forbid { name = s; line })

(** Parse [PARAM <name>/<arity>.] (R4-P1, CLG-28) — the deployment-parameter
    declaration. The indicator form [name/1] matches the dossier sketch
    (`param name/1` deployment facts); the arity must be exactly 1 (one
    parameter carries ONE Plutus Data value from the sidecar) and the name a
    valid surface identifier. The statement declares the relation only — any
    value spelled here would be a source-side parameter value, which
    SUB-PARAM-1 forbids (values ride the deployment sidecar alone). *)
let parse_param ~line ~raw (after : string) : (stmt, parse_error) result =
  let s = String.trim after in
  match String.index_opt s '/' with
  | None ->
    err ~line ~raw "PARAM: expected name/arity (form: PARAM name/1.)"
  | Some slash ->
    let name = String.trim (String.sub s 0 slash) in
    let arity_str = String.trim (String.sub s (slash + 1) (String.length s - slash - 1)) in
    if not (is_valid_ident name) then
      err ~line ~raw (Printf.sprintf "PARAM: invalid parameter name %S" name)
    else if arity_str <> "1" then
      err ~line ~raw
        (Printf.sprintf
           "PARAM: the deployment fact is unary (one parameter carries one \
            Plutus Data value), found arity %S" arity_str)
    else Ok (Param { name; line })

(** Parse [MODE HOST-FOLD] (the text after the [MODE] keyword) — the
    explicit compile-mode pragma. This is a REAL parsed statement: the
    teaching host-fold route is selected by what the source SAYS, never by
    substring sniffing over comments (the old mechanism could flip a
    program's semantics with a copied comment; see the adversarial review
    S4). Unknown modes are rejected here, at the MODE line. *)
let parse_mode ~line ~raw (after : string) : (stmt, parse_error) result =
  match String.uppercase_ascii (String.trim after) with
  | "HOST-FOLD" -> Ok (Mode { host_fold = true; line })
  | other ->
    err ~line ~raw
      (Printf.sprintf "MODE: expected HOST-FOLD, found %S" other)

(** {2 W10 — minimal RULE surface grammar}

    The W10 rule is a deliberately tiny slice of the Datalog rule shape:

      {v RULE <head>(<head_var>) :- <body_pred>(<body_var>). v}

    Constraints (see [AUDIT-PREVIEW] §3.5 open items): exactly ONE body
    goal, exactly ONE head variable and ONE body variable, the body is a
    POSITIVE enumerating literal (no negation, no [not]), no comparison
    ([X >= 10]), and no recursion / multi-stratum scheduler. The shared
    variable is the head variable bound by the single body goal: a rule
    like [RULE ok(X) :- payment(X)] has [body_var = head_var = "X"], which
    is the finite single-arg-vector join shape. Distinct variable names
    ([ok(Y) :- payment(X)]) are also parseable: the body binds [X], but [Y]
    is unbound and compilation validation rejects the unsafe rule. This
    parser is structural; [Relcore.check_mode] is the authority on rule
    safety. *)

(** Split the text after [RULE] into head and body around the [:-] neck.

    [after] is the statement body with the trailing period already stripped
    (the caller [parse_statement] handles the period). Returns [Ok (head,
    body)] or a located error. Exactly one [:-] is required. *)
let split_rule_neck ~line ~raw (after : string) :
    (string * string, parse_error) result =
  let s = String.trim after in
  match String.index_opt s ':' with
  | None -> err ~line ~raw "RULE: expected ':-' (form: RULE head(V) :- body(V).)"
  | Some colon ->
    (* The neck is the two chars [:-]; a lone [:] (e.g. [RULE a : b]) is
       rejected so the Datalog neck is unambiguous. *)
    if colon + 1 >= String.length s || s.[colon + 1] <> '-' then
      err ~line ~raw "RULE: expected ':-' neck, found lone ':'"
    else
      let head = String.trim (String.sub s 0 colon) in
      let body = String.trim (String.sub s (colon + 2) (String.length s - colon - 2)) in
      if head = "" then err ~line ~raw "RULE: missing head before ':-'"
      else if body = "" then err ~line ~raw "RULE: missing body after ':-'"
      else Ok (head, body)

(** Parse [<pred>(<var>)] — a single-variable predicate application.

    Used for BOTH the head and the body of a W10 rule (they share the
    shape). Returns the predicate name and the variable name (a nonempty
    identifier). Errors point at the offending construct. *)
let parse_unary_pred ~line ~raw ~kw (s : string) :
    (string * string, parse_error) result =
  match String.index_opt s '(' with
  | None ->
    err ~line ~raw
      (Printf.sprintf "RULE %s: expected '(' (form: %s(V))" kw kw)
  | Some lp ->
    let pred = String.trim (String.sub s 0 lp) in
    if pred = "" then
      err ~line ~raw (Printf.sprintf "RULE %s: missing predicate name before '('" kw)
    else if not (is_valid_ident pred) then
      err ~line ~raw (Printf.sprintf "RULE %s: invalid predicate name %S" kw pred)
    else
      let n = String.length s in
      if n < lp + 1 || s.[n - 1] <> ')' then
        err ~line ~raw
          (Printf.sprintf "RULE %s: expected ')' closing the argument" kw)
      else
        let var = String.trim (String.sub s (lp + 1) (n - lp - 2)) in
        if var = "" then
          err ~line ~raw (Printf.sprintf "RULE %s: missing variable in (...)" kw)
        else if not (is_valid_ident var) then
          err ~line ~raw (Printf.sprintf "RULE %s: invalid variable %S" kw var)
        else Ok (pred, var)

(** Parse [RULE head(V) :- body(V).] (the text after the [RULE] keyword).

    The W10 slice accepts exactly one body goal [body_pred(body_var)] and
    one head [head(head_var)], both single-variable. No negation, no
    comparison, no multi-goal body — a full Datalog surface remains future
    work (see [AUDIT-PREVIEW] §5). *)
let parse_rule ~line ~raw (after : string) : (stmt, parse_error) result =
  match split_rule_neck ~line ~raw after with
  | Error e -> Error e
  | Ok (head_s, body_s) ->
    (match parse_unary_pred ~line ~raw ~kw:"head" head_s with
     | Error e -> Error e
     | Ok (head, head_var) ->
       (match parse_unary_pred ~line ~raw ~kw:"body" body_s with
        | Error e -> Error e
        | Ok (body_pred, body_var) ->
          Ok (Rule { head; body_pred; head_var; body_var; line })))

(** {2 W11 — minimal EXPLAIN planner surface}

    The W11 [EXPLAIN <pred>.] directive is the thin text entry point for the
    CLOG-6 planner surface. It names a SINGLE predicate (the goal relation)
    and is answered HOST-SIDE by [explain]: [Relcore.explain_goal] produces
    the finite decision tree (saturation, rule shape, ACCEPT/REJECT, witness),
    and [explain] appends a one-line residual-path note naming the on-chain
    fold path [Surface.compile] would take (plain sum-threshold / NAF
    stand-in / rule head). [EXPLAIN] does NOT compile UPLC and does NOT
    decide accept/reject — it is a planner/LSP seed surface. The goal is the
    0-arity form [<pred>()] so the explain tree is over the whole derived
    relation (see [explain]). *)

(** Parse [EXPLAIN <pred>] (the text after the [EXPLAIN] keyword).

    The predicate is a single identifier (the goal relation to explain). *)
let parse_explain ~line ~raw (after : string) : (stmt, parse_error) result =
  let s = String.trim after in
  if not (is_valid_ident s) then
    err ~line ~raw (Printf.sprintf "EXPLAIN: expected identifier, found %S" s)
  else Ok (Explain { pred = s; line })

(** {2 W6-030 — bare Horn dual-parse}

    CardaLog accepts TWO surface shapes for ground facts and Horn rules:
    the keyword form ([FACT payment(5).] / [RULE ok(X) :- payment(X).]) and
    the bare Prolog/Datalog form ([payment(5).] / [ok(X) :- payment(X).]).
    Both lower to the SAME [stmt] variants ([Fact]/[Rule]) so [resolve] and
    [compile] are unchanged — the bare form is pure syntactic sugar.

    The dual-parse is structurally a dispatch inside [parse_statement]: when
    the leading token is not a known directive keyword (FACT/THRESHOLD/...),
    the line is re-read as bare Horn. Three sub-shapes are accepted:

      - bare FACT  : [pred(int,...).]        (no [:-]) → [Fact]
      - bare RULE  : [head(V) :- body(V).]   (contains [:-]) → [Rule]
      - bare GOAL  : [:- pred(args).]        (leading [:-]) → [Goal] (partial)

    A bare line that is neither a well-formed fact nor a rule neck form is a
    located parse error (same loud-error discipline as the keyword parsers).
    A leading [:-] is the Prolog goal directive; see [parse_goal]. *)

(** Parse a [:- <pred>(<args>).] goal directive (the text after the [:-] neck,
    which the caller has already split off).

    Reads a single predicate application [pred(int,...)] — the same
    ground-fact shape as [parse_fact] but without the [FACT] keyword — and
    records the predicate name AND its integer arguments. W6-030 parses the
    directive so a bare [:- pred(args).] line is accepted rather than rejected
    as an unknown keyword; W6-031 makes the goal DRIVE a residual path when
    the predicate is [threshold] (see [resolve_goal_threshold]). For any other
    predicate the goal is still parsed (name + args kept) but does not on its
    own select a residual path — a future slice may map a ground goal to the
    EXPLAIN host-query path. *)
let parse_goal ~line ~raw (after : string) : (stmt, parse_error) result =
  let s = String.trim after in
  match String.index_opt s '(' with
  | None ->
    err ~line ~raw "goal ':-': expected '(' (form: :- pred(args).)"
  | Some lp ->
    let pred = String.trim (String.sub s 0 lp) in
    if pred = "" then err ~line ~raw "goal ':-': missing predicate name before '('"
    else if not (is_valid_ident pred) then
      err ~line ~raw (Printf.sprintf "goal ':-': invalid predicate name %S" pred)
    else
      let n = String.length s in
      if n < lp + 1 || s.[n - 1] <> ')' then
        err ~line ~raw "goal ':-': expected ')' closing the argument list"
      else
        let args_str = String.sub s (lp + 1) (n - lp - 2) in
        if String.trim args_str = "" then Ok (Goal { pred; args = []; line })
        else
          (* Validate integer args for parity with [parse_fact]; the args are
             kept (a [threshold(N)] goal needs its threshold value). *)
          match
            parse_int_args ~line ~raw ~pred []
              (String.split_on_char ',' args_str)
          with
          | Error e -> Error e
          | Ok args -> Ok (Goal { pred; args; line })

(* DEF-K-02 (defect packet 2026-09-27): line-surface string arguments used to
   be unquoted verbatim, so a redeemer message written with an escaped inner
   quote baked the 3-byte sequence [a \ "], while the typed-grammar lexer
   (Syntax.lex) unescapes the same source to the 2-byte message [a"]. The
   typed lexer's exact escape set is processed here: backslash-quote,
   backslash-backslash, backslash-n, backslash-r, backslash-t. Any other
   backslash sequence is kept verbatim — the line surface never validated
   escapes, and rejecting them here would be a new refusal class on this
   compatibility surface. *)
let unescape_line_string raw =
  let n = String.length raw in
  let buf = Buffer.create n in
  let rec loop i =
    if i >= n then ()
    else if raw.[i] = '\\' && i + 1 < n then (
      match raw.[i + 1] with
      | '"' ->
          Buffer.add_char buf '"';
          loop (i + 2)
      | '\\' ->
          Buffer.add_char buf '\\';
          loop (i + 2)
      | 'n' ->
          Buffer.add_char buf '\n';
          loop (i + 2)
      | 'r' ->
          Buffer.add_char buf '\r';
          loop (i + 2)
      | 't' ->
          Buffer.add_char buf '\t';
          loop (i + 2)
      | _ ->
          Buffer.add_char buf raw.[i];
          loop (i + 1))
    else (
      Buffer.add_char buf raw.[i];
      loop (i + 1))
  in
  loop 0;
  Buffer.contents buf

(** Parse one non-blank, non-comment line into a statement.

    [raw] is the original line text (for error messages); [trimmed] is its
    whitespace-trimmed form, guaranteed nonempty and not a comment. *)
let parse_statement ~line ~raw (trimmed : string) : (stmt, parse_error) result =
  let n = String.length trimmed in
  (* Statement must end with '.'; reject unterminated statements loudly so a
     missing period does not silently skip a fact. *)
  if trimmed.[n - 1] <> '.' then
    err ~line ~raw "statement must end with '.'"
  else
    let body = String.sub trimmed 0 (n - 1) in
    (* Keyword = leading run up to whitespace or '('. *)
    let kw_end = ref 0 in
    while !kw_end < String.length body
          && body.[!kw_end] <> ' '
          && body.[!kw_end] <> '\t'
          && body.[!kw_end] <> '(' do
      incr kw_end
    done;
    let kw = String.sub body 0 !kw_end in
    let after = String.sub body !kw_end (String.length body - !kw_end) in
    (* Policy predicates are recognised BEFORE the bare-Horn fallback: without
       this `tx_signed_by(ben).` is read as a bare fact and fails with
       "expected integer argument, found \"ben\"", which is why no CardaLog
       port could reach the canonical route. *)
    let policy_args () =
      let a = String.trim after in
      let n = String.length a in
      if n >= 2 && a.[0] = '(' && a.[n - 1] = ')' then
        (* Split on commas OUTSIDE quotes. A naive split breaks
           `tx_redeemer_message("Hello, World!")` into two arguments at the
           comma inside the message, which is exactly the FC02 port.
           DEF-K-02 (defect packet 2026-09-27): the quote state used to toggle
           on EVERY '"', including an escaped one, so `("a\"")` ended the
           string mid-literal. A backslash inside a quoted argument now
           escapes the next character; outside quotes the backslash keeps its
           historical junk-token behavior. *)
        let inner = String.sub a 1 (n - 2) in
        let parts = ref [] and buf = Buffer.create 32 and quoted = ref false in
        let escaped = ref false in
        String.iter
          (fun c ->
            if !escaped then (Buffer.add_char buf c; escaped := false)
            else if c = '\\' && !quoted then (
              Buffer.add_char buf c;
              escaped := true)
            else if c = '"' then (quoted := not !quoted; Buffer.add_char buf c)
            else if c = ',' && not !quoted then (
              parts := Buffer.contents buf :: !parts;
              Buffer.clear buf)
            else Buffer.add_char buf c)
          inner;
        parts := Buffer.contents buf :: !parts;
        Some (List.rev_map String.trim !parts)
      else None
    in
    let unquote a =
      let n = String.length a in
      if n >= 2 && a.[0] = '"' && a.[n - 1] = '"' then
        unescape_line_string (String.sub a 1 (n - 2))
      else a
    in
    let cardano predicate = Ok (Cardano { predicate; line }) in
    match kw with
    | "always_accept" | "accept" when String.trim after = "" ->
        cardano Clog_always_accept
    | "mints_exactly_one" when String.trim after = "" -> cardano Clog_mints_one
    | "tx_signed_by" -> (
        match policy_args () with
        | Some [ name ] when name <> "" -> cardano (Clog_signed_by (unquote name))
        | _ -> err ~line ~raw "tx_signed_by expects one signer name")
    | "tx_lower_bound" -> (
        match policy_args () with
        | Some [ n ] when int_of_string_opt n <> None -> (
            (* DEF-K-03 (defect packet 2026-09-27): a negative deadline slot
               is trivially true on-chain. The codebase already refuses
               negative indices at parse time elsewhere (authority_spent
               below, COLUMN above); mirror that here instead of baking
               (con integer -N) into the UPLC. *)
            match int_of_string_opt n with
            | Some slot when slot >= 0 -> cardano (Clog_lower_bound slot)
            | Some _ ->
                err ~line ~raw "tx_lower_bound: slot must be non-negative"
            | None ->
                err ~line ~raw "tx_lower_bound expects an integer slot")
        | _ ->
            (* `tx_lower_bound(datum_deadline)` is the FC01 datum-projected
               form; the canonical route does not build it yet, so leave it to
               the scanner rather than half-accepting it. *)
            err ~line ~raw "tx_lower_bound expects an integer slot")
    | "tx_paid_to" -> (
        match policy_args () with
        | Some [ addr; n ] when addr <> "" && int_of_string_opt n <> None -> (
            (* DEF-K-03: a negative lovelace amount is trivially true
               on-chain; refuse at parse time like tx_lower_bound. *)
            match int_of_string_opt n with
            | Some amount when amount >= 0 ->
                cardano (Clog_paid_to (unquote addr, amount))
            | Some _ ->
                err ~line ~raw "tx_paid_to: lovelace amount must be non-negative"
            | None -> err ~line ~raw "tx_paid_to expects (address, lovelace)")
        | _ -> err ~line ~raw "tx_paid_to expects (address, lovelace)")
    | "tx_signer_count" -> (
        match policy_args () with
        | Some (n :: names)
          when int_of_string_opt n <> None && names <> [] ->
            (* Strip quotes only here. Raw structural allow-list and 56-hex
               normalization run in [compile_cardano_policy] so junk tokens
               still fall through to the residual scanner's located refusals
               (operator / extra parenthesis), matching the pre-exact-binding
               route. *)
            cardano (Clog_signer_count (int_of_string n, List.map unquote names))
        | _ -> err ~line ~raw "tx_signer_count expects (N, name, ...)")
    | "tx_redeemer_message" -> (
        match policy_args () with
        | Some [ m ] -> cardano (Clog_redeemer_message (unquote m))
        | _ -> err ~line ~raw "tx_redeemer_message expects one message")
    | "tx_redeemer_sha256" -> (
        match policy_args () with
        | Some [ h ] -> cardano (Clog_redeemer_sha256 (unquote h))
        | _ -> err ~line ~raw "tx_redeemer_sha256 expects one hex digest")
    | "authority_spent" -> (
        match policy_args () with
        | Some [ tx; i ] when tx <> "" && int_of_string_opt i <> None -> (
            let index = int_of_string i in
            if index < 0 then
              (* The residual scanner rejects a negative output index
                 ("expects (<tx-id>, <non-negative index>)"); the canonical
                 parser used to ACCEPT it and bake (con integer -1) into
                 the UPLC — the two views disagreed. Refuse here too, at
                 the authority line. *)
              err ~line ~raw
                "authority_spent: output index must be non-negative"
            else
              match
                Cabol_backend.Residual_line_dsl.normalize_source_txid ~line
                  (unquote tx)
              with
              | Ok tx_norm -> cardano (Clog_authority (tx_norm, index))
              | Error (msg, err_line) -> err ~line:err_line ~raw msg)
        | _ -> err ~line ~raw "authority_spent expects (tx-id, index)")
    | _ when String.trim body = ":- residual_sc" ->
        cardano Clog_residual_sc_goal
    | "FACT" -> parse_fact ~line ~raw after
    | "THRESHOLD" -> parse_threshold ~line ~raw after
    | "PREDICATE" -> parse_predicate ~line ~raw after
    | "COLUMN" -> parse_column ~line ~raw after
    | "FORBID" -> parse_forbid ~line ~raw after
    | "MODE" -> parse_mode ~line ~raw after
    | "RULE" -> parse_rule ~line ~raw after
    | "EXPLAIN" -> parse_explain ~line ~raw after
    | "PARAM" -> parse_param ~line ~raw after
    | _ -> (
      (* W6-030 — bare Horn dual-parse. When the leading token is NOT a known
         directive keyword, the line is re-read as bare Horn syntax (Prolog /
         Datalog sugar). Three sub-shapes are dispatched:

           - a leading [:-] (the whole body starts with [:-]) is a goal
             directive [:- pred(args).] → [parse_goal];
           - a body containing a [:-] neck is a bare RULE [head :- body] →
             [parse_rule] (which already parses the post-[RULE] text, so the
             whole bare body — minus nothing — is handed to it);
           - otherwise it is a bare FACT [pred(int,...)] → [parse_fact].

         Both bare forms lower to the SAME [Fact]/[Rule] variants as the
         keyword forms, so [resolve]/[compile] are unchanged. A bare line
         that fits neither shape is a located parse error. *)
      let starts_with_goal_neck =
        String.length body >= 2 && body.[0] = ':' && body.[1] = '-'
      in
      let has_rule_neck = String.index_opt body ':' <> None in
      if starts_with_goal_neck then
        (* [:- pred(args).] — goal directive. Hand [parse_goal] the text
           after the leading [:-] neck. *)
        let after_neck =
          String.trim (String.sub body 2 (String.length body - 2))
        in
        parse_goal ~line ~raw after_neck
      else if has_rule_neck then
        (* bare [head(V) :- body(V).] — same parser as [RULE head :- body],
           reusing [parse_rule] on the whole bare body. [parse_rule] handles
           the [:-] neck split and both unary-pred applications. *)
        parse_rule ~line ~raw body
      else
        (* bare [pred(int,...).] — same parser as [FACT pred(args)], reusing
           [parse_fact] on the whole bare body. [parse_fact] parses
           [pred(args)] after the keyword; the bare body is exactly that. *)
        parse_fact ~line ~raw body)

(** {1 Parse} *)

(** Is a trimmed line a comment? ([%] or [#] prefix). *)
let is_comment s =
  String.length s > 0 && (s.[0] = '%' || s.[0] = '#')

(** The 1-based line of the first typed Datalog declaration in [src]. *)
let typed_declaration_line (src : string) : int option =
  let contains_sub ~needle hay =
    let n = String.length needle and m = String.length hay in
    let rec go i =
      i + n <= m && (String.sub hay i n = needle || go (i + 1))
    in
    n = 0 || go 0
  in
  let looks_typed t =
    Syntax.looks_like_typed_declaration t && contains_sub ~needle:" is " t
  in
  let rec go n = function
    | [] -> None
    | raw :: rest ->
        let t = String.lowercase_ascii (String.trim raw) in
        if looks_typed t then Some n else go (n + 1) rest
  in
  go 1 (String.split_on_char '\n' src)

(** The trimmed source text of 1-based [line] (for the [raw] field of a
    routed diagnostic). *)
let source_line (src : string) (line : int) : string =
  match List.nth_opt (String.split_on_char '\n' src) (line - 1) with
  | Some raw -> String.trim raw
  | None -> "<program>"

(** Parse a surface program from source text.

    Blank lines and [%]/[#] comments are skipped. The first malformed line
    aborts with a located [parse_error]; later lines are not read. *)
let parse (src : string) : (program, parse_error) result =
  if typed_declaration_line src <> None then
    match Syntax.parse src with
    | Ok _ ->
        let line = Option.value (typed_declaration_line src) ~default:1 in
        Ok [ Typed_family_port { line } ]
    | Error e ->
        Error
          {
            line = e.Syntax.span.Syntax.start_pos.Syntax.line;
            msg = e.Syntax.message;
            raw = source_line src e.Syntax.span.Syntax.start_pos.Syntax.line;
          }
  else
  (* Split on '\n'; a trailing '\r' (CRLF) is trimmed per line. *)
  let lines = String.split_on_char '\n' src in
  let rec loop acc line_no = function
    | [] -> Ok (List.rev acc)
    | raw :: rest ->
      let trimmed = String.trim raw in
      if trimmed = "" || is_comment trimmed then loop acc (line_no + 1) rest
      else
        match parse_statement ~line:line_no ~raw trimmed with
        | Error e -> Error e
        | Ok s -> loop (s :: acc) (line_no + 1) rest
  in
  loop [] 1 lines

(** {1 Grammar-routing diagnostics}

    [compile] routes a source through up to four grammars by fall-through:
    the canonical Cardano policy legs (a subset of the line grammar), the
    residual-SC line scanner, the full line grammar, and — only on the
    flagship/native CLI routes — the typed Datalog grammar
    ([Syntax.parse]). A source written in one grammar used to die in
    another with that grammar's complaint (a typed Datalog source failed in
    the line grammar with "expected ':-' neck"), which points the user at
    the wrong language. When the line grammar rejects a source, these
    helpers consult the typed Datalog grammar and report the error from the
    grammar the source actually belongs to: a typed shape (a [pred … is …]
    declaration or a [?- …] query — lines the line grammar cannot parse)
    is the deciding indicator. *)

(** The 1-based line of the first typed Datalog query ([?- goals.]) — the
    other line shape the line grammar cannot parse, so it is a typed-shape
    indicator like a [pred] declaration. *)
let typed_query_line (src : string) : int option =
  let rec go n = function
    | [] -> None
    | raw :: rest ->
        let t = String.lowercase_ascii (String.trim raw) in
        if String.length t >= 2 && String.sub t 0 2 = "?-" then Some n
        else go (n + 1) rest
  in
  go 1 (String.split_on_char '\n' src)

(** The single message naming the boundary a fully typed program hits: the
    general compile route lowers the line-oriented surface grammar only;
    typed Datalog compiles through family ports / bounded-auth on the
    default [cardalog compile FILE] path. [--flagship] is not a second
    lowerer. *)
let typed_no_route_message : string =
  "typed Datalog program: no general typed Datalog compile route exists. \
   This route compiles the line-oriented surface grammar (FACT / THRESHOLD \
   / PREDICATE / COLUMN / FORBID / RULE / tx_* policy legs). Typed programs \
   compile through the default route (cardalog compile FILE) when they match \
   a family port or bounded-auth. [--flagship fc01|fc03|fc05] is an optional \
   overlay and is not a second lowerer"

(** Improve a line-grammar parse error by consulting the typed Datalog
    grammar ([Syntax.parse]):

      - the typed grammar ACCEPTS the source → the source is a valid typed
        program with no general route; report that boundary, located at the
        first typed declaration;
      - the typed grammar also fails → prefer the typed error only when the
        source CARRIES a typed shape (a [pred … is …] declaration or a
        [?- …] query — lines the line grammar cannot parse); the line
        grammar's complaint is kept in the message so nothing is hidden;
      - otherwise keep the line-grammar error unchanged. Typed-vs-line
        "furthest error line" comparison alone is NOT a signal: a typed
        parse of a non-typed source routinely fails one line further on
        text that is simply not a typed token (e.g. a canonical
        [mints_exactly_one.] leg after a real line-grammar error), which
        would mis-attribute the diagnostic to the wrong grammar. *)
let diagnose_parse_error (src : string) (line_error : parse_error) :
    parse_error =
  match Syntax.parse ~filename:"<cardalog>" src with
  | Ok _ -> (
      match (typed_declaration_line src, typed_query_line src) with
      | None, None ->
          (* Bare facts are valid in both grammars. Successful parsing alone
             must not transfer their semantic diagnostics to the typed route. *)
          line_error
      | declaration_line, query_line ->
          let line =
            match declaration_line with
            | Some line -> line
            | None -> Option.value query_line ~default:1
          in
          { line; msg = typed_no_route_message; raw = source_line src line })
  | Error typed_error ->
      let typed_line = typed_error.Syntax.span.Syntax.start_pos.Syntax.line in
      let prefer_typed =
        typed_declaration_line src <> None || typed_query_line src <> None
      in
      if prefer_typed then
        {
          line = typed_line;
          msg =
            Printf.sprintf
              "typed Datalog source — %s (the line-oriented surface grammar \
               also rejected this source: %s)"
              typed_error.Syntax.message line_error.msg;
          raw = source_line src typed_line;
        }
      else line_error

(** {1 Resolve} *)

(** A resolved residual-sum-threshold policy ready for the on-chain fold.

    [threshold_param] is the R4-P1 (CLG-28) deployment-parameter form: when
    [Some name], the program declared [PARAM name/1.] and the comparison
    bound is that deployment parameter (a LEADING CPS binder valued by the
    sidecar; SUB-PARAM-1). [threshold] is then unused (0); when [None] the
    policy is the classic fixed-[THRESHOLD] form and [threshold] is the
    bound. Exactly one of the two forms resolves per program (a program
    carrying both is a conflict; carrying neither is a resolve error). *)
type policy = {
  pred : string;
  col : int;
  threshold : int;
  threshold_param : string option;
  base : Relcore.fact_base;
}

(** Deterministic one-line pretty form of a resolved policy. *)
let policy_to_string (p : policy) : string =
  let n =
    List.length (Relcore.pred_atoms p.base p.pred)
  in
  match p.threshold_param with
  | Some name ->
    Printf.sprintf "surface policy: pred=%s col=%d threshold=param(%s) facts=%d"
      p.pred p.col name n
  | None ->
    Printf.sprintf "surface policy: pred=%s col=%d threshold=%d facts=%d" p.pred
      p.col p.threshold n

(** Last occurrence of a directive statement, if any. *)
let last_directive (prog : program) (pick : stmt -> 'a option) : 'a option =
  let acc = List.filter_map pick prog in
  match List.rev acc with x :: _ -> Some x | [] -> None

let goal_threshold_pred = "threshold"

(** Reject duplicate singleton declarations, unsupported or duplicate goals,
    and conflicting route selectors before lowering. This is deliberately
    shared by every public/staged resolver. *)
let validate_program (prog : program) : (unit, parse_error) result =
  if List.exists (function Typed_family_port _ -> true | _ -> false) prog then Ok ()
  else
  let prog_err line msg = Error { line; msg; raw = "<program>" } in
  let validate_rule ~line ~head ~body_pred ~head_var ~body_var =
    let rule : Relcore.rule =
      {
        name = "surface-rule-" ^ head;
        head;
        head_args = [ Relcore.PVar head_var ];
        body = [ Relcore.pos body_pred [ Relcore.PVar body_var ] ];
        det = Relcore.Nondet;
      }
    in
    match Relcore.check_mode rule with
    | Ok () -> Ok ()
    | Error msg -> prog_err line msg
  in
  let check_singleton label pick =
    match List.filter_map pick prog with
    | [] | [ _ ] -> Ok ()
    | first :: second :: _ ->
        prog_err second
          (Printf.sprintf
             "duplicate %s directive (first declaration is on line %d)"
             label first)
  in
  let line_for kind =
    List.filter_map
      (function
        | Forbid { line; _ } when String.equal kind "FORBID" -> Some line
        | Rule { line; _ } when String.equal kind "RULE" -> Some line
        | Predicate { line; _ } when String.equal kind "PREDICATE" -> Some line
        | Threshold { line; _ } when String.equal kind "THRESHOLD" -> Some line
        | Mode { line; _ } when String.equal kind "MODE" -> Some line
        | Param { line; _ } when String.equal kind "PARAM" -> Some line
        | Goal { pred; args = [ _ ]; line }
          when String.equal kind "goal threshold"
               && String.equal pred goal_threshold_pred -> Some line
        | _ -> None)
      prog
  in
  let first_line = function
    | line :: _ -> Some line
    | [] -> None
  in
  let conflict_error left_kind left_line right_kind right_line =
    let first_kind, first_line, later_kind, later_line =
      if left_line < right_line then
        left_kind, left_line, right_kind, right_line
      else right_kind, right_line, left_kind, left_line
    in
    { line = later_line;
      msg =
        Printf.sprintf
          "%s conflicts with %s (first declaration is on line %d)" later_kind
          first_kind first_line;
      raw = "<program>" }
  in
  (* Each pair is a mutually exclusive route/selection combination. The
     declarations are compared by source line, so swapping their order
     changes only which later declaration is located, never the meaning of
     the validation. [MODE] applies to the plain W8 sum-threshold path only;
     paired with another route selector it would be silently ignored, so it
     is a conflict like the rest. [PARAM] (R4-P1, CLG-28) IS the comparison
     bound of the plain residual sum-threshold route, so it conflicts with
     [THRESHOLD] (two bounds) and with every other route selector
     ([FORBID]/[RULE]/goal/[MODE] — the host-fold decides host-side, where a
     deployment parameter would be silently ignored). *)
  let route_conflicts =
    [
      ("FORBID", "RULE");
      ("FORBID", "goal threshold");
      ("RULE", "goal threshold");
      ("THRESHOLD", "goal threshold");
      ("PREDICATE", "RULE");
      ("MODE", "FORBID");
      ("MODE", "RULE");
      ("MODE", "goal threshold");
      ("PARAM", "THRESHOLD");
      ("PARAM", "FORBID");
      ("PARAM", "RULE");
      ("PARAM", "goal threshold");
      ("PARAM", "MODE");
    ]
  in
  let conflict_candidates =
    List.filter_map
      (fun (left_kind, right_kind) ->
        match (first_line (line_for left_kind), first_line (line_for right_kind)) with
        | Some left_line, Some right_line ->
            Some (conflict_error left_kind left_line right_kind right_line)
        | _ -> None)
      route_conflicts
  in
  let earliest_error = function
    | [] -> None
    | first :: rest ->
        Some
          (List.fold_left
             (fun chosen candidate ->
               if candidate.line < chosen.line then candidate else chosen)
             first rest)
  in
  let rec check_goals first_goal_line = function
    | [] -> Ok ()
    | Goal { pred; args; line } :: rest ->
        (match first_goal_line with
         | _ when not (String.equal pred goal_threshold_pred) ->
             prog_err line
               (Printf.sprintf "unsupported goal %s; only :- threshold(N). is \
                                supported" pred)
         | _ when List.length args <> 1 ->
             prog_err line
               "unsupported threshold goal arity; expected exactly one argument"
         | Some first ->
             prog_err line
               (Printf.sprintf
                  "duplicate threshold goal (first declaration is on line %d)"
                  first)
         | None -> check_goals (Some line) rest)
    | _ :: rest -> check_goals first_goal_line rest
  in
  let singleton_checks =
    [
      ( "THRESHOLD",
        (function Threshold { line; _ } -> Some line | _ -> None) );
      ( "PREDICATE",
        (function Predicate { line; _ } -> Some line | _ -> None) );
      ( "COLUMN", (function Column { line; _ } -> Some line | _ -> None) );
      ( "FORBID", (function Forbid { line; _ } -> Some line | _ -> None) );
      ( "RULE", (function Rule { line; _ } -> Some line | _ -> None) );
      ( "MODE", (function Mode { line; _ } -> Some line | _ -> None) );
      ( "EXPLAIN", (function Explain { line; _ } -> Some line | _ -> None) );
    ]
  in
  let rec check_singletons = function
    | [] -> Ok ()
    | (label, pick) :: rest ->
        (match check_singleton label pick with
         | Error _ as error -> error
         | Ok () -> check_singletons rest)
  in
  match check_singletons singleton_checks with
  | Error _ as error -> error
  | Ok () ->
      (* R4-P1 (CLG-28): the residual sum-threshold route consumes exactly
         ONE declared deployment parameter (the comparison bound). A second
         PARAM declaration has no slot to bind and is a located refusal, not
         a silently ignored second binder. *)
      (match
         List.filter_map
           (function Param { name; line } -> Some (name, line) | _ -> None)
           prog
       with
       | first :: second :: _ ->
           prog_err (snd second)
             (Printf.sprintf
                "the residual sum-threshold route consumes exactly one \
                 declared parameter (found %S on line %d after %S on line %d)"
                (fst second) (snd second) (fst first) (snd first))
       | _ ->
      (match earliest_error conflict_candidates with
       | Some error -> Error error
       | None ->
           match
             List.find_map
               (function
                 | Rule { head; body_pred; head_var; body_var; line } ->
                     Some
                       (validate_rule ~line ~head ~body_pred ~head_var ~body_var)
                 | _ -> None)
               prog
           with
           | Some (Error _ as error) -> error
           | Some (Ok ()) | None -> check_goals None prog))

(** Build a fact base from every [FACT] statement (SET semantics via
    [Relcore.assert_fact], so duplicate tuples collapse). Shared by
    [resolve] and [resolve_naf]. *)
let build_base (prog : program) : Relcore.fact_base =
  List.fold_left
    (fun b stmt ->
      match stmt with
      | Fact { pred; args; _ } ->
        Relcore.assert_fact b
          { Relcore.pred; args = List.map (fun n -> Relcore.TInt n) args }
      | _ -> b)
    Relcore.empty_base prog

(** Resolve a parsed program into a residual-sum-threshold policy.

    Requires a bound — a [THRESHOLD] statement or, since R4-P1 (CLG-28), a
    [PARAM name/1.] deployment-parameter declaration — plus a predicate (a
    [PREDICATE] directive or at least one [FACT]); [COLUMN] defaults to 0.
    The fact base is built from every [FACT] statement (SET semantics via
    [Relcore.assert_fact], so duplicate tuples collapse). *)
let resolve_unchecked (prog : program) : (policy, parse_error) result =
  let prog_err line msg = Error { line; msg; raw = "<program>" } in
  let threshold =
    last_directive prog (function Threshold { value; _ } -> Some value | _ -> None)
  in
  let param =
    last_directive prog (function Param { name; _ } -> Some name | _ -> None)
  in
  let pred_opt =
    match
      last_directive prog (function Predicate { name; _ } -> Some name | _ -> None)
    with
    | Some _ as some -> some
    | None -> List.find_map (function Fact { pred; _ } -> Some pred | _ -> None) prog
  in
  let bound =
    match (threshold, param) with
    (* [validate_program] refuses both-bounds programs; the pair match keeps
       the unchecked resolver honest if a caller skips validation. *)
    | Some _, Some _ -> Error "both THRESHOLD and PARAM declared (exactly one bound)"
    | None, None -> Error "no THRESHOLD statement in program"
    | Some t, None -> Ok (`Fixed t)
    | None, Some p -> Ok (`Param p)
  in
  match (bound, pred_opt) with
  | Error msg, _ -> prog_err 0 msg
  | _, None -> prog_err 0 "no predicate (add a FACT or PREDICATE statement)"
  | Ok bound, Some pred ->
    let base = build_base prog in
    let col =
      match
        last_directive prog (function Column { index; _ } -> Some index | _ -> None)
      with
      | Some c -> c
      | None -> 0
    in
    (match bound with
     | `Fixed threshold -> Ok { pred; col; threshold; threshold_param = None; base }
     | `Param name ->
       Ok { pred; col; threshold = 0; threshold_param = Some name; base })

let resolve (prog : program) : (policy, parse_error) result =
  match validate_program prog with
  | Error e -> Error e
  | Ok () -> resolve_unchecked prog

(** {1 Compile to residual UPLC} *)

(** Compile a resolved policy to residual UPLC.

    Fixed-[THRESHOLD] policies go through
    [Relcore.compile_residual_sum_threshold]: the accept/reject outcome is
    decided ON-CHAIN by a [List Data] fold + [PLte threshold sum]; the host
    only projected the amount column during [resolve]. Longer amount lists
    (N > [Relcore.max_residual_sum_n], 8) raise [Invalid_argument] (from the
    residual builder) rather than silently truncating — consistent with the
    W6 bound.

    [PARAM]-bound policies (R4-P1, CLG-28) go through
    [Relcore.compile_residual_param_threshold]: the bound is a LEADING CPS
    binder and [script_params] — the sidecar-bound values this compile call
    carries (SUB-PARAM-1) — must declare exactly that parameter.

    SUB-PARAM-1 invariant (enforced HERE, so no call path can dodge it): a
    param-bearing program NEVER compiles without a config declaration. A
    caller that supplies no [script_params] entry for the parameter gets the
    declared-unvalued AUDIT compile — the full curried form
    ([λparam. λctx. …]) plus [Compile]'s [BE-PARAM-AUDIT] not-deployable
    warning — never a plain, deployable, declaration-free artifact. A
    caller-supplied entry for a DIFFERENT name reaches [Compile]'s
    binder-order law and is refused [BE-PARAM-BINDER]. *)
let compile_policy_with ?requested_optimization ?(name = "CardaLog-surface-residual") ?config
    ?(script_params : Backend_config.script_param list = []) (p : policy) :
    Compile.compile_outcome =
  match p.threshold_param with
  | None ->
    Relcore.compile_residual_sum_threshold_with ?requested_optimization ?config ~name p.base ~pred:p.pred
      ~col:p.col ~threshold:p.threshold ()
  | Some param_name ->
    let script_params =
      match script_params with
      | [] ->
        (* The caller supplied no values: the declared-unvalued AUDIT
           declaration. The artifact is the curried form, flagged
           not-deployable by [BE-PARAM-AUDIT]. *)
        [ { Backend_config.sp_name = param_name; sp_data = None } ]
      | caller_supplied ->
        (* The caller bound SOMETHING. Pass the caller's declarations
           through untouched: if none of them names this program's
           parameter, [Compile]'s binder-order law refuses with
           [BE-PARAM-BINDER] — a caller-supplied binding is never silently
           dropped or replaced. *)
        caller_supplied
    in
    let config =
      match config with
      | Some config ->
        { config with Backend_config.script_params }
      | None ->
        { (Relcore.cardalog_residual_config ()) with Backend_config.script_params }
    in
    (* Ruling of 2026-10-13: the bound is read through unIData, so a
       value bound to the parameter that is not integer Data is
       BE-PARAM-TYPE, no artifact. This seam receives already-bound
       values, not the sidecar text, so the diagnostic has no sidecar
       location. *)
    let bound_here =
      List.filter
        (fun (sp : Backend_config.script_param) ->
          String.equal sp.Backend_config.sp_name param_name)
        config.Backend_config.script_params
    in
    let expect =
      List.map
        (fun name ->
          { Apply_params.pe_name = name;
            pe_shape = Apply_params.Integer_data;
            pe_label =
              "must be an integer (CardaLog reads every parameter as an \
               integer)" })
        [ param_name ]
    in
    match Apply_params.check_types ~expect bound_here with
    | [] ->
      Relcore.compile_residual_param_threshold_with ?requested_optimization ~config ~name p.base
        ~pred:p.pred ~col:p.col ~param_name ()
    | diagnostics -> { Compile.artifacts = None; diagnostics }

(** S1 teaching host-fold: sum facts on host, emit residual_mode Host_fold.
    (A [PARAM]-bound policy never reaches here — [PARAM] conflicts with
    [MODE] in [validate_program]; the guard keeps the invariant loud if a
    caller resolves without validation.) *)
let compile_policy ?name ?config ?script_params __p1 =
  compile_policy_with ?name ?config ?script_params __p1

let compile_policy_host_fold_with ?requested_optimization ?(name = "CardaLog-surface-host-fold") (p : policy)
    : Compile.compile_outcome =
  if p.threshold_param <> None then
    invalid_arg
      "cardalog surface: a declared deployment parameter cannot ride the \
       host-fold route (the host decides host-side; PARAM needs the residual \
       route)";
  let atoms = Relcore.pred_atoms p.base p.pred in
  let amounts =
    List.filter_map
      (fun (a : Relcore.atom) ->
        match List.nth_opt a.Relcore.args p.col with
        | Some (Relcore.TInt n) -> Some n
        | _ -> None)
      atoms
  in
  let sum = List.fold_left ( + ) 0 amounts in
  let holds = sum >= p.threshold in
  let reject =
    Printf.sprintf "host-fold: sum %d < threshold %d" sum p.threshold
  in
  Relcore.compile_decision_with ?requested_optimization ~name ~holds ~reject_message:reject ()

(** {1 W9 — residual NAF stand-in surface}

    A [FORBID <pred>] directive selects the residual NAF stand-in path
    ([Relcore.compile_residual_naf_stand_in]) instead of the W6 plain
    sum-threshold. The allow predicate + column come from the same
    [PREDICATE]/[COLUMN]/first-[FACT] defaults as [resolve]; the forbid
    predicate comes from [FORBID]; the forbid column defaults to 0.

    The accept/reject outcome is decided ON-CHAIN by the CONJUNCTION of an
    allow-sum fold ([PLte threshold sum]) and a forbid-bag [PNullList]
    null check. The host only projects the two columns; it computes no
    boolean and supplies no membership verdict. *)

(** A resolved residual-NAF-stand-in policy ready for the on-chain fold +
    null check. *)
let compile_policy_host_fold ?name __p1 =
  compile_policy_host_fold_with ?name __p1

type policy_naf = {
  naf_pred : string;
  naf_col : int;
  naf_threshold : int;
  naf_forbid : string;
  naf_forbid_col : int;
  naf_base : Relcore.fact_base;
}

(** Deterministic one-line pretty form of a resolved NAF policy. *)
let policy_naf_to_string (p : policy_naf) : string =
  let n_allow = List.length (Relcore.pred_atoms p.naf_base p.naf_pred) in
  let n_forbid = List.length (Relcore.pred_atoms p.naf_base p.naf_forbid) in
  Printf.sprintf "surface NAF policy: allow=%s/%d threshold=%d forbid=%s/%d \
                  allow_facts=%d forbid_facts=%d"
    p.naf_pred p.naf_col p.naf_threshold p.naf_forbid p.naf_forbid_col n_allow
    n_forbid

(** Resolve a parsed program with a [FORBID] directive into a residual-NAF
    policy.

    Requires a [THRESHOLD], an allow predicate (a [PREDICATE] directive or
    at least one [FACT]), and a [FORBID] predicate. [COLUMN] defaults the
    allow column to 0; the forbid column is always 0 (the stand-in projects
    a single integer column from the forbid relation). *)
let resolve_naf_unchecked (prog : program) : (policy_naf, parse_error) result =
  let prog_err line msg = Error { line; msg; raw = "<program>" } in
  let threshold =
    last_directive prog (function Threshold { value; _ } -> Some value | _ -> None)
  in
  let pred_opt =
    match
      last_directive prog (function Predicate { name; _ } -> Some name | _ -> None)
    with
    | Some _ as some -> some
    | None -> List.find_map (function Fact { pred; _ } -> Some pred | _ -> None) prog
  in
  let forbid_opt =
    last_directive prog (function Forbid { name; _ } -> Some name | _ -> None)
  in
  match (threshold, pred_opt, forbid_opt) with
  | None, _, _ -> prog_err 0 "no THRESHOLD statement in program"
  | _, None, _ -> prog_err 0 "no allow predicate (add a FACT or PREDICATE statement)"
  | _, _, None -> prog_err 0 "no FORBID predicate (add a FORBID statement)"
  | Some threshold, Some pred, Some forbid ->
    let base = build_base prog in
    let col =
      match
        last_directive prog (function Column { index; _ } -> Some index | _ -> None)
      with
      | Some c -> c
      | None -> 0
    in
    Ok
      {
        naf_pred = pred;
        naf_col = col;
        naf_threshold = threshold;
        naf_forbid = forbid;
        naf_forbid_col = 0;
        naf_base = base;
      }

let resolve_naf (prog : program) : (policy_naf, parse_error) result =
  match validate_program prog with
  | Error e -> Error e
  | Ok () -> resolve_naf_unchecked prog

(** Compile a resolved NAF policy to residual UPLC via
    [Relcore.compile_residual_naf_stand_in].

    The accept/reject outcome is decided ON-CHAIN by the conjunction of an
    allow-sum fold ([PLte threshold sum]) and a forbid-bag [PNullList] null
    check. The host only projected the two columns; it computes no boolean.
    Longer lists (N > [Relcore.max_residual_sum_n], 8) raise
    [Invalid_argument] (from the residual builder) rather than silently
    truncating — consistent with the W6/W9 bound. *)
let compile_naf_with ?requested_optimization ?(name = "CardaLog-surface-naf") ?config
    (p : policy_naf) : Compile.compile_outcome =
  Relcore.compile_residual_naf_stand_in_with ?requested_optimization ?config ~name p.naf_base
    ~allow_pred:p.naf_pred ~allow_col:p.naf_col ~threshold:p.naf_threshold
    ~forbid_pred:p.naf_forbid ~forbid_col:p.naf_forbid_col ()

(** {1 W10 — minimal RULE surface → finite host resolve → residual}

    A [RULE head(V) :- body_pred(V).] directive is resolved HOST-SIDE by the
    finite RelCore join engine: [Relcore.saturate] derives the head atoms
    ([Relcore.derive_rule], a nested-loop join over a finite extensional
    relation), then the DERIVED head predicate's amount column feeds the SAME
    W6 residual sum-threshold fold ([compile_residual_sum_threshold]).

    This is "host resolve finite → residual": the host does the (terminating,
    finite) relational derivation, and the accept/reject OUTCOME is still
    decided on-chain by the fold + [PLte]. The rule is a SINGLE positive
    enumerating goal — trivially stratified, no negation, no recursion, no
    multi-stratum scheduler (see [AUDIT-PREVIEW] §3.5/§5). *)

(** A parsed W10 surface rule ([head] derived from a single [body_pred] goal
    over one shared variable). [body_var] may differ from [head_var]; when it
    does, the head variable is not bound by the body and [Relcore.check_mode]
    (CLOG-E1004) rejects the rule before derivation. *)
let compile_naf ?name ?config __p1 =
  compile_naf_with ?name ?config __p1

type surface_rule = {
  r_head : string;
  r_body_pred : string;
  r_head_var : string;
  r_body_var : string;
  r_line : int;
}

(** The (last) [RULE] directive in a program, if any. Used by the one-shot
    [compile] to auto-route to the W10 rule path when a [RULE] is present. *)
let rule_directive (prog : program) : surface_rule option =
  last_directive prog (function
    | Rule { head; body_pred; head_var; body_var; line } ->
      Some { r_head = head; r_body_pred = body_pred; r_head_var = head_var;
             r_body_var = body_var; r_line = line }
    | _ -> None)

(** Build a [Relcore.rule] from a surface rule.

    The body is exactly ONE positive enumerating goal ([Relcore.pos]); the
    head carries its single variable as a [PVar]. Determinism is declared [Nondet]:
    a surface rule like [ok(X) :-
    payment(X)] may derive zero or more head atoms as the body relation has
    rows. [Relcore.check_determinism] therefore accepts the full finite result
    set, while [Relcore.check_mode] still rejects unsafe rules before
    derivation — see [AUDIT-PREVIEW] §3.5. *)
let relcore_rule_of (r : surface_rule) : Relcore.rule =
  {
    name = "surface-rule-" ^ r.r_head;
    head = r.r_head;
    head_args = [ Relcore.PVar r.r_head_var ];
    body = [ Relcore.pos r.r_body_pred [ Relcore.PVar r.r_body_var ] ];
    det = Relcore.Nondet;
  }

(** Resolve a parsed program with a [RULE] directive into a residual
    sum-threshold policy over the DERIVED head predicate.

    Requires a [THRESHOLD] and a [RULE]. The fact base is built from every
    [FACT] statement, then SATURATED with the rule ([Relcore.saturate]) so the
    head relation is populated host-side by the finite join. The sum predicate
    is the rule HEAD (the derived relation); [COLUMN] defaults the head column
    to 0. The returned [policy.base] is the saturated base — the host did the
    finite derivation; [compile_rule] hands the derived head column to the W6
    residual fold, which decides accept/reject on-chain. *)
let resolve_rule_unchecked (prog : program) : (policy, parse_error) result =
  let prog_err line msg = Error { line; msg; raw = "<program>" } in
  let threshold =
    last_directive prog (function Threshold { value; _ } -> Some value | _ -> None)
  in
  match (threshold, rule_directive prog) with
  (* Located at the RULE line: the rule is what routed the program here, so
     the missing THRESHOLD is reported against the route selector itself. *)
  | None, Some r ->
    prog_err r.r_line "no THRESHOLD statement in program"
  | None, None -> prog_err 0 "no THRESHOLD statement in program"
  | _, None -> prog_err 0 "no RULE statement in program"
  | Some threshold, Some r ->
    let base = build_base prog in
    let rule = relcore_rule_of r in
    (match Relcore.check_determinism base rule with
     | Error msg -> prog_err r.r_line msg
     | Ok () ->
    (* Finite host derivation: saturate the base with the single rule. The
       rule is nonrecursive (one positive goal), so this terminates in one
       step; [Relcore.saturate] caps iterations as a hard guard. *)
    let saturated = Relcore.saturate base [ rule ] in
    let col =
      match
        last_directive prog (function Column { index; _ } -> Some index | _ -> None)
      with
      | Some c -> c
      | None -> 0
    in
      Ok
        { pred = r.r_head; col; threshold; threshold_param = None;
          base = saturated })

let resolve_rule (prog : program) : (policy, parse_error) result =
  match validate_program prog with
  | Error e -> Error e
  | Ok () -> resolve_rule_unchecked prog

(** Compile a resolved W10 rule policy to residual UPLC via
    [Relcore.compile_residual_sum_threshold].

    The accept/reject outcome is decided ON-CHAIN by the W6 fold + [PLte
    threshold sum] over the DERIVED head column. The host did the finite
    relational derivation during [resolve_rule]; it computes NO boolean. The
    derived head amounts must fit the residual bound (N ≤
    [Relcore.max_residual_sum_n], 8) or the residual builder raises
    [Invalid_argument] rather than silently truncating. *)
let compile_rule_with ?requested_optimization ?(name = "CardaLog-surface-rule") ?config (p : policy) :
    Compile.compile_outcome =
  Relcore.compile_residual_sum_threshold_with ?requested_optimization ?config ~name p.base ~pred:p.pred
    ~col:p.col ~threshold:p.threshold ()

(** {1 W6-031 — goal directive `:-` drives the residual sum-threshold path}

    A bare goal directive [:- threshold(N).] carries the threshold N. The
    facts in the program name the relation to sum (the first [FACT] by
    default, or a [PREDICATE] directive); [COLUMN] defaults the summed column
    to 0. The goal thus DRIVES a residual sum-threshold compile path on its
    own — no separate [THRESHOLD] directive is needed, because the goal IS
    the threshold. This closes W6-031: Wave 6 only PARSED goals; now a goal
    directive actually drives residual accept/reject.

    The lowered residual is the SAME W6 [List Data] fold + [PLte threshold
    sum] shape as [compile_policy] / [compile_rule] — the accept/reject
    OUTCOME is decided ON-CHAIN (residual_mode = Residual), not by a host
    boolean. Only the predicate [threshold] drives the path; other goals are
    rejected by [validate_program]. *)

(** Does a validated parsed program carry a [:- threshold(N).] goal? Such a
    goal carries the threshold value that drives the residual sum-threshold
    fold; other goal predicates are rejected by [validate_program]. *)
let compile_rule ?name ?config __p1 =
  compile_rule_with ?name ?config __p1

let has_goal_threshold (prog : program) : bool =
  List.exists
    (function
      | Goal { pred; args = [ _ ]; _ } -> String.equal pred goal_threshold_pred
      | _ -> false)
    prog

(** The [:- threshold(N).] goal directive in a validated program, if any.
    Returns its threshold value N. *)
let goal_threshold_value (prog : program) : int option =
  last_directive prog (function
    | Goal { pred; args = [ n ]; _ } when String.equal pred goal_threshold_pred ->
      Some n
    | _ -> None)

(** Resolve a parsed program with a [:- threshold(N).] goal directive into a
    residual sum-threshold policy.

    The goal supplies the threshold N; the relation to sum is the [PREDICATE]
    directive or the first [FACT] (same default as [resolve]); [COLUMN]
    defaults the summed column to 0. Requires at least one [FACT] so there is
    a relation to sum. The fact base is built from every [FACT] statement (SET
    semantics via [Relcore.assert_fact], so duplicate tuples collapse). *)
let resolve_goal_threshold_unchecked (prog : program) : (policy, parse_error) result =
  let prog_err line msg = Error { line; msg; raw = "<program>" } in
  match goal_threshold_value prog with
  | None ->
    prog_err 0
      "no :- threshold(N). goal directive in program (W6-031 goal-drive path)"
  | Some threshold ->
    let pred_opt =
      match
        last_directive prog (function Predicate { name; _ } -> Some name | _ -> None)
      with
      | Some _ as some -> some
      | None -> List.find_map (function Fact { pred; _ } -> Some pred | _ -> None) prog
    in
    (match pred_opt with
     | None ->
      prog_err 0 "no predicate (add a FACT to name the relation to sum)"
     | Some pred ->
      let base = build_base prog in
      let col =
        match
          last_directive prog (function Column { index; _ } -> Some index | _ -> None)
        with
        | Some c -> c
        | None -> 0
      in
      Ok { pred; col; threshold; threshold_param = None; base })

let resolve_goal_threshold (prog : program) : (policy, parse_error) result =
  match validate_program prog with
  | Error e -> Error e
  | Ok () -> resolve_goal_threshold_unchecked prog

(** Compile a resolved goal-drive policy to residual UPLC via
    [Relcore.compile_residual_sum_threshold].

    The accept/reject outcome is decided ON-CHAIN by a [List Data] fold +
    [PLte threshold sum] — residual_mode = Residual. The host only projected
    the amount column during [resolve_goal_threshold]; it computes no boolean.
    Longer amount lists (N > [Relcore.max_residual_sum_n], 8) raise
    [Invalid_argument] (from the residual builder) rather than silently
    truncating — consistent with the W6 bound. *)
let compile_goal_threshold_with ?requested_optimization ?(name = "CardaLog-surface-goal") ?config
    (p : policy) : Compile.compile_outcome =
  Relcore.compile_residual_sum_threshold_with ?requested_optimization ?config ~name p.base ~pred:p.pred
    ~col:p.col ~threshold:p.threshold ()

(** Does a parsed program carry a [FORBID] directive? Used by the one-shot
    [compile] to auto-route to the NAF stand-in when a [FORBID] is present. *)
let compile_goal_threshold ?name ?config __p1 =
  compile_goal_threshold_with ?name ?config __p1

let has_forbid (prog : program) : bool =
  List.exists (function Forbid _ -> true | _ -> false) prog

(** Does a parsed program carry a [RULE] directive? Used by the one-shot
    [compile] to auto-route to the W10 rule path when a [RULE] is present. *)
let has_rule (prog : program) : bool =
  List.exists (function Rule _ -> true | _ -> false) prog

(** Does a parsed program carry an explicit [MODE HOST-FOLD.] pragma? The
    default (no [MODE]) is the general residual route. *)
let has_mode_host_fold (prog : program) : bool =
  List.exists
    (function Mode { host_fold = true; _ } -> true | _ -> false)
    prog

(** The [MODE] statement's line, if any (for located refusals on routes that
    do not lower a host-fold). *)
let mode_line (prog : program) : int option =
  List.find_map
    (function Mode { line; _ } -> Some line | _ -> None)
    prog

(** Is this program exactly a residual policy? Cardano legs, optionally
    marked with [:- residual_sc.]. The residual_sc goal is sugar — [member/2]
    friends and [always_accept] already state the query. Whole-program, for
    the same reason as the other languages: a policy leg among relational
    statements has no meaning. *)
let cardano_policy_legs (prog : program) : cardano_predicate list option =
  let legs =
    List.filter_map
      (function Cardano { predicate; _ } -> Some predicate | _ -> None)
      prog
  in
  if List.length legs <> List.length prog then None
  else
    let policy = List.filter (fun l -> l <> Clog_residual_sc_goal) legs in
    if policy = [] then None else Some policy

(** Dispatch a recognised policy to the SHARED residual builders -- the same
    ones the line scanner uses, so both routes emit one artifact.

    Falls through (returns [None]) on anything not obviously well formed,
    including a repeated leg, so the scanner keeps ownership of the precise
    diagnostics. Being more permissive than the route it bypasses would turn a
    rejected source into a compiled one. *)
let compile_cardano_policy_with ?requested_optimization (legs : cardano_predicate list) :
    Compile.compile_outcome option =
  let module R = Cabol_backend.Residual_sc_pred in
  let module Dsl = Cabol_backend.Residual_line_dsl in
  let count f = List.length (List.filter f legs) in
  let repeated =
    count (function Clog_lower_bound _ -> true | _ -> false) > 1
    || count (function Clog_paid_to _ -> true | _ -> false) > 1
    || count (function Clog_signer_count _ -> true | _ -> false) > 1
    || count (function Clog_redeemer_message _ -> true | _ -> false) > 1
    || count (function Clog_redeemer_sha256 _ -> true | _ -> false) > 1
    || count (function Clog_authority _ -> true | _ -> false) > 1
    || count (function Clog_always_accept -> true | _ -> false) > 1
    || count (function Clog_mints_one -> true | _ -> false) > 1
  in
  let signers_raw =
    List.filter_map (function Clog_signed_by s -> Some s | _ -> None) legs
  in
  let signers =
    let rec loop acc = function
      | [] -> Some (List.rev acc)
      | s :: rest -> (
          match Dsl.normalize_source_keyhash ~line:0 s with
          | Ok key -> loop (key :: acc) rest
          | Error _ -> None)
    in
    match loop [] signers_raw with
    | Some keys -> keys
    | None -> []
  in
  let signers_ok = List.length signers = List.length signers_raw in
  let deadline =
    List.find_map (function Clog_lower_bound n -> Some n | _ -> None) legs
  in
  let paid =
    List.find_map (function Clog_paid_to (a, n) -> Some (a, n) | _ -> None) legs
  in
  let threshold =
    List.find_map
      (function Clog_signer_count (n, names) -> Some (n, names) | _ -> None)
      legs
  in
  let message =
    List.find_map (function Clog_redeemer_message m -> Some m | _ -> None) legs
  in
  let sha256 =
    List.find_map (function Clog_redeemer_sha256 h -> Some h | _ -> None) legs
  in
  let authority =
    List.find_map (function Clog_authority (t, i) -> Some (t, i) | _ -> None) legs
  in
  let mints_one = List.exists (function Clog_mints_one -> true | _ -> false) legs in
  (* M56: the canonical shared decoder. Deliberate contract change from the
     old local copy: empty input is rejected (it used to decode as Some "")
     and underscore-bearing "hex" is no longer mis-decoded by
     int_of_string. *)
  let hex_bytes = Cabol_common.Hex.decode in
  if repeated then None
  else if not signers_ok then None
  else
    match legs with
    | [] -> None
    | [ Clog_always_accept ] ->
        Cardalog_public_private.compile_cardano_program_public_with ?requested_optimization
          ~filename:"CardaLog-surface-residual" ~source:"always_accept.\n"
          ~output_file:"CardaLog-surface-residual.uplc"
          [ Cardalog_public_private.Always_accept, 1 ]
    | _ when List.exists (function Clog_always_accept -> true | _ -> false) legs
      ->
        None
    | _ when authority <> None || mints_one ->
        if signers <> [] || deadline <> None || paid <> None
           || threshold <> None || message <> None || sha256 <> None
        then None
        else
          Some
            (R.compile_minting_legs_with ?requested_optimization ~scope_name:"cardalog-fc04-mint"
               ~accept_site:"fc04-accept" ~mint_site:"fc04-mint-one"
               ~authority_site:"fc04-authority" ~mint_one:mints_one ?authority ())
    | _ when message <> None || sha256 <> None ->
        if deadline <> None || paid <> None || threshold <> None then None
        else if message <> None && sha256 <> None then None
        else
          let digest = Option.bind sha256 hex_bytes in
          if sha256 <> None && digest = None then None
          else
            Some
              (R.compile_redeemer_legs_with ?requested_optimization ~scope_name:"cardalog-fc02-redeemer"
                 ~accept_site:"fc02-accept" ~signer_site:"fc02-signer"
                 ~message_site:"fc02-redeemer" ~digest_site:"fc06-hashlock"
                 ?message ?digest ~signers ())
    | _ -> (
        match threshold with
        | Some (n, authorized) ->
            (* Order (exact-binding review): (1) raw stripped-token structural
               allow-list, (2) 56-hex → 28-byte normalization, (3) duplicate /
               threshold checks on the normalized axis. Binary keyhashes are
               never rechecked as identifiers. Junk that fails the allow-list
               returns [None] so the residual scanner keeps the located
               refusals for operator / extra-parenthesis cases. *)
            let is_hex_digit = function
              | '0' .. '9' | 'a' .. 'f' | 'A' .. 'F' -> true
              | _ -> false
            in
            let is_exact_56_hex a =
              String.length a = 56 && String.for_all is_hex_digit a
            in
            let identifier_shaped a =
              (* Allow-list the shape rather than blacklist junk: an operator
                 `=`, a stray `)` from an extra parenthesis, or an embedded
                 quote all fail this, and enumerating them one at a time is
                 what kept missing cases in the AdaBasic pass. *)
              a <> ""
              && (match a.[0] with
                 | 'a' .. 'z' | 'A' .. 'Z' | '_' -> true
                 | _ -> false)
              && String.for_all
                   (function
                     | 'a' .. 'z' | 'A' .. 'Z' | '0' .. '9' | '_' | '-' -> true
                     | _ -> false)
                   a
            in
            let raw_ok a =
              a <> ""
              && (not (String.contains a '"'))
              && (not (Residual_sc_surface.is_reserved_signer_token a))
              && (not (Residual_sc_surface.is_signer_operator a))
              && (not (Residual_sc_surface.is_signer_structural a))
              && (identifier_shaped a || is_exact_56_hex a)
            in
            if signers <> [] || deadline <> None || paid <> None then None
            else if n < 1 || n > List.length authorized then None
            else if not (List.for_all raw_ok authorized) then None
            else
              let rec normalize_all acc = function
                | [] -> Ok (List.rev acc)
                | pkh :: rest -> (
                    match
                      Cabol_backend.Residual_line_dsl.normalize_source_keyhash
                        ~line:0 pkh
                    with
                    | Ok key -> normalize_all (key :: acc) rest
                    | Error (msg, _) -> Error msg)
              in
              (match normalize_all [] authorized with
              | Error _ -> None
              | Ok authorized ->
                  let distinct =
                    List.length (List.sort_uniq compare authorized)
                    = List.length authorized
                  in
                  if not distinct then None
                  else if n > List.length authorized then None
                  else
                    Some
                      (Residual_sc_surface.compile_signer_count_ge_with ?requested_optimization ~authorized
                         ~threshold:n ()))
        | None ->
            if signers = [] && deadline = None && paid = None then None
            else Some (R.compile_residual_sc_legs_with ?requested_optimization ~signers ?deadline ?paid ()))

(** Try the line-oriented Cardano policy parser on [lines] (for family-port
    desugaring). Returns [None] when [lines] is not a whole Cardano policy. *)
let compile_cardano_policy __p1 =
  compile_cardano_policy_with __p1

let try_compile_line_policy_with ?requested_optimization (lines : string) =
  match parse lines with
  | Ok prog -> (
      match cardano_policy_legs prog with
      | Some legs -> Some (compile_cardano_policy_with ?requested_optimization legs)
      | None -> None)
  | Error _ -> None

let try_compile_line_policy __p1 =
  try_compile_line_policy_with __p1

let has_narrowing_header (src : string) : bool =
  String.split_on_char '\n' src
  |> List.exists Residual_sc_narrowing.is_marker

let compile_with ?requested_optimization ?(name = "CardaLog-surface-residual") ?config
    ?(script_params : Backend_config.script_param list = []) (src : string) :
    Compile.compile_outcome =
  (* FAM-1 (lane 91 r15): the locked module is the forward surface, so the
     public text entry lowers it on the locked route (the same lowering the
     CLI product route uses). Previously a locked source fell through to the
     line grammar and died with an unlocated Invalid_argument, which left
     the family evidence generator unable to compile the rewritten cells.
     The skeleton check comes first: a locked entry head starting with a
     legacy keyword is not legacy (same precedence as the CLI route). *)
  if Locked_surface.has_module_skeleton src then
    (* Lane 91 r16 (review r6 N1): the evidence generator reaches the locked
       lowerer with no ambient policy, so establish the CLI's D2 bit keyed off
       the effective level (requested, else the O3 backend default) — exactly
       what [Cardalog_tooling.with_effective_policy] and the CLI wrappers do —
       so the recorded artifact is the shipped default-level one. Scoped to
       this text entry: direct [Locked_lower] callers keep the pinned
       [Check_policy.all_on] default (test/cardalog/test_check_policy.ml
       "default identical"). No tracked locked source compiled through this
       entry carries `:- unchecked` directives, so [all_on] matches the
       merged CLI base exactly. *)
    let policy =
      Cabol_common.Check_policy.with_d2_for_level
        (Option.value requested_optimization
           ~default:Cabol_common.Optimization_level.default)
        Cabol_common.Check_policy.all_on
    in
    Locked_lower.with_policy policy (fun () ->
        match Locked_lower.compile_with ?requested_optimization ~filename:name src with
        | Ok compiled -> compiled.outcome
        | Error error ->
            invalid_arg
              (Printf.sprintf "%s: %s: %s" error.code
                 (Syntax.string_of_span error.span)
                 error.message))
  else if has_narrowing_header src then
    match Syntax.parse ~filename:name src with
    | Error error ->
        invalid_arg
          (Printf.sprintf "CLOG-LC2-E-PARSE: %s"
             (Syntax.format_error error))
    | Ok syntax -> (
        let compile () =
          match Residual_sc_surface.try_compile_with ?requested_optimization src with
          | Some out -> out
          | None ->
              invalid_arg
                "cardalog surface: canonical narrowing program did not compile"
        in
        match config with
        | Some config when config.Cabol_backend.Backend_config.emit_source_map ->
            Cardalog_public_private.with_output ~syntax ~source_file:name ~source:src
              ~output_file:(name ^ ".uplc") ~optimization:config.optimization
              compile
        | Some config ->
            Cardalog_public_private.with_unmapped_optimization
              config.optimization compile
        | None -> compile ())
  else if typed_declaration_line src <> None then
    match Syntax.parse ~filename:name src with
    | Error typed_error ->
        let line = typed_error.Syntax.span.Syntax.start_pos.Syntax.line in
        let msg =
          match parse src with
          | Error line_error ->
              Printf.sprintf
                "typed Datalog source — %s (the line-oriented surface grammar \
                 also rejected this source: %s)"
                typed_error.Syntax.message line_error.msg
          | Ok _ ->
              "typed Datalog source — " ^ typed_error.Syntax.message
        in
        invalid_arg
          (parse_error_message
             { line; msg; raw = source_line src line })
    | Ok _ -> (
        match Family_ports.try_compile_with ?requested_optimization ~filename:name src with
        | Some out -> out
        | None -> (
            let line = Option.value (typed_declaration_line src) ~default:1 in
            invalid_arg
              (parse_error_message
                 {
                   line;
                   msg =
                     typed_no_route_message
                     ^ ": typed family port did not compile";
                   raw = source_line src line;
                 })))
  else
  (* The canonical parser gets first refusal on a whole-program policy. Before
     this the scanner ran first and won every time, so a CardaLog source could
     never reach a policy through its own grammar (L2-D001). Routing keys on
     parsed state only: a [MODE] pragma is a parsed statement ([parse_mode] →
     [Mode]), so a program carrying one is never all-Cardano and cannot reach
     this route (see [cardano_policy_legs]); comment text can never select a
     lowering -- the old contains-sniff over comments could flip a program's
     semantics with a copied comment (adversarial review S4). *)
  let canonical_policy =
    match parse src with
    | Ok prog -> (
        match cardano_policy_legs prog with
        | Some [ Clog_always_accept ] ->
            (* The leg's site is the statement's own source line (not file
               top): the emitted map must point at the [always_accept.]
               construct that produced the code. This branch matches
               exactly one always-accept statement, so the lookup below
               always finds it; [1] is unreachable self-consistency. *)
            let accept_line =
              match
                List.find_map
                  (function
                    | Cardano { predicate = Clog_always_accept; line } -> Some line
                    | _ -> None)
                  prog
              with
              | Some line -> line
              | None -> 1
            in
            Cardalog_public_private.compile_cardano_program_public_with ?requested_optimization
              ~filename:name ~source:src ~output_file:(name ^ ".uplc")
              [ Cardalog_public_private.Always_accept, accept_line ]
        | Some legs -> compile_cardano_policy_with ?requested_optimization legs
        | None -> None)
    | Error _ -> None
  in
  match canonical_policy with
  | Some out -> out
  | None ->
  (* W8-001: residual SC surface (tx_signed_by / tx_paid_to / …). *)
  (match Residual_sc_surface.try_compile_with ?requested_optimization src with
   | Some out -> out
   | None ->
  match parse src with
  | Error e ->
      (* FC03/FC04: malformed 56/64-hex on the public mint/authority route must
         surface as a located diagnostic (no artifacts), not Invalid_argument.
         Negative authority index and other parse refusals keep the historical
         Invalid_argument contract (NEW-3). *)
      let diagnosed = diagnose_parse_error src e in
      let msg_l = String.lowercase_ascii diagnosed.msg in
      let has_sub needle =
        let n = String.length needle and m = String.length msg_l in
        let rec go i =
          i + n <= m && (String.sub msg_l i n = needle || go (i + 1))
        in
        n = 0 || go 0
      in
      if
        has_sub "hexadecimal"
        && (has_sub "txid" || has_sub "keyhash" || has_sub "64" || has_sub "56")
      then
        Cabol_backend.Residual_line_dsl.error_outcome ~code:"CLOG-RESIDUAL-SC"
          ~language_id:"cardalog" ~line:diagnosed.line ~filename:name
          diagnosed.msg
      else invalid_arg (parse_error_message diagnosed)
  | Ok prog ->
    (match validate_program prog with
     | Error e -> invalid_arg (parse_error_message e)
     | Ok () ->
    if has_forbid prog then
      (match resolve_naf prog with
       | Error e -> invalid_arg (parse_error_message e)
       | Ok p ->
        let naf_name =
          if name = "CardaLog-surface-residual" then "CardaLog-surface-naf"
          else name
        in
        compile_naf_with ?requested_optimization ~name:naf_name ?config p)
    else if has_rule prog then
      (match resolve_rule prog with
       | Error e -> invalid_arg (parse_error_message e)
       | Ok p ->
        let rule_name =
          if name = "CardaLog-surface-residual" then "CardaLog-surface-rule"
          else name
        in
        compile_rule_with ?requested_optimization ~name:rule_name ?config p)
    else if has_goal_threshold prog then
      (match resolve_goal_threshold prog with
       | Error e -> invalid_arg (parse_error_message e)
       | Ok p ->
        let goal_name =
          if name = "CardaLog-surface-residual" then "CardaLog-surface-goal"
          else name
        in
        compile_goal_threshold_with ?requested_optimization ~name:goal_name ?config p)
    else
      (match resolve prog with
       | Error e -> invalid_arg (parse_error_message e)
       | Ok p ->
           if has_mode_host_fold prog then compile_policy_host_fold_with ?requested_optimization ~name p
           else compile_policy_with ?requested_optimization ~name ?config ~script_params p)))

(** {1 W6-033 — context-fact inject (host facts before residual)}

    A host (CLI, library caller, or future SC-binding layer) often holds
    FINITE facts that are not in the `.clog` source — e.g. the transaction's
    signers, a redeemer datum, or projected outputs. W6-033 adds a surface
    API to INJECT such a fact bag into the program's fact base BEFORE the
    residual compile runs, so the on-chain fold can sum over a relation that
    mixes source facts and injected host facts.

    [compile_with_context] takes the source text PLUS a list of context
    atoms (typed ground facts), parses the source, then unions the context
    atoms into the fact base built from the [FACT] statements before
    resolving and compiling. The inject is honest and observable: the
    context atoms reach the SAME residual [List Data] fold (they are not a
    host-decided boolean), so the on-chain accept/reject outcome genuinely
    depends on them. This is the minimal slice — there is no new surface
    syntax; the inject is a library/CLI affordance (W6-033 explicitly allows
    "API or surface to inject"). *)

(** A context atom: a typed ground fact to inject into the program's fact
    base before the residual compile. Wraps [Relcore.atom] so a caller does
    not need to construct [Relcore] values directly for the common
    integer-fact case. *)
let compile ?name ?config ?script_params __p1 =
  compile_with ?name ?config ?script_params __p1

type context_atom = {
  ca_pred : string;
  ca_args : Relcore.term list;
}

(** Build a [Relcore.atom] from a context atom. *)
let relcore_atom_of_context (ca : context_atom) : Relcore.atom =
  { Relcore.pred = ca.ca_pred; args = ca.ca_args }

(** Inject a list of context atoms into a fact base (after the source [FACT]s
    have been asserted). SET semantics apply ([Relcore.assert_fact] dedups),
    so a context atom that duplicates a source fact collapses to one tuple. *)
let inject_context (base : Relcore.fact_base) (cx : context_atom list) :
    Relcore.fact_base =
  List.fold_left
    (fun b ca -> Relcore.assert_fact b (relcore_atom_of_context ca))
    base cx

(** Compile a source program with a context-fact bag INJECTED into the fact
    base before the residual compile.

    The context atoms are unioned into the base built from the source [FACT]
    statements (SET semantics), then the program is resolved and compiled
    along the SAME auto-routing precedence as [compile]. The accept/reject
    OUTCOME is still decided ON-CHAIN by the residual fold — the injected
    facts genuinely feed the [List Data] the on-chain code walks, so the
    outcome depends on them (anti-theater: flipping the injected amounts
    flips the runtime verdict).

    Each routing path rebuilds its base from the ENRICHED base (source facts
    ∪ context atoms) so the injected facts participate in the host-side
    projection / saturation that the residual fold consumes:

      - W8 / W6-031 goal-drive / W10 rule: the enriched base is handed
        directly to [Relcore.compile_residual_sum_threshold] (the rule path
        saturates the enriched base first, so injected body facts derive new
        head atoms that feed the fold);
      - W9 NAF stand-in: the NAF policy is resolved for routing config, then
        its base is replaced by the enriched base.

    This is the minimal W6-033 inject: a library API. A malformed surface
    program (parse or resolve error) raises [Invalid_argument] carrying the
    formatted message (consistent with [compile]). *)
let compile_with_context_with ?requested_optimization ?(name = "CardaLog-surface-residual") ?config
    ~(context : context_atom list) (src : string) : Compile.compile_outcome =
  match parse src with
  | Error e ->
      (* Same grammar-routing diagnosis as [compile]: a typed Datalog source
         must not die here with the line grammar's complaint. *)
      invalid_arg (parse_error_message (diagnose_parse_error src e))
  | Ok prog ->
    (match validate_program prog with
     | Error e -> invalid_arg (parse_error_message e)
     | Ok () ->
    (* The context inject feeds the on-chain residual fold; a host-decided
       host-fold outcome would make the injected facts meaningless, so the
       [MODE HOST-FOLD] pragma is refused on this route (located at the
       directive). *)
    (match mode_line prog with
     | Some mline ->
         invalid_arg
           (parse_error_message
              { line = mline;
                msg =
                  "MODE HOST-FOLD is not supported on the context-inject \
                   route: injected context facts feed the on-chain residual \
                   fold, which a host-decided host-fold outcome would ignore";
                raw = source_line src mline })
     | None ->
    let base = inject_context (build_base prog) context in
    (* Fold over the (possibly saturated) enriched base — the residual fold
       decides accept/reject ON-CHAIN. [saturate] is a no-op over an empty
       rule list, so this is safe for the non-rule paths. *)
    let compile_sum ~(pred : string) ~(col : int) ~(threshold : int)
        (b : Relcore.fact_base) (n : string) =
      Relcore.compile_residual_sum_threshold_with ?requested_optimization ?config ~name:n b ~pred ~col
        ~threshold ()
    in
    if has_forbid prog then
      (match resolve_naf prog with
       | Error e -> invalid_arg (parse_error_message e)
       | Ok p ->
        let naf_name =
          if name = "CardaLog-surface-residual" then "CardaLog-surface-naf"
          else name
        in
        compile_naf_with ?requested_optimization ?config ~name:naf_name { p with naf_base = base })
    else if has_rule prog then
      (* RULE present ⇒ saturate the enriched base with the rule, then fold
         the derived head column (injected body facts derive new heads). *)
      (match rule_directive prog with
       | None -> invalid_arg "cardalog surface: RULE directive disappeared"
       | Some r ->
          let rule = relcore_rule_of r in
          (match Relcore.check_determinism base rule with
           | Error msg -> invalid_arg (parse_error_message
                              { line = r.r_line; msg; raw = "<program>" })
           | Ok () ->
               let saturated = Relcore.saturate base [ rule ] in
               let col =
                 match
                   last_directive prog
                     (function Column { index; _ } -> Some index | _ -> None)
                 with
                 | Some c -> c
                 | None -> 0
               in
               (* Same located error as the plain [compile] route
                  ([resolve_rule]): a THRESHOLD-less rule program is a
                  malformed program, never a crash ([Option.get] on the
                  missing directive used to raise an unlocated
                  Match_failure here). *)
               let threshold =
                 match
                   last_directive prog
                     (function Threshold { value; _ } -> Some value | _ -> None)
                 with
                 | Some t -> t
                 | None ->
                     invalid_arg
                       (parse_error_message
                          { line = r.r_line;
                            msg = "no THRESHOLD statement in program";
                            raw = source_line src r.r_line })
               in
               let rule_name =
                 if name = "CardaLog-surface-residual" then
                   "CardaLog-surface-rule"
                 else name
               in
               compile_sum ~pred:r.r_head ~col ~threshold saturated rule_name))
    else if has_goal_threshold prog then
      (match resolve_goal_threshold prog with
       | Error e -> invalid_arg (parse_error_message e)
       | Ok p ->
        let goal_name =
          if name = "CardaLog-surface-residual" then "CardaLog-surface-goal"
          else name
        in
        compile_sum ~pred:p.pred ~col:p.col ~threshold:p.threshold base
          goal_name)
    else
      (* R4-P1 (CLG-28): resolved through [compile_policy] (not the bare
         [compile_sum]) so a [PARAM]-bound policy rides the leading-binder
         carrier with the same SUB-PARAM-1 audit invariant as [compile]; for
         a fixed-[THRESHOLD] policy this is the same W6 fold as before, over
         the enriched base. *)
      (match resolve prog with
       | Error e -> invalid_arg (parse_error_message e)
       | Ok p -> compile_policy_with ?requested_optimization ?config ~name { p with base })
    ))

(** {1 W11 — minimal EXPLAIN planner surface (host)}

    [EXPLAIN <pred>.] is answered HOST-SIDE: it returns the RelCore
    [explain_goal] tree (saturation, rule shape, ACCEPT/REJECT, witness) for
    the goal relation, plus a one-line residual-path note naming the on-chain
    fold path [Surface.compile] would take. It does NOT compile UPLC and does
    NOT decide accept/reject — it is a planner/LSP seed surface (CLOG-6).

    The explain tree and residual note are HOST-only: the on-chain code still
    independently re-derives the decision via the fold (see [compile]). *)

(** The on-chain residual path [Surface.compile] would take for a program.

    Mirrors the [compile] auto-routing precedence so the EXPLAIN note is an
    honest pointer at the path the residual fold would follow. *)
let compile_with_context ?name ?config ~context __p1 =
  compile_with_context_with ?name ?config ~context __p1

type residual_path =
  | RSumThreshold
  (** W8 plain sum-threshold: [PLte threshold sum] on-chain fold (no
      [FORBID]/[RULE]). *)
  | RNafStandIn
  (** W9 residual NAF stand-in: allow-sum fold AND forbid-bag [PNullList]
      null check (a [FORBID] directive is present). *)
  | RRuleHead
  (** W10 finite host resolve → residual sum-threshold over the DERIVED
      head column (a [RULE] directive is present). *)
  | RGoalThreshold
  (** W6-031 goal-drive: a [:- threshold(N).] goal directive drives the
      residual sum-threshold fold (the goal IS the threshold). *)
  | RHostFold
  (** S1 teaching host-fold: an explicit [MODE HOST-FOLD.] directive makes
      the HOST fold the sum (no on-chain fold at all). *)

(** Deterministic short label for a residual path (used by the EXPLAIN note
    and tests). *)
let residual_path_label (p : residual_path) : string =
  match p with
  | RSumThreshold -> "sum-threshold"
  | RNafStandIn -> "naf-stand-in"
  | RRuleHead -> "rule-head"
  | RGoalThreshold -> "goal-threshold"
  | RHostFold -> "host-fold"

(** Classify a parsed program into the residual path [compile] would take.

    Mirrors the [compile] auto-routing precedence exactly:
      - [FORBID] present → [RNafStandIn];
      - else [RULE] present → [RRuleHead];
      - else a [:- threshold(N).] goal present → [RGoalThreshold];
      - else a [MODE HOST-FOLD.] directive present → [RHostFold];
      - else [RSumThreshold]. *)
let residual_path_of (prog : program) : residual_path =
  if has_forbid prog then RNafStandIn
  else if has_rule prog then RRuleHead
  else if has_goal_threshold prog then RGoalThreshold
  else if has_mode_host_fold prog then RHostFold
  else RSumThreshold

(** Answer an [EXPLAIN <pred>.] directive HOST-SIDE for a parsed program.

    Returns the RelCore [explain_goal] decision tree (the goal relation is
    explained at 0-arity over the saturated base — its atoms, derived by any
    [RULE] via [Relcore.saturate], are enumerated as separate goal lines),
    optionally a FORBID line naming the forbidden predicate + NAF stand-in
    path when a [FORBID] is present (W5-010), a one-line honesty note
    ("finite RelCore; residual fold on-chain") that documents the FACT/RULE →
    residual fold mapping WITHOUT claiming Prolog/unbounded resolution
    (W5-004), and finally a one-line residual-path note naming the on-chain
    fold path [Surface.compile] would take.

    Requires an [EXPLAIN] directive naming a predicate; the fact base is built
    from every [FACT] statement and (if a [RULE] is present) saturated with it
    so the goal relation reflects the finite host join. A parse/resolve error
    raises [Invalid_argument] carrying the formatted message (consistent with
    [compile]). The returned string is deterministic for a fixed program. *)
let explain (src : string) : string =
  if typed_declaration_line src <> None then
    match Syntax.parse ~filename:"CardaLog-explain" src with
    | Error typed_error ->
        let line = typed_error.Syntax.span.Syntax.start_pos.Syntax.line in
        let msg =
          match parse src with
          | Error line_error ->
              Printf.sprintf
                "typed Datalog source — %s (the line-oriented surface grammar \
                 also rejected this source: %s)"
                typed_error.Syntax.message line_error.msg
          | Ok _ ->
              "typed Datalog source — " ^ typed_error.Syntax.message
        in
        invalid_arg
          (parse_error_message
             { line; msg; raw = source_line src line })
    | Ok _ -> (
        let line = Option.value (typed_declaration_line src) ~default:1 in
        invalid_arg
          (parse_error_message
             { line; msg = typed_no_route_message; raw = source_line src line }))
  else
  match parse src with
  | Error e ->
      (* Same grammar-routing diagnosis as [compile]. *)
      invalid_arg (parse_error_message (diagnose_parse_error src e))
  | Ok prog ->
    (match validate_program prog with
     | Error e -> invalid_arg (parse_error_message e)
     | Ok () ->
       (* The unique EXPLAIN directive names the goal relation. *)
       let goal_pred =
         match
           last_directive prog
             (function Explain { pred; _ } -> Some pred | _ -> None)
         with
         | Some p -> p
         | None ->
             invalid_arg
               "cardalog surface EXPLAIN: no EXPLAIN statement in program"
       in
       let base = build_base prog in
       (* If a RULE is present, saturate so the goal relation reflects the finite
          host join (same host derivation as [resolve_rule]). Nonrecursive rule ⇒
          terminates in one step; [Relcore.saturate] caps iterations. *)
       let rules =
         match rule_directive prog with
         | Some r -> [ relcore_rule_of r ]
         | None -> []
       in
       let saturated = Relcore.saturate base rules in
       let atoms = Relcore.pred_atoms saturated goal_pred in
       (* explain_goal takes ONE ground goal; explain the relation at 0-arity by
          emitting a goal line per atom (plus a REJECT line for an empty
          relation, so [EXPLAIN] on a predicate with no atoms still returns a
          non-empty, honest tree). *)
       let rel_lines =
         match atoms with
         | [] ->
           Relcore.explain_goal saturated rules ~pred:goal_pred ~args:[]
         | xs ->
           List.concat_map
             (fun (a : Relcore.atom) ->
               Relcore.explain_goal saturated rules ~pred:goal_pred ~args:a.args)
             xs
       in
       let path = residual_path_of prog in
       (* W5-010 — when a FORBID directive is present, name the forbidden
          predicate and the NAF stand-in residual path (allow-sum fold AND
          forbid-bag [PNullList] null check) so the explain output traces the
          forbidden path, not just the residual-path label. *)
       let forbid_lines =
         match
           last_directive prog
             (function Forbid { name; _ } -> Some name | _ -> None)
         with
         | None -> []
         | Some fname ->
           [ Printf.sprintf
               "forbid: predicate %s; naf stand-in (allow-sum ∧ forbid-bag null)"
               fname ]
       in
       (* W5-004 — one-line honesty note: the decision tree is derived over a
          FINITE RelCore (ground atoms + single positive RULE, no recursion), and
          the accept/reject OUTCOME is decided on-chain by the residual fold. This
          explicitly documents the FACT/RULE → fold mapping WITHOUT claiming
          Prolog-style unbounded resolution or a generic logic engine. Under an
          explicit [MODE HOST-FOLD.] directive the outcome is HOST-decided
          (teaching route) — the note says so instead of claiming a fold. *)
       let honesty =
         match path with
         | RHostFold -> "finite RelCore; HOST folds the sum (MODE HOST-FOLD teaching route)"
         | _ -> "finite RelCore; residual fold on-chain"
       in
       let note =
         Printf.sprintf "residual-path: %s" (residual_path_label path)
       in
       String.concat "\n" (rel_lines @ forbid_lines @ [ honesty; note ]))
