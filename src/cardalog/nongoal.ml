(** OX-H11 — CardaLog Prolog non-goal codes and classifiers.

    CardaLog does not provide Prolog cut, dynamic-database mutation,
    meta-call, cyclic/unification terms, or unbounded DFS on retained
    public routes. Ordinary declared relations whose {e names} contain
    [assert]/[retract], or [call] remain legal and have no magic behavior. *)

let cut = "CLOG-E2811"
let dynamic_database = "CLOG-E2812"
let meta_call = "CLOG-E2813"
let cyclic_term = "CLOG-E2814"
let unbounded_recursion = "CLOG-E2815"

let cut_message =
  "Prolog cut (!) is not CardaLog; finite typed Horn has no operational cut"

let cyclic_term_message =
  "invalid character '=': Prolog unification / cyclic terms (= / occurs-check) \
   are not CardaLog; finite typed Horn has no cyclic term surface"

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

let is_dynamic_database_name = function
  | "assert" | "asserta" | "assertz" | "retract" -> true
  | _ -> false

let is_meta_call_name = function
  | "call" -> true
  | _ -> false

let starts_with ~prefix message =
  let n = String.length prefix in
  String.length message >= n && String.sub message 0 n = prefix

let contains ~needle message =
  let n = String.length needle in
  let rec loop i =
    i + n <= String.length message
    && (String.sub message i n = needle || loop (i + 1))
  in
  n = 0 || loop 0

let parse_code_from_message message =
  if starts_with ~prefix:(cut ^ ":") message
     || contains ~needle:"Prolog cut (!)" message
  then Some cut
  else if starts_with ~prefix:(cyclic_term ^ ":") message
          || contains ~needle:"Prolog unification / cyclic terms" message
  then Some cyclic_term
  else if starts_with ~prefix:(dynamic_database ^ ":") message
          || contains ~needle:"Prolog dynamic-database" message
  then Some dynamic_database
  else if starts_with ~prefix:(meta_call ^ ":") message
          || contains ~needle:"Prolog meta-call" message
  then Some meta_call
  else if starts_with ~prefix:(unbounded_recursion ^ ":") message
          || contains ~needle:"positive recursion on" message
  then Some unbounded_recursion
  else None
