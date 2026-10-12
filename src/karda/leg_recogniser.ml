(* M41 — shared parameterised leg-recognition skeleton.

   narrowing_impl and script_argument_impl recognise the same program
   shape: name bindings, exactly one terminal require, and a conjunctive
   predicate whose conjuncts are signer memberships and validity lower
   bounds, refused with the same wording when the shape is wrong. Only the
   operand language (narrowed casts vs declared datum/redeemer fields) and
   the refusal code differ. This module owns the skeleton once; the routes
   supply their refusal code, their refusal callbacks, and their
   per-conjunct leg matchers. *)

module S = Syntax

let error ~code ~span message = ({ Typed.code; span; message } : Typed.error)

(* Follow [Name] bindings to the expression they stand for, bounded by the
   binding count so a cycle cannot loop the recogniser. *)
let rec resolve ~bindings ~(fuel : int) (e : S.expr S.located) :
    S.expr S.located option =
  if fuel < 0 then None
  else
    match e.S.node with
    | S.Name name -> (
        match List.assoc_opt name bindings with
        | Some bound -> resolve ~bindings ~fuel:(fuel - 1) bound
        | None -> None)
    | _ -> Some e

(* Split a predicate into its conjuncts (returns [None] when resolution
   fails, like the route-local versions it replaces). *)
let conjuncts ~bindings ~fuel (e : S.expr S.located) :
    S.expr S.located list option =
  let rec split fuel (e : S.expr S.located) : S.expr S.located list option =
    match resolve ~bindings ~fuel e with
    | None -> None
    | Some { S.node = S.Boolean_and (left, right); _ } -> (
        match (split fuel left, split fuel right) with
        | Some l, Some r -> Some (l @ r)
        | _ -> None)
    | Some other -> Some [ other ]
  in
  split fuel e

let collect_bindings (program : S.program) =
  List.filter_map
    (fun (statement : S.statement S.located) ->
      match statement.S.node with
      | S.Binding binding -> Some (binding.S.name.S.node, binding.S.value)
      | S.Purpose _ | S.Params _ | S.Require _ | S.Require_always_accept _ ->
        None)
    program

(* The route's one terminal require: exactly one require statement, and it
   must be the last statement. The refusals (message wording included) are
   shared; only the code and the empty-program span are route-specific. *)
let terminal_require ~(refuse : Typed.error -> 'a) ~code
    ~(empty_program_span : S.span) (program : S.program) :
    S.expr S.located =
  let requires =
    List.filter
      (fun (statement : S.statement S.located) ->
        match statement.S.node with
        | S.Require _ -> true
        | S.Purpose _ | S.Params _ | S.Binding _
        | S.Require_always_accept _ -> false)
      program
  in
  match requires with
  | [] ->
      refuse
        (error ~code
           ~span:
             (match program with
              | first :: _ -> first.S.span
              | [] -> empty_program_span)
           "a policy must end in one require[\"...\"] <predicate>")
  | first :: _ :: _ ->
      refuse
        (error ~code ~span:first.S.span
           "this route lowers exactly one require; several stated policies \
            is a different program")
  | [ terminal ] ->
      if
        (match List.rev program with
         | last :: _ -> last == terminal
         | [] -> false)
      then
        match terminal.S.node with
        | S.Require require -> require.S.predicate
        | S.Purpose _ | S.Params _ | S.Binding _
        | S.Require_always_accept _ ->
            (* Unreachable: the filter above only keeps [Require]. *)
            refuse
              (error ~code:"KARD-E2019" ~span:terminal.S.span
                 "internal: require filter mismatch")
      else
        refuse
          (error ~code ~span:terminal.S.span
             "the require must be the terminal statement")

(* At most one validity lower bound; two bounds is a different program than
   one. Both routes refuse at the first bound's span with the second named
   natively. *)
let at_most_one_validity ~(refuse_legacy :
                            native_span:S.span ->
                            legacy_span:S.span -> Typed.error -> 'a) ~code
    ~(validity_spans : S.span list) : unit =
  match validity_spans with
  | first :: second :: _ ->
      refuse_legacy ~native_span:second ~legacy_span:first
        (error ~code ~span:first
           "at most one validity lower bound; two bounds is a different \
            program than one")
  | _ -> ()
