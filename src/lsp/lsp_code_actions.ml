(** Code actions / quick fixes — P6.

    First iteration ships ONE concrete quick fix: align the
    END CONTRACT name with the CONTRACT-ID. This is the
    diagnostic surfaced by [Diagnostics.validate_semantics]; we
    use the AST to compute the right replacement and emit a
    [WorkspaceEdit] the user can accept with one click.

    More actions will land as we identify other one-line fixes
    tied to concrete diagnostics — adding END-IF / END-PERFORM
    where the parser pinpoints the missing token, renaming
    reserved-keyword field names, etc. *)

open Cabol_common
open Lsp.Types

(* ── Helpers ────────────────────────────────────────────────────── *)

(** Find the byte offset of the literal substring [s] in [text],
    starting at [from]. Linear scan — fine for the small documents
    this server handles. *)
let find_substring ?(from = 0) text s =
  let n = String.length text in
  let m = String.length s in
  if m = 0 || m > n then None
  else
    let rec scan i =
      if i + m > n then None
      else if String.sub text i m = s then Some i
      else scan (i + 1)
    in
    scan from

let offset_to_position = Lsp_rename.offset_to_position

(* ── Action builders ────────────────────────────────────────────── *)

(** If [prog] has an END-CONTRACT name that doesn't match the
    CONTRACT-ID, offer to rewrite the END line. The edit covers
    just the trailing identifier, so the user's comments and
    spacing around END CONTRACT are preserved. *)
let end_contract_fix ~uri ~text (prog : Ast.program) =
  let cid = prog.identification.node.contract_id in
  let ecn = prog.end_contract_name in
  if cid = ecn then None
  else
    (* Locate the END CONTRACT <ecn> phrase. Case-sensitive
       because CABOL preserves source casing. *)
    let needle = "END CONTRACT " ^ ecn in
    match find_substring text needle with
    | None -> None
    | Some start ->
      let name_start = start + String.length "END CONTRACT " in
      let name_end = name_start + String.length ecn in
      let range =
        Range.create
          ~start:(offset_to_position text name_start)
          ~end_:(offset_to_position text name_end)
      in
      let edit = TextEdit.create ~range ~newText:cid in
      let wsedit =
        WorkspaceEdit.create ~changes:[ uri, [edit] ] ()
      in
      let action =
        CodeAction.create
          ~title:(Printf.sprintf "Change END CONTRACT name to '%s'" cid)
          ~kind:CodeActionKind.QuickFix
          ~edit:wsedit
          ~isPreferred:true
          ()
      in
      Some action

(* ── Public entry ───────────────────────────────────────────────── *)

(** Build the list of code actions applicable to the document at
    the requested [range]. Returns [None] when no actions apply
    (per LSP convention, equivalent to an empty array). *)
let actions_for_document ~uri ~text ~range:_ (prog : Ast.program) =
  let collected = List.filter_map (fun f -> f ()) [
    (fun () -> end_contract_fix ~uri ~text prog);
  ] in
  if collected = [] then None
  else Some (List.map (fun a -> `CodeAction a) collected)
