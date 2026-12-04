(** OX-H11 — CardaLog Prolog non-goal codes and classifiers.

    CardaLog does not provide Prolog cut, dynamic-database mutation,
    meta-call, or unbounded DFS on retained public routes. Ordinary
    declared relations whose {e names} contain [assert], [retract], or
    [call] are legal when declared; prohibited shapes are exact name plus
    arity (assert/1, asserta/1, assertz/1, retract/1, call/1).

    Cyclic / self-containing compound terms via unification ([X = f(X)])
    are {e not} given a dedicated H11 code: bare [=] remains the existing
    located generic lex refusal. Distinguishing that shape from general
    equality spelling is OX-H05 and approval-gated. *)

let cut = "CLOG-E2811"
let dynamic_database = "CLOG-E2812"
let meta_call = "CLOG-E2813"
let unbounded_recursion = "CLOG-E2815"

let cut_message =
  "Prolog cut (!) is not CardaLog; finite typed Horn has no operational cut"

let dynamic_database_message name =
  Printf.sprintf
    "Prolog dynamic-database `%s` is not CardaLog; declare an ordinary \
     relation if you need that name without magic assert/retract semantics"
    name

let meta_call_message =
  "Prolog meta-call `call/1` is not CardaLog; declare an ordinary relation \
   named `call` if you need that binder without meta-call semantics"

let unbounded_recursion_message name =
  Printf.sprintf
    "positive recursion on `%s` is planned as deferred and is not admitted on \
     the public retained compiler/evaluator route (no unbounded DFS / on-chain \
     Prolog resolution)"
    name

let is_prolog_nongoal_code = function
  | code when String.equal code cut -> true
  | code when String.equal code dynamic_database -> true
  | code when String.equal code meta_call -> true
  | code when String.equal code unbounded_recursion -> true
  | _ -> false

(** Exact Prolog dynamic-database shapes: name plus arity 1 only. *)
let is_dynamic_database_shape name arity =
  arity = 1
  &&
  match name with
  | "assert" | "asserta" | "assertz" | "retract" -> true
  | _ -> false

(** Exact Prolog meta-call shape: [call/1] only. *)
let is_meta_call_shape name arity = String.equal name "call" && arity = 1

(** Leading diagnostic code from a [CODE: …] formatted plan/tooling error.
    Never scans path or message text. *)
let leading_error_code formatted =
  match String.index_opt formatted ':' with
  | None -> None
  | Some i ->
      let code = String.sub formatted 0 i in
      if is_prolog_nongoal_code code then Some code else None

(** Classify a raw parse message (no path). Exact cut text only — do not
    substring-scan user-controlled content. *)
let parse_code_from_message message =
  if String.equal message cut_message then Some cut else None
