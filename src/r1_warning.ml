(** ADDENDUM 13(6) (user decision 2026-11-23, lane 86 r27): the CABOL R1
    always-accept classifier.

    A script that accepts every transaction (the USAGE R1 form: no
    SCRIPT-PURPOSE, no LINKAGE, no USING, PROCEDURE DIVISION with ACCEPT;
    per the controller ruling under ADDENDUM 15, any purpose-agnostic
    script whose artifact accepts every well-formed transaction) compiles
    unchanged (byte-identical artifact, exit 0) with ONE located warning
    [CBL-W87] on stderr: "this script accepts every transaction (no
    purpose declared)".

    The verdict is computed on the real backend artifact, never on source
    text: strip the outer lambda spine, check that no spine binder occurs
    free in the body (binders carry globally-fresh uniques, so structural
    equality is reference equality), then evaluate the program applied to
    unit argument(s) with the in-tree reference evaluator. [true] exactly
    for accept-everything: a program that rejects every transaction
    (e.g. [(lam ctx (error))]) and a program that inspects its context
    both classify [false], so purposeful scripts are never warned. *)

module U = Cabol_uplc.Uplc_ast

let code = "CBL-W87"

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

let accepts_everything (program : U.program) : bool =
  let rec strip_spine acc term =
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

(** Emit the located warning on stderr when [uplc_program] accepts
    everything. Located at the PROCEDURE DIVISION header (cabol style:
    [file:line:col: warning: [CODE] message]); the artifact is untouched
    and the exit status stays 0. *)
let warn_if_always_accept ~file (program : Cabol_common.Ast.program)
    (uplc_program : U.program) : unit =
  if accepts_everything uplc_program then (
    let loc = (program.Cabol_common.Ast.procedure).Cabol_common.Ast.loc in
    Printf.eprintf "%s:%d:%d: warning: [%s] %s\n" file
      loc.Cabol_common.Ast.line_start
      (loc.Cabol_common.Ast.col_start + 1)
      code message)
