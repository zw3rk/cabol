(** ADDENDUM 13(6) (user decision 2026-11-23, lane 94 r23): the R1
    always-accept classifier.

    An R1 script declares no purpose and reads no context; it lowers to an
    artifact that never inspects its script-context argument (e.g.
    [main(_).] lowers to [(lam ctx (con unit ()))]), so it accepts every
    transaction. The artifact is kept byte-for-byte identical and the
    compiler warns once on stderr (exit 0), located at the validator
    header.

    The verdict is computed on the real backend term, never on source
    text: strip the outer lambda spine (leading deployment-parameter
    binders, then the script-context entry parameter); when none of the
    spine binders occurs free in the body, the outcome is
    input-independent, so evaluating the program applied to unit
    argument(s) with the in-tree reference evaluator decides it. [true]
    exactly for accept-everything: a program that rejects every
    transaction (e.g. [(lam ctx (error))]) and a program that inspects
    its context both classify [false]. *)

module U = Cabol_uplc.Uplc_ast

let code = "CLOG-W3105"

let message = "this script accepts every transaction (no purpose declared)"

let rec occurs_free (name : U.name) (term : U.term) : bool =
  match term with
  | U.TLocated (_, t) -> occurs_free name t
  | U.Var name' -> name' = name
  | U.Lambda (bound, body) ->
      if bound = name then false else occurs_free name body
  | U.Apply (f, x) -> occurs_free name f || occurs_free name x
  | U.Delay t -> occurs_free name t
  | U.Force t -> occurs_free name t
  | U.Case (scrutinee, branches) ->
      occurs_free name scrutinee || List.exists (occurs_free name) branches
  | U.Constant _ -> false
  | U.Builtin _ -> false
  | U.Error -> false

let accepts_everything (arts : Cabol_backend.Backend_artifacts.t) : bool =
  let program : U.program = arts.Cabol_backend.Backend_artifacts.uplc_program in
  let rec strip_spine acc (term : U.term) : U.name list * U.term =
    match term with
    | U.TLocated (_, t) -> strip_spine acc t
    | U.Lambda (bound, body) -> strip_spine (bound :: acc) body
    | body -> (List.rev acc, body)
  in
  (match strip_spine [] program.U.term with
  | [], _ -> false
  | spine, body ->
      (not (List.exists (fun name -> occurs_free name body) spine))
      &&
      let args = List.map (fun _ -> U.Unit) spine in
      (match Cabol_backend.Eval_reference.run_applied program args with
      | outcome -> Cabol_backend.Eval_reference.is_unit_success outcome
      | exception _ -> false))

let format ~command (span : Syntax.span) : string =
  Printf.sprintf "cardalog %s: warning: %s: %s: %s" command code
    (Syntax.string_of_position span.Syntax.start_pos)
    message
