(** Rename support — P4 of the LSP roadmap.

    Approach: textual word-boundary scan. The LSP's semantic
    [find_references] only returns dummy_loc for most reference
    sites (the AST loses per-sub-identifier loc information when an
    operand is composite), so a semantic-only rename would miss
    most occurrences in qualified / array / IF-condition operands.

    Textual scan is good enough for CABOL because:
      - identifiers are case-sensitive at the surface level
        (the parser uppercases internally, but source text
         positions are byte-level);
      - the source contains a finite, hand-written set of names;
      - word boundaries are well-defined (alpha-numeric + '-' + '_'
        forms an identifier, anything else terminates it);
      - reserved keywords don't collide with valid CABOL identifier
        spellings in user code (keywords are uppercase verbs like
        MOVE, ADD, IF — user identifiers always carry a noun
        component or a level-number prefix).

    Limitations: textual scan won't distinguish identifiers from
    string-literal content. Renaming a variable whose name appears
    inside a [REJECT BECAUSE "..."] message will also rewrite the
    string. For first iteration we accept that — it's an obvious
    surprise the user can review before applying. *)

open Lsp.Types

let is_ident_char c =
  (c >= 'A' && c <= 'Z')
  || (c >= 'a' && c <= 'z')
  || (c >= '0' && c <= '9')
  || c = '_' || c = '-'

(** Find every byte offset in [text] where [word] occurs as a whole
    identifier (i.e. neither neighbour is an identifier character). *)
let find_word_offsets text word =
  let n = String.length text in
  let w = String.length word in
  if w = 0 then [] else
  let rec scan i acc =
    if i + w > n then List.rev acc
    else if (String.sub text i w = word
             && (i = 0 || not (is_ident_char text.[i - 1]))
             && (i + w = n || not (is_ident_char text.[i + w]))) then
      scan (i + w) ((i, i + w) :: acc)
    else
      scan (i + 1) acc
  in
  scan 0 []

(** Convert a byte offset in [text] to an LSP (line, character)
    position. [character] counts UTF-16 code units (astral
    codepoints count 2), computed against the offset's own line —
    counting bytes here shifted every edit after a multi-byte
    character. Linear scan; fine for the small documents this
    server handles. *)
let offset_to_position text offset =
  let n = String.length text in
  let offset = max 0 (min offset n) in
  let line = ref 0 in
  let line_start = ref 0 in
  for i = 0 to offset - 1 do
    if text.[i] = '\n' then begin
      incr line;
      line_start := i + 1
    end
  done;
  let line_end =
    let rec go i =
      if i >= n || text.[i] = '\n' then i else go (i + 1)
    in
    go !line_start
  in
  let line_text = String.sub text !line_start (line_end - !line_start) in
  let character =
    Lsp_protocol.utf16_col_of_utf8_byte_col line_text (offset - !line_start)
  in
  Position.create ~line:!line ~character

(** Build a [WorkspaceEdit] that renames [old_name] → [new_name] in
    [text] under [uri]. Returns [None] when [old_name] doesn't
    occur at all (LSP convention: a [null] response cancels the
    rename without surfacing an error). *)
let workspace_edit ~uri ~text ~old_name ~new_name =
  let offsets = find_word_offsets text old_name in
  if offsets = [] then None
  else
    let edits =
      List.map (fun (start_off, end_off) ->
        let range =
          Range.create
            ~start:(offset_to_position text start_off)
            ~end_:(offset_to_position text end_off)
        in
        TextEdit.create ~range ~newText:new_name
      ) offsets
    in
    let changes = [ uri, edits ] in
    Some (WorkspaceEdit.create ~changes ())
