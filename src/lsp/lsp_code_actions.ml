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

(* ── Scope-terminator quick fixes (parse-failed contracts) ──────── *)

(** Where to insert a scope terminator. Tries to put it just before
    the END CONTRACT statement so the rest of the file isn't
    pushed down; falls back to end-of-document. *)
let insertion_position text =
  match find_substring text "END CONTRACT" with
  | Some off -> offset_to_position text off
  | None ->
    let lines = String.split_on_char '\n' text in
    let line = max 0 (List.length lines - 1) in
    Position.create ~line ~character:0

(** Build a one-edit "insert <terminator>" code action. Indents to
    column 11 (post-Area-A) and adds a trailing newline so the
    inserted line stands on its own. *)
let insert_terminator_action ~uri ~text terminator =
  let pos = insertion_position text in
  let range = Range.create ~start:pos ~end_:pos in
  let new_text =
    Printf.sprintf "           %s.\n" terminator
  in
  let edit = TextEdit.create ~range ~newText:new_text in
  let wsedit = WorkspaceEdit.create ~changes:[ uri, [edit] ] () in
  CodeAction.create
    ~title:(Printf.sprintf "Insert %s before END CONTRACT" terminator)
    ~kind:CodeActionKind.QuickFix
    ~edit:wsedit
    ()

(** When the parser reports "Unexpected end of input" with the
    canonical [Missing END-IF / END-EVALUATE / END-PERFORM] hint,
    offer one quick fix per scope terminator the user might have
    omitted. The parser can't tell which is needed (it's at EOF
    with no further token to disambiguate), so we surface all
    three and let the user pick. *)
let scope_terminator_fixes ~uri ~text diagnostics =
  let missing =
    List.exists (fun (d : Diagnostic.t) ->
      let m = d.message in
      let needle = "Missing END-IF, END-EVALUATE, or END-PERFORM" in
      let nlen = String.length needle in
      let mlen = String.length m in
      let rec scan i =
        if i + nlen > mlen then false
        else if String.sub m i nlen = needle then true
        else scan (i + 1)
      in
      scan 0
    ) diagnostics
  in
  if not missing then []
  else List.map (insert_terminator_action ~uri ~text)
         ["END-IF"; "END-EVALUATE"; "END-PERFORM"]

(* ── Public entry ───────────────────────────────────────────────── *)

(** Build the list of code actions applicable to the document at
    the requested [range]. Returns [None] when no actions apply
    (per LSP convention, equivalent to an empty array).

    [prog] is [None] when parsing failed — we can still surface
    diagnostic-tied fixes in that case (e.g. the scope-terminator
    insertions below). *)
let actions_for_document ~uri ~text ~range:_ ~diagnostics prog =
  let prog_actions =
    match prog with
    | Some prog -> List.filter_map (fun f -> f ()) [
        (fun () -> end_contract_fix ~uri ~text prog);
      ]
    | None -> []
  in
  let scope_actions = scope_terminator_fixes ~uri ~text diagnostics in
  let collected = prog_actions @ scope_actions in
  if collected = [] then None
  else Some (List.map (fun a -> `CodeAction a) collected)
